# OpenTenBase 文档修复与改进提案

> 基于 `example-centralized` 分支的实际部署经验

---

## 改进点 #1: docker-compose.yml 端口配置不一致

### 问题描述

`docker-compose.yml` 中暴露的端口为 `15432`，但 `config.ini` 使用默认端口 `11000`。初学者如果直接参照 README 连接 `15432` 会失败。

### 当前文档

```yaml
# docker-compose.yml (原始)
ports:
  - "15432:15432"    # ← 与 config.ini 不一致
```

### 建议修复

```yaml
# docker-compose.yml (修正)
ports:
  - "11000:11000"    # CN (协调节点) 端口，与 config.ini 默认值一致
```

### 修复理由

1. `config.ini` 中未指定端口时，`opentenbase_ctl` 默认使用 11000 (CN) 和 12000 (DN)
2. README 示例命令 `psql -h 172.20.0.3 -p 11000` 也使用 11000
3. 多端口不统一会导致初学者困惑

### 影响范围

`example-centralized` 和 `example-distributed` 的 `docker-compose.yml`。

---

## 改进点 #2: README 缺少环境变量配置说明

### 问题描述

README 中的连接命令直接使用 `psql`，但未说明需要设置环境变量。实际部署中，初学者执行 `psql` 时遇到两个错误：

```
error: libpq.so.5: cannot open shared object file  (LD_LIBRARY_PATH 缺失)
bash: psql: command not found                       (PATH 缺失)
```

### 当前文档

```bash
psql -h 172.20.0.3 -p 11000 -U opentenbase postgres
```

### 建议补充

在 README 的 "Quick Start" 或 "常用命令" 之后，增加一个小节：

```markdown
## 环境变量设置

容器内的 OpenTenBase 环境变量需要在连接前手动加载：

```bash
# 方式1: 在 otb-dev.sh enter 进入容器后
source ~/.bashrc

# 方式2: 手动设置（版本号可能不同，请检查实际路径）
export PG_HOME=/data/opentenbase/install/opentenbase/5.21.8
export PATH=$PG_HOME/bin:$PATH
export LD_LIBRARY_PATH=$PG_HOME/lib:$LD_LIBRARY_PATH
```

验证环境变量是否生效：
```bash
which psql      # 应输出 psql 路径
psql --version  # 应输出版本信息
```
```

### 影响范围

所有分支的 README.md。

---

## 改进点 #3: 新增"常见错误与排查"小节 (建议全文新增)

### 建议位置

在 README.md 末尾、"故障排除" 节附近。

### 建议内容

````markdown
## 常见错误与排查

### 1. `libpq.so.5: cannot open shared object file`

**错误:**
```
psql: error while loading shared libraries: libpq.so.5:
cannot open shared object file: No such file or directory
```

**原因:** `LD_LIBRARY_PATH` 未包含 OpenTenBase 的 lib 目录。

**解决:**
```bash
export LD_LIBRARY_PATH=/data/opentenbase/install/opentenbase/5.21.8/lib:$LD_LIBRARY_PATH
```
注意：版本号（5.21.8）可能不同，请用 `ls /data/opentenbase/install/opentenbase/` 确认。

### 2. `psql: command not found`

**错误:**
```
bash: psql: command not found
```

**原因:** `PATH` 未包含 OpenTenBase 的 bin 目录。

**解决:**
```bash
export PATH=/data/opentenbase/install/opentenbase/5.21.8/bin:$PATH
```

### 3. SSH 连接被拒绝 (opentenbase_ctl install/start 失败)

**错误:**
```
ssh: connect to host 127.0.0.1 port 22: Connection refused
```

**原因:** 容器内的 SSH 服务未启动。

**解决:**
```bash
sudo /usr/sbin/sshd     # 在容器内启动 SSH 服务
```

或确保 docker-compose.yml 的 command 中包含:
```yaml
command: >
  bash -c "/usr/sbin/sshd && ..."
```

### 4. `could not connect to server: Connection refused`

**错误:**
```
psql: could not connect to server: Connection refused
Is the server running on host "127.0.0.1" and accepting
TCP/IP connections on port 11000?
```

**排查步骤:**
1. 检查集群是否启动: `./opentenbase_ctl status`
2. 检查监听端口: `netstat -tlnp | grep 11000` 或 `ss -tlnp | grep 11000`
3. 如未启动，执行: `./opentenbase_ctl start`

### 5. docker-compose.yml 端口不匹配

**现象:** 容器启动正常，但外部无法连接。

**排查:** 确认 docker-compose.yml 映射的端口与集群实际监听端口一致:
```bash
# 在容器内检查监听端口
ss -tlnp | grep LISTEN
```

### 6. Volume 挂载导致数据丢失

**现象:** 容器重启后集群数据丢失，或 `opentenbase_ctl start` 失败。

**原因:** `docker-compose.yml` 中 volume 挂载了 `/data/opentenbase/install`，覆盖了镜像构建阶段写入的数据。

**解决:** 移除对该目录的 volume 挂载，或使用 bind mount 到宿主机持久化。
````

---

## 改进点 #4: Dockerfile 构建优化

### 问题描述

构建上下文 (build context) 达到 682MB，其中 `opentenbase-5.21.8-i.x86_64.tar.gz` (29MB) 和 `opentenbase_ctl` (815KB) 被发送到 Docker daemon。虽然这些文件需要 COPY，但 `.dockerignore` 可以优化以排除 `.git` 等大目录。

### 建议修复

在 `.dockerignore` 中添加：
```
.git
*.md
docker-offline-packages/
```

---

## 修复对照表

| # | 修复类型 | 严重程度 | 涉及文件 |
|---|----------|----------|----------|
| 1 | 端口错误 | 🔴 高 | docker-compose.yml |
| 2 | 文档缺失 | 🟡 中 | README.md |
| 3 | 新增内容 | 🟡 中 | README.md (新增章节) |
| 4 | 构建优化 | 🟢 低 | .dockerignore |
