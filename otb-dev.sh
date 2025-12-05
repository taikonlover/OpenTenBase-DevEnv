#!/bin/bash

# OpenTenBase Runtime Docker Container Management Script
# 基于 docker-compose 管理 OpenTenBase 运行时容器

set -e

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# 镜像和容器名称
IMAGE_NAME="otb-runtime:latest"
DEFAULT_EXPORT_FILE="otb-runtime.tar.gz"
DEFAULT_EXPORT_FILE_ZSTD="otb-runtime.tar.zst"

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

print_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
print_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
print_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# 显示状态
show_status() {
    print_info "OpenTenBase Runtime Container Status:"
    echo ""
    docker compose ps
}

# 显示帮助
show_usage() {
    cat << EOF
Usage: $0 [COMMAND] [OPTIONS]

Commands:
  up            启动容器
  down          停止并删除容器
  start         启动已存在的容器
  stop          停止容器
  restart       重启容器
  build         构建镜像
  rebuild       重新构建镜像 (--no-cache)
  export [file] 导出镜像 (默认: ${DEFAULT_EXPORT_FILE})
  import [file] 导入镜像 (默认: ${DEFAULT_EXPORT_FILE})
  export-zstd [file] 导出镜像 zstd 压缩 (更快，需安装 zstd)
  import-zstd [file] 导入镜像 zstd 格式 (需安装 zstd)
  logs          查看日志
  status        显示容器状态
  enter         进入容器
  help          显示帮助

Examples:
  $0 up                    # 启动容器
  $0 rebuild               # 重新构建镜像
  $0 enter                 # 进入容器
  $0 export                # 导出镜像到 ${DEFAULT_EXPORT_FILE}
  $0 export-zstd           # 导出镜像到 ${DEFAULT_EXPORT_FILE_ZSTD} (更快)
  $0 import my-image.tar.gz # 导入镜像
  $0 down                  # 停止并删除容器

EOF
}

# 进入容器
enter_container() {
    print_info "进入容器 (opentenbase 用户)..."
    # 先显示状态
    docker compose exec otb su - opentenbase -c 'cd /data/opentenbase && ./opentenbase_ctl status' 2>/dev/null
    # 再进入交互式 shell
    docker compose exec -it -u opentenbase -w /data/opentenbase otb bash
}

# 导出镜像
export_image() {
    local output="${1:-${DEFAULT_EXPORT_FILE}}"
    print_info "导出镜像到 ${output} ..."
    docker save ${IMAGE_NAME} | gzip > "$output"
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
    docker save ${IMAGE_NAME} | zstd -T0 -o "$output"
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
        up)
            shift
            print_info "启动容器..."
            docker compose up -d "$@"
            show_status
            ;;
        down)
            shift
            print_info "停止并删除容器及数据卷..."
            docker compose down -v "$@"
            ;;
        start)
            shift
            print_info "启动容器..."
            docker compose start "$@"
            ;;
        stop)
            shift
            print_info "停止容器..."
            docker compose stop "$@"
            ;;
        restart)
            shift
            print_info "重启容器..."
            docker compose restart "$@"
            ;;
        build)
            shift
            print_info "构建镜像..."
            docker compose build "$@"
            ;;
        rebuild)
            shift
            print_info "重新构建镜像 (--no-cache)..."
            docker compose build --no-cache "$@"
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
            docker compose logs -f "$@"
            ;;
        status|ps)
            show_status
            ;;
        enter|exec)
            enter_container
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
