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

1. **数据持久化**：已配置匿名卷挂载 `/data/opentenbase`，容器删除后数据仍保留（除非使用 `docker compose down -v`）。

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
