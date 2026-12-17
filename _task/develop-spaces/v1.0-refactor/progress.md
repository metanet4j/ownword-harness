# Session Progress Log

## Current State

**Last Updated:** 2026-12-17 15:00
**Active Feature:** content-unified-idempotency - Content 统一幂等与前端草稿态收敛
**Status:** needs-review（实现、真实 HTTP 与全量 E2E 已完成，待人工复核）

## Status

### What's Done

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

### What's In Progress

- [ ] 人工复核方案、契约、核心认知措辞与实现（真实 HTTP E2E 已完成）。
- [ ] 真实 PostgreSQL 内容同步并发/崩溃窗口集成验证（可选）。

### What's Next

1. 人工复核本次交付与 [Contracts-Content v0.2.0](../../system-design/spec/contracts/content/Contracts-Content-v0.2.0-20261217.md)。
2. 复核 E2E 证据与结果页文案/视觉；如需留档，补充截图与运行日志。
3. 可选：在 `bap_user` 补内容同步 + 幂等记录并发 DuplicateKey 与崩溃窗口集成验证。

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

- 后端：`content/web/ContentSyncController.java`、`content/app/dto/ContentSyncDtos.java`、`transaction/TransactionSyncApi.java`、`identity/domain/AvatarProtocol.java`、`OpenApiConfig.java`、`ContentController.java`、相关测试。
- 前端：`lib/content/{api,publish,copy}.ts`、`app/content-state.tsx`、`app/content-app.tsx`、`app/content/[[...screen]]/page.tsx`、`app/content/_components/{ContentPublicationScreen,ContentReviewScreen,ContentWorkbench}.tsx`、`app/api/[...path]/route.ts`、相关测试。
- E2E：`frontend/ownword-e2e` 的 schema、seed、内容/Artifact 页面断言与 Postgres 端口配置。
- 设计：`backend/content/改造方案-Content统一幂等-20261217-132934.md`、`contracts/content/Contracts-Content-v0.2.0-20261217.md`、`frontend/content/实现设计-Content-v0.2.0-20261217.md`、`domain/content/核心认知-Content.md`、旧实现设计增量说明与索引。
- Harness：`feature_list.json`、`progress.md`、`session-handoff.md`、`AGENTS.md`。

## Evidence of Completion

- [x] 后端：`metanet4j-component-idempotency` 9 run/0 fail；`metanet4j-store-sql` 54/0；`metanet4j-ownword` 484/0/1；BUILD SUCCESS。
- [x] 后端 Checkstyle：0 violations。
- [x] 前端：`npm run typecheck` exit 0；`npm run lint` exit 0（2 条既有 warning）。
- [x] 前端：`npm test` 496 run / 477 pass / 0 fail / 19 skip（live 内容测试 3 条跳过）。
- [x] 定向：`ContentSyncControllerTest` 11/0；`TransactionSyncApiTest` 12/0；`OpenApiContractTest` 1/0（23 条路由）；`ArchitectureRulesTest` 25/0。
- [ ] 人工复核：待胡先生。
- [x] 真实 HTTP：`OWNWORD_API_TEST_URL=http://127.0.0.1:8080 npm test` → 496/496 pass、0 skip。
- [x] test-gate：`OWNWORD_API_TEST_URL=http://127.0.0.1:8080 npm run verify:test-gate` → 496/496、0 skip，通过。
- [x] E2E：`npm run e2e:reset` + `npx playwright test` → 47/47 pass；`tests/content` → 5/5 pass。
- [ ] 真实 PG 并发/崩溃窗口：未执行。

## Notes for Next Session

- 任务 harness 不复制代码；修改代码先 `cd` 到对应管理器工作副本。
- 先读 `AGENTS.md` 与两份方案/契约，再动代码。
- 内容写侧只走 `/contents/sync`；`transactions/sync` 只用于身份与头像。
- 不把 live 测试跳过写成通过；真实 E2E 证据单独记录。
