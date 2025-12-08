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

# 方法1: 使用 yum localinstall（推荐，会处理依赖关系）
if command -v yum &> /dev/null; then
    yum localinstall -y *.rpm
# 方法2: 使用 dnf（RHEL 8+/CentOS 8+）
elif command -v dnf &> /dev/null; then
    dnf install -y *.rpm
# 方法3: 回退到 rpm（不推荐，但作为最后手段）
else
    echo "警告: 未找到 yum/dnf，使用 rpm 安装（可能有依赖问题）"
    rpm -Uvh *.rpm
fi

echo "Docker 安装完成!"
echo "启动 Docker 服务: systemctl start docker"
echo "设置开机自启: systemctl enable docker"
