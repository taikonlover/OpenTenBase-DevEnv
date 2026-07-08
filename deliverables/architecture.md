# OpenTenBase 架构理解与交互指南 (Architecture Guide)

为了清晰解释 OpenTenBase 的分布式特征，本篇指南通过**拓扑与数据流向图**、**查询交互时序图**和**组件交互矩阵**，说明用户、协调节点（CN）、数据节点（DN）和全局事务管理器（GTM）四者之间的协同工作关系。

---

## 一、 节点拓扑与数据流向图 (Topology & Data Flow)

下面展示了 OpenTenBase 在**分布式模式**下的集群拓扑以及数据在各节点间的基本流向。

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

### 拓扑图核心特征：
*   **接入层（CN）与存储计算层（DN）分离**：客户端只与 CN 通信，CN 作为集群入口；实际的用户数据切分存储在 DN 节点上。
*   **控制事务中心（GTM）**：提供全局一致性的时序及事务视图，是分布式 ACID 的基石。
*   **高可用（HA）机制**：GTM 和 DN 分别配有 Slave（备节点）通过流复制实现冗余。

---

## 二、 核心查询交互时序图 (Query Execution Sequence)

下面以一个典型的 SQL 查询为例，说明在执行查询时各组件的时序交互关系。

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
