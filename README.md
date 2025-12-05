# OpenTenBase Runtime

基于 Docker 的 OpenTenBase 集中式集群运行时环境，开箱即用。

## 特性

- **预装集群**：镜像已内置完整的 OpenTenBase 集中式集群
- **一键启动**：容器启动后集群自动运行
- **快速进入**：自动切换用户并显示集群状态

## 快速开始

```bash
# 构建镜像（首次使用，约需几分钟）
./otb-dev.sh build

# 启动容器（集群自动启动）
./otb-dev.sh up

# 进入容器（自动显示状态，直接可用）
./otb-dev.sh enter
```

进入后直接连接数据库：
```bash
psql -h 127.0.0.1 -p 11000 -U opentenbase postgres
```

## 集群管理

进入容器后，可使用 `opentenbase_ctl` 管理集群：

```bash
# 查看集群状态
./opentenbase_ctl status

# 停止集群
./opentenbase_ctl stop

# 启动集群
./opentenbase_ctl start

# 删除集群（数据会丢失）
./opentenbase_ctl delete

# 重新安装集群
./opentenbase_ctl install -c config.ini
```

## 集群配置

默认配置（`config.ini`）：
- 实例名：`test_cluster01`
- 类型：集中式（centralized）
- 数据节点端口：`11000`
- SSH 用户/密码：`opentenbase/opentenbase`

## 镜像导出与导入

构建好的镜像可以导出分享给他人使用，无需重新构建。

### gzip 格式（默认）

```bash
# 导出镜像
./otb-dev.sh export

# 导入镜像
./otb-dev.sh import
```

### zstd 格式（更快，推荐）

```bash
# 需要先安装 zstd
yum install -y zstd   # CentOS/RHEL
apt install -y zstd   # Ubuntu/Debian

# 导出镜像（速度更快，压缩率更好）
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

1. **数据持久化**：已配置匿名卷挂载 `/data/opentenbase`，`stop` 后数据保留，`down` 会删除数据卷。

2. **端口映射**：如需从宿主机访问数据库，请在 `docker-compose.yml` 中添加端口映射：
   ```yaml
   ports:
     - "11000:11000"
   ```

3. **重新安装**：如需重新安装集群，先执行 `./opentenbase_ctl delete`，再执行 `./opentenbase_ctl install -c config.ini`。

## 故障排查

### 构建失败时查看日志

如果镜像构建过程中集群安装步骤失败，可以进入中间层查看日志：

```bash
# 构建失败时输出类似：
# => ERROR [otb 20/21] RUN /usr/sbin/sshd && ...
# ------
#  > [otb 20/21] RUN /usr/sbin/sshd && ...
# ------
# Dockerfile.centos:68
# ...

# 1. 查看悬空镜像层（构建失败会留下中间层）
docker images -f "dangling=true"
# REPOSITORY   TAG       IMAGE ID       CREATED          SIZE
# <none>       <none>    a1b2c3d4e5f6   2 minutes ago    1.2GB

# 2. 从该层启动临时容器
docker run --rm -it a1b2c3d4e5f6 bash

# 3. 在容器内查看日志
ls /data/opentenbase/logs/
cat /data/opentenbase/logs/opentenbase_ctl.log

# 4. 或者手动执行安装命令查看实时输出
su - opentenbase
cd /data/opentenbase
./opentenbase_ctl install -c config.ini

# 5. 排查完成后，清理悬空的中间层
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
