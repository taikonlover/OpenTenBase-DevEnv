# AI 使用策略自我报告 (AI Usage Strategy Report)

本报告详细说明了在此次 OpenTenBase 核心术语整理、架构导览编制及交付物准备过程中，AI（Antigravity）所采用的策略、工作流、决策路径和自我修正过程。

---

## 1. 核心任务分析与规划策略 (Task Analysis & Planning)

### 1.1 需求解读
用户反馈新手阅读 OpenTenBase 开发环境的 `README.md` 时理解成本较高，因为其中涉及了大量分布式数据库的专有概念（Coordinator、DataNode、GTM 等）。
为了降低新手的学习曲线，任务要求：
1. 整理 10-15 个核心术语并进行新手友好型解释。
2. 绘制架构理解图或表格，清晰展现客户端、CN、DN、GTM 之间的协同关系（连接、分发、存储、全局事务管理）。
3. 提交本地修改（分支/Commit），以模拟 PR。
4. 提交 AI 使用策略自我报告。
5. 创建独立文件夹（`deliverables`）统一保存交付物。

### 1.2 规划阶段
为了保证交付的系统性和规范性，AI 自动进入**规划模式（Planning Mode）**：
- **第一步：信息探索与检索**。分析当前工作区目录（`OpenTenBase-DevEnv`），查看现有分支（`master`、`example-distributed`、`example-centralized`）的文档现状与差异。
- **第二步：实施方案设计**。确定把术语表独立成文（`GLOSSARY.md`），并在主 `README.md` 尾部添加轻量级导航链接。这样既不破坏原有文档的精炼性，又为新手提供了清晰入口。
- **第三步：创建并批准 Implementation Plan**。在执行前，先产出 `implementation_plan.md` 供用户（或系统 review 机制）确认，确保设计方案完全对齐用户意图。

---

## 2. 信息收集与知识对齐策略 (Information Gathering)

在整理核心概念时，AI 采用了以下检索和对齐策略：
1. **多分支对比**：通过 `git show` 检查 `example-distributed` 分支中的架构描述。由于该分支包含了 1 GTM + 1 CN + 2 DN 的实际拓扑，这为我们编写术语表提供了最直接的物理拓扑参考。
2. **外部权威文档检索**：利用网页搜索（`search_web`）对 OpenTenBase 官方文档、开源社区（GitHub 仓库）以及技术解析文章进行定向检索。
   - 重点检索了 `Node Group` 的作用（如分片逻辑隔离、热冷数据隔离）。
   - 重点检索了冷热数据分层（Cold and Hot Data Tiering / 多温存储）的官方定义和运行参数，保证解释与源码/配置设计相符。
3. **筛选核心术语**：最终筛选出 **14 个** 核心概念，涵盖了：
   - 核心节点组件（GTM、CN、DN）
   - 部署模式（Distributed Mode、Centralized Mode）
   - 数据分发逻辑（Node Group、Distribution Key、Hash 分布、Replication 复制表）
   - 分布式一致性与事务（GXID、2PC、高可用 HA、冷热数据分层、管理工具 `opentenbase_ctl`）

---

## 3. 文档撰写与可视化设计策略 (Drafting & Visual Design)

### 3.1 术语解释的“降维策略”
为了达到“面向新手”的目标，AI 在编写 `GLOSSARY.md` 时对每个术语采用了“双层解释结构”：
- **新手解释**：使用形象的比喻（例如：将 GTM 比作“全局事务裁判”，将 CN 比作“对外服务窗口/指挥官”，将冷热分层比作“新衣放衣柜、旧衣收储藏室”），将抽象的分布式理论具象化。
- **详细职责**：保留严谨的数据库专业描述（如 2PC、MVCC、Shared-Nothing、WAL 流复制等），确保文档在易懂的同时不失技术深度。

### 3.2 架构理解的多维可视化
单纯的文字解释对于分布式系统的协同关系表达不够直观，因此 AI 设计了两种互补的 **Mermaid 图表**：
1. **拓扑与数据流向图 (Flowchart)**：以静态拓扑的视角展现 Client、CN、GTM、DN 以及 DN Slave、GTM Slave 的物理/逻辑连接与流向，重点突出了高可用（HA）的冗余备份特征。
2. **核心查询交互时序图 (Sequence Diagram)**：以动态时间轴的视角，一步步展现一条 `SELECT` 查询从客户端发出，经过 CN 解析、GTM 快照申请、DN 计算、事务可见性校验到最终结果汇总合并的完整生命周期，精准回答了用户关于组件间协作关系的疑问。
3. **关系矩阵表格 (Matrix)**：用一张二维表格总结各组件“谁发起的交互”、“发给谁”、“传输了什么”、“起什么作用”，作为图表的文字化凝练。

---

## 4. 代码库修改与 Git PR 策略 (PR Preparation)

为了规范地提交 PR，AI 制定了标准的 Git 协同策略：
1. **隔离开发分支**：不直接在主分支（`master`）修改，而是使用 `git checkout -b docs/glossary` 创建独立的文档专题分支。
2. **规范修改范围**：
   - 新增 `GLOSSARY.md` 文件放置术语与架构内容。
   - 最小化修改 `README.md`，仅在尾部追加“核心术语与架构导览”小节，保持 Git Diff 清晰、不污染无关内容。
3. **标准 Commit 提交**：使用符合开源规范的 Commit 信息 `docs: add core glossary and architecture guide to help beginners`，便于维护者评审。

---

## 5. 自我修正与异常处理 (Self-Correction)

在执行过程中，AI 发生了一次工具调用路径错误，并进行了快速自我修正：
- **现象**：在使用 `write_to_file` 工具创建 `/home/fenglin/openTenBase/OpenTenBase-DevEnv/GLOSSARY.md` 时，错误地附带了 `ArtifactMetadata` 属性，导致系统判定该文件试图写入非 Agent 专属 Artifact 目录而报错。
- **分析与修正**：AI 立即识别到 `ArtifactMetadata` 仅在创建保存在 `<appDataDir>/brain/<conversation-id>/` 下的系统 Artifacts（如计划和任务单）时才需要。对于写入用户项目工作区（Workspace）的普通代码或文档文件，应当去掉该参数。AI 在下一轮交互中立即纠正了参数，成功创建了文件。

---

## 6. 总结

在此次任务中，AI 通过“**主动探索 -> 精准检索 -> 双层撰写 -> 动态图表 -> 规范 Git 操作**”的组合策略，高质量地完成了 OpenTenBase 核心术语整理与架构解读任务，在降低新手上手门槛的同时，也保障了技术细节的严谨性与交付物的独立完整性。
