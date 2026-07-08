#!/bin/bash

# OpenTenBase Distributed Cluster Docker Management Script
# 分布式集群: 1GTM + 1CN + 2DN (4个容器)

set -e

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# 镜像名称
BASE_IMAGE="otb-base:latest"
FINAL_IMAGE="otb-distributed:latest"
DEFAULT_EXPORT_FILE="otb-distributed.tar.gz"
DEFAULT_EXPORT_FILE_ZSTD="otb-distributed.tar.zst"

# 容器名称
CONTAINERS="otb-gtm otb-cn otb-dn01 otb-dn02"
GTM_CONTAINER="otb-gtm"

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

print_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
print_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
print_error() { echo -e "${RED}[ERROR]${NC} $1"; }

compose_cmd() {
    if command -v docker-compose &>/dev/null; then
        docker-compose "$@"
    else
        docker compose "$@"
    fi
}

# 显示状态
show_status() {
    print_info "OpenTenBase Distributed Cluster Status:"
    echo ""
    compose_cmd ps
}

# 显示帮助
show_usage() {
    cat << EOF
Usage: $0 [COMMAND] [OPTIONS]

Commands:
  build         构建分布式集群镜像 (两阶段构建)
  rebuild       重新构建镜像 (--no-cache)
  up            启动集群 (4个容器)
  down          停止并删除容器
  start         启动已存在的容器
  stop          停止容器
  restart       重启容器
  export [file] 导出镜像 (默认: ${DEFAULT_EXPORT_FILE})
  import [file] 导入镜像 (默认: ${DEFAULT_EXPORT_FILE})
  export-zstd [file] 导出镜像 zstd 压缩 (更快，需安装 zstd)
  import-zstd [file] 导入镜像 zstd 格式 (需安装 zstd)
  logs [node]   查看日志 (gtm/cn/dn01/dn02)
  status        显示容器状态
  enter [node]  进入容器 (默认: gtm, 可选: cn/dn01/dn02)
  help          显示帮助

Cluster Architecture:
  GTM  (172.38.0.2) - 全局事务管理器
  CN   (172.38.0.3) - 协调节点 (端口 11000 映射到宿主机)
  DN01 (172.38.0.4) - 数据节点 1
  DN02 (172.38.0.5) - 数据节点 2

Examples:
  $0 build                 # 构建分布式集群镜像
  $0 up                    # 启动集群
  $0 enter                 # 进入 GTM 容器
  $0 enter cn              # 进入 CN 容器
  $0 export                # 导出镜像
  $0 down                  # 停止并删除容器

EOF
}

# 等待 SSH 就绪
wait_for_ssh() {
    local container=$1
    local max_wait=30
    local count=0
    
    while [ $count -lt $max_wait ]; do
        if docker exec $container bash -c "sshpass -p opentenbase ssh -o ConnectTimeout=1 -o StrictHostKeyChecking=no opentenbase@localhost exit 2>/dev/null"; then
            return 0
        fi
        sleep 1
        count=$((count + 1))
    done
    return 1
}

# 两阶段构建
build_cluster() {
    local no_cache=""
    if [ "$1" == "--no-cache" ]; then
        no_cache="--no-cache"
    fi

    print_info "========== 阶段 1: 构建基础镜像 =========="
    docker build $no_cache -t ${BASE_IMAGE} -f Dockerfile.centos .
    
    # 临时标记为最终镜像名，用于启动容器
    docker tag ${BASE_IMAGE} ${FINAL_IMAGE}
    
    print_info "========== 阶段 2: 启动临时容器 =========="
    # 创建临时 compose 配置（不使用 volume，直接写入容器）
    cat > docker-compose.build.yml << 'BUILDEOF'
version: '3.8'

networks:
  otb-net:
    driver: bridge
    ipam:
      config:
        - subnet: 172.38.0.0/24

services:
  gtm:
    image: otb-distributed:latest
    container_name: otb-gtm
    hostname: otb-gtm
    networks:
      otb-net:
        ipv4_address: 172.38.0.2
    stdin_open: true
    tty: true
    command: bash -c "/usr/sbin/sshd && tail -f /dev/null"

  cn:
    image: otb-distributed:latest
    container_name: otb-cn
    hostname: otb-cn
    networks:
      otb-net:
        ipv4_address: 172.38.0.3
    stdin_open: true
    tty: true
    command: bash -c "/usr/sbin/sshd && tail -f /dev/null"

  dn01:
    image: otb-distributed:latest
    container_name: otb-dn01
    hostname: otb-dn01
    networks:
      otb-net:
        ipv4_address: 172.38.0.4
    stdin_open: true
    tty: true
    command: bash -c "/usr/sbin/sshd && tail -f /dev/null"

  dn02:
    image: otb-distributed:latest
    container_name: otb-dn02
    hostname: otb-dn02
    networks:
      otb-net:
        ipv4_address: 172.38.0.5
    stdin_open: true
    tty: true
    command: bash -c "/usr/sbin/sshd && tail -f /dev/null"
BUILDEOF

    # 清理可能存在的旧容器
    compose_cmd -f docker-compose.build.yml down 2>/dev/null || true
    
    # 启动所有容器
    compose_cmd -f docker-compose.build.yml up -d
    
    print_info "等待 SSH 服务就绪..."
    sleep 3
    
    # 等待所有容器 SSH 就绪
    for container in $CONTAINERS; do
        print_info "检查 $container SSH..."
        if ! wait_for_ssh $container; then
            print_error "$container SSH 未就绪"
            compose_cmd -f docker-compose.build.yml down
            rm -f docker-compose.build.yml
            exit 1
        fi
    done
    
    print_info "========== 阶段 3: 安装分布式集群 =========="
    print_info "在 GTM 容器执行 opentenbase_ctl install..."
    
    docker exec ${GTM_CONTAINER} su - opentenbase -c 'cd /data/opentenbase && ./opentenbase_ctl install -c config.ini'

    # Fix GTM thread limit on 512-CPU machines
    docker exec ${GTM_CONTAINER} bash -c "
        echo 'scale_factor_threads = 0' >> /data/opentenbase/run/instance/test_cluster01/gtm0001/data/gtm.conf
        echo 'worker_thread_number = 8' >> /data/opentenbase/run/instance/test_cluster01/gtm0001/data/gtm.conf
    " || true

    print_info "停止集群..."
    docker exec ${GTM_CONTAINER} su - opentenbase -c 'cd /data/opentenbase && ./opentenbase_ctl stop' || true
    
    print_info "========== 阶段 4: 提交镜像 =========="
    # 停止 sshd 进程，清理状态
    for container in $CONTAINERS; do
        docker exec $container pkill sshd || true
    done
    
    # 从 GTM 容器提交最终镜像（包含完整的集群元数据）
    # 注意：每个节点的数据目录内容不同，但我们只需要一个基础镜像
    # 运行时通过 volume 保持各自的数据
    
    # 提交各个容器为独立镜像
    print_info "提交 GTM 容器..."
    docker commit ${GTM_CONTAINER} otb-gtm:installed
    
    print_info "提交 CN 容器..."
    docker commit otb-cn otb-cn:installed
    
    print_info "提交 DN01 容器..."
    docker commit otb-dn01 otb-dn01:installed
    
    print_info "提交 DN02 容器..."
    docker commit otb-dn02 otb-dn02:installed
    
    print_info "========== 阶段 5: 清理临时容器 =========="
    compose_cmd -f docker-compose.build.yml down
    rm -f docker-compose.build.yml
    
    # 更新 docker-compose.yml 使用各自的镜像（无 volume，数据固化在镜像中）
    print_info "更新 docker-compose.yml..."
    cat > docker-compose.yml << 'COMPOSEEOF'
version: '3.8'

networks:
  otb-net:
    driver: bridge
    ipam:
      config:
        - subnet: 172.38.0.0/24

services:
  # GTM 节点
  gtm:
    image: otb-gtm:installed
    container_name: otb-gtm
    hostname: otb-gtm
    networks:
      otb-net:
        ipv4_address: 172.38.0.2
    stdin_open: true
    tty: true
    cpus: 4
    command: >
      bash -c "/usr/sbin/sshd &&
               echo 'scale_factor_threads = 0' >> /data/opentenbase/run/instance/test_cluster01/gtm0001/data/gtm.conf &&
               echo 'worker_thread_number = 8' >> /data/opentenbase/run/instance/test_cluster01/gtm0001/data/gtm.conf &&
               sleep 1 &&
               su - opentenbase -c 'cd /data/opentenbase && ./opentenbase_ctl start -c config.ini -n gtm0001' &&
               tail -f /dev/null"

  # CN 协调节点
  cn:
    image: otb-cn:installed
    container_name: otb-cn
    hostname: otb-cn
    networks:
      otb-net:
        ipv4_address: 172.38.0.3
    ports:
      - "11000:11000"
    stdin_open: true
    tty: true
    cpus: 4
    command: |
      bash -c "export LD_LIBRARY_PATH=/data/opentenbase/install/opentenbase/5.21.8/lib &&
               export PATH=/data/opentenbase/install/opentenbase/5.21.8/bin:$$PATH &&
               /usr/sbin/sshd &&
               echo 'Waiting for GTM...' &&
               while ! (echo > /dev/tcp/otb-gtm/11000) 2>/dev/null; do sleep 1; done &&
               echo 'GTM ready, starting CN...' &&
               su - opentenbase -c 'cd /data/opentenbase && ./opentenbase_ctl start -c config.ini -n cn0001' &&
               echo 'Waiting for DNs...' &&
               for ip in otb-dn01 otb-dn02; do
                   while ! (echo > /dev/tcp/$$ip/11000) 2>/dev/null; do sleep 1; done
               done &&
               echo 'Registering CN and cross-DN on each DN...' &&
               PGPASSWORD=opentenbase psql -h otb-dn01 -p 11000 -U opentenbase -d postgres -c \"CREATE NODE cn0001 WITH (TYPE='coordinator', HOST='otb-cn', PORT=11000);\" 2>/dev/null; PGPASSWORD=opentenbase psql -h otb-dn01 -p 11000 -U opentenbase -d postgres -c \"CREATE NODE dn0002 WITH (TYPE='datanode', HOST='otb-dn02', PORT=11000);\" 2>/dev/null; PGPASSWORD=opentenbase psql -h otb-dn01 -p 11000 -U opentenbase -d postgres -c \"SELECT pgxc_pool_reload();\" 2>/dev/null
               PGPASSWORD=opentenbase psql -h otb-dn02 -p 11000 -U opentenbase -d postgres -c \"CREATE NODE cn0001 WITH (TYPE='coordinator', HOST='otb-cn', PORT=11000);\" 2>/dev/null; PGPASSWORD=opentenbase psql -h otb-dn02 -p 11000 -U opentenbase -d postgres -c \"CREATE NODE dn0001 WITH (TYPE='datanode', HOST='otb-dn01', PORT=11000);\" 2>/dev/null; PGPASSWORD=opentenbase psql -h otb-dn02 -p 11000 -U opentenbase -d postgres -c \"SELECT pgxc_pool_reload();\" 2>/dev/null
               echo 'Updating CN local node registrations...' &&
               PGPASSWORD=opentenbase psql -h 127.0.0.1 -p 11000 -U opentenbase -d postgres -c \"ALTER NODE cn0001 WITH (HOST='otb-cn', PORT=11000);\" &&
               PGPASSWORD=opentenbase psql -h 127.0.0.1 -p 11000 -U opentenbase -d postgres -c \"CREATE NODE dn0001 WITH (TYPE='datanode', HOST='otb-dn01', PORT=11000);\" &&
               PGPASSWORD=opentenbase psql -h 127.0.0.1 -p 11000 -U opentenbase -d postgres -c \"CREATE NODE dn0002 WITH (TYPE='datanode', HOST='otb-dn02', PORT=11000);\" &&
               PGPASSWORD=opentenbase psql -h 127.0.0.1 -p 11000 -U opentenbase -d postgres -c \"SELECT pgxc_pool_reload();\" &&
               echo 'Creating DEFAULT node group...' &&
               PGPASSWORD=opentenbase psql -h 127.0.0.1 -p 11000 -U opentenbase -d postgres -c \"CREATE DEFAULT NODE GROUP default_group WITH (dn0001, dn0002);\" 2>/dev/null
               echo 'Creating sharding map...' &&
               PGPASSWORD=opentenbase psql -h 127.0.0.1 -p 11000 -U opentenbase -d postgres -c \"CREATE SHARDING GROUP TO GROUP default_group;\" 2>/dev/null
               PGPASSWORD=opentenbase psql -h 127.0.0.1 -p 11000 -U opentenbase -d postgres -c \"CLEAN SHARDING;\" 2>/dev/null
               PGPASSWORD=opentenbase psql -h 127.0.0.1 -p 11000 -U opentenbase -d postgres -c \"SELECT pgxc_pool_reload();\" &&
               echo 'Restarting DNs first to prepare fresh pooler targets...' &&
               sshpass -p opentenbase ssh -o StrictHostKeyChecking=no opentenbase@otb-dn01 'pg_ctl -Z datanode -D /data/opentenbase/run/instance/test_cluster01/dn0001/data restart -w -m fast -l /data/opentenbase/run/instance/test_cluster01/dn0001/data/pg_log/dn_restart.log' 2>&1 &&
               echo 'DN01 restarted successfully' &&
               sshpass -p opentenbase ssh -o StrictHostKeyChecking=no opentenbase@otb-dn02 'pg_ctl -Z datanode -D /data/opentenbase/run/instance/test_cluster01/dn0002/data restart -w -m fast -l /data/opentenbase/run/instance/test_cluster01/dn0002/data/pg_log/dn_restart.log' 2>&1 &&
               echo 'DN02 restarted successfully' &&
               echo 'Restarting CN last to establish fresh pooler connections...' &&
               su - opentenbase -c 'cd /data/opentenbase && pg_ctl -Z coordinator -D run/instance/test_cluster01/cn0001/data restart -w -m fast -l run/instance/test_cluster01/cn0001/data/pg_log/cn_restart.log' 2>&1 &&
               echo 'CN restarted successfully' &&
               sleep 5
               echo 'Cluster initialized successfully'
               tail -f /dev/null"

  # DN01 数据节点
  dn01:
    image: otb-dn01:installed
    container_name: otb-dn01
    hostname: otb-dn01
    networks:
      otb-net:
        ipv4_address: 172.38.0.4
    stdin_open: true
    tty: true
    cpus: 4
    command: >
      bash -c "/usr/sbin/sshd &&
               echo 'Waiting for GTM...' &&
               while ! (echo > /dev/tcp/172.38.0.2/11000) 2>/dev/null; do sleep 1; done &&
               echo 'GTM is ready' &&
               su - opentenbase -c 'cd /data/opentenbase && ./opentenbase_ctl start -c config.ini -n dn0001' &&
               tail -f /dev/null"

  # DN02 数据节点
  dn02:
    image: otb-dn02:installed
    container_name: otb-dn02
    hostname: otb-dn02
    networks:
      otb-net:
        ipv4_address: 172.38.0.5
    stdin_open: true
    tty: true
    cpus: 4
    command: >
      bash -c "/usr/sbin/sshd &&
               echo 'Waiting for GTM...' &&
               while ! (echo > /dev/tcp/172.38.0.2/11000) 2>/dev/null; do sleep 1; done &&
               echo 'GTM is ready' &&
               su - opentenbase -c 'cd /data/opentenbase && ./opentenbase_ctl start -c config.ini -n dn0002' &&
               tail -f /dev/null"

COMPOSEEOF

    print_info "========== 构建完成 =========="
    print_info "镜像列表:"
    docker images | grep -E "otb-gtm|otb-cn|otb-dn01|otb-dn02" | head -4
    echo ""
    print_info "使用 '$0 up' 启动集群"
    print_info "使用 '$0 enter' 进入 GTM 容器查看状态"
}

# 进入容器
enter_container() {
    local node="${1:-gtm}"
    local container=""
    
    case "$node" in
        gtm)  container="otb-gtm" ;;
        cn)   container="otb-cn" ;;
        dn01) container="otb-dn01" ;;
        dn02) container="otb-dn02" ;;
        *)
            print_error "未知节点: $node (可选: gtm/cn/dn01/dn02)"
            exit 1
            ;;
    esac
    
    print_info "进入 $container (opentenbase 用户)..."
    # 先显示状态
    docker exec $container su - opentenbase -c 'cd /data/opentenbase && ./opentenbase_ctl status' 2>/dev/null || true
    # 再进入交互式 shell
    docker exec -it -u opentenbase -w /data/opentenbase $container bash
}

# 导出镜像
export_image() {
    local output="${1:-${DEFAULT_EXPORT_FILE}}"
    print_info "导出镜像到 ${output} ..."
    docker save otb-gtm:installed otb-cn:installed otb-dn01:installed otb-dn02:installed | gzip > "$output"
    print_info "导出完成: $(ls -lh "$output" | awk '{print $5}') $output"
}

# 导入镜像
import_image() {
    local input="${1:-${DEFAULT_EXPORT_FILE}}"
    if [ ! -f "$input" ]; then
        print_error "文件不存在: $input"
        exit 1
    fi
    print_info "导入镜像 ${input} ..."
    gunzip -c "$input" | docker load
    print_info "导入完成"
}

# 导出镜像 (zstd)
export_image_zstd() {
    if ! command -v zstd &> /dev/null; then
        print_error "zstd 未安装，请先安装: yum install -y zstd 或 apt install -y zstd"
        exit 1
    fi
    local output="${1:-${DEFAULT_EXPORT_FILE_ZSTD}}"
    print_info "导出镜像到 ${output} (zstd 压缩)..."
    docker save otb-gtm:installed otb-cn:installed otb-dn01:installed otb-dn02:installed | zstd -T0 -o "$output"
    print_info "导出完成: $(ls -lh "$output" | awk '{print $5}') $output"
}

# 导入镜像 (zstd)
import_image_zstd() {
    if ! command -v zstd &> /dev/null; then
        print_error "zstd 未安装，请先安装: yum install -y zstd 或 apt install -y zstd"
        exit 1
    fi
    local input="${1:-${DEFAULT_EXPORT_FILE_ZSTD}}"
    if [ ! -f "$input" ]; then
        print_error "文件不存在: $input"
        exit 1
    fi
    print_info "导入镜像 ${input} (zstd 解压)..."
    zstd -dc "$input" | docker load
    print_info "导入完成"
}

# 主逻辑
main() {
    if [ $# -eq 0 ]; then
        show_usage
        exit 0
    fi

    case "$1" in
        build)
            shift
            build_cluster "$@"
            ;;
        rebuild)
            shift
            build_cluster --no-cache "$@"
            ;;
        up)
            shift
            print_info "启动集群..."
            compose_cmd up -d "$@"
            sleep 3
            show_status
            ;;
        down)
            shift
            print_info "停止并删除容器..."
            compose_cmd down "$@"
            ;;
        start)
            shift
            print_info "启动容器..."
            compose_cmd start "$@"
            ;;
        stop)
            shift
            print_info "停止容器..."
            compose_cmd stop "$@"
            ;;
        restart)
            shift
            print_info "重启容器..."
            compose_cmd restart "$@"
            ;;
        export)
            shift
            export_image "$1"
            ;;
        import)
            shift
            import_image "$1"
            ;;
        export-zstd)
            shift
            export_image_zstd "$1"
            ;;
        import-zstd)
            shift
            import_image_zstd "$1"
            ;;
        logs)
            shift
            compose_cmd logs -f "$@"
            ;;
        status|ps)
            show_status
            ;;
        enter|exec)
            shift
            enter_container "$1"
            ;;
        help|--help|-h)
            show_usage
            ;;
        *)
            # 直接传递给 docker compose
            docker compose "$@"
            ;;
    esac
}

main "$@"
