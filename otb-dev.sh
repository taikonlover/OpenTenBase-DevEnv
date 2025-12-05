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
  help          显示帮助

Examples:
  $0 up                    # 启动容器
  $0 rebuild               # 重新构建镜像
  $0 enter                 # 进入容器
  $0 down                  # 停止并删除容器

EOF
}

# 进入容器
enter_container() {
    print_info "进入 centos 容器..."
    docker compose exec centos bash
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
