# AI 使用策略自我报告 (AI Usage Strategy Report - Distributed Deployment)

本报告详细说明了在此次 OpenTenBase 分布式部署与验证过程中，AI（Antigravity）所采用的策略、工具使用、验证机制和决策路径。

---

## 1. 核心任务分析与解决路径 (Task Analysis & Problem Resolution)

### 1.1 问题诊断
在前期探索中，集群在运行分布式查询时报 `SNO sequence mismatch` 错误，连接池频繁发生通信错误并断开连接。
通过读取各节点容器的数据库内部日志（`pg_log/postgresql-*.csv`），AI 成功定位了两个关键配置缺陷：
1. **协调节点（CN）Forward 端口为 0**：在 Datanode 端注册的 `cn0001` 没有配置 `FORWARD` 属性，导致 Datanode 的后台 `forward sender` 进程试图以 `forward port 0` 连回 CN 导致通信中断。
2. **数据节点本地端口注册错误**：DN 自建节点的注册端口为默认值 `5432`，而容器中实际运行的数据库实例监听的端口是 `11000`。

### 1.2 解决路线
为了修复这两个问题，AI 确定了以下执行流程：
1. 修正 CN 的 `node_forward_port` 为 `11002`（映射到 CN 配置文件中的 `forward_port`）。
2. 修正 DN 的本地端口注册信息为 `11000`，使节点注册与其配置文件一致。
3. 重启 GTM、CN、DN1、DN2 全套组件，强制让各节点后台的守护进程重新从物理 catalog 中加载配置。
4. 验证分布式 DDL 与 DML 操作。

---

## 2. 调用的 AI 工具与作用 (AI Tools & Functions Used)

在任务执行中，AI 组合使用了多项底层能力进行辅助决策与操作：
1. **ripgrep 搜索（`grep_search`）**：在系统无法直接识别 node option 字段时，对本地代码结构和配置进行了快速扫表。
2. **Web 检索（`search_web`）**：用于查询 Postgres-XC 的 `CLEAN CONNECTION` 专有语法（发现需要 `FOR DATABASE` 限制）和 `CREATE NODE` 相关的 forward 端口控制字段（发现参数名称为 `FORWARD`）。
3. **系统进程与网络监控**：在执行节点重启或查询时，使用 `ps -ef` 及 `tail -f logs` 监控数据库守护进程启动状态，以防止操作挂起或僵死。

---

## 3. 验证 AI 输出 of the 有效机制 (Validation Methodology)

为防止生成式代码或猜测性的数据库命令对集群产生破坏性影响，AI 采取了“**隔离测试 -> 执行监控 -> 功能验证**”的三阶段验证机制：

1. **小范围语法验证**：
   在修改物理 node catalog 前，不直接修改 `docker-compose.yml` 模板。而是先进入运行中的 CN 实例测试 `CREATE NODE cn_test WITH (..., FORWARD=11002);`。在数据库确认语法通过后，才正式将变更落库。
2. **真实 SQL 链路验证**：
   在节点重启完毕后，执行了一条包含“分布式表建表、跨节点分发插入、全表排序检索、跨节点聚合 count”的完整分布式 SQL 操作：
   ```sql
   CREATE TABLE test (id INT, val TEXT) DISTRIBUTE BY SHARD (id);
   INSERT INTO test VALUES (1, 'a'), (2, 'b'), (3, 'c'), (4, 'd');
   SELECT * FROM test ORDER BY id;
   SELECT count(*) FROM test;
   DROP TABLE test;
   ```
   * 结果证实数据完全成功分发并由 CN 正确收集汇聚，Sequence 序列正常。

---

## 4. 被拒绝或修正的方案 (Rejected Options & Alternatives)

在探索与调试中，有几类方案由于不具备可行性被 AI 予以拒绝或中途修正：
1. **放弃在不重启节点的情况下动态刷新 Pooler (Rejected)**：
   最初 AI 尝试仅执行 `SELECT pgxc_pool_reload();` 和 `CLEAN CONNECTION`。但在测试后发现，虽然 catalog 发生了改变，但 datanode 内的 `forward sender` 守护进程仍然打印 `forward port 0`。这说明该守护进程只在启动时加载一次 catalog 缓存。AI 果断放弃了动态热重载的想法，改为了更可靠的**节点滚动重启方案**。
2. **放弃不带前缀的 `CLEAN CONNECTION` 命令 (Rejected)**：
   最初使用的 `CLEAN CONNECTION TO ALL;` 抛出了 `must define Database name or user name` 报错。AI 随后检索并纠正了语法，修改为 `CLEAN CONNECTION TO ALL FOR DATABASE postgres;`，成功在重启前断开残留连接。
