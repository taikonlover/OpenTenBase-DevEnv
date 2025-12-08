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
