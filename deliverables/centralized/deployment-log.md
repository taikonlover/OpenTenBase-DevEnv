# OpenTenBase 集中式部署日志

> 分支: `example-centralized` | 日期: 2026-07-03 ~ 2026-07-04  
> 宿主机: Ubuntu 20.04.6 LTS | Docker: 26.1.3

---

## 一、部署概览

| 项目 | 值 |
|------|-----|
| 部署模式 | 集中式 (Centralized) |
| 数据库版本 | OpenTenBase v5.0 (commit: ac54d240f) |
| 内核版本 | PostgreSQL 10.0 @ OpenTenBase_v5.0 |
| 容器系统 | CentOS 7 |
| CN 端口 | 11000 |
| 连接用户 | opentenbase / opentenbase |
| 最终状态 | ✅ 通过 |

---

## 二、部署过程

### 前置条件检查

```bash
$ docker --version
Docker version 26.1.3
$ docker-compose --version
Docker Compose version v2.17.3
```

**发现问题 #1:** 系统环境存在 `docker-compose` (独立版) 但无 `docker compose` (插件版)，脚本需兼容两者。

### Step 1: 分支选择

```bash
$ cd OpenTenBase-DevEnv
$ git checkout example-centralized
```

该分支包含以下关键文件：

| 文件 | 说明 |
|------|------|
| `Dockerfile.centos` | CentOS 7 镜像，安装依赖 + 预编译二进制 |
| `config.ini` | 集中式集群配置 |
| `opentenbase-5.21.8-i.x86_64.tar.gz` | 预编译内核包 (29MB) |
| `opentenbase_ctl` | 集群管理工具 |
| `docker-compose.yml` | 服务编排 |
| `otb-dev.sh` | 管理脚本 |

### Step 2: 构建镜像

```bash
$ docker-compose build
```

**发现问题 #2: CentOS 7 yum 源证书问题**

```
W: https://mirrors.cloud.tencent.com/...: No system certificates available
E: The repository does not have a Release file.
Certificate verification failed: The certificate is NOT trusted.
```

**根因:** CentOS 7 基础镜像缺少 `ca-certificates`，且腾讯云镜像使用 HTTPS。

**解决方案:** Dockerfile 中先 `yum install ca-certificates` 再切换镜像源。此问题已在 `Dockerfile.centos` 中正确处理（先 `yum install epel-release` 时使用原始源）。

**发现问题 #3: yum install 被 OOM killer 杀掉**

```
runc did not terminate successfully: exit status -1
```

**根因:** `docker-compose build` 默认无内存限制，在高负载系统上被 cgroup OOM 杀掉。

**解决方案:** 使用 `docker build --memory=4g` 替代。

**发现问题 #4: 构建上下文过大**

```
Sending build context to Docker daemon 682.6MB
```

**根因:** `.dockerignore` 未排除 tar.gz 等大文件。

**建议:** 将 `opentenbase-5.21.8-i.x86_64.tar.gz` (29MB) 和 `opentenbase_ctl` (815KB) 加入 `.dockerignore` 的黑名单检查，确保它们在 COPY 时可用但不参与 context 发送。

### Step 3: 启动容器

```bash
$ docker-compose up -d
```

**发现问题 #5: Volume 挂载覆盖已安装数据**

原始 `docker-compose.yml` 中：
```yaml
volumes:
  - otb-install:/data/opentenbase/install
```

**根因:** Docker volume 在容器启动时挂载到 `/data/opentenbase/install`，覆盖了镜像构建阶段 `opentenbase_ctl install` 写入的数据。

**解决方案:** 移除 `install` 目录的 volume 挂载（数据已在镜像中）。

**发现问题 #6: 端口配置不一致**

- `config.ini` 未指定端口，使用默认 11000
- 早期 `docker-compose.yml` 写了 15432
- 实际监听端口为 **11000**

**解决方案:** 统一为 11000，即 `config.ini` 默认端口。

### Step 4: 验证集群

**发现问题 #7: LD_LIBRARY_PATH 未设置**

```bash
$ psql -h 127.0.0.1 -p 11000 -U opentenbase
error: libpq.so.5: cannot open shared object file
```

**解决方案:**
```bash
export LD_LIBRARY_PATH=/data/opentenbase/install/opentenbase/5.21.8/lib
```

此路径随版本号变化（5.21.8），应写入 `.bashrc`。

**发现问题 #8: 需要 PATH 配置**

```bash
# 在 ~/.bashrc 中添加
export PATH=/data/opentenbase/install/opentenbase/5.21.8/bin:$PATH
export LD_LIBRARY_PATH=/data/opentenbase/install/opentenbase/5.21.8/lib:$LD_LIBRARY_PATH
```

### Step 5: 连接测试

```bash
$ export LD_LIBRARY_PATH=/data/opentenbase/install/opentenbase/5.21.8/lib
$ /data/opentenbase/install/opentenbase/5.21.8/bin/psql \
    -h 127.0.0.1 -p 11000 -U opentenbase -d postgres
```

输出：
```
 PostgreSQL 10.0 @ OpenTenBase_v5.0 (commit: ac54d240f) 2025-11-05
 on x86_64-pc-linux-gnu, compiled by gcc (GCC) 4.8.5
```

DDL 测试：
```sql
CREATE TABLE test_otb (
    id SERIAL PRIMARY KEY,
    name VARCHAR(100),
    created_at TIMESTAMP DEFAULT NOW()
);
INSERT INTO test_otb (name) VALUES ('hello_opentenbase'), ('test_centralized');
SELECT * FROM test_otb;
```

结果：
```
 id |       name        |         created_at
----+-------------------+----------------------------
  1 | hello_opentenbase | 2026-07-04 11:25:06.161071
  2 | test_centralized  | 2026-07-04 11:25:06.161071
```

### Step 6: 外部连接验证

```bash
$ PGPASSWORD=opentenbase psql -h 127.0.0.1 -p 11000 -U opentenbase -d postgres \
    -c "SELECT '外部连接成功!' AS result, version(), now();"
```

```
    result     |                  version                   |              now
---------------+--------------------------------------------+-------------------------------
 外部连接成功! | PostgreSQL 10.0 @ OpenTenBase_v5.0 ...    | 2026-07-04 11:28:29.354049+08
```

✅ 外部连接验证通过。

---

## 三、错误清单汇总

| # | 阶段 | 错误 | 根因 | 解决方案 |
|---|------|------|------|----------|
| 1 | 前期 | docker compose 命令不存在 | 独立版 docker-compose | 脚本兼容两者 |
| 2 | 构建 | HTTPS 证书验证失败 | CentOS 7 缺少 ca-certificates | 先装 ca-certificates |
| 3 | 构建 | runc OOM exit status -1 | cgroup 内存限制 | `--memory=4g` |
| 4 | 构建 | 构建上下文 682MB | .dockerignore 未排除大文件 | 优化 .dockerignore |
| 5 | 启动 | Volume 覆盖已安装数据 | install 目录被挂载 | 移除 volume |
| 6 | 启动 | 端口不匹配 | config 与 compose 不一致 | 统一为 11000 |
| 7 | 连接 | libpq.so.5 找不到 | LD_LIBRARY_PATH 缺失 | 设置环境变数 |
| 8 | 连接 | psql 命令找不到 | PATH 缺失 | 添加 bin 到 PATH |

---

## 四、最终配置

### config.ini
```ini
[instance]
name=test_cluster01
type=centralized
package=/data/opentenbase/opentenbase-5.21.8-i.x86_64.tar.gz

[datanodes]
master=127.0.0.1
nodes-per-server=1
conf=/data/opentenbase/postgres.conf

[server]
ssh-user=opentenbase
ssh-password=opentenbase
ssh-port=22
```

### docker-compose.yml (修正后)
```yaml
version: '3.8'
services:
  otb:
    image: otb-runtime:latest
    container_name: otb-runtime
    ports:
      - "11000:11000"
    command: >
      bash -c "/usr/sbin/sshd &&
               su - opentenbase -c 'cd /data/opentenbase && ./opentenbase_ctl start' &&
               tail -f /dev/null"
```

### 环境变量
```bash
export LD_LIBRARY_PATH=/data/opentenbase/install/opentenbase/5.21.8/lib
export PATH=/data/opentenbase/install/opentenbase/5.21.8/bin:$PATH
```

---

## 五、验证清单

- [x] Docker 镜像构建成功 (otb-runtime:latest, 2.01GB)
- [x] 容器正常启动
- [x] SSH 服务正常（opentenbase_ctl 需要）
- [x] 集群初始化成功 (centralized)
- [x] 内部连接测试通过
- [x] 外部连接测试通过
- [x] CREATE TABLE 成功
- [x] INSERT 成功
- [x] SELECT 返回正确结果
- [x] 环境变量配置正确
