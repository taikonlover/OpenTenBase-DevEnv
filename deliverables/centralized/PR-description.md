# PR: 修复集中式部署文档中的端口/环境变量/排查问题

## Summary

- 修复 `docker-compose.yml` 端口映射（15432 → 11000）
- 补充 README 环境变量配置说明
- 新增"常见错误与排查"章节（6 个常见错误及解决方案）

## Changes

### 1. docker-compose.yml: 修复端口映射

**Before:**
```yaml
ports:
  - "15432:15432"
```

**After:**
```yaml
ports:
  - "11000:11000"    # CN 协调节点端口
```

**理由:** config.ini 默认 CN 端口为 11000，README 示例命令也使用 11000。端口不一致导致外部连接失败。

### 2. README.md: 补充环境变量设置说明

在"常用命令"后新增"环境变量设置"小节，包含：

- LD_LIBRARY_PATH 设置方法
- PATH 设置方法
- 如何验证环境变量生效
- 版本号确认方法

**理由:** 初学者最常见的两个错误：`libpq.so.5: cannot open shared object file` 和 `psql: command not found`，均因环境变量缺失。

### 3. README.md: 新增"常见错误与排查"章节

新增 6 个常见错误的诊断与解决方案：

| # | 错误 |
|---|------|
| 1 | libpq.so.5 共享库找不到 |
| 2 | psql 命令未找到 |
| 3 | SSH 连接被拒绝 |
| 4 | 数据库连接被拒绝 |
| 5 | docker-compose 端口不匹配 |
| 6 | Volume 挂载导致数据丢失 |

## Test Plan

- [x] 使用修改后的 docker-compose.yml 完成构建
- [x] 容器正常启动
- [x] 外部 `psql -h 127.0.0.1 -p 11000` 连接成功
- [x] DDL/DML 操作正常
- [x] 环境变量验证通过
- [ ] 按 README 全新部署验证（需干净环境）

## Deployment Screenshot

```
$ psql -h 127.0.0.1 -p 11000 -U opentenbase -d postgres
Password for user opentenbase:
psql (10.0 @ OpenTenBase_v5.0)
Type "help" for help.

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

## Related Issues

https://github.com/OpenTenBase/OpenTenBase/issues/199

---

🤖 Generated with [Claude Code](https://claude.com/claude-code)
