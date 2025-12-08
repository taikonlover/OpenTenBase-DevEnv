#!/bin/bash

# 下载各系统 Docker 及其依赖的离线安装包
# 支持: Ubuntu 18.04, 20.04, 22.04, Debian 11, 12, CentOS 7

set -e

PACKAGES_DIR="./docker-offline-packages"
mkdir -p "$PACKAGES_DIR"

echo "=========================================="
echo "开始下载各系统 Docker 离线安装包"
echo "=========================================="

# ==================== Ubuntu 18.04 ====================
download_ubuntu_1804() {
    echo ""
    echo ">>> 下载 Ubuntu 18.04 Docker 包..."
    local OUTPUT_DIR="$PACKAGES_DIR/ubuntu-18.04"
    mkdir -p "$OUTPUT_DIR"
    
    docker run --rm -v "$(pwd)/$OUTPUT_DIR:/output" ubuntu:18.04 bash -c '
        set -e
        apt-get update
        apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release
        
        # 添加 Docker 官方 GPG 密钥
        curl -fsSL https://download.docker.com/linux/ubuntu/gpg | apt-key add -
        
        # 添加 Docker 仓库
        echo "deb [arch=amd64] https://download.docker.com/linux/ubuntu bionic stable" > /etc/apt/sources.list.d/docker.list
        apt-get update
        
        # 下载 Docker 及其所有依赖
        cd /output
        apt-get download $(apt-cache depends --recurse --no-recommends --no-suggests \
            --no-conflicts --no-breaks --no-replaces --no-enhances \
            docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin 2>/dev/null | \
            grep "^\w" | sort -u)
        
        echo "Ubuntu 18.04 包下载完成，共 $(ls -1 *.deb 2>/dev/null | wc -l) 个包"
    '
    echo ">>> Ubuntu 18.04 完成: $OUTPUT_DIR"
}

# ==================== Ubuntu 20.04 ====================
download_ubuntu_2004() {
    echo ""
    echo ">>> 下载 Ubuntu 20.04 Docker 包..."
    local OUTPUT_DIR="$PACKAGES_DIR/ubuntu-20.04"
    mkdir -p "$OUTPUT_DIR"
    
    docker run --rm -v "$(pwd)/$OUTPUT_DIR:/output" ubuntu:20.04 bash -c '
        set -e
        apt-get update
        apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release
        
        # 添加 Docker 官方 GPG 密钥
        curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
        
        # 添加 Docker 仓库
        echo "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu focal stable" > /etc/apt/sources.list.d/docker.list
        apt-get update
        
        # 下载 Docker 及其所有依赖
        cd /output
        apt-get download $(apt-cache depends --recurse --no-recommends --no-suggests \
            --no-conflicts --no-breaks --no-replaces --no-enhances \
            docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin 2>/dev/null | \
            grep "^\w" | sort -u)
        
        echo "Ubuntu 20.04 包下载完成，共 $(ls -1 *.deb 2>/dev/null | wc -l) 个包"
    '
    echo ">>> Ubuntu 20.04 完成: $OUTPUT_DIR"
}

# ==================== Ubuntu 22.04 ====================
download_ubuntu_2204() {
    echo ""
    echo ">>> 下载 Ubuntu 22.04 Docker 包..."
    local OUTPUT_DIR="$PACKAGES_DIR/ubuntu-22.04"
    mkdir -p "$OUTPUT_DIR"
    
    docker run --rm -v "$(pwd)/$OUTPUT_DIR:/output" ubuntu:22.04 bash -c '
        set -e
        apt-get update
        apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release
        
        # 添加 Docker 官方 GPG 密钥
        curl -fsSL https://download.docker.com/linux/ubuntu/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
        
        # 添加 Docker 仓库
        echo "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/ubuntu jammy stable" > /etc/apt/sources.list.d/docker.list
        apt-get update
        
        # 下载 Docker 及其所有依赖
        cd /output
        apt-get download $(apt-cache depends --recurse --no-recommends --no-suggests \
            --no-conflicts --no-breaks --no-replaces --no-enhances \
            docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin 2>/dev/null | \
            grep "^\w" | sort -u)
        
        echo "Ubuntu 22.04 包下载完成，共 $(ls -1 *.deb 2>/dev/null | wc -l) 个包"
    '
    echo ">>> Ubuntu 22.04 完成: $OUTPUT_DIR"
}

# ==================== Debian 11 (Bullseye) ====================
download_debian_11() {
    echo ""
    echo ">>> 下载 Debian 11 Docker 包..."
    local OUTPUT_DIR="$PACKAGES_DIR/debian-11"
    mkdir -p "$OUTPUT_DIR"
    
    docker run --rm -v "$(pwd)/$OUTPUT_DIR:/output" debian:11 bash -c '
        set -e
        apt-get update
        apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release
        
        # 添加 Docker 官方 GPG 密钥
        curl -fsSL https://download.docker.com/linux/debian/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
        
        # 添加 Docker 仓库
        echo "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/debian bullseye stable" > /etc/apt/sources.list.d/docker.list
        apt-get update
        
        # 下载 Docker 及其所有依赖
        cd /output
        apt-get download $(apt-cache depends --recurse --no-recommends --no-suggests \
            --no-conflicts --no-breaks --no-replaces --no-enhances \
            docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin 2>/dev/null | \
            grep "^\w" | sort -u)
        
        echo "Debian 11 包下载完成，共 $(ls -1 *.deb 2>/dev/null | wc -l) 个包"
    '
    echo ">>> Debian 11 完成: $OUTPUT_DIR"
}

# ==================== Debian 12 (Bookworm) ====================
download_debian_12() {
    echo ""
    echo ">>> 下载 Debian 12 Docker 包..."
    local OUTPUT_DIR="$PACKAGES_DIR/debian-12"
    mkdir -p "$OUTPUT_DIR"
    
    docker run --rm -v "$(pwd)/$OUTPUT_DIR:/output" debian:12 bash -c '
        set -e
        apt-get update
        apt-get install -y apt-transport-https ca-certificates curl gnupg lsb-release
        
        # 添加 Docker 官方 GPG 密钥
        curl -fsSL https://download.docker.com/linux/debian/gpg | gpg --dearmor -o /usr/share/keyrings/docker-archive-keyring.gpg
        
        # 添加 Docker 仓库
        echo "deb [arch=amd64 signed-by=/usr/share/keyrings/docker-archive-keyring.gpg] https://download.docker.com/linux/debian bookworm stable" > /etc/apt/sources.list.d/docker.list
        apt-get update
        
        # 下载 Docker 及其所有依赖
        cd /output
        apt-get download $(apt-cache depends --recurse --no-recommends --no-suggests \
            --no-conflicts --no-breaks --no-replaces --no-enhances \
            docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin 2>/dev/null | \
            grep "^\w" | sort -u)
        
        echo "Debian 12 包下载完成，共 $(ls -1 *.deb 2>/dev/null | wc -l) 个包"
    '
    echo ">>> Debian 12 完成: $OUTPUT_DIR"
}

# ==================== CentOS 7 ====================
download_centos_7() {
    echo ""
    echo ">>> 下载 CentOS 7 Docker 包..."
    local OUTPUT_DIR="$PACKAGES_DIR/centos-7"
    mkdir -p "$OUTPUT_DIR"
    
    docker run --rm -v "$(pwd)/$OUTPUT_DIR:/output" centos:7 bash -c '
        set -e
        # 使用阿里云镜像源（CentOS 7 官方源已停止维护）
        sed -i "s/mirrorlist=/#mirrorlist=/g" /etc/yum.repos.d/CentOS-*.repo
        sed -i "s|#baseurl=http://mirror.centos.org|baseurl=http://vault.centos.org|g" /etc/yum.repos.d/CentOS-*.repo
        
        yum install -y yum-utils
        
        # 添加 Docker 仓库
        yum-config-manager --add-repo https://download.docker.com/linux/centos/docker-ce.repo
        
        # 下载 Docker 及其所有依赖
        cd /output
        yum install --downloadonly --downloaddir=/output \
            docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin -y
        
        echo "CentOS 7 包下载完成，共 $(ls -1 *.rpm 2>/dev/null | wc -l) 个包"
    '
    echo ">>> CentOS 7 完成: $OUTPUT_DIR"
}

# ==================== 创建安装脚本 ====================
create_install_scripts() {
    echo ""
    echo ">>> 创建安装脚本..."
    
    # Debian/Ubuntu 安装脚本
    cat > "$PACKAGES_DIR/install-deb.sh" << 'EOF'
#!/bin/bash
# Debian/Ubuntu Docker 离线安装脚本
set -e

if [ -z "$1" ]; then
    echo "用法: $0 <包目录路径>"
    echo "示例: $0 ./ubuntu-22.04"
    exit 1
fi

PKG_DIR="$1"

if [ ! -d "$PKG_DIR" ]; then
    echo "错误: 目录 $PKG_DIR 不存在"
    exit 1
fi

echo "正在安装 Docker 包从: $PKG_DIR"
cd "$PKG_DIR"
dpkg -i *.deb || apt-get install -f -y

echo "Docker 安装完成!"
echo "启动 Docker 服务: systemctl start docker"
echo "设置开机自启: systemctl enable docker"
EOF
    chmod +x "$PACKAGES_DIR/install-deb.sh"
    
    # CentOS/RHEL 安装脚本
    cat > "$PACKAGES_DIR/install-rpm.sh" << 'EOF'
#!/bin/bash
# CentOS/RHEL Docker 离线安装脚本
set -e

if [ -z "$1" ]; then
    echo "用法: $0 <包目录路径>"
    echo "示例: $0 ./centos-7"
    exit 1
fi

PKG_DIR="$1"

if [ ! -d "$PKG_DIR" ]; then
    echo "错误: 目录 $PKG_DIR 不存在"
    exit 1
fi

echo "正在安装 Docker 包从: $PKG_DIR"
cd "$PKG_DIR"
rpm -Uvh --force --nodeps *.rpm

echo "Docker 安装完成!"
echo "启动 Docker 服务: systemctl start docker"
echo "设置开机自启: systemctl enable docker"
EOF
    chmod +x "$PACKAGES_DIR/install-rpm.sh"
    
    echo ">>> 安装脚本创建完成"
}

# ==================== 主流程 ====================
main() {
    echo "开始时间: $(date)"
    
    # 下载各系统的包
    download_ubuntu_1804
    download_ubuntu_2004
    download_ubuntu_2204
    download_debian_11
    download_debian_12
    download_centos_7
    
    # 创建安装脚本
    create_install_scripts
    
    echo ""
    echo "=========================================="
    echo "所有下载完成!"
    echo "=========================================="
    echo "包存放目录: $PACKAGES_DIR"
    echo ""
    echo "目录结构:"
    ls -la "$PACKAGES_DIR"
    echo ""
    echo "各系统包数量:"
    for dir in "$PACKAGES_DIR"/*/; do
        if [ -d "$dir" ]; then
            count=$(ls -1 "$dir" 2>/dev/null | wc -l)
            echo "  $(basename "$dir"): $count 个包"
        fi
    done
    echo ""
    echo "使用方法:"
    echo "  Debian/Ubuntu: sudo ./install-deb.sh <系统目录>"
    echo "  CentOS/RHEL:   sudo ./install-rpm.sh <系统目录>"
    echo ""
    echo "结束时间: $(date)"
}

# 支持单独下载某个系统
case "${1:-all}" in
    ubuntu-18.04) download_ubuntu_1804 ;;
    ubuntu-20.04) download_ubuntu_2004 ;;
    ubuntu-22.04) download_ubuntu_2204 ;;
    debian-11) download_debian_11 ;;
    debian-12) download_debian_12 ;;
    centos-7) download_centos_7 ;;
    all) main ;;
    *)
        echo "用法: $0 [系统名称|all]"
        echo "可选系统: ubuntu-18.04, ubuntu-20.04, ubuntu-22.04, debian-11, debian-12, centos-7, all"
        exit 1
        ;;
esac
