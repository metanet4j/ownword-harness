# Session Handoff

## Current Objective

- Goal：按 Artifact 统一幂等模式改造 Content —— 新增 `POST /api/v1/contents/sync` 与 `CONTENT_SYNC` 幂等记录，成功统一 200、未归属 422；`transactions/sync` 只保留身份/头像；前端发布只维护草稿，结果页按 txid 只读。
- Current status：实现、真实 HTTP 与全量 E2E 已完成，待人工复核。
- Branch / commit：backend `feature/v1.0-refactor @ 2a0f01e`；frontend `feature/v1.0-refactor @ e690ecc`；prototype `codex/prototype-v0.1.0 @ 10201c5`（不改）。
- Task harness：`_task/develop-spaces/v1.0-refactor`；代码工作副本在三个管理器目录。

## Completed This Session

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
- [x] 文档：Contracts-Content v0.2.0、Frontend Content v0.2.0 增量、核心认知写侧 200/4xx、旧实现设计增量说明、索引。
- [x] 代码提交：backend `2a0f01e`、frontend `e690ecc`、E2E `78ab4d1`。

## Verification Evidence

| Check | Command | Result | Notes |
|---|---|---|---|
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
| Content E2E | `npx playwright test tests/content` | 5 / 5 pass | 发布→阅读、取消保留草稿、读者/历史/分享 |
| Content sync controller | `-Dtest=ContentSyncControllerTest` | 11 / 0 | 200、重放、409、422、503、请求形态 |
| Transaction sync | `-Dtest=TransactionSyncApiTest` | 11 / 0 | 内容路由 422，身份 200/201/202 |
| OpenAPI | `-Dtest=OpenApiContractTest` | 1 / 0 | 23 条路由 |

## Files Changed

- 后端：`content/web/ContentSyncController.java`、`content/app/dto/ContentSyncDtos.java`、`transaction/TransactionSyncApi.java`、`identity/domain/AvatarProtocol.java`、`common/api/OpenApiConfig.java`、`content/web/ContentController.java`、`TransactionSyncApiTest`、`ContentSyncControllerTest`、`OpenApiContractTest`。
- 前端：`lib/content/{api,publish,copy}.ts`、`app/content-state.tsx`、`app/content-app.tsx`、`app/content/[[...screen]]/page.tsx`、`app/content/_components/{ContentPublicationScreen,ContentReviewScreen,ContentWorkbench}.tsx`、`app/api/[...path]/route.ts`、内容测试。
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

## Next Session Startup

1. Read `AGENTS.md`.
2. Read `feature_list.json` and `progress.md`.
3. Review this handoff.
4. Run `./init.sh` or the documented verification command before editing.

## Recommended Next Step

- 人工复核方案、契约、核心认知措辞与实现；随后启动后端+前端执行真实 HTTP E2E（发布/重放/409/422/结果页刷新），可选补 PG 并发/回滚集成验证。
