# Artifact v0.1.0 SIGMA/EF/BEEF/Yours parity 证据（2026-12-06）

> 原始日志在 `.tmp/artifact-v0.1.0/`、`.tmp/test-evidence/artifact-final-005301/` 与
> `_task/iteration-tests-java/.tmp/reference-compare/artifact/`。结论见
> [验收报告](../../spec/contracts/acceptance/验收报告-Artifact-v0.1.0-20261205.md)。

## 结论

- 后端 `ownword`：**415 tests / 0 failures / 0 errors / 1 skipped**；Checkstyle **0**。
- test-java HTTP：**18/18 通过**（CREATE raw/EF/BEEF 201；BIND raw 202、EF/BEEF 201；REMOVE raw 202、EF/BEEF 201；负例 422；并发 BIND 201+409）。
- test-java DB：**7/7 通过**（投影、操作、关联、当前 outpoint、唯一索引、计数与既有表不变）。
- Java 自检：**65 tests / 0 fail / 0 skip**（含 `ArtifactParityNodeSignatureTest`）。
- Yours parity：**1/1 PASS，19/19 checks**；脚本前缀 199 B、归一化脚本 314 B 逐字节一致；交易结构一致；Node 验 Java SIGMA 与 Java 验 Node SIGMA 均通过。

## 文件

- [http-results.json](http-results.json)：18 条 HTTP 用例结果。
- [db-results.json](db-results.json)：7 条 PostgreSQL 断言结果。
- [parity-report.json](parity-report.json)：Yours 0.0.44 / @bsv/sdk 2.8.11 对照与双向验签。
- [backend-test.log](backend-test.log)、[checkstyle.log](checkstyle.log)：后端门禁。
- [shots/11-create-detail-sigma.png](shots/11-create-detail-sigma.png)：CREATE 201 后的只读详情（creator、PNG、PENDING ownership）。
- [shots/12-ownership-pending.png](shots/12-ownership-pending.png)：Ownership 标签的待核实状态。
- [shots/14-artifacts-connected.png](shots/14-artifacts-connected.png)：测试钱包连接后的工作台；无 Current/历史时库存 200、三组计数可见。

## 仍阻塞

真实钱包 UI 的 `inscribe`/SIGMA 能力、编号源 SUP-10、Ordinal/内容生产源、主网广播与确认；前端写入口继续按能力门禁关闭。
