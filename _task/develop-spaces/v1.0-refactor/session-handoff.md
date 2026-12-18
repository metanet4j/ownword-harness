# Session Handoff

## Review 无快照改造（2026-12-18）

- 文档已完成，按模块目录：ADR、共有核心认知、Artifact/Identity/Content/Relationship/Wallet。
- `feature_list.json` 已建 7 个顺序任务：docs → artifact → identity → content → relationship → wallet → e2e；当前 activeFeature 为 `review-stateless-docs`（needs-review）。
- 文档评审已通过；代码未开始，等待胡先生确认后进入 Artifact 代码任务。

## Current Objective

- Goal：Artifact BAP 归属与转移，按顺序完成原型 → 完整后端 → 前端实现 → 真实前后端 E2E。
- Current status：`artifact-bap-prototype` 已实现、验证并提交 `cafdbfd / v1.0.0-r7`，状态 `needs-review`；后端/前端/E2E 未启动。
- Branch / commit：backend `feature/v1.0-refactor @ 87e29ee`；frontend `feature/v1.0-refactor @ 202caea`；prototype `codex/prototype-v0.1.0 @ cafdbfd`；E2E `main @ 666a23e`。
- Task harness：`_task/develop-spaces/v1.0-refactor`；方案 `_task/system-design/spec/backend/artifact/改造方案-Artifact-BAP转移与归属-20261217-171608.md`；Contracts v0.3.0 draft。

### Queue（不并行）

1. `artifact-bap-prototype`：原型交互/文案，`./init.sh prototype`。
2. `artifact-bap-backend`：Contracts、DDL、transfer sync、BAP 签名、地址接口、BIND/Current，`./init.sh backend`。
3. `artifact-bap-frontend`：创建/BIND/转移/结果页，`./init.sh frontend`。
4. `artifact-bap-e2e`：真实 HTTP + 浏览器，`./init.sh e2e`。

## Completed This Session

- [x] `artifact-bap-prototype`：Artifact 归属改为 `ownerBapId`；CREATE 初始 owner 且不自动 BIND；BIND 只 Current；BAP-to-BAP 转移、解析 BAP Artifact 地址、双签名 Review、交易接受即生效、旧 Current 失效；详情/库存展示 ownerBapId/outpoint/Current；补齐错误态与 en/zh copy。
- [x] 原型提交 `cafdbfd / v1.0.0-r7`；方案页 `design-proposal-artifact-bap-20261217-183000.html`，对照页 `visual-review-artifact-bap-20261217-185000.html`，证据 `evidence/artifact-bap-prototype-20261217/`。
- [x] 交付 Content 统一幂等改造方案（A 案：专用 `/contents/sync`）。
- [x] 后端新增 `ContentSyncController`（`F-API-10`）：`bapId`+`rawTx`、服务端派生 txid、`CONTENT_SYNC` 幂等、200/4xx、未归属 422、重放原响应；幂等记录在业务写入成功后登记。
- [x] 后端 `transactions/sync` 删除内容写入；内容路由 422 `CONTENT_SYNC_REQUIRED`；身份/头像行为不变。
- [x] 后端测试与 Checkstyle：idempotency 9/0、store-sql 54/0、ownword 483/0/1；0 violations。
- [x] 前端发布改为单次提交与草稿态；删除 Operation/Journal、恢复/继续/放弃、阶段机与 operationId 路由。
- [x] 发布结果页保留并改为 `/content/operations/{txid}` 只读回执。
- [x] 前端 typecheck/lint/test：496 run / 477 pass / 0 fail / 19 skip。
- [x] 真实 HTTP：8080 全量 496/496 pass、0 fail、0 skip；内容发布/修订、身份与头像回归通过。
- [x] E2E 独立栈（2026-12-17 复跑）：当前 backend/frontend 产物 `e2e:ci` 47/47 pass、0 fail、0 skip；Content 5/5、Artifact 5/5。
- [x] 兼容修复：`transactions/sync` 顺序重放统一 200；B+MAP+AIP 图片保留头像兼容路由。
- [x] 排查 `/transactions/sync` 422 `IDENTITY_MISMATCH`：共享钱包账户 2 的 BAP 密钥序已到 seq4，`bap_user` 只记录 seq1；按序补同步 `0aa1d81b` → `8106263c` → `ce76f9`，原请求重放 200，key-history 与钱包 seq4 对齐。
- [x] Identity 轮换门禁：Review 与授权前读取 key-history 当前地址，与钱包当前签名地址比对；不一致时提示 `rotationKeyMismatch` 并阻止签名。
- [x] Identity 同步失败态：4xx 不再把已签名轮换降级为 FAILED，保留 OUTCOME_UNKNOWN 与原 TxID/rawTx，恢复只重试原交易。
- [x] E2E 新 build 复跑：`e2e:ci` 47/47 pass、0 fail、0 skip，3.7m；security rotation 2/2 通过；跑完还原手动栈钱包 seq4。
- [x] 文档：Contracts-Content v0.2.0、Frontend Content v0.2.0 增量、核心认知写侧 200/4xx、旧实现设计增量说明、索引。
- [x] 代码提交：backend `2a0f01e`、frontend `e690ecc` + `d38b1f1`、E2E `78ab4d1`。

## Verification Evidence

| Check | Command | Result | Notes |
|---|---|---|---|
| Prototype baseline | `./init.sh baseline` | exit 0 | backend 9/54/484 run；frontend typecheck/lint/499 tests |
| Prototype build/check | `SWC_NATIVE_BINDING_CACHE=... SWC_NATIVE_BINDING_CACHE_SKIP_SECURITY_CHECK=1 ./init.sh prototype` | exit 0 | 146 model assertions；13 Artifact groups；1011 copy keys |
| Prototype browser | agent-browser CREATE/BIND/TRANSFER/errors/mobile | passed | 1440×1000 screenshots；390×844 no horizontal overflow |
| Backend idempotency | `mvn -pl metanet4j-component-idempotency,metanet4j-store-sql,metanet4j-ownword clean test -DexcludedGroups=integration,external` | 9 run / 0 fail | |
| Backend store-sql | 同上 | 54 run / 0 fail | |
| Backend ownword | 同上 | 482 run / 0 fail / 1 skip | BUILD SUCCESS |
| Backend Checkstyle | `mvn ... verify -DskipTests` | 0 violations | |
| Frontend typecheck | `npm run typecheck` | exit 0 | |
| Frontend lint | `npm run lint` | exit 0 | 2 条既有 warning |
| Frontend tests | `npm test` | 496 run / 477 pass / 0 fail / 19 skip | live 内容测试 3 条跳过 |
| Live HTTP | `OWNWORD_API_TEST_URL=http://127.0.0.1:8080 npm test` | 496 / 496 pass / 0 skip | 2026-12-17 复跑，8080 真实后端 |
| test-gate | `OWNWORD_API_TEST_URL=http://127.0.0.1:8080 npm run verify:test-gate` | 496 / 496 pass / 0 skip | 结果通过 |
| Playwright | `OWNWORD_BACKEND_JAR=.../refactor-v1.0/...jar OWNWORD_WEB_DIR=.../refactor-v1.0/ownword-web E2E_POSTGRES_PORT=55435 npm run e2e:ci` | 47 / 47 pass / 0 fail / 0 skip | 当前产物，2.6m |
| E2E after guard | 同上，新 build `IxuMT…` | 47 / 47 pass / 0 fail / 0 skip | 3.7m；security rotation 2/2（取消保留、实际轮换） |
| Content E2E | `npx playwright test tests/content` | 5 / 5 pass | 发布→阅读、取消保留草稿、读者/历史/分享 |
| Content sync controller | `-Dtest=ContentSyncControllerTest` | 11 / 0 | 200、重放、409、422、503、请求形态 |
| Transaction sync | `-Dtest=TransactionSyncApiTest` | 11 / 0 | 内容路由 422，身份 200/201/202 |
| OpenAPI | `-Dtest=OpenApiContractTest` | 1 / 0 | 23 条路由 |
| Frontend rotation | `node --import tsx --test --test-isolation=none --test-concurrency=1 tests/identity-rotation.test.mts tests/identity-security-r22.test.tsx` | 27 / 27 pass | 4xx 保持 unknown、signer 门禁、view 文案 |
| Frontend full | `npm test` | 499 run / 480 pass / 0 fail / 19 skip | 2026-12-17 复跑 |
| Guard live | 隔离预览 5091（18181，钱包领先）/ 5092（8080，已对齐） | 不一致停留 security + 提示；一致进入 Review | 未点击 Authorize，无新交易 |
| Data repair | 按序 POST `0aa1d81b`、`8106263c`、`ce76f9` | 3 × 201；原 curl 重放 200 | `bap_user` current=125tuz… |

## Files Changed

- 原型：`artifact-model.js`、`artifact-transfer.jsx`、`artifact-operations.jsx`、`artifact-detail.jsx`、`artifact-components.jsx`、`artifact-compose.jsx`、`artifact.jsx`、`artifact.css`、`copy.js`、Artifact/copy 检查、版本与构建产物、方案页、对照页、截图证据。
- 后端：`content/web/ContentSyncController.java`、`content/app/dto/ContentSyncDtos.java`、`transaction/TransactionSyncApi.java`、`identity/domain/AvatarProtocol.java`、`common/api/OpenApiConfig.java`、`content/web/ContentController.java`、`TransactionSyncApiTest`、`ContentSyncControllerTest`、`OpenApiContractTest`。
- 前端：`lib/content/{api,publish,copy}.ts`、`app/content-state.tsx`、`app/content-app.tsx`、`app/content/[[...screen]]/page.tsx`、`app/content/_components/{ContentPublicationScreen,ContentReviewScreen,ContentWorkbench}.tsx`、`app/api/[...path]/route.ts`、内容测试。
- Identity 轮换：`app/identity/_components/IdentitySecurityScreen.tsx`、`lib/identity/rotation.ts`、`lib/domain/copy.ts`、`tests/identity-rotation.test.mts`、`tests/identity-security-r22.test.tsx`。
- 设计：`backend/content/改造方案-Content统一幂等-20261217-132934.md`、`contracts/content/Contracts-Content-v0.2.0-20261217.md`、`frontend/content/实现设计-Content-v0.2.0-20261217.md`、`domain/content/核心认知-Content.md`、旧实现设计头部增量说明、索引。
- Harness：`feature_list.json`、`progress.md`、`session-handoff.md`、`AGENTS.md`。
- E2E：`frontend/ownword-e2e` 的 schema、seed、内容/Artifact 页面断言与 Postgres 端口配置。

## Decisions Made

- A 案：新增专用 `POST /contents/sync`，`transactions/sync` 不再承接内容。
- txid 服务端派生；`CONTENT_SYNC` 幂等；requestHash=`SHA-256(bapId)`；同 txid 换 bapId 409。
- 内容成功统一 200；未归属 422 `IDENTITY_UNATTRIBUTED`；删除内容 201/202。
- 前端只维护草稿与一次提交；结果页按 txid 只读，不提供恢复。
- 同步失败后重新发布会生成新交易；本轮不保证同 TxID 重试。

## Blockers / Risks

- PG 重复键会中止当前事务（已最小实验确认），内容采用投影行主键幂等 + 幂等记录回放缓存；真实并发与崩溃窗口未做集成验证。
- `transactions/sync` 内容路由改为 422 属破坏性变更，外部调用方需迁移。
- 读取侧 202（历史未归属行、关系 incomplete）保持原语义。
- 幂等记录保留期与清理策略沿用 Artifact 待确认项。
- 手动栈（3000 → 8080/bap_user）与 E2E 栈（5090 → 18181/ownword_e2e）共用钱包账户 2；跑 E2E 前先 `npm run e2e:reset`，否则钱包密钥序会领先 e2e 库。
- 本次 E2E 跑完后钱包已还原为 seq4 并对齐 `bap_user`；e2e 库停在 seq3，下次 `e2e:reset` 会一起回到基线。
- `.next` 已用新 build 重建；3000 手动预览服务器仍是旧 build 的内存清单，静态 chunk 会 500，需重启该预览进程后才能加载门禁改动。
- 同步 4xx 永久保留原交易后，人工放弃/对账入口仍待产品决定。

## Next Session Startup

1. Read `AGENTS.md`.
2. Read `feature_list.json` and `progress.md`.
3. Review this handoff.
4. Run `./init.sh` or the documented verification command before editing.

## Recommended Next Step

- 胡先生按 `visual-review-artifact-bap-20261217-185000.html` 验收 `artifact-bap-prototype`；验收后再启动 `artifact-bap-backend`，前端对齐 `cafdbfd / v1.0.0-r7`。
