# Frontend / Content v0.2.0（v1.0-refactor 增量）

> 状态：**实现设计增量**（2026-12-17）。仅替换 [v0.1.0 实现设计](实现设计-Content-v0.1.0-20261203-1315.md) 中
> 写侧路由、API 端口、发布执行、结果页、Journal/恢复与写侧验收；草稿工作区、编辑器、Review 快照、
> 修订检查、阅读页与版本历史仍按 v0.1.0。接口形状以 [Contracts v0.2.0](../../contracts/content/Contracts-Content-v0.2.0-20261217.md) 为准。

## 1. 路由

| 路由 | 说明 |
| --- | --- |
| `/content` | 工作台；草稿/已发布列表，不显示未决操作与恢复卡 |
| `/content/drafts/{draftId}` | 编辑草稿，不变 |
| `/content/drafts/{draftId}/review` | Review 快照；不再生成 `operationId` |
| `/content/revisions/{txid}` | 修订版本历史，不变 |
| `/content/operations/{txid}` | 发布结果页；路径参数为 64 位小写十六进制 txid |

- 删除 `/content/operations/{operationId}` 的 UUID 约束与未决恢复入口。
- 结果页只展示成功回执，刷新后按 txid 重新读取。

## 2. 端口与 API

`lib/content/api.ts`：

- `syncContent(bapId, rawTx, base?)`
  - `POST /api/v1/contents/sync`，请求体恰好 `{ bapId, rawTx }`。
  - 不发送 `operationId`、`txid`、`Idempotency-Key`。
  - 200 返回 `{ txid, kind, bapId, observedAt }`；其他状态按 `error.code` 抛 `ServiceError`。
- `readContent(txid, base?)`
  - 结果页读取 `GET /api/v1/contents/{txid}`；404 显示不可读，不触发恢复。
- `isDraftId(value)` 只用于本地草稿 UUID 守卫；发布操作不再使用 UUID。

`lib/content/publish.ts`：

- `publishContent(wallet, review, { base, epoch, currentEpoch })`：
  1. 校验 Review 冻结文本、epoch、正文大小、修订未变化；
  2. 读取身份与修订结论；
  3. 钱包 `prepareTransaction`（AIP 签名）；
  4. 本地校验已签输出与最终交易；
  5. 钱包 `broadcastTransaction`，必须 `accepted`；
  6. `POST /contents/sync`，校验响应 `txid`/`bapId`；
  7. 返回 `{ txid, bapId }`。
- 失败直接抛错，不返回 Operation，不写 Journal，不保存 rawTx。
- 删除 `ContentPublishPhase`、`contentPublicationPhase`、`contentPublicationPrimaryAction`、
  `retryPublishedSync`、`syncRecoveredContent`、`recoverContent`、`continueContent`、`abandonContent`。

## 3. 本地状态

- 只保留 `DraftWorkspace`：草稿 IndexedDB、保存代数、脏检查、多标签写锁、导入与恢复草稿。
- `ReviewSnapshot` 保留 `draftId`、正文、作者、epoch、基线、保存代数与修订检查；不生成或校验 `operationId`。
- 单次提交锁只防双击；`busy` 结束即释放。
- 删除 `app/content-state.tsx` 中的 Journal 读取、`recordOperation`、`recover/continue/abandon`。

## 4. 发布流程

```text
Review（草稿保存成功、未变化、修订结论通过）
  → publishContent：身份/修订检查 → 钱包签名 → 钱包广播
  → POST /api/v1/contents/sync（bapId + rawTx）
  → 200：清理仍与 Review 一致的草稿 → /content/operations/{txid}
  → 4xx/5xx：显示错误码说明，保留草稿与 Review，可重新发布
```

- 成功清理沿用 `removePublished` 的并发/脏检查；期间被编辑的草稿保留。
- 失败不自动换键重试；重新发布会产生新交易，这是本轮已接受边界。

## 5. 结果页

`ContentReceiptView`（`ContentPublicationScreen`）：

- loading：`ProgressCircle` + 读取文案。
- ready：`publish-published`、回执说明、标题、TxID、BAP ID、首版/修订、记录时间、签名状态、网络状态、`/read/{txid}` 与链上交易入口。
- missing：只提示不可读并返回工作台；不提供 pending/unknown/部分成功/恢复。
- error：按 `contentError` 显示错误码文案。
- 不读取 Operation、Journal 或本地缓存；刷新等价于重新 `GET /contents/{txid}`。

## 6. 失败与错误映射

| 状态/错误码 | 页面 |
| --- | --- |
| `REVIEW_EXPIRED` | Review 失效，返回编辑 |
| `CONTENT_TOO_LARGE` | 正文超限 |
| `REVISION_UNCHANGED` | 无变化，不产生新版本 |
| `REVISION_CONFLICT`/`REVISION_UNVERIFIED`/`REVISION_CHECK_FAILED` | 冲突说明 + 查看最新/版本历史 |
| `IDENTITY_UNATTRIBUTED`/`UNATTRIBUTED` | 未归属说明，保留草稿 |
| `OPERATION_CONFLICT`/`CONTENT_SYNC_REQUIRED` | 请求或归属冲突说明 |
| `ACCOUNT_CHANGED` | 重新连接原作者 |
| `USER_REJECTED`/`BROADCAST_REJECTED` | 钱包取消/拒绝说明，草稿保留 |
| `SERVICE_UNAVAILABLE`/`STORAGE_UNAVAILABLE` | 可重试说明 |
| 其他 | `publicationFailure` 通用说明 |

- 不显示阶段机、待核实、部分成功或“查询原操作”。

## 7. 删除项

- `lib/domain/journal.ts` 在内容路径的使用；`Operation` 的内容发布用途。
- `ContentPublicationScreen` 的 `ContentPublicationView`、阶段分支与恢复/继续/放弃入口；替换为只读回执。
- `ContentWorkbench` 的 `pendingOperation`/`onResumeOperation` 与未决恢复卡。
- `ContentReviewScreen` 的 `canResume`/`onResume`。
- `/content/operations/{operationId}` 路由、`isOperationId` 与发布结果相关 copy。
- 发布写侧重试、Journal 幂等与恢复相关测试。

## 8. 验收

| 检查 | 期望 |
| --- | --- |
| 请求形状 | 只含 `bapId`、`rawTx`；无 Idempotency-Key |
| 成功 | 200 后进入结果页；草稿清理；刷新回执可读 |
| 失败 | 显示错误码；草稿与 Review 保留；无恢复入口 |
| 结果页 | 只读回执；不存在只提示不可读 |
| 状态 | 无 Operation/Journal、未决卡、阶段机 |
| 验证 | `typecheck`、`lint`、`test` 实际执行通过 |

## 9. 未变更

草稿 IndexedDB、编辑器/预览、导入、多标签写锁、Review 快照、修订检查、阅读页、版本历史、门禁与 S2 视觉仍按 v0.1.0。
