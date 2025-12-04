#!/bin/bash

# OTB Development Docker Container Management Script
# Supports Ubuntu 20.04, Debian 12, and CentOS 8 with development tools
# Uses pre-built Docker images with all development tools included

set -e

# Color output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Container configurations
UBUNTU_CONTAINER="otb-dev-ubuntu20"
DEBIAN_CONTAINER="otb-dev-debian12"
CENTOS_CONTAINER="otb-dev-centos8"

UBUNTU_IMAGE="otb-dev-ubuntu:20.04"
DEBIAN_IMAGE="otb-dev-debian:12"
CENTOS_IMAGE="otb-dev-centos:8"

WORKSPACE_DIR="/data/workspace/root/otb-dev"

# Function to print colored messages
print_info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

print_warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to build image if not exists
build_image_if_needed() {
    local image=$1
    local dockerfile=$2
    
    if ! docker images --format '{{.Repository}}:{{.Tag}}' | grep -q "^${image}$"; then
        print_info "Building image ${image}..."
        docker build -f ${dockerfile} -t ${image} ${WORKSPACE_DIR}
        print_info "Image ${image} built successfully!"
    fi
}

# Function to start Ubuntu 20.04 container
start_ubuntu() {
    print_info "Starting Ubuntu 20.04 development container..."
    
    # Build image if needed
    build_image_if_needed ${UBUNTU_IMAGE} "Dockerfile.ubuntu"
    
    if docker ps -a --format '{{.Names}}' | grep -q "^${UBUNTU_CONTAINER}$"; then
        if docker ps --format '{{.Names}}' | grep -q "^${UBUNTU_CONTAINER}$"; then
            print_warn "Ubuntu container is already running"
        else
            print_info "Starting existing Ubuntu container..."
            docker start ${UBUNTU_CONTAINER}
        fi
    else
        print_info "Creating and starting new Ubuntu 20.04 container..."
        docker run -d \
            --name ${UBUNTU_CONTAINER} \
            --hostname ubuntu-dev \
            -v ${WORKSPACE_DIR}:/workspace \
            -w /workspace \
            ${UBUNTU_IMAGE} \
            tail -f /dev/null
        
        print_info "Ubuntu container started with pre-installed development tools!"
    fi
    
    print_info "Ubuntu 20.04 container is running: ${UBUNTU_CONTAINER}"
    print_info "Access with: docker exec -it ${UBUNTU_CONTAINER} bash"
}

# Function to start Debian 12 container
start_debian() {
    print_info "Starting Debian 12 development container..."
    
    # Build image if needed
    build_image_if_needed ${DEBIAN_IMAGE} "Dockerfile.debian"
    
    if docker ps -a --format '{{.Names}}' | grep -q "^${DEBIAN_CONTAINER}$"; then
        if docker ps --format '{{.Names}}' | grep -q "^${DEBIAN_CONTAINER}$"; then
            print_warn "Debian container is already running"
        else
            print_info "Starting existing Debian container..."
            docker start ${DEBIAN_CONTAINER}
        fi
    else
        print_info "Creating and starting new Debian 12 container..."
        docker run -d \
            --name ${DEBIAN_CONTAINER} \
            --hostname debian-dev \
            -v ${WORKSPACE_DIR}:/workspace \
            -w /workspace \
            ${DEBIAN_IMAGE} \
            tail -f /dev/null
        
        print_info "Debian container started with pre-installed development tools!"
    fi
    
    print_info "Debian 12 container is running: ${DEBIAN_CONTAINER}"
    print_info "Access with: docker exec -it ${DEBIAN_CONTAINER} bash"
}

# Function to start CentOS 8 container
start_centos() {
    print_info "Starting CentOS 8 development container..."
    
    # Build image if needed
    build_image_if_needed ${CENTOS_IMAGE} "Dockerfile.centos"
    
    if docker ps -a --format '{{.Names}}' | grep -q "^${CENTOS_CONTAINER}$"; then
        if docker ps --format '{{.Names}}' | grep -q "^${CENTOS_CONTAINER}$"; then
            print_warn "CentOS container is already running"
        else
            print_info "Starting existing CentOS container..."
            docker start ${CENTOS_CONTAINER}
        fi
    else
        print_info "Creating and starting new CentOS 8 container..."
        docker run -d \
            --name ${CENTOS_CONTAINER} \
            --hostname centos-dev \
            -v ${WORKSPACE_DIR}:/workspace \
            -w /workspace \
            ${CENTOS_IMAGE} \
            tail -f /dev/null
        
        print_info "CentOS container started with pre-installed development tools!"
    fi
    
    print_info "CentOS 8 container is running: ${CENTOS_CONTAINER}"
    print_info "Access with: docker exec -it ${CENTOS_CONTAINER} bash"
}

# Function to stop containers
stop_container() {
    local container=$1
    if docker ps --format '{{.Names}}' | grep -q "^${container}$"; then
        print_info "Stopping container: ${container}..."
        docker stop ${container}
        print_info "Container ${container} stopped"
    else
        print_warn "Container ${container} is not running"
    fi
}

# Function to stop all containers
stop_all() {
    print_info "Stopping all OTB development containers..."
    stop_container ${UBUNTU_CONTAINER}
    stop_container ${DEBIAN_CONTAINER}
    stop_container ${CENTOS_CONTAINER}
    print_info "All containers stopped"
}

# Function to remove containers
remove_container() {
    local container=$1
    if docker ps -a --format '{{.Names}}' | grep -q "^${container}$"; then
        if docker ps --format '{{.Names}}' | grep -q "^${container}$"; then
            print_info "Stopping container: ${container}..."
            docker stop ${container}
        fi
        print_info "Removing container: ${container}..."
        docker rm ${container}
        print_info "Container ${container} removed"
    else
        print_warn "Container ${container} does not exist"
    fi
}

# Function to remove all containers
remove_all() {
    print_info "Removing all OTB development containers..."
    remove_container ${UBUNTU_CONTAINER}
    remove_container ${DEBIAN_CONTAINER}
    remove_container ${CENTOS_CONTAINER}
    print_info "All containers removed"
}

# Function to show status
show_status() {
    print_info "OTB Development Containers Status:"
    echo ""
    
    for container in ${UBUNTU_CONTAINER} ${DEBIAN_CONTAINER} ${CENTOS_CONTAINER}; do
        if docker ps -a --format '{{.Names}}' | grep -q "^${container}$"; then
            if docker ps --format '{{.Names}}' | grep -q "^${container}$"; then
                echo -e "  ${GREEN}●${NC} ${container} - Running"
            else
                echo -e "  ${YELLOW}●${NC} ${container} - Stopped"
            fi
        else
            echo -e "  ${RED}●${NC} ${container} - Not created"
        fi
    done
    echo ""
}

# Function to enter container
enter_container() {
    local container=$1
    if docker ps --format '{{.Names}}' | grep -q "^${container}$"; then
        print_info "Entering container: ${container}..."
        docker exec -it ${container} bash
    else
        print_error "Container ${container} is not running"
        exit 1
    fi
}

# Function to build all images
build_all() {
    print_info "Building all Docker images..."
    build_image_if_needed ${UBUNTU_IMAGE} "Dockerfile.ubuntu"
    build_image_if_needed ${DEBIAN_IMAGE} "Dockerfile.debian"
    build_image_if_needed ${CENTOS_IMAGE} "Dockerfile.centos"
    print_info "All images built successfully!"
}

# Function to rebuild images
rebuild_image() {
    local distro=$1
    case "$distro" in
        ubuntu)
            print_info "Rebuilding Ubuntu image..."
            docker build -f Dockerfile.ubuntu -t ${UBUNTU_IMAGE} ${WORKSPACE_DIR} --no-cache
            ;;
        debian)
            print_info "Rebuilding Debian image..."
            docker build -f Dockerfile.debian -t ${DEBIAN_IMAGE} ${WORKSPACE_DIR} --no-cache
            ;;
        centos)
            print_info "Rebuilding CentOS image..."
            docker build -f Dockerfile.centos -t ${CENTOS_IMAGE} ${WORKSPACE_DIR} --no-cache
            ;;
        all)
            print_info "Rebuilding all images..."
            docker build -f Dockerfile.ubuntu -t ${UBUNTU_IMAGE} ${WORKSPACE_DIR} --no-cache
            docker build -f Dockerfile.debian -t ${DEBIAN_IMAGE} ${WORKSPACE_DIR} --no-cache
            docker build -f Dockerfile.centos -t ${CENTOS_IMAGE} ${WORKSPACE_DIR} --no-cache
            ;;
        *)
            print_error "Invalid distro: $distro"
            return 1
            ;;
    esac
    print_info "Rebuild completed!"
}

# Function to use docker-compose
use_compose() {
    local action=$1
    shift
    print_info "Using docker-compose: $action"
    docker-compose $action "$@"
}

# Function to show usage
show_usage() {
    cat << EOF
Usage: $0 [COMMAND] [OPTIONS]

Commands:
  start <distro>    Start a specific container (ubuntu|debian|centos|all)
  stop <distro>     Stop a specific container (ubuntu|debian|centos|all)
  remove <distro>   Remove a specific container (ubuntu|debian|centos|all)
  build [distro]    Build Docker images (ubuntu|debian|centos|all) [default: all]
  rebuild <distro>  Rebuild images without cache (ubuntu|debian|centos|all)
  status            Show status of all containers
  enter <distro>    Enter a running container (ubuntu|debian|centos)
  compose <cmd>     Run docker-compose command (up|down|ps|logs, etc.)
  help              Show this help message

Examples:
  $0 build              # Build all images
  $0 build ubuntu       # Build Ubuntu image only
  $0 rebuild all        # Rebuild all images without cache
  $0 start ubuntu       # Start Ubuntu 20.04 container
  $0 start all          # Start all containers
  $0 stop centos        # Stop CentOS 8 container
  $0 status             # Show all containers status
  $0 enter debian       # Enter Debian 12 container
  $0 remove all         # Remove all containers
  $0 compose up -d      # Start all containers using docker-compose
  $0 compose down       # Stop and remove all containers

EOF
}

# Main script logic
main() {
    if [ $# -eq 0 ]; then
        show_usage
        exit 0
    fi

    case "$1" in
        build)
            if [ -z "$2" ] || [ "$2" = "all" ]; then
                build_all
            else
                case "$2" in
                    ubuntu)
                        build_image_if_needed ${UBUNTU_IMAGE} "Dockerfile.ubuntu"
                        ;;
                    debian)
                        build_image_if_needed ${DEBIAN_IMAGE} "Dockerfile.debian"
                        ;;
                    centos)
                        build_image_if_needed ${CENTOS_IMAGE} "Dockerfile.centos"
                        ;;
                    *)
                        print_error "Invalid distro: $2"
                        show_usage
                        exit 1
                        ;;
                esac
            fi
            ;;
        rebuild)
            if [ -z "$2" ]; then
                print_error "Please specify distro or 'all'"
                show_usage
                exit 1
            fi
            rebuild_image "$2"
            ;;
        start)
            case "$2" in
                ubuntu)
                    start_ubuntu
                    ;;
                debian)
                    start_debian
                    ;;
                centos)
                    start_centos
                    ;;
                all)
                    start_ubuntu
                    start_debian
                    start_centos
                    ;;
                *)
                    print_error "Invalid distro: $2"
                    show_usage
                    exit 1
                    ;;
            esac
            ;;
        compose)
            shift
            use_compose "$@"
            ;;
        stop)
            case "$2" in
                ubuntu)
                    stop_container ${UBUNTU_CONTAINER}
                    ;;
                debian)
                    stop_container ${DEBIAN_CONTAINER}
                    ;;
                centos)
                    stop_container ${CENTOS_CONTAINER}
                    ;;
                all)
                    stop_all
                    ;;
                *)
                    print_error "Invalid distro: $2"
                    show_usage
                    exit 1
                    ;;
            esac
            ;;
        remove)
            case "$2" in
                ubuntu)
                    remove_container ${UBUNTU_CONTAINER}
                    ;;
                debian)
                    remove_container ${DEBIAN_CONTAINER}
                    ;;
                centos)
                    remove_container ${CENTOS_CONTAINER}
                    ;;
                all)
                    remove_all
                    ;;
                *)
                    print_error "Invalid distro: $2"
                    show_usage
                    exit 1
                    ;;
            esac
            ;;
        status)
            show_status
            ;;
        enter)
            case "$2" in
                ubuntu)
                    enter_container ${UBUNTU_CONTAINER}
                    ;;
                debian)
                    enter_container ${DEBIAN_CONTAINER}
                    ;;
                centos)
                    enter_container ${CENTOS_CONTAINER}
                    ;;
                *)
                    print_error "Invalid distro: $2"
                    show_usage
                    exit 1
                    ;;
            esac
            ;;
        help|--help|-h)
            show_usage
            ;;
        *)
            print_error "Unknown command: $1"
            show_usage
            exit 1
            ;;
    esac
}

main "$@"
