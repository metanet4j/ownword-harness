# Artifact v0.1.0 验收报告

> 日期：2026-12-05。状态：**实现完成，自动化门禁通过，待人工复核**；不标记产品 `done`。
> 范围：OwnWord v0.1.0 Artifact 后端 7 条 API、4 张表、OwnWord Binding 验证器、受限内容读取；前端 10 条路由与 A01–A09（Transfer 关闭）。
> 事实来源：[契约冻结稿](../artifact/Contracts-Artifact-v0.1.0-20261205.md)、[验收清单](验收清单-Artifact-v0.1.0-20261205.md)、[核心认知](../../domain/artifact/核心认知-Artifact.md)、[后端实现设计](../../domain/artifact/实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md)、[前端实现设计](../../frontend/artifact/实现设计-Artifact-v0.1.0-20261205-145354.md)。

## 1. 基线与环境

| 项 | 值 |
| --- | --- |
| 后端 | `metanet4j-component` 分支 `feature/artifact-v0.1.0-component`，基线 `280ecfe` |
| 前端 | `ownword-web` 分支 `feature/artifact-v0.1.0-web`，基线 `5892328` |
| 契约 | `Contracts-Artifact-v0.1.0-20261205.md`（frozen v1）；核心 §7.14 已同步 `outpoint` 措辞 |
| 数据库 | PostgreSQL 18.7 `bap_user`；4 张 `artifact_*` 表已执行 DDL |
| 后端运行 | 新构建 `metanet4j-ownword-0.2.0.jar`，`127.0.0.1:18081`，`/health` 200 |
| 前端运行 | 生产构建 `next start` `127.0.0.1:5051`，`OWNWORD_API_URL=http://127.0.0.1:18081` |
| 内容夹具 | 本地受控内容源 `127.0.0.1:18082`，`artifact.png` 96×96 |
| 工具链 | JDK 25.0.4.1、Maven 3.9.16、Node 24、隔离仓库 `~/.m2/metanet4j` |

## 2. 自动化门禁

| 检查 | 命令 | 结果 | 证据 |
| --- | --- | --- | --- |
| 后端全量单测 | `mvn -o -pl metanet4j-ownword clean test` | **373 tests / 0 failures / 0 errors / 1 skipped，exit 0** | `.tmp/artifact-v0.1.0/backend-final-test.log` |
| 基线对照 | 同命令（实现前） | 202/0/0/1；新增 171 条实际执行、0 新增失败 | `.tmp/artifact-v0.1.0/baseline-ownword-only-test.log` |
| Checkstyle | `mvn -o -pl metanet4j-ownword verify -DskipTests` | **0 violations，exit 0** | `.tmp/artifact-v0.1.0/checkstyle.log` |
| 架构规则 | `ArchitectureRulesTest` | **24/24**，新增 Artifact 6 条 | `backend-full-test.log` |
| OpenAPI 契约 | `OpenApiContractTest` | 7→14 路由、Artifact tag、`x-api-panorama` 14 行，通过 | `backend-full-test.log` |
| store-sql 单测 | `mvn -o -pl metanet4j-store-sql clean test -DexcludedGroups=integration,external` | **56/56**（artifact 30） | 后端任务 `progress.md` |
| store-sql PG 集成 | `mvn -o -pl metanet4j-store-sql test -Dgroups=integration` | **30/30**（artifact 7） | 同上 |
| HTTP/DB E2E | 受控实例 18081 + PostgreSQL | **28/28 通过，0 失败** | `.tmp/artifact-v0.1.0/e2e/e2e.log`、`e2e-results.json` |
| DDL | `bap_user` 执行 `DDL-Artifact-v0.1.0.sql` | 4 表、16 索引（含约束索引）、0 外键；重复执行无新增 | `doc/DDL-Artifact-v0.1.0.sql` |
| 前端类型 | `npm run typecheck` | exit 0 | 前端任务 `progress.md` |
| 前端 lint | `npm run lint` | exit 0（仅既有 `capture-phase6b.mjs` warning） | 同上 |
| 前端构建 | `SWC_NATIVE_BINDING_CACHE=... npm run build` | exit 0，`/artifacts/[[...screen]]` 产出 | 同上 |
| 前端单测 | `npm test` | **270 tests / 247 pass / 23 skip / 0 fail** | `fe-test-final.log` |
| 真实 API 测试 | `OWNWORD_API_TEST_URL=http://127.0.0.1:18081 npm test`（Artifact 范围） | **144/144，0 skip** | `artifact-live.log` |
| 测试门禁 | `OWNWORD_API_TEST_URL=... npm run verify:test-gate` | **270/270，0 fail / 0 skip** | `test-gate.log` |
| Tailwind 门禁 | `OWNWORD_ACCEPTANCE_URL=http://127.0.0.1:5051 npm run verify:tailwind` | exit 0，0 warning | `verify-tw-5051.log` |
| data-rac | `node scripts/verify/check-data-rac.mjs --base-url http://127.0.0.1:5051` | **exit 1**：identity/editor 屏幕依赖已连接钱包与编辑器，环境不可用；欢迎等 3/8 通过 | `data-rac.log`，未写成通过 |

## 3. HTTP/DB E2E 覆盖

| 端点 | 覆盖 | 结果 |
| --- | --- | --- |
| `GET /health` | 200 | 通过 |
| `GET /artifacts/{id}` | 200 四层字段、编号 6 值、关联、ownership、proofRefs；404；400 | 通过 |
| `GET /artifact-inventory` | 200 current/history/coverage；400 非法 BAP | 通过 |
| `GET /artifacts/by-number/{n}` | 202 `UNVERIFIED` + stage；400 前导零 | 通过 |
| `GET /artifacts/{id}/content` | 200 PNG + `nosniff`；415 SVG；70/199 字节夹具 | 通过 |
| `POST /artifacts/{id}/observations` | NUMBER 202 + 上次成功结果；OWNERSHIP 202；400 非法 kind | 通过 |
| `POST /artifact-operations/sync` | CREATE 202；同键同 txid 200；同键换 txid 409；TRANSFER 422；幂等键不匹配 400；非 CREATE 缺 inscriptionId 400 | 通过 |
| `GET /artifact-operations/{id}` | 200；404 | 通过 |
| DB 断言 | `projection=2`、`number=2`、`binding=1`、`operation=1`；4 表与索引存在 | 通过 |

## 4. A01–A09

| 场景 | 状态 | 证据 / 说明 |
| --- | --- | --- |
| A01 工作台 | 已实现、只读门禁可验证 | `/artifacts` 未连接门禁截图；库存 200/400/503 分支由 API + UI 测试覆盖；`held` 依赖钱包 `listOutputs`，能力门禁 |
| A02 创建草稿 | 已实现、UI/单测验证 | 草稿按 bapId 隔离、保存代数、图片校验、Review 快照；浏览器未走完整创建（钱包 `inscribe` 未接入） |
| A03 Review/签名/创建 | 部分：Review 与 202/422 分支完成 | 后端 CREATE 202（签名 verifier pending）；钱包 inscribe/SIGMA 不可用，未执行真实创建 |
| A04 详情与 Proof | 已实现、浏览器验证 | 四标签、图片预览、404≠链上不存在、320px/深色/中文截图 |
| A05 编号追踪 | 已实现、202 降级验证 | 6 值组件、5/6 文案、上次结果；编号源 pending，仅 `NUMBER_UNVERIFIED` 可达 |
| A06 Current/Bind | 部分：资格/双唯一/Review 完成 | Binding 验证器 43 测试通过；E2E 无 prevout/Ordinal 上游，BIND 走 202；真实 Current 成功路径未执行 |
| A07 转移 | v0.1.1 | 入口禁用并标 “Transfers open in v0.1.1”；不验收 |
| A08 无效关联 | 部分：移除 Review 与只改关联文案完成 | OwnWord 双签依赖钱包能力，真实移除未执行 |
| A09 数字 ID 查找 | 已实现、浏览器验证 | `165`/`#165` 规范化、202 待核实、六类结果、旧代次丢弃 |

## 5. 浏览器证据

截图副本在[证据目录](../../../evidence/artifact-v010-20261205/)，原始文件在 `.tmp/artifact-v0.1.0/shots/`：

- `01-artifacts-gate.png`：`/artifacts` 未连接门禁与创建引导。
- `06-detail-image.png`：详情四标签、编号 `165`/`NUMBER_STABLE`、关联身份、PNG 图片预览、Transfer 禁用。
- `07-lookup-unverified.png`：查找 `165` 返回「Number pending verification」，不提供身份跳转。
- `08-detail-320.png`：320px 详情，文档 `scrollWidth=320`；标签行可横向滚动，History 标签首屏被截断（记录为视觉遗留）。
- `10-artifacts-dark-zh.png`：深色 + 中文界面。

## 6. 外部阻塞与未验证

- 真实钱包 `inscribe`、SIGMA/AIP 创建签名、BAP 签名与 owner 花费签名未接入；创建与 Binding 的链上执行未验证。
- 编号源（SUP-10）无生产接口：编号 6 值仅 `NUMBER_UNVERIFIED` 可达，查找恒 202。
- Ordinal 上游与内容生产源未配置：ownership 与 BIND 走 202；内容读取用本地夹具验证。
- 主网广播、确认、重组与真实交易向量未执行。
- `artifact_transfer`、重铭刻/Burn、OpNS 名称、市场与 Explorer 不在本轮范围。
- `verify:data-rac` 环境依赖未满足，不能记为通过。

## 7. 结论

实现覆盖 7 条 API、4 张表、Binding v1 验证器、内容读取与 A01–A09 可执行路径；自动化门禁、真实 API 测试、HTTP/DB E2E 与浏览器只读路径均通过。真实钱包、编号源、Ordinal/内容生产源与主网未闭环，按阻塞登记，不写成通过。下一步：人工复核代码、契约与证据，确认后按仓库提交并更新版本清单。
