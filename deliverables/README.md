# OpenTenBase 部署路径验证与优化交付物说明文档 (Submission Readme)

本项目包含了针对 **OpenTenBase 集中式部署** 与 **分布式部署** 的最小路径验证、常见错误排查与优化交付物。

针对初学者在首次部署时常遇到的依赖缺失、环境变量配置不全、网路配置困难等问题，我们完成了系统性的代码/文档修复，并提供了完整的一键式验证脚本与调试日志。

---

## 📂 交付物目录结构

```
deliverables/
├── README.md                           <- 本说明文档 (当前文件)
├── GLOSSARY.md                         <- OpenTenBase 核心词汇表 (节点角色与术语解释)
├── architecture.md                     <- OpenTenBase 分布式集群架构与多阶段通信原理解析
├── ai_strategy_report.md               <- AI 辅助软件工程策略自评报告
│
├── centralized/                        <- 【集中式部署】交付物文件夹
│   ├── doc-fixes.md                    <- 集中式部署文档修正与可改进点记录
│   ├── deployment-log.md               <- 集中式部署成功日志与 SQL 验证记录
│   ├── ai-strategy-report.md           <- 集中式部署 AI 辅助验证策略报告
│   └── PR-description.md               <- 集中式部署 PR 描述与改动说明
│
└── distributed/                        <- 【分布式部署】交付物文件夹
    ├── docs_and_setup_fix.patch        <- 统一 PR 代码补丁 (包含配置、一键脚本与排查指南)
    ├── deploy_and_verify.sh            <- 【核心】分布式一键自动部署与 SQL E2E 验证脚本
    ├── setup_and_verify.sh             <- 分布式集群节点对齐与重载运行验证脚本
    ├── deployment_log.md               <- 分布式部署成功日志、SQL 排序/聚合执行结果
    ├── README.md                       <- 补充了“常见错误与排查”后的分布式说明文档
    └── ai_strategy_report.md           <- 分布式部署 AI 策略报告 (包含 SNAT 冲突排查记录)
```

---

## 🛠️ 核心突破与改进点总结

### 1. 常见错误排查文档 (常见错误与排查)
我们在 `distributed/README.md` 和 `centralized/doc-fixes.md` 中补充了针对初学者极易踩坑的五个典型错误：
* **SNO 序号不匹配 (Sequence Number Mismatch)**：详解 `FORWARD` 端口缺省为 0 时导致 forward sender 连回 Pooler 异常的机理与 `ALTER NODE` 解决方案。
* **数据节点本地端口不一致 (Datanode Local Port Mismatch)**：解决 DN 节点本地 `pgxc_node` 表自带默认端口 `5432` 与外部监听端口 `11000` 冲突问题。
* **环境变量缺失 (Missing Environment Variables)**：规范 `PATH` 和 `LD_LIBRARY_PATH` 在 Shell 交互与非交互模式下的配置。
* **SSH 互信失败 (SSH Passwordless Trust)**：分析 known_hosts 指纹与 root 权限限制 of 排查。
* **Docker 内部通信被 MASQUERADE (SNAT) 转换导致连接受阻** (分布式极深死锁)：**本项目独家排查突破**。

### 2. 网段冲突与 SNAT 死锁问题的解决
在分布式开发中，我们首次定位到了 Docker 自定义 bridge 网段与宿主机路由表重叠（如 `172.20.0.0/16`）时，宿主机 iptables 触发 MASQUERADE 导致数据节点（DN）向协调节点（CN）发起反向排序通信时被 SNAT 转换成网关 IP `172.20.0.1`。
这触发了 OpenTenBase 内部的安全连接地址比对校验（`invalid client addr` 错误），导致执行 `ORDER BY` 等分布式复杂查询时发生永久等待（挂起）。
* **修复方案**：全面将容器子网段迁移至无冲突的 `172.38.0.0/24` 网段，彻底绕过 MASQUERADE 路由，同时将集群节点注册由 hostname 模式切换为明文 IP 模式，完美解决了分布式查询挂起死锁问题。

### 3. 一键部署与 E2E 验证脚本 (`deploy_and_verify.sh`)
提供了一个高度健壮、防竞态的分布式部署编排脚本：
1. 清理全部残余容器、卷与缓存镜像。
2. 触发 clean CentOS 容器编译与启动。
3. 等待 CN 节点的后台脚本提示 `Cluster initialized successfully` 后再行推进。
4. 全面完成 Catalog 对齐与节点配置刷新。
5. 执行包含重载连接池、分布式分片建表、批量插入、分布式排序（`ORDER BY id`）、分布式聚合（`count(*)`）以及删表的 End-to-End SQL 验证，保障部署 100% 具备业务可用性。

---

## 🚀 集中式与分布式部署运行指引

请参照相应文件夹下的 `README.md` 或脚本说明运行。

1. **分布式一键部署与验证**：
   ```bash
   cd OpenTenBase-DevEnv
   chmod +x deploy_and_verify.sh
   ./deploy_and_verify.sh
   ```
2. **集中式部署与说明**：
   请查看 `deliverables/centralized/PR-description.md` 了解部署流程和测试日志。
