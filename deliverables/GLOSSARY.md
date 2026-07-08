# OpenTenBase 核心术语与架构导览 (Glossary & Architecture Guide)

OpenTenBase 是一款基于 PostgreSQL 深度定制的企业级分布式 HTAP（混合事务与分析处理）数据库。为了帮助新手快速理解其核心概念，本篇文档整理了 OpenTenBase 的 14 个核心术语，并通过架构图和表格说明其工作机制。

---

## 一、 核心术语表 (14 Core Terms)

### 1. GTM (Global Transaction Manager / 全局事务管理器)
*   **新手解释**：整个集群的“全局事务裁判”。
*   **详细职责**：在分布式数据库中，不同节点上的数据读写需要保持一致。GTM 负责在全局范围内分发唯一的事务 ID (GXID) 和全局事务快照，协调各个节点的事务提交状态，是实现分布式 ACID 事务和 MVCC（多版本并发控制）的核心。
*   **分布式特征**：属于集群的控制中心，保证全局数据的一致性与一致性视图。

### 2. Coordinator Node (CN / 协调节点)
*   **新手解释**：客户端连接的“对外服务窗口”与“指挥官”。
*   **详细职责**：用户和应用程序直接连接 CN。CN **只存储元数据（表结构、路由规则等），不存储用户实际数据**。当收到 SQL 请求时，CN 负责解析 SQL、生成分布式查询计划、把任务分发给各个数据节点 (DN) 执行，并把 DN 返回的数据进行汇总、排序后返回给客户端。
*   **分布式特征**：支持水平扩展，多个 CN 节点对等工作，分担接入层流量。

### 3. DataNode (DN / 数据节点)
*   **新手解释**：真正存数据的“库房”与干重活的“工人”。
*   **详细职责**：负责**存储实际的用户数据**，并执行 CN 发送过来的局部查询子计划。DN 具有独立的计算和存储能力（Shared-Nothing 架构），节点之间一般不直接通信，而是由 CN 进行调度。
*   **分布式特征**：支持横向扩展（Scale-out），数据量增大时可以通过增加 DN 节点来均摊存储和计算压力。

### 4. Distributed Mode (分布式模式)
*   **新手解释**：OpenTenBase 的“完全体”工作状态。
*   **详细职责**：系统由独立的 GTM、多个 CN、多个 DN 组成，这些角色可以部署在不同的服务器或容器上。在此模式下，数据被切分存储在多个 DN 上，计算被分发执行，真正发挥分布式 HTAP 数据库的大容量与高性能优势。
*   **分布式特征**：典型的 Shared-Nothing 分布式架构，支持海量数据高并发。

### 5. Centralized Mode (集中式模式)
*   **新手解释**：单机简化版，把所有角色塞在一个实例中。
*   **详细职责**：为了便于本地开发、功能测试或在数据量较小时使用，OpenTenBase 允许将 GTM、CN、DN 等所有组件合并部署在同一台机器或同一个容器实例中。它具有分布式的所有功能行为，但没有网络跨机器调用的开销，适合新手快速上手。
*   **分布式特征**：分布式架构的单机版模拟。

### 6. Node Group (节点组)
*   **新手解释**：把数据节点（DN）拉个群。
*   **详细职责**：Node Group 是对数据节点（DN）的逻辑分组。例如，你可以把 `dn001` 和 `dn002` 划分为 `group_hot`（用于存储热数据），把 `dn003` 和 `dn004` 划分为 `group_cold`（用于存储冷数据）。在建库、建表时指定所属的 Node Group，即可控制数据的物理存储范围。
*   **分布式特征**：提供灵活的数据分片物理隔离与管理能力。

### 7. opentenbase_ctl (集群管理控制工具)
*   **新手解释**：集群的“遥控器”或“大管家”。
*   **详细职责**：OpenTenBase 提供的命令行运维工具。新手可以通过它一键初始化集群、启动/停止节点、查看集群各组件状态、执行主备切换或节点扩容等操作，免去了手动逐个配置和管理进程的繁琐步骤。
*   **分布式特征**：集中式管理分布式集群拓扑的控制工具。

### 8. Distribution Key (分布键 / Shard Key)
*   **新手解释**：决定数据行“去哪间库房”的分类标签。
*   **详细职责**：在分布式模式下，一张大表的数据不能全塞在一个 DN 里。建表时，我们需要指定某列（或多列）作为分布键。系统会根据每行数据分布键的值，通过 Hash 算法或复制规则，将该行数据路由存放到特定的 DN 上。
*   **分布式特征**：分布式数据路由的核心依据。

### 9. Hash Distribution (Hash 分布表)
*   **新手解释**：把大表的数据均匀“打散”到各个 DN 上。
*   **详细职责**：数据分布方式之一。对每行数据的分布键进行 Hash 计算，根据计算结果将数据行分散存放到节点组内的不同 DN 上。这能实现数据的极佳均衡，避免出现单节点数据过热的情况，适用于大多数大表。
*   **分布式特征**：实现分布式数据均衡存储与并发计算。

### 10. Replication Distribution (复制表)
*   **新手解释**：每间库房都存一份完整备份。
*   **详细职责**：数据分布方式之一。节点组内的每个 DN 都会保存该表的一份**完整且完全相同**的副本。适用于数据量小、但经常需要与大表进行关联查询（Join）的维度表（如：省份代码表、配置表）。这样可以保证本地 DN 直接进行 Join，避免跨节点的网络数据传输。
*   **分布式特征**：用存储空间换取分布式关联查询的性能网络开销。

### 11. GXID (Global Transaction ID / 全局事务ID)
*   **新手解释**：全集群通用的“时间戳戳记”或“事务身份证”。
*   **详细职责**：由 GTM 统一分配的、在整个分布式集群内唯一且递增的事务标识符。每个读写事务开始时都会向 GTM 申请一个 GXID，DN 在判断某行数据是否对其可见时，会比对该行的 GXID，从而实现全局多版本并发控制（MVCC）。
*   **分布式特征**：分布式一致性的基石。

### 12. Cold and Hot Data Tiering (冷热数据分层 / 多温存储)
*   **新手解释**：新衣服放显眼衣柜（SSD），旧衣服收储藏室（HDD/HDFS）。
*   **详细职责**：OpenTenBase 独具特色的低成本存储方案。对于时效性强、访问频繁的“热数据”，透明存储在高性能的 SSD 数据节点组中；对于历史归档、不常访问的“冷数据”，自动/手动迁移到成本极低的 HDD 介质或 HDFS 中，用户查询时依然可以通过普通 SQL 透明访问，无需修改业务代码。
*   **分布式特征**：兼顾海量存储成本与核心计算性能的分布式存储层设计。

### 13. Two-Phase Commit (2PC / 二阶段提交)
*   **新手解释**：所有人到齐并确认好了，我们再一起动手。
*   **详细职责**：当一个分布式事务涉及多个 DN 的写入时，为确保原子性（要么都成功，要么都失败），CN 会采用 2PC 协议协调 DN：
    1.  **第一阶段（Prepare）**：CN 询问所有参与 of DN 是否准备好提交，DN 执行操作并在本地写入预提交日志，回复 "Ready"。
    2.  **第二阶段（Commit/Rollback）**：若所有 DN 都 Ready，CN 向所有 DN 发送 Commit 指令；若有任意 DN 失败，CN 向所有 DN 发送 Rollback 指令。
*   **分布式特征**：解决分布式环境下数据写入一致性的经典协议。

### 14. High Availability (HA / 高可用)
*   **新手解释**：随时有“替补队员”准备上场，坏一台机业务不断。
*   **详细职责**：OpenTenBase 通过组件的主备冗余实现高可用。GTM 拥有主备（Active/Passive）配置，DN 也拥有主备（Master/Slave）配置，主节点数据通过流复制（Streaming Replication）同步到备节点。当主节点故障时，备节点会自动或手动被提升为主节点，保障集群持续提供服务。
*   **分布式特征**：保证分布式系统高可靠运行与容灾的必要手段。

---

## 二、 架构理解图 (Architecture Diagrams)

为了直观地表达用户连接 CN、CN 分发查询、DN 存储数据、GTM 管理全局事务的协同关系，以下展示了**系统拓扑流向**与**查询生命周期时序**。

### 1. 节点拓扑与数据流向图

```mermaid
graph TD
    Client[客户端 Client] -->|1. 发送连接 & SQL 语句| CN[协调节点 Coordinator Node]
    
    subgraph Cluster[OpenTenBase 分布式集群]
        CN <-->|2. 获取全局事务ID & 快照| GTM[全局事务管理器 GTM]
        CN -->|3. 生成分布式执行计划并分发| DN1[数据节点 DN 1 (Master)]
        CN -->|3. 生成分布式执行计划并分发| DN2[数据节点 DN 2 (Master)]
        
        DN1 <-->|4. 事务可见性判断| GTM
        DN2 <-->|4. 事务可见性判断| GTM
        
        %% 高可用主备同步 %%
        DN1 -.->|流复制 Sync/Async| DN1_Slave[数据节点 DN 1 (Slave)]
        DN2 -.->|流复制 Sync/Async| DN2_Slave[数据节点 DN 2 (Slave)]
        GTM -.->|主备状态同步| GTM_Slave[全局事务管理器 GTM (Slave)]
    end
    
    DN1 -->|5. 返回局部结果集| CN
    DN2 -->|5. 返回局部结果集| CN
    CN -->|6. 数据汇总/计算并返回| Client

    %% 节点样式美化 %%
    style Client fill:#f9f,stroke:#333,stroke-width:2px
    style GTM fill:#f96,stroke:#333,stroke-width:2px,color:#fff
    style CN fill:#69c,stroke:#333,stroke-width:2px,color:#fff
    style DN1 fill:#8c8,stroke:#333,stroke-width:2px
    style DN2 fill:#8c8,stroke:#333,stroke-width:2px
    style DN1_Slave fill:#ece,stroke:#333,stroke-dasharray: 5 5
    style DN2_Slave fill:#ece,stroke:#333,stroke-dasharray: 5 5
    style GTM_Slave fill:#fdd,stroke:#333,stroke-dasharray: 5 5
```

### 2. 核心查询交互时序图

```mermaid
sequenceDiagram
    autonumber
    actor Client as 客户端 (Client)
    participant CN as 协调节点 (CN)
    participant GTM as 全局事务管理器 (GTM)
    participant DN as 数据节点 (DN)

    Client->>CN: 发送 SQL 查询 (例如: SELECT * FROM users WHERE age > 18)
    Note over CN: 检查缓存, 进行语法解析与语义分析
    CN->>GTM: 申请全局事务ID (GXID) 与全局快照 (Snapshot)
    GTM-->>CN: 分配 GXID 并返回当前活跃事务快照
    Note over CN: 根据分布键(Distribution Key)和路由表生成分布式执行子计划
    CN->>DN: 向相关的各个 DN 节点并发发送局部执行子计划
    Note over DN: 执行本地数据扫描与索引检索 (物理计算)
    opt 分布式事务可见性判定
        DN->>GTM: 查询特定事务 ID 的提交状态，进行 MVCC 可见性确认
        GTM-->>DN: 返回可见性校验结果
    end
    DN-->>CN: 返回各节点的局部计算结果集
    Note over CN: 对多节点返回的数据进行二次加工 (如 Merge Sort, Limit 裁剪, Agg 聚合)
    CN-->>Client: 将最终合并的完整结果集返回给客户端
```

---

## 三、 组件交互关系矩阵 (Interaction Matrix)

| 交互发起组件 | 交互接收组件 | 交互内容与数据流 | 核心目的与作用 |
| :--- | :--- | :--- | :--- |
| **客户端 (Client)** | **协调节点 (CN)** | 用户通过 JDBC/ODBC 或 psql 发送连接和 SQL 请求；CN 返回查询结果。 | 提供统一的数据库访问入口，隐藏分布式复杂性，对用户体验如同单机数据库。 |
| **协调节点 (CN)** | **全局事务管理器 (GTM)** | CN 在事务开始时向 GTM 申请 GXID 和全局事务快照。 | 获得用于并发控制的版本标识，确保分布式事务的读取能看到正确的数据版本。 |
| **协调节点 (CN)** | **数据节点 (DN)** | CN 向各 DN 分发编译好的物理子执行计划；DN 将本地查询完的结果返回给 CN。 | 将庞大的计算和存储任务打散到多个 DN 执行，完成数据的分布式存取。 |
| **数据节点 (DN)** | **全局事务管理器 (GTM)** | DN 在执行数据读取时，向 GTM 校验特定 GXID 的提交状态（是否可见）。 | 保证在分布式环境下的多版本并发控制（MVCC）可见性判断正确无误。 |
| **数据节点 (DN)** | **备数据节点 (DN Slave)** | 主 DN 通过 Postgres 流复制协议将数据修改日志（WAL）同步给备 DN。 | 实现数据的高可用与冗余，在主节点故障时提供无损切换。 |
