# Session Progress Log

## Current State

**Last Updated:** 2026-12-18 20:56
**Active Feature:** review-stateless-e2e - Review 无快照：跨模块 E2E（needs-review）
**Previous Features:** review-stateless-docs（done）；artifact-bap-prototype/backend/frontend（done）；artifact-bap-e2e、v1.0-refactor、content-unified-idempotency、identity-rotation-key-guard（needs-review）
**Status:** Review 无快照七项任务技术验证完成；真实后端 E2E 65/65 通过，等待人工复核。

## Review 无快照改造（2026-12-18）

- 胡先生确认：所有模块 Review 只展示当前值；删除 Review 快照/失效判断/Journal/恢复/unknown/部分创建恢复；仅 Content 草稿保存；钱包切换清空重填；状态优先后端维护。
- 文档已按模块目录完成；文档评审子代理通过（P0/P1 清零），代码未启动。
- `feature_list.json` 已建 7 个顺序任务：docs → content → relationship → artifact → wallet → identity → e2e（按实现评审建议，Identity 最后）。
- 胡先生已授权完成全部代码任务、真实后端 E2E 与关键节点截图；`review-stateless-content` 已启动。
- 基线 `./init.sh baseline` exit 0：后端 9/64/537（1 skip）；前端 typecheck/lint 通过，520 run / 501 pass / 0 fail / 19 skip。
- Content 已提交 `0e06921`：Review 当前草稿、发布前保存、无修订预检/写锁/恢复副本；全量 513/494/0/19，真实后端发布测试 10/10。
- Content 复核修复提交 `7fc14fb`：直接 Review 保存、旧恢复副本迁移、错误与 cleanup 生命周期。
- Relationship 已提交 `e52c8f3`：删除 Journal/恢复/unknown，Review 当前值；全量 513/494/0/19。
- Artifact 已提交 `54513fe`：删除快照/持久化/写锁/失效判断，Review 当前值；Artifact 234/0/0，全量 477/458/0/19。
- Wallet 已提交 `f6f078a`：删除恢复契约/通用 Journal/unknown 广播，Identity 调用方机械适配；全量 473/455/0/18。
- Identity 已提交 `a2b35ab`：Receipt API、删除 Operation/恢复/轮换 Journal；全量 459/441/0/18。
- 五个业务模块代码已收口，启动真实后端 E2E 与关键节点截图。
- E2E 前置：后端 jar 已重新打包（sha256 `dd4f8aa…`），E2E typecheck/protocol 3/3 通过。
- Artifact E2E 修复提交 `c1b5205`（首次输入初始化）与 `b7a5c96`（钱包切换归位竞争）；最终前端全量 459 run / 441 pass / 0 fail / 18 skip。
- 真实后端 E2E `65 pass / 0 fail / 0 skip / 0 flaky`，265.4s；前端 build `-HF72hB_46PX4S-lnl45G`。
- 证据报告 `frontend/ownword-e2e/docs/E2E-Review无快照-20261218-205500.md`，20 张关键节点截图与 `results.json` 已归档到 `docs/evidence/review-stateless-20261218/`。
- 已推送：前端 `feature/v1.0-refactor` 与 `dev`（合并 `d0860bd`）、后端 `feature/v1.0-refactor` 与 `dev`（合并 `6af5d1a`）、原型 `codex/prototype-v0.1.0` 与 `dev`（合并 `9585822`）、根仓库 `dev`。
- E2E `main @ 9186413` 已本地提交；仓库未配置 remote，无法 push。

## Artifact BAP 任务队列（2026-12-17）

按顺序执行，禁止并行：

1. `artifact-bap-prototype`：原型先改，冻结 BAP 归属/转移的交互与文案。
2. `artifact-bap-backend`：完整后端，含 Contracts v0.3.0、DDL/迁移、transfer sync、BAP 签名校验、BAP Artifact 地址、BIND/Current。
3. `artifact-bap-frontend`：按后端契约实现创建/BIND/转移/结果页。
4. `artifact-bap-e2e`：真实 HTTP + 浏览器全链路 E2E。

- 依赖已写入 `feature_list.json`；上一个 feature 未完成并提交前，不启动下一个。
- `artifact-bap-prototype` 已提交 `cafdbfd / v1.0.0-r7`，状态 `done`；胡先生确认继续后续任务。
- `artifact-bap-backend` 已提交 `87e29ee`，状态 `done`；`./init.sh backend` 全绿。
- `artifact-bap-frontend` 已提交 `e6f9f34` + `4f71c71` + E2E 阻塞修复 `202caea`，状态 `done`；最新 520/501/0/19。
- `artifact-bap-e2e` 已提交 `dc9461e` + `666a23e`，状态 `needs-review`；最终 `e2e:ci` 51 pass / 0 fail / 0 skip / 0 flaky，293.1s。
- 统一验证入口：`./init.sh baseline|prototype|backend|frontend|e2e`。

## Status

### What's Done

- [x] `artifact-bap-prototype`：Artifact 归属改为 `ownerBapId`；CREATE 创建者 BAP 为初始 owner 且不自动 BIND；BIND 只 Current；转移只选接收 BAP、显示解析地址、Review 双签名、交易接受即生效、旧 Current 失效；详情/库存展示 ownerBapId、outpoint 与 Current；补齐两类错误态和 en/zh copy。
- [x] 原型方案页、前后对照页与截图证据已交付；`./init.sh baseline` 和 SWC 缓存环境下 `./init.sh prototype` 均通过；agent-browser 实机走通 CREATE/BIND/TRANSFER、接收 BAP 库存、错误态与 390px 布局。
- [x] 交付 Content 改造方案：`POST /contents/sync` 专用入口、`CONTENT_SYNC` 幂等、成功统一 200、未归属 422、`transactions/sync` 内容路由迁出、前端只维护草稿。
- [x] 后端新增 `ContentSyncController` 与 `ContentSyncDtos`：`bapId`+`rawTx`，服务端派生 txid，接入 `idempotency_record`，重放原 200 响应。
- [x] 并发语义最小实验：PostgreSQL 重复键会使当前事务返回 `25P02`；内容改为投影行主键幂等 + 成功后登记幂等记录，避免正常并发被映射成 503。
- [x] 后端 `transactions/sync` 删除内容写入与内容错误分支；`CONTENT`/`UNSUPPORTED_MIME` 返回 422 `CONTENT_SYNC_REQUIRED`；身份/头像 200/201/202 不变。
- [x] 后端测试：新增 `ContentSyncControllerTest` 11 条；收敛 `TransactionSyncApiTest`；OpenAPI 23 条路由；全量模块测试与 Checkstyle 通过。
- [x] 前端发布改为单次提交：Review 校验 → 钱包 prepare/broadcast → `POST /contents/sync` → 成功清理草稿并跳结果页；失败显示错误码并保留草稿。
- [x] 前端删除 Operation/Journal、`recoverContent`/`continueContent`/`abandonContent`、阶段机、未决恢复卡与 `operationId` 路由。
- [x] 发布结果页保留并改为 `/content/operations/{txid}` 只读回执，按 `GET /contents/{txid}` 展示成功信息；不存在只提示不可读。
- [x] 文档同步：Contracts-Content v0.2.0、Frontend Content v0.2.0 增量、核心认知写侧 200/4xx、旧实现设计增量说明、四类索引。
- [x] 代码提交：后端 `2a0f01e`，前端 `e690ecc`，E2E 工程 `78ab4d1`（不 push）。
- [x] 真实 HTTP（2026-12-17 复跑）：`OWNWORD_API_TEST_URL=http://127.0.0.1:8080 npm test` 496/496 pass、0 skip；test-gate 496/496。
- [x] E2E 独立栈（2026-12-17 复跑）：当前 backend/frontend 产物 `e2e:ci` → 47/47 pass、0 fail、0 skip，2.6m；Content 5/5、Artifact 5/5。
- [x] 兼容修复：`transactions/sync` 顺序重放统一 200；B+MAP+AIP 图片保留头像兼容路由，身份头像流程不回归。
- [x] 排查 `/transactions/sync` 422 `IDENTITY_MISMATCH`：测试钱包账户 2 的 BAP 密钥序已到 seq4，而 `bap_user` 只记录 seq1；按序补同步 `0aa1d81b` → `8106263c` → `ce76f9`，原请求重放 200，key-history 与钱包 seq4 对齐。
- [x] Identity 轮换门禁：Review 与授权前比对钱包当前签名地址与后端 key-history current；不一致时提示 `rotationKeyMismatch` 并阻止签名。
- [x] Identity 同步失败态：4xx 不再把已签名轮换降级为 FAILED，保留 OUTCOME_UNKNOWN 与原 TxID/rawTx，恢复只重试原交易；前端提交 `d38b1f1`。

### What's In Progress

- [ ] 胡先生按 `visual-review-artifact-bap-20261217-185000.html` 验收原型。
- [ ] 人工复核方案、契约、核心认知措辞与实现（真实 HTTP E2E 已完成）。
- [ ] 真实 PostgreSQL 内容同步并发/崩溃窗口集成验证（可选）。

### What's Next

1. 胡先生验收 `artifact-bap-prototype` 对照页。
2. 原型验收后启动 `artifact-bap-backend`；再依次 frontend、e2e。
3. 上一轮 Content/Identity 任务保留待人工复核，不与本轮并行。

## Blockers / Risks

- [ ] 内容投影行与幂等记录不跨表事务（PG 重复键中止事务已实验确认）；崩溃窗口与真实并发未做集成验证。
- [ ] `transactions/sync` 内容路由改为 422 `CONTENT_SYNC_REQUIRED` 属破坏性契约变更，外部调用方需迁移到 `/contents/sync`。
- [ ] 读取侧 202（历史未归属行、关系 incomplete）保持原语义，本轮未调整。
- [ ] 幂等记录保留期与清理策略沿用 Artifact 待确认项。

## Decisions Made

- **A 案入口**：新增 `POST /api/v1/contents/sync`（`F-API-10`），`transactions/sync` 不再承接内容。
- **txid 单键**：`txid` 由服务端从 `rawTx` 派生；requestHash=`SHA-256(bapId)`；operation=`CONTENT_SYNC`；同 txid 换 bapId 409。
- **成功统一 200**：删除内容写侧 201/202；未归属返回 422 `IDENTITY_UNATTRIBUTED` 且不落库。
- **前端草稿态**：只保留草稿工作区、Review 快照与一次提交锁；删除 Operation/Journal、恢复与阶段机。
- **结果页保留**：改为 `/content/operations/{txid}` 只读回执，按读取结果展示，不提供恢复。
- **失败边界**：同步失败直接报错并保留草稿；重新发布会生成新交易，本轮不保证同 TxID 重试。
- **幂等记录后置**：内容投影以 `tx_id` 主键幂等，幂等记录成功后再登记，作为回放缓存；不采用 Artifact 的同事务 record-at-end。

## Files Modified This Session

- 原型：`artifact-model.js`、`artifact-transfer.jsx`、`artifact-operations.jsx`、`artifact-detail.jsx`、`artifact-components.jsx`、`artifact-compose.jsx`、`artifact.jsx`、`artifact.css`、`copy.js`、`check-artifact.cjs`、`check-copy.cjs`、版本与构建产物；方案页 `design-proposal-artifact-bap-20261217-183000.html`、对照页 `visual-review-artifact-bap-20261217-185000.html`、证据 `evidence/artifact-bap-prototype-20261217/`。
- 后端：`content/web/ContentSyncController.java`、`content/app/dto/ContentSyncDtos.java`、`transaction/TransactionSyncApi.java`、`identity/domain/AvatarProtocol.java`、`OpenApiConfig.java`、`ContentController.java`、相关测试。
- 前端：`lib/content/{api,publish,copy}.ts`、`app/content-state.tsx`、`app/content-app.tsx`、`app/content/[[...screen]]/page.tsx`、`app/content/_components/{ContentPublicationScreen,ContentReviewScreen,ContentWorkbench}.tsx`、`app/api/[...path]/route.ts`、相关测试。
- Identity 轮换：`app/identity/_components/IdentitySecurityScreen.tsx`、`lib/identity/rotation.ts`、`lib/domain/copy.ts`、`tests/identity-rotation.test.mts`、`tests/identity-security-r22.test.tsx`。
- E2E：`frontend/ownword-e2e` 的 schema、seed、内容/Artifact 页面断言与 Postgres 端口配置。
- 设计：`backend/content/改造方案-Content统一幂等-20261217-132934.md`、`contracts/content/Contracts-Content-v0.2.0-20261217.md`、`frontend/content/实现设计-Content-v0.2.0-20261217.md`、`domain/content/核心认知-Content.md`、旧实现设计增量说明与索引。
- Harness：`feature_list.json`、`progress.md`、`session-handoff.md`、`AGENTS.md`。

## Evidence of Completion

- [x] 原型基线：`./init.sh baseline` exit 0；后端 9/54/484 run，前端 typecheck/lint/499 tests 通过。
- [x] 原型交付：`cafdbfd / v1.0.0-r7`；`./init.sh prototype` build/check exit 0；146 模型断言、13 Artifact 模型组、1011 双语 key 通过。
- [x] Harness 验证记录：`evidence/artifact-bap-prototype-20261217-185700.md`。
- [x] 浏览器证据：CREATE、BIND、TRANSFER、接收 BAP 库存、BAP_ADDRESS_UNAVAILABLE、BAP_SIGNATURE_REQUIRED、390×844 无横向溢出；详见原型证据目录。
- [x] 后端：`metanet4j-component-idempotency` 9 run/0 fail；`metanet4j-store-sql` 54/0；`metanet4j-ownword` 484/0/1；BUILD SUCCESS。
- [x] 后端 Checkstyle：0 violations。
- [x] 前端：`npm run typecheck` exit 0；`npm run lint` exit 0（2 条既有 warning）。
- [x] 前端：`npm test` 496 run / 477 pass / 0 fail / 19 skip（live 内容测试 3 条跳过）。
- [x] 定向：`ContentSyncControllerTest` 11/0；`TransactionSyncApiTest` 12/0；`OpenApiContractTest` 1/0（23 条路由）；`ArchitectureRulesTest` 25/0。
- [ ] 人工复核：待胡先生。
- [x] 真实 HTTP：`OWNWORD_API_TEST_URL=http://127.0.0.1:8080 npm test` → 496/496 pass、0 skip。
- [x] test-gate：`OWNWORD_API_TEST_URL=http://127.0.0.1:8080 npm run verify:test-gate` → 496/496、0 skip，通过。
- [x] E2E：`npm run e2e:reset` + `npx playwright test` → 47/47 pass；`tests/content` → 5/5 pass。
- [x] 前端（轮换门禁）：typecheck exit 0；lint exit 0（2 条既有 warning）；`npm test` 499 run / 480 pass / 0 fail / 19 skip；定向 rotation+security 27/27。
- [x] 实机门禁：隔离预览 5091（e2e 后端，钱包领先）点击轮换停留 security 并提示密钥不一致；5092（bap_user，钱包与后端一致）进入 Review，未签名。
- [x] 数据修复：`/identities/2aHV…` currentAddress `125tuz…`，key-history 4 条；原 curl 重放 200。
- [x] E2E 全量（新 build `IxuMT…`）：`e2e:ci` → 47/47 pass、0 fail、0 skip，3.7m；security rotation 2/2（取消保留、实际轮换）通过；跑完已把手动栈钱包还原到 seq4 并对齐 `bap_user`。
- [ ] 真实 PG 并发/崩溃窗口：未执行。

## Notes for Next Session

- `artifact-bap-prototype` 已提交 `cafdbfd / v1.0.0-r7`，等待胡先生按对照页验收；不要按旧 `10201c5 / v1.0.0-r6` 实现前端。
- 任务 harness 不复制代码；修改代码先 `cd` 到对应管理器工作副本。
- 先读 `AGENTS.md` 与两份方案/契约，再动代码。
- 内容写侧只走 `/contents/sync`；`transactions/sync` 只用于身份与头像。
- 不把 live 测试跳过写成通过；真实 E2E 证据单独记录。
- 手动栈（3000 → 8080/bap_user）与 E2E 栈（5090 → 18181/ownword_e2e）共用钱包账户 2；跑 E2E 前先 `npm run e2e:reset`，否则钱包密钥序会领先 e2e 库。
