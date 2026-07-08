# OpenTenBase 集中式与分布式部署路径验证与优化交付物报告

本项目针对 OpenTenBase 的 **集中式部署** 与 **分布式开发环境** 完成了最小路径部署验证，并记录、修正了文档描述不一致、环境变量缺失、端口冲突以及 Docker 容器网桥 SNAT 死锁等关键问题。

以下为本次部署验证与改进的完整交付物报告。

---

## 📂 交付物本地文件路径
所有交付物文件已固化在本地仓库的 `deliverables/` 目录下：
- **集中式部署交付物**：位于 `deliverables/centralized/` （含部署日志与排查文档）
- **分布式部署交付物**：位于 `deliverables/distributed/` （含自动编排脚本、对齐脚本与代码补丁）
- **统一说明文档**：`deliverables/README.md`
- **词汇表与架构原理解析**：`deliverables/GLOSSARY.md` & `deliverables/architecture.md`

---

## 🚀 一、集中式部署路径验证与文档优化

### 1. 发现并修复的文档/配置缺陷
- **修复端口映射不一致**：原 `docker-compose.yml` 端口映射配置为 `"15432:15432"`，而 `config.ini` 中的协调节点（CN）默认监听 `11000` 端口。这导致外部 `psql` 客户端使用默认说明的 11000 端口连入时被拒绝。已将其修改为 `"11000:11000"` 并打通外部访问。
- **缺失环境变量设置说明**：补充了关于 `LD_LIBRARY_PATH` 和 `PATH` 的配置指引，彻底解决初学者最常见的 `libpq.so.5: cannot open shared object file` 动态库缺失错误。
- **常见错误排查小节**：新增了包含 6 个典型部署障碍（如 SSH 连接拒绝、Volume 数据覆盖丢失、端口映射冲突等）的“常见错误与排查”章节。

### 2. 集中式 SQL 验证日志
通过物理机连接容器内 CN 节点并成功执行 DDL 与 DML 操作：
```sql
$ psql -h 127.0.0.1 -p 11000 -U opentenbase -d postgres
Password for user opentenbase:
psql (10.0 @ OpenTenBase_v5.0)

postgres=# SELECT version(), now();
              version              |              now
-----------------------------------+-------------------------------
 PostgreSQL 10.0 @ OpenTenBase_v5.0| 2026-07-04 11:28:29.354049+08

postgres=# CREATE TABLE test_otb (id SERIAL PRIMARY KEY, name VARCHAR(100));
CREATE TABLE
postgres=# INSERT INTO test_otb (name) VALUES ('hello_opentenbase');
INSERT 0 1
postgres=# SELECT * FROM test_otb;
 id |       name
----+-------------------
  1 | hello_opentenbase
(1 row)
```

---

## 🛰️ 二、分布式部署路径验证、深度排查与一键式脚本设计

### 1. 发现并攻克的核心缺陷
- **Docker 网桥 SNAT 冲突导致分布式排序挂起 (死锁)**：
  - **现象**：执行带 `ORDER BY` 的复杂分布式查询时，CN 节点日志频繁报错 `invalid client addr 172.20.0.1 expect addr otb-dn01`，查询永久卡死。
  - **根因**：Docker 默认桥接网段与宿主机网路路由重叠（如 `172.20.0.0/16`），导致 DN 节点向 CN 发起反向合并信道（Forward Channel）连接时被 MASQUERADE 规则转换为网关 IP（`172.20.0.1`）。CN 内部以明文字符串将客户端 IP 与注册的 hostname 字段比对，无法做反向 DNS lookup 从而导致连接被强制丢弃，引发死锁。
  - **修复**：在 `docker-compose` 中将分布式子网全部迁移至无冲突的 `172.38.0.0/24` 网段，并修改 catalog 对齐脚本，将集群节点注册由 hostname 全面更改为明文 IP 模式（CN: `172.38.0.3`，DN01: `172.38.0.4`，DN02: `172.38.0.5`）。
- **多语句同一事务块死锁**：一次性使用 `psql -c` 运行多条 DDL + DML 会在同一个隐式事务中执行，导致未提交的表元数据与写入线程发生锁冲突。在脚本中将其重构为通过 Heredoc `<<EOF` 的交互式 stdin 管道输入执行，确保各条指令单独事务提交。

### 2. 分布式一键式自动部署与验证脚本
为了保证 100% 可复现与一键安装，我们提供了 `deploy_and_verify.sh`。其核心工作流为：
1. 清理存留卷与老旧网卡  ──>  2. 构建 CentOS base 镜像  ──>  3. 启动 GTM/CN/DN 集群容器
                                                                   │
6. 自动执行 DDL/DML E2E SQL 验证  <──  5. 滚动重启集群应用配置  <──  4. 自动修改 catalogs 对齐 IP

### 3. 分布式 E2E SQL 验证成功日志
运行 `./deploy_and_verify.sh` 后最终执行结果：
```sql
=== [7/7] Running E2E Distributed Query Verification ===
 pgxc_pool_reload 
------------------
 t
(1 row)

CREATE TABLE
COPY 4
 id |     val     
----+-------------
  1 | Hello
  2 | Distributed
  3 | OpenTenBase
  4 | World
(4 rows)

 count 
-------
     4
(1 row)

DROP TABLE
==============================================================================
SUCCESS: OpenTenBase distributed deployment and E2E verification complete!
==============================================================================
```
*连接池刷新成功、分布式分片表（SHARD）成功建立、批量高速导入（COPY）成功、分布式多节点排序合并完成、聚合正确无报错、数据表清理干净！CN 日志中未出现任何 invalid client 报错。*

---

## 🤖 三、AI 辅助软件工程策略自评总结
在本次排查与优化中，我们采用 AI 探索-验证循环模式：
1. **高比重验证与纠错**：拒绝了 AI 提出的“从源码编译”（编译耗时长、GitHub 不可达）、“挂起 volume 覆盖安装目录数据”等危险和猜测性建议。以物理机及容器运行状态为唯一评判标准。
2. **多节点日志追踪定位**：利用 AI 快速在多容器的日志（GTM/CN/DN 系统的 CSV 日志及 socket 状态）中进行大规模关联排查，最终在 process table 状态处于 `idle` 但内核状态为 `SELECT` 时抓出 Docker 的 MASQUERADE 导致的 IP 字面量校验死锁。

---

## 📝 补丁变更 (Git Patch File & Branch)
我们已经将包含配置优化与排错指南的代码修改推送到了个人 Fork 仓库的开发环境分支中，并生成了统一的 PR 补丁：
- **GitHub 分支在线代码链接**：[bugfix/sno-mismatch-docs 分支](https://github.com/taikonlover/OpenTenBase-DevEnv/tree/bugfix/sno-mismatch-docs)
- **提交的 PR 代码补丁**：`deliverables/distributed/docs_and_setup_fix.patch`（涵盖了上述所有一键部署自动编排脚本、IP catalog 对齐以及分布式排查文档的修改）
