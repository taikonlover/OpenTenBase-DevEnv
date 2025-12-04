# OTB Development Environment

基于 Docker 的多发行版 C++ 开发环境，支持 Ubuntu 20.04、Debian 12 和 CentOS 8。

## 📦 包含的开发工具

所有镜像都预装了以下开发工具：

- **编译器**: `gcc`, `g++`
- **构建工具**: `make`, `cmake`, `autoconf`, `automake`, `libtool`
- **版本控制**: `git`
- **调试工具**: `gdb`, `valgrind`
- **编辑器**: `vim`
- **其他工具**: `curl`, `wget`, `pkg-config`
- **开发库**: `libssl-dev/openssl-devel`, `zlib1g-dev/zlib-devel`

## 🚀 快速开始

### 方式一：使用管理脚本（推荐）

```bash
# 1. 构建镜像
./otb-dev.sh build

# 2. 启动容器
./otb-dev.sh start ubuntu    # 启动 Ubuntu 容器
./otb-dev.sh start all       # 启动所有容器

# 3. 进入容器
./otb-dev.sh enter ubuntu

# 4. 查看状态
./otb-dev.sh status

# 5. 停止容器
./otb-dev.sh stop ubuntu
```

### 方式二：使用 Docker Compose

```bash
# 构建并启动所有容器
docker-compose up -d

# 或使用管理脚本
./otb-dev.sh compose up -d

# 进入指定容器
docker exec -it otb-dev-ubuntu20 bash
docker exec -it otb-dev-debian12 bash
docker exec -it otb-dev-centos8 bash

# 停止并移除容器
docker-compose down
```

### 方式三：直接使用 Docker 命令

```bash
# 构建镜像
docker build -f Dockerfile.ubuntu -t otb-dev-ubuntu:20.04 .
docker build -f Dockerfile.debian -t otb-dev-debian:12 .
docker build -f Dockerfile.centos -t otb-dev-centos:8 .

# 启动容器
docker run -d --name otb-dev-ubuntu20 \
  -v $(pwd):/workspace \
  -w /workspace \
  otb-dev-ubuntu:20.04 \
  tail -f /dev/null

# 进入容器
docker exec -it otb-dev-ubuntu20 bash
```

## 📖 管理脚本使用说明

```bash
./otb-dev.sh [COMMAND] [OPTIONS]
```

### 可用命令

| 命令 | 说明 | 示例 |
|------|------|------|
| `build [distro]` | 构建镜像 | `./otb-dev.sh build ubuntu` |
| `rebuild <distro>` | 无缓存重新构建 | `./otb-dev.sh rebuild all` |
| `start <distro>` | 启动容器 | `./otb-dev.sh start debian` |
| `stop <distro>` | 停止容器 | `./otb-dev.sh stop centos` |
| `remove <distro>` | 删除容器 | `./otb-dev.sh remove all` |
| `status` | 查看状态 | `./otb-dev.sh status` |
| `enter <distro>` | 进入容器 | `./otb-dev.sh enter ubuntu` |
| `compose <cmd>` | Docker Compose 命令 | `./otb-dev.sh compose ps` |
| `help` | 显示帮助 | `./otb-dev.sh help` |

### 发行版参数

- `ubuntu` - Ubuntu 20.04
- `debian` - Debian 12
- `centos` - CentOS 8
- `all` - 所有发行版

## 📁 文件说明

```
otb-dev/
├── Dockerfile.ubuntu          # Ubuntu 20.04 镜像定义
├── Dockerfile.debian          # Debian 12 镜像定义
├── Dockerfile.centos          # CentOS 8 镜像定义
├── docker-compose.yml         # Docker Compose 配置
├── otb-dev.sh   # 容器管理脚本
├── .dockerignore             # Docker 构建忽略文件
└── README.md                 # 本文档
```

## 🔧 自定义配置

### 修改工作目录挂载

编辑 `docker-compose.yml` 或脚本中的 `WORKSPACE_DIR` 变量：

```yaml
volumes:
  - /your/custom/path:/workspace
```

### 添加额外的开发工具

编辑对应的 Dockerfile，在 `RUN apt-get install -y` 或 `yum install -y` 命令中添加包名。

例如在 `Dockerfile.ubuntu` 中：

```dockerfile
RUN apt-get update && \
    apt-get install -y \
    build-essential \
    # ... 其他包 ...
    your-package-name \
    && apt-get clean
```

然后重新构建镜像：

```bash
./otb-dev.sh rebuild ubuntu
```

## 💡 使用技巧

1. **快速测试多平台兼容性**
   ```bash
   # 在所有平台上编译代码
   ./otb-dev.sh start all
   docker exec otb-dev-ubuntu20 make
   docker exec otb-dev-debian12 make
   docker exec otb-dev-centos8 make
   ```

2. **使用 docker-compose 批量操作**
   ```bash
   # 查看所有容器日志
   ./otb-dev.sh compose logs -f
   
   # 查看资源使用
   ./otb-dev.sh compose ps
   ```

3. **镜像已构建，启动速度快**
   - 第一次运行时构建镜像（需要几分钟）
   - 后续启动容器只需几秒钟
   - 所有开发工具已预装在镜像中

## ⚠️ 注意事项

1. **CentOS 8**: 已经 EOL（生命周期结束），Dockerfile 会自动切换到 vault 镜像源
2. **权限问题**: 容器内创建的文件可能需要调整权限
3. **磁盘空间**: 确保有足够空间存储镜像（每个约 1-2 GB）

## 🐛 故障排除

**镜像构建失败**
```bash
# 清理缓存后重新构建
docker system prune -f
./otb-dev.sh rebuild all
```

**容器无法启动**
```bash
# 查看日志
docker logs otb-dev-ubuntu20

# 强制删除后重新创建
./otb-dev.sh remove all
./otb-dev.sh start all
```

**网络问题导致安装失败**
```bash
# 考虑使用国内镜像源，编辑 Dockerfile 添加镜像源配置
```
