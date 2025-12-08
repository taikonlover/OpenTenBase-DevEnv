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
git checkout example-distributed  # 分布式集群
# 或
git checkout example-centralized   # 集中式实例

# 启动集群
./otb-dev.sh build
./otb-dev.sh up

# 连接数据库
./otb-dev.sh enter
psql -h 172.20.0.3 -p 11000 -U opentenbase postgres
```

### 开发环境（当前分支）

从源码编译 OpenTenBase：

```bash
# 构建并启动（预配置模式）
./otb-dev.sh up

# 进入容器
./otb-dev.sh enter

# 容器内直接编译
make -j$(nproc)
make install
```

## 使用模式

### 1. 预配置模式（默认）

已自动执行 configure，可直接编译：
```bash
./otb-dev.sh up
./otb-dev.sh enter
make -j$(nproc)
make install
```

### 2. 基础模式

不执行 configure，适合自定义配置：
```bash
./otb-dev.sh up base
./otb-dev.sh enter
./configure --prefix=$INSTALL_PATH/opentenbase_bin_v5.0 \
    --enable-user-switch \
    --with-libxml \
    --disable-license \
    --with-openssl \
    --with-ossp-uuid \
    CFLAGS="-g"
make -j$(nproc)
make install
```

## 常用命令

| 命令 | 说明 |
|------|------|
| `./otb-dev.sh up` | 启动容器（预配置模式） |
| `./otb-dev.sh up base` | 启动容器（基础模式） |
| `./otb-dev.sh enter` | 进入容器 |
| `./otb-dev.sh build` | 构建镜像 |
| `./otb-dev.sh down` | 停止并删除容器 |
| `./otb-dev.sh status` | 查看状态 |
| `./otb-dev.sh export` | 导出镜像 |

## 环境变量

| 变量 | 值 |
|------|------|
| `SOURCECODE_PATH` | `/data/opentenbase/OpenTenBase` |
| `INSTALL_PATH` | `/data/opentenbase/install` |
| `PG_HOME` | `/data/opentenbase/install/opentenbase_bin_v5.0` |

## 目录结构

```
/data/opentenbase/
├── OpenTenBase/          # 源码目录
├── install/              # 安装目录
└── .ssh/                 # SSH 配置
```

## 镜像导出/导入

```bash
# 导出镜像
./otb-dev.sh export

# 使用 zstd 格式（更快）
./otb-dev.sh export-zstd

# 导入镜像
./otb-dev.sh import
```

## 故障排除

```bash
# 清理缓存后重建
docker system prune -f
./otb-dev.sh rebuild

# 查看容器日志
./otb-dev.sh logs
```
