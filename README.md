# OpenTenBase 开发环境

基于 Docker 的 OpenTenBase 开发环境。

## 开箱即用的集群

如果你只想快速体验 OpenTenBase，无需编译，可直接使用以下预配置的集群：

| 分支 | 说明 | 架构 |
|------|------|------|
| [example-distributed](../../tree/example-distributed) | **分布式集群** | 1 GTM + 1 CN + 2 DN |
| [example-centralized](../../tree/example-centralized) | **集中式实例** | 单节点 |

这些分支提供：
- ✅ 预编译的安装包
- ✅ 完整的配置文件
- ✅ 一键启动脚本
- ✅ 启动后即可连接数据库

```bash
# 切换到示例分支
git checkout example-distributed  # 或 example-centralized

# 启动集群
./otb-dev.sh build
./otb-dev.sh up

# 连接数据库
./otb-dev.sh enter
psql -h 172.20.0.3 -p 11000 -U opentenbase postgres
```

---

## 开发环境 (当前分支)

本分支提供编译环境，适合需要修改源码或从头编译的开发者。

### 特性

- **依赖齐全**：已安装所有 OpenTenBase 编译所需依赖
- **源码就绪**：已 clone 并 configure 好的源码
- **用户配置**：以 `opentenbase` 用户身份运行
- **SSH 就绪**：已配置 SSH 自信任，支持集群部署

### 快速开始

```bash
# 构建镜像
./otb-dev.sh build

# 启动容器
./otb-dev.sh up

# 进入容器 (opentenbase 用户)
./otb-dev.sh enter
```

### 编译 OpenTenBase

进入容器后：

```bash
# 环境变量已自动配置，直接编译
cd $SOURCECODE_PATH
make -j$(nproc)
make install

# 编译 contrib
cd contrib
make -j$(nproc)
make install

# 创建安装包
cd $PG_HOME
tar -zcf $INSTALL_PATH/opentenbase-5.21.8-i.x86_64.tar.gz *
```

### 常用命令

| 命令 | 说明 |
|------|------|
| `./otb-dev.sh up` | 启动容器 |
| `./otb-dev.sh down` | 停止并删除容器 |
| `./otb-dev.sh enter` | 进入容器 (opentenbase 用户) |
| `./otb-dev.sh build` | 构建镜像 |
| `./otb-dev.sh rebuild` | 无缓存重新构建 |
| `./otb-dev.sh status` | 查看状态 |

### 环境变量

| 变量 | 值 |
|------|------|
| `SOURCECODE_PATH` | `/data/opentenbase/OpenTenBase` |
| `INSTALL_PATH` | `/data/opentenbase/install` |
| `PG_HOME` | `/data/opentenbase/install/opentenbase_bin_v5.0` |

### 目录结构

```
/data/opentenbase/
├── OpenTenBase/          # 源码目录 (已 configure)
├── install/              # 安装目录
│   └── opentenbase_bin_v5.0/  # 编译后的二进制文件
└── .ssh/                 # SSH 配置 (已配置自信任)
```

### 用户信息

| 项目 | 值 |
|------|------|
| 用户名 | `opentenbase` |
| 密码 | `opentenbase` |
| 主目录 | `/data/opentenbase` |
| sudo | 无密码 |

### 故障排除

```bash
# 清理缓存后重建
docker system prune -f
./otb-dev.sh rebuild

# 查看容器日志
./otb-dev.sh logs

# 以 root 身份进入容器
docker compose exec centos bash
```
