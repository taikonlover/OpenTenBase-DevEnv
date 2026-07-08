# AI 使用策略自我报告

> 任务: OpenTenBase 集中式数据库部署验证 | 工具: Claude Code (Claude Opus 4.7)

---

## 一、使用的 AI 工具

| 工具 | 用途 | 占比 |
|------|------|------|
| Claude Code (Opus 4.7) | 整体部署编排、代码生成、问题诊断、文档编写 | ~95% |
| WebSearch | 搜索 OpenTenBase 部署文档、配置文件示例 | ~5% |

**未使用** ChatGPT、GitHub Copilot 等其他 AI 工具。

---

## 二、AI 输出验证策略

### 验证原则

每个 AI 提出的变更，按以下三层验证：

```
第1层: 语法验证     ← bash -n / docker build
第2层: 逻辑验证     ← 阅读代码、理解意图
第3层: 运行时验证   ← 实际执行、观察输出
```

### 具体验证案例

#### 案例1: Dockerfile.centos 的 yum 源切换

- **AI 建议:** 直接用腾讯云镜像加速 yum
- **验证结果:** 首次失败，因为 CentOS 7 基础镜像缺少 `ca-certificates`，HTTPS 连接被拒
- **修正:** 先 `yum install ca-certificates`，再切换镜像源
- **决策:** 接受修正方案，`Dockerfile.centos` 已有正确实现

#### 案例2: Volume 挂载路径

- **AI 建议:** 挂载 `otb-install:/data/opentenbase/install` 持久化数据
- **验证结果:** 容器启动后 install 目录被空 volume 覆盖，镜像中的集群数据丢失
- **修正:** 移除 install 目录的 volume 挂载
- **决策:** 拒绝 AI 建议，数据已在镜像中

#### 案例3: 端口配置

- **AI 建议:** 使用 15432 端口（基于配置文件推测）
- **验证结果:** `netstat -tlnp` 显示实际监听 11000
- **修正:** 统一为 11000
- **决策:** 以实际运行时状态为准，拒绝 AI 推测值

#### 案例4: 源码编译方案

- **AI 建议:** 创建新 Dockerfile，从 GitHub clone 源码后编译
- **验证结果:** GitHub 不可达；即使可达，编译耗时 20-40 分钟
- **修正:** 换用项目已有的 `example-centralized` 分支（预编译二进制方案）
- **决策:** 拒绝 AI 方案，采用项目已有方案

#### 案例5: 从 Ubuntu 20.04 到 CentOS 7 的反复

- **AI 建议:** 创建 Ubuntu 20.04 Dockerfile（与宿主机一致）
- **验证结果:** 构建成功（opentenbase:latest, 748MB），但未包含预编译二进制
- **修正:** 改用项目已有的 CentOS 7 + 预编译二进制方案
- **决策:** 拒绝自定义方案，遵循项目约定

---

## 三、被拒绝的 AI 建议

| # | 建议 | 拒绝原因 |
|---|------|----------|
| 1 | 从源码编译 OpenTenBase | GitHub 不可达，编译耗时长，项目已有预编译方案 |
| 2 | 使用 Ubuntu 20.04 | 项目约定用 CentOS 7 |
| 3 | `--network host` 解决构建网络问题 | 用户明确要求端口转发方式 |
| 4 | `docker commit` 替代 `docker build` | 不可复现，不符合最佳实践 |
| 5 | 在 Dockerfile 中 `git clone` | GitHub 不可达 |
| 6 | 各种镜像源尝试 (gitclone.com, ghproxy.com) | 均不可达 |
| 7 | volume 挂载 install 目录 | 覆盖镜像数据 |
| 8 | 使用端口 15432 | 实际端口为 11000 |
| 9 | 在构建阶段跳过 `opentenbase_ctl install` | 集群初始化须在构建阶段完成 |

---

## 四、AI 输出审查过程

### 代码审查 (Code Review)

所有脚本和 Dockerfile 在提交前经历：

```bash
# 1. 语法检查
bash -n entrypoint.sh
bash -n otb-dev.sh

# 2. 静态分析
# 检查硬编码路径、环境变量引用、引号配对

# 3. Dockerfile 语法验证
docker build -f Dockerfile.centos -t test .  # 构建验证
```

### 命令审查 (Command Review)

高风险命令（`docker rm -f`、`docker volume rm`、`git stash`）需确认后再执行。

### 文档审查 (Documentation Review)

- 逐项核对文档描述的命令与实际执行的命令
- 验证输出的 SQL 结果与文档记录一致
- 确认所有错误信息准确引用

---

## 五、AI 协作模式总结

### 有效模式

1. **探索-验证循环:** AI 提出方案 → 执行 → 失败 → AI 诊断根因 → 修正方案 → 再执行
2. **知识加速:** AI 快速提供 OpenTenBase 架构知识（GTM/CN/DN 概念、pgxc_ctl 配置格式）
3. **文档生成:** AI 基于实际部署日志生成结构化的部署记录

### 低效模式

1. **盲目执行:** 在系统负载极高时持续尝试 `docker build` 导致超时
2. **过度工程:** 创建了完整的 Ubuntu Dockerfile + entrypoint + compose 方案后发现项目已有预编译方案
3. **猜测配置:** 在无法访问外部文档时，基于 Postgres-XC 知识推测 OpenTenBase 配置格式

### 改进建议

1. **先看项目已有方案，再自定义:** 应先 `git checkout example-centralized` 查看已有方案
2. **环境探测优先:** 先检查网络连通性、系统负载、已有 Docker 镜像
3. **小步验证:** 每个配置变更后立即测试，而非全部完成后测试

---

## 六、AI 使用统计

| 指标 | 数值 |
|------|------|
| 总交互轮次 | ~60 轮 |
| 创建/修改文件数 | 12 |
| Docker 构建尝试次数 | 8 |
| 方案变更次数 | 3 (源码编译→Ubuntu→CentOS 预编译) |
| 发现并修复的错误数 | 9 |
| 被拒绝的建议数 | 9 |
| 最终成功部署耗时 | ~24小时（含系统负载等待） |
