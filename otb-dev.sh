#!/bin/bash

# OTB Development Docker Container Management Script
# 基于 docker-compose 管理开发容器

set -e

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

# Get the directory where this script is located
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

print_info() { echo -e "${GREEN}[INFO]${NC} $1"; }
print_warn() { echo -e "${YELLOW}[WARN]${NC} $1"; }
print_error() { echo -e "${RED}[ERROR]${NC} $1"; }

# 显示状态
show_status() {
    print_info "OTB Development Containers Status:"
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
  logs          查看日志
  status        显示容器状态
  enter         进入容器
  export        导出镜像 (gzip)
  export-zstd   导出镜像 (zstd, 更快)
  import        导入镜像 (gzip)
  import-zstd   导入镜像 (zstd)
  help          显示帮助

Examples:
  $0 up                    # 启动容器
  $0 rebuild               # 重新构建镜像
  $0 enter                 # 进入容器
  $0 down                  # 停止并删除容器
  $0 export                # 导出镜像

EOF
}

# 进入容器 (以 opentenbase 用户身份)
enter_container() {
    print_info "进入 centos 容器 (opentenbase 用户)..."
    docker compose exec -u opentenbase -w /data/opentenbase centos bash
}

# 镜像名称
IMAGE_NAME="otb-dev-centos:7"
EXPORT_FILE="otb-dev-centos.tar"

# 导出镜像 (gzip)
export_image() {
    print_info "导出镜像 ${IMAGE_NAME} (gzip)..."
    docker save ${IMAGE_NAME} | gzip > ${EXPORT_FILE}.gz
    print_info "导出完成: ${EXPORT_FILE}.gz"
    ls -lh ${EXPORT_FILE}.gz
}

# 导出镜像 (zstd)
export_image_zstd() {
    if ! command -v zstd &> /dev/null; then
        print_error "zstd 未安装，请先安装: yum install -y zstd 或 apt install -y zstd"
        exit 1
    fi
    print_info "导出镜像 ${IMAGE_NAME} (zstd)..."
    docker save ${IMAGE_NAME} | zstd -T0 > ${EXPORT_FILE}.zst
    print_info "导出完成: ${EXPORT_FILE}.zst"
    ls -lh ${EXPORT_FILE}.zst
}

# 导入镜像 (gzip)
import_image() {
    if [ ! -f "${EXPORT_FILE}.gz" ]; then
        print_error "文件不存在: ${EXPORT_FILE}.gz"
        exit 1
    fi
    print_info "导入镜像 (gzip)..."
    gunzip -c ${EXPORT_FILE}.gz | docker load
    print_info "导入完成"
}

# 导入镜像 (zstd)
import_image_zstd() {
    if [ ! -f "${EXPORT_FILE}.zst" ]; then
        print_error "文件不存在: ${EXPORT_FILE}.zst"
        exit 1
    fi
    if ! command -v zstd &> /dev/null; then
        print_error "zstd 未安装，请先安装: yum install -y zstd 或 apt install -y zstd"
        exit 1
    fi
    print_info "导入镜像 (zstd)..."
    zstd -d -c ${EXPORT_FILE}.zst | docker load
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
            docker compose up -d --build "$@"
            show_status
            ;;
        down)
            shift
            print_info "停止并删除容器..."
            docker compose down "$@"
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
        export)
            export_image
            ;;
        export-zstd)
            export_image_zstd
            ;;
        import)
            import_image
            ;;
        import-zstd)
            import_image_zstd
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
