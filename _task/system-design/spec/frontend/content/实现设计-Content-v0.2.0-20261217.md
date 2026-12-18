# Frontend / Content v0.2.0（v1.0-refactor 增量）

> 状态：**实现设计增量**（2026-12-17；2026-12-18 按 Review 无快照裁决更新）。替换 [v0.1.0 实现设计](实现设计-Content-v0.1.0-20261203-1315.md) 中写侧路由、API 端口、发布执行、结果页、Review、草稿本地状态、修订预检与写侧验收；编辑器、阅读页与版本历史仍按 v0.1.0。
> 裁决与删除清单见[改造说明](改造说明-Review无快照-20261218-170000.md)；接口形状以 [Contracts v0.2.0](../../contracts/content/Contracts-Content-v0.2.0-20261217.md) 为准。

## 1. 路由

| 路由 | 说明 |
| --- | --- |
| `/content` | 工作台；当前 BAP 的草稿与后端已发布列表，不显示未决操作与恢复卡 |
| `/content/drafts/{draftId}` | 编辑草稿，保存/读取按 §3 |
| `/content/drafts/{draftId}/review` | Review 当前草稿；不冻结，不生成 `operationId` 或快照 |
| `/content/revisions/{txid}` | 读取一次被修订内容并创建修订草稿；不判定版本线 |
| `/content/operations/{txid}` | 发布结果只读回执；路径参数为 64 位小写十六进制 txid |

- 删除 `/content/operations/{operationId}` 的 UUID 约束与未决恢复入口。
- 结果页只展示成功回执，刷新后按 txid 重新读取。

## 2. 端口与 API

`lib/content/api.ts`：

- `syncContent(bapId, rawTx, base?)`
  - `POST /api/v1/contents/sync`，请求体恰好 `{ bapId, rawTx }`。
  - 不发送 `operationId`、`txid` 或 `Idempotency-Key`。
  - 200 返回 `{ txid, kind, bapId, observedAt }`；其他状态按 `error.code` 抛 `ServiceError`。
- `readContent(txid, base?)`
  - 结果页读取 `GET /api/v1/contents/{txid}`；404 显示不可读，不触发恢复。
- `isDraftId(value)` 只用于本地草稿 UUID 守卫。
- 删除 `RevisionCheck`、`readRevisionCheck`、`readRevisionState` 与 `revisionProblem`；版本线结论不再由前端计算。

`lib/content/publish.ts`：

- `publishContent(wallet, draft, { base, epoch, currentEpoch })`：
  1. 读取工作区当前草稿，校验正文非空、≤102400 UTF-8 字节、草稿作者等于当前会话 BAP；
  2. 读取身份并构造 AIP 载荷；
  3. 钱包 `prepareTransaction`；
  4. 本地校验已签输出与最终交易；
  5. 钱包 `broadcastTransaction`，必须 `accepted`；
  6. `POST /contents/sync`，校验响应 `txid`/`bapId`；
  7. 返回 `{ txid, bapId }`。
- `epoch`/`currentEpoch` 只用于调用方丢弃迟到响应，不参与 Review 是否有效的判断。
- 发布不再读取版本线，不判断 `current`/`stale`/`parallel`/`incomplete`；版本线冲突、无变化等由后端返回。
- 失败直接抛错，不返回 Operation，不写 Journal，不保存 rawTx。
- 删除 `ContentPublishPhase`、`contentPublicationPhase`、`contentPublicationPrimaryAction`、`retryPublishedSync`、`syncRecoveredContent`、`recoverContent`、`continueContent`、`abandonContent`。

## 3. 本地状态

- `DraftWorkspace` 只保留当前草稿、保存状态、一个内存脏标记与单次提交守卫；删除 `ReviewSnapshot`、`review`/`setReview`、写锁申请、检查结果缓存与恢复副本合并。
- `Draft` 保留 `id`、`authorBapId`、`markdown`、`updatedAt`、`baseTxid`、`baseMarkdown`，新增本地 `rootTxid`（修订草稿创建时写入，不可变）；删除 `savedRevision` 与 `recoveredFrom`。
- 保存：输入停止 800ms 后 `put` 当前草稿并更新 `updatedAt`，事务完成即成功；失败显示“保存失败”，保留内存正文。删除代数校验与 `DRAFT_CONFLICT`。
- 读取：按 `id` 读取并校验作者；工作台按作者索引读取。读取失败显示错误，不生成恢复副本。
- 发布成功后仅当当前草稿正文仍等于本次已发布正文时按 `id` 删除；正文已变化则保留草稿并提示未删除，避免覆盖另一标签页的未发布内容。删除失败只提示清理失败。
- 不再申请 `ownword-content-writer` Web Lock，其他标签不再只读；多标签最后一次保存生效，不支持跨标签同步。
- 单次提交锁只防双击；`busy` 结束即释放。
- 删除 `app/content-state.tsx` 中的 Journal 读取、`recordOperation`、`recover/continue/abandon` 与写锁编排。

## 4. 发布流程

```text
Review（当前草稿已落盘；最小校验）
  → publishContent：构造身份载荷 → 钱包签名 → 钱包广播
  → POST /api/v1/contents/sync（bapId + rawTx）
  → 200：若当前正文仍等于已发布正文，按 id 删除草稿 → /content/operations/{txid}
  → 非 200：显示错误码说明，保留草稿，停在当前页面
```

- 成功清理仅在当前正文仍等于已发布正文时按草稿 id 删除；不比较保存代数。
- 失败不自动换键重试，也不重试同一 TxID；重新发布会产生新交易，这是本轮已接受边界。
- 广播后同步失败时显示 TxID 与 Bitails 外链，并说明交易已广播、OwnWord 未收录；不显示“已发布”。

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
| 422 `REVISION_CONFLICT` | 已有更新版本；保留草稿；可查看最新版或以最新版新建草稿 |
| 本地判断或 422 `REVISION_UNCHANGED` | 内容没有变化；保留草稿 |
| 422 `INVALID_REVISION`/`IDENTITY_UNATTRIBUTED`/`SIGNATURE_INVALID`/`INVALID_PROTOCOL`/`INVALID_TRANSACTION` | 显示错误码说明与 TxID（如果已广播）；保留草稿 |
| 409 `OPERATION_CONFLICT` | 交易归属冲突；保留草稿 |
| 503 `STORAGE_UNAVAILABLE`、网络或超时 | 可重试说明与 TxID；保留草稿；重新发布生成新交易 |
| `CONTENT_TOO_LARGE`/`CONTENT_EMPTY` | 本地校验提示，不进入钱包 |
| `ACCOUNT_CHANGED` | 返回工作台并重新连接原作者 |
| `USER_REJECTED`/`BROADCAST_REJECTED` | 钱包取消或拒绝说明，草稿保留 |
| `DRAFT_STORAGE_UNAVAILABLE`/`DRAFT_READ_FAILED`/`DRAFT_WRITE_FAILED` | 本地存储错误，保留内存正文 |
| 其他 | `publicationFailure` 通用说明 |

- 删除 `REVIEW_EXPIRED`、`REVISION_UNVERIFIED`、`REVISION_CHECK_FAILED`。
- 不显示阶段机、待核实、部分成功或“查询原操作”。

## 7. 删除项

- `ReviewSnapshot`、Review 冻结与失效判断、`REVIEW_EXPIRED` 文案与页面。
- `RevisionCheck`、签名前版本线检查、进入修订草稿的重复检查。
- `lib/domain/journal.ts` 在内容路径的使用；`Operation` 的内容发布用途、`savedRevision`、`recoveredFrom`。
- `ContentPublicationScreen` 的阶段分支与恢复/继续/放弃入口；替换为只读回执。
- `ContentWorkbench` 的 `pendingOperation`/`onResumeOperation` 与未决恢复卡。
- `ContentReviewScreen` 的 `canResume`/`onResume` 与快照参数。
- `/content/operations/{operationId}` 路由、`isOperationId` 与失败恢复 copy。
- 多标签写锁、保存代数、草稿恢复副本；发布写侧重试、Journal 幂等与恢复相关测试。

## 8. 验收

本轮为设计级，未执行测试。实现后执行 `npm run typecheck`、`npm run lint`、`npm test`；真实 API 用例按 `OWNWORD_API_TEST_URL` 显式启用，未执行和跳过不写成通过。

| 检查 | 期望 |
| --- | --- |
| 请求形状 | 只含 `bapId`、`rawTx`；无 Idempotency-Key |
| Review | 展示当前草稿正文、当前操作 Identity 与完整可复制 BAP ID；修改草稿后重新进入显示新值；无快照与过期态 |
| 成功 | 200 后进入结果页；当前正文未变才按 id 删除草稿；刷新回执可读 |
| 失败 | 显示错误码；草稿保留；无恢复、继续或 unknown 入口 |
| 修订 | 发布前不发起版本线检查；422 冲突保留草稿并提供最新版 |
| 草稿 | 刷新可读；多标签最后一次保存生效；无代数冲突与恢复副本 |
| 结果页 | 只读回执；不存在只提示不可读 |
| 状态 | 无 Operation/Journal、未决卡、阶段机 |

## 9. 未变更

编辑器/预览、导入导出、离开守卫、正文与版本历史阅读、修订入口的读侧展示、门禁与 S2 视觉仍按 v0.1.0；草稿与 Review 以[改造说明](改造说明-Review无快照-20261218-170000.md)为准。
