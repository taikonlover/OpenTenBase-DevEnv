# OTB Development Environment

基于 Docker 的多发行版 C++ 开发环境，支持 Ubuntu 20.04、Debian 12 和 CentOS 7。

## 快速开始

```bash
# 构建镜像
./otb-dev.sh build

# 启动容器
./otb-dev.sh up ubuntu    # 启动 Ubuntu 容器
./otb-dev.sh up           # 启动所有容器

# 进入容器
./otb-dev.sh enter ubuntu

# 查看状态
./otb-dev.sh status

# 停止容器
./otb-dev.sh stop ubuntu
./otb-dev.sh down         # 停止并删除所有容器
```

## 可用命令

| 命令 | 说明 |
|------|------|
| `up [service]` | 启动容器 (ubuntu/debian/centos，不指定则全部) |
| `down [service]` | 停止并删除容器 |
| `start [service]` | 启动已存在的容器 |
| `stop [service]` | 停止容器 |
| `build [service]` | 构建镜像 |
| `rebuild [service]` | 无缓存重新构建 |
| `enter <service>` | 进入容器 |
| `logs [service]` | 查看日志 |
| `status` | 查看状态 |

## 预装开发工具

- **编译器**: gcc, g++
- **构建工具**: make, cmake, autoconf, automake, libtool
- **调试工具**: gdb, valgrind
- **其他**: git, vim, curl, wget, pkg-config
- **开发库**: libssl-dev, zlib1g-dev

## 自定义配置

### 修改工作目录挂载

编辑 `docker-compose.yml` 中的 volumes：

```yaml
volumes:
  - /your/custom/path:/workspace
```

### 添加额外的开发工具

编辑对应的 Dockerfile，添加需要的包，然后重新构建：

```bash
./otb-dev.sh rebuild ubuntu
```

## 故障排除

```bash
# 镜像构建失败，清理缓存后重建
docker system prune -f
./otb-dev.sh rebuild

# 查看容器日志
./otb-dev.sh logs ubuntu
```
