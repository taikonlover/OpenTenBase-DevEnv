# OpenTenBase Distributed Cluster

基于 Docker 的 OpenTenBase 分布式集群环境，开箱即用。

## 集群架构

```
┌─────────────────────────────────────────────────────────┐
│                    Docker Network                        │
│                    172.20.0.0/24                         │
├─────────────────────────────────────────────────────────┤
│  GTM (172.20.0.2)    - 全局事务管理器                    │
│  CN  (172.20.0.3)    - 协调节点 (端口 11000)             │
│  DN01 (172.20.0.4)   - 数据节点 1                        │
│  DN02 (172.20.0.5)   - 数据节点 2                        │
└─────────────────────────────────────────────────────────┘
```

## 特性

- **分布式集群**：1 GTM + 1 CN + 2 DN 完整分布式架构
- **构建时安装**：镜像已内置完整的集群数据
- **一键启动**：容器启动后集群自动运行
- **多容器隔离**：每个节点独立容器，更接近生产环境

## 快速开始

```bash
# 构建镜像（两阶段构建，约需几分钟）
./otb-dev.sh build

# 启动集群（4个容器）
./otb-dev.sh up

# 进入 GTM 容器查看状态
./otb-dev.sh enter
```

进入后连接数据库（通过 CN 节点）：
```bash
psql -h 172.20.0.3 -p 11000 -U opentenbase postgres
```

或从宿主机连接（端口已映射）：
```bash
psql -h 127.0.0.1 -p 11000 -U opentenbase postgres
```

## 集群管理

```bash
# 查看容器状态
./otb-dev.sh status

# 进入不同节点
./otb-dev.sh enter gtm    # GTM 节点
./otb-dev.sh enter cn     # CN 节点
./otb-dev.sh enter dn01   # DN01 节点
./otb-dev.sh enter dn02   # DN02 节点

# 停止/启动集群
./otb-dev.sh stop
./otb-dev.sh start

# 删除集群
./otb-dev.sh down
```

进入容器后，可使用 `opentenbase_ctl` 管理：

```bash
# 查看集群状态
./opentenbase_ctl status

# 停止集群
./opentenbase_ctl stop

# 启动集群
./opentenbase_ctl start
```

## 集群配置

默认配置（`config.ini`）：
- 实例名：`test_cluster01`
- 类型：分布式（distributed）
- GTM：172.20.0.2
- CN：172.20.0.3:11000
- DN01：172.20.0.4
- DN02：172.20.0.5
- SSH 用户/密码：`opentenbase/opentenbase`

## 镜像导出与导入

构建好的镜像可以导出分享给他人使用，无需重新构建。

### gzip 格式（默认）

```bash
# 导出镜像（包含 4 个节点镜像）
./otb-dev.sh export

# 导入镜像
./otb-dev.sh import
```

### zstd 格式（更快，推荐）

```bash
# 需要先安装 zstd
yum install -y zstd   # CentOS/RHEL
apt install -y zstd   # Ubuntu/Debian

# 导出镜像
./otb-dev.sh export-zstd

# 导入镜像
./otb-dev.sh import-zstd
```

导入后直接使用：
```bash
./otb-dev.sh up
./otb-dev.sh enter
```

## 注意事项

1. **数据固化在镜像中**：集群数据已在构建时写入镜像，无需 volume。`down` 后重新 `up` 即可恢复初始状态。

2. **内存占用**：整个 4 节点集群空载运行约需 **5.2 GiB** 内存（GTM ~210 MiB，CN/DN 各 ~1.6 GiB）。

3. **重新安装**：如需重新安装集群，先执行 `./opentenbase_ctl delete`，再执行 `./opentenbase_ctl install -c config.ini`。

## 故障排查

### 构建流程说明

两阶段构建流程：
```
阶段 1: docker build → otb-base:latest (基础镜像)
阶段 2: docker-compose up (启动 4 个临时容器)
阶段 3: 在 GTM 容器执行 opentenbase_ctl install
阶段 4: docker commit 每个容器 → 4 个独立镜像
阶段 5: 清理临时容器
```

### 阶段 1 失败：基础镜像构建失败

```bash
# 查看悬空镜像层
docker images -f "dangling=true"

# 从中间层启动临时容器调试
docker run --rm -it <IMAGE_ID> bash

# 清理悬空镜像
docker image prune -f
```

### 阶段 2 失败：临时容器启动失败

```bash
# 查看容器状态
docker compose -f docker-compose.build.yml ps -a

# 查看容器日志
docker logs otb-gtm
docker logs otb-cn

# 手动清理
docker compose -f docker-compose.build.yml down
rm -f docker-compose.build.yml
```

### 阶段 3 失败：集群安装失败

这是最常见的失败点。

```bash
# 如果构建脚本中断，临时容器可能还在运行
docker ps -a | grep otb-

# 进入 GTM 容器手动调试
docker exec -it otb-gtm bash

# 切换到 opentenbase 用户
su - opentenbase
cd /data/opentenbase

# 查看安装日志
cat logs/opentenbase_ctl.log

# 手动执行安装（查看详细输出）
./opentenbase_ctl install -c config.ini

# 检查 SSH 连通性（从 GTM 连接其他节点）
sshpass -p opentenbase ssh -o StrictHostKeyChecking=no opentenbase@172.20.0.3 hostname
sshpass -p opentenbase ssh -o StrictHostKeyChecking=no opentenbase@172.20.0.4 hostname
sshpass -p opentenbase ssh -o StrictHostKeyChecking=no opentenbase@172.20.0.5 hostname

# 调试完成后清理
exit  # 退出 opentenbase 用户
exit  # 退出容器
docker compose -f docker-compose.build.yml down
rm -f docker-compose.build.yml
```

### 阶段 4 失败：镜像提交失败

```bash
# 检查容器是否存在
docker ps -a | grep otb-

# 手动提交镜像
docker commit otb-gtm otb-gtm:installed
docker commit otb-cn otb-cn:installed
docker commit otb-dn01 otb-dn01:installed
docker commit otb-dn02 otb-dn02:installed

# 检查镜像
docker images | grep otb-
```

### 运行时问题：集群启动失败

```bash
# 查看容器状态
./otb-dev.sh status

# 查看具体容器日志
docker logs otb-gtm
docker logs otb-cn

# 进入容器手动启动
./otb-dev.sh enter gtm
./opentenbase_ctl start

# 检查节点状态
./opentenbase_ctl status
```

### 清理所有相关资源

```bash
# 停止并删除所有容器
./otb-dev.sh down
docker compose -f docker-compose.build.yml down 2>/dev/null

# 删除所有相关镜像
docker rmi otb-gtm:installed otb-cn:installed otb-dn01:installed otb-dn02:installed 2>/dev/null
docker rmi otb-base:latest otb-distributed:latest 2>/dev/null

# 清理临时文件
rm -f docker-compose.build.yml

# 清理悬空镜像
docker image prune -f
```

## Docker 离线安装包

本项目提供了多个 Linux 发行版的 Docker 离线安装包，适用于无法访问互联网的服务器环境。

### 支持的系统

| 系统 | 目录 | 包格式 |
|------|------|--------|
| Ubuntu 18.04 (Bionic) | `docker-offline-packages/ubuntu-18.04/` | .deb |
| Ubuntu 20.04 (Focal) | `docker-offline-packages/ubuntu-20.04/` | .deb |
| Ubuntu 22.04 (Jammy) | `docker-offline-packages/ubuntu-22.04/` | .deb |
| Debian 11 (Bullseye) | `docker-offline-packages/debian-11/` | .deb |
| Debian 12 (Bookworm) | `docker-offline-packages/debian-12/` | .deb |
| CentOS 7 | `docker-offline-packages/centos-7/` | .rpm |

### 包含组件

- docker-ce (Docker Engine)
- docker-ce-cli (Docker 命令行工具)
- containerd.io (容器运行时)
- docker-buildx-plugin (构建扩展)
- docker-compose-plugin (Compose V2)

### 离线安装方法

**Debian / Ubuntu 系统：**

```bash
# 1. 将 docker-offline-packages 目录复制到目标服务器
# 2. 执行安装脚本（根据系统版本选择对应目录）
cd docker-offline-packages
sudo ./install-deb.sh ubuntu-22.04   # Ubuntu 22.04
sudo ./install-deb.sh ubuntu-20.04   # Ubuntu 20.04
sudo ./install-deb.sh ubuntu-18.04   # Ubuntu 18.04
sudo ./install-deb.sh debian-12      # Debian 12
sudo ./install-deb.sh debian-11      # Debian 11

# 3. 启动 Docker 服务
sudo systemctl start docker
sudo systemctl enable docker
```

**CentOS / RHEL 系统：**

```bash
cd docker-offline-packages
sudo ./install-rpm.sh centos-7
sudo systemctl start docker
sudo systemctl enable docker
```

### 手动安装

**Debian/Ubuntu:**
```bash
cd docker-offline-packages/ubuntu-22.04  # 或其他对应目录
sudo dpkg -i *.deb
sudo apt-get install -f -y  # 修复可能的依赖问题
```

**CentOS/RHEL:**
```bash
cd docker-offline-packages/centos-7
sudo yum localinstall -y *.rpm
```

### 常用配置

**允许非 root 用户运行 Docker：**
```bash
sudo usermod -aG docker $USER
# 重新登录后生效
```

**配置镜像加速（可选）：**
```bash
sudo mkdir -p /etc/docker
sudo tee /etc/docker/daemon.json <<EOF
{
  "registry-mirrors": ["https://mirror.ccs.tencentyun.com"]
}
EOF
sudo systemctl daemon-reload
sudo systemctl restart docker
```

### 更新离线包

如需更新离线包，在有网络的环境中运行：

```bash
./download_docker_packages.sh all           # 下载所有系统
./download_docker_packages.sh ubuntu-22.04  # 仅下载指定系统
```

### 注意事项

1. **系统版本匹配** - 请确保使用与目标系统版本对应的包目录
2. **架构要求** - 本包仅支持 x86_64 (amd64) 架构
3. **内核要求** - Docker 需要 Linux 内核 3.10+ (CentOS 7) 或 4.x+ (Ubuntu/Debian)
