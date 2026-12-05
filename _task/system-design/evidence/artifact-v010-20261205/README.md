# Artifact v0.1.0 验收证据（2026-12-05）

> 本目录保存本轮实现的固定证据副本；原始日志在 `.tmp/artifact-v0.1.0/`（本地、不入库）。结论见[验收报告](../../spec/contracts/acceptance/验收报告-Artifact-v0.1.0-20261205.md)。

## 环境

- 后端 `metanet4j-component` 分支 `feature/artifact-v0.1.0-component`，实现提交 `f523df1`，DDL 提交 `47920f7`。
- 前端 `ownword-web` 分支 `feature/artifact-v0.1.0-web`，实现提交 `9ad64bb`。
- API：新构建 jar 在 `127.0.0.1:18081`；PostgreSQL `bap_user`；内容夹具 `127.0.0.1:18082`。
- 前端：生产构建 `next start` 在 `127.0.0.1:5051`，`OWNWORD_API_URL=http://127.0.0.1:18081`。

## 门禁结果

| 检查 | 结果 |
| --- | --- |
| 后端 `mvn -o -pl metanet4j-ownword clean test` | 373 / 0 fail / 0 error / 1 skip |
| 后端 Checkstyle | 0 violations |
| 后端架构规则 | 24/24 |
| OpenAPI 契约 | 7 → 14 路由，Artifact tag |
| store-sql 单测 / PG 集成 | 56/56、30/30 |
| HTTP/DB E2E | 28/28（见 [e2e-results.json](e2e-results.json)、[e2e.log](e2e.log)） |
| 前端 typecheck / lint / build | exit 0 |
| 前端 `npm test` | 270 tests / 247 pass / 23 skip / 0 fail |
| 前端 live API Artifact | 144/144，0 skip |
| `verify:test-gate`（live API） | 270/270，0 fail / 0 skip |
| `verify:tailwind`（5051 构建） | exit 0，0 warning |
| `verify:data-rac` | exit 1：identity/editor 屏幕依赖已连接钱包与编辑器，未写成通过 |

## 浏览器截图

- [01-artifacts-gate.png](shots/01-artifacts-gate.png)：`/artifacts` 未连接门禁。
- [06-detail-image.png](shots/06-detail-image.png)：详情四标签、编号 165、关联身份、PNG 预览、Transfer 禁用。
- [07-lookup-unverified.png](shots/07-lookup-unverified.png)：`165` 查找返回待核实，不提供身份跳转。
- [08-detail-320.png](shots/08-detail-320.png)：320px 详情；标签行可横向滚动。
- [10-artifacts-dark-zh.png](shots/10-artifacts-dark-zh.png)：深色 + 中文。

## 未验证

真实钱包 `inscribe`/SIGMA、编号源 SUP-10、Ordinal/内容生产源、主网广播与确认；A03/A06/A08 写路径受钱包能力门禁，A07 按 v0.1.1 关闭。
