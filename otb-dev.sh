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
  up [service]        启动容器 (ubuntu|debian|centos，不指定则启动全部)
  down [service]      停止并删除容器
  start [service]     启动已存在的容器
  stop [service]      停止容器
  restart [service]   重启容器
  build [service]     构建镜像
  rebuild [service]   重新构建镜像 (--no-cache)
  logs [service]      查看日志
  status              显示容器状态
  enter <service>     进入容器 (ubuntu|debian|centos)
  help                显示帮助

Examples:
  $0 up                    # 启动所有容器
  $0 up centos             # 只启动 CentOS 容器
  $0 rebuild centos        # 重新构建 CentOS 镜像
  $0 enter centos          # 进入 CentOS 容器
  $0 down                  # 停止并删除所有容器

EOF
}

# 进入容器
enter_container() {
    local service=$1
    if [ -z "$service" ]; then
        print_error "请指定容器: ubuntu|debian|centos"
        exit 1
    fi
    print_info "进入 $service 容器..."
    docker compose exec "$service" bash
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
            enter_container "$2"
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
