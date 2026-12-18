# Frontend / Artifact v0.2.0（v1.0-refactor 增量）

> 状态取代（2026-12-18）：本文的 Review 快照、草稿与未决/恢复分支已由[Review 与本地状态改造说明](改造说明-Review无快照-20261218-170000.md)取代；sync 按 txid 与结果页仍适用。
> 状态：**实现设计增量**（2026-12-17）。仅替换 [v0.1.0 实现设计](实现设计-Artifact-v0.1.0-20261205-145354.md) 中
> Artifact 写侧（Review、sync、结果页、状态与错误映射）；读侧详情、库存、查找、内容读取与原型依据不变。
> 接口形状以 [Contracts v0.2.0](../../contracts/artifact/Contracts-Artifact-v0.2.0-20261217.md) 为准。

## 1. 写侧路由

| 路由 | 说明 |
| --- | --- |
| `/artifacts/new` | 草稿与内容选择，不变 |
| `/artifacts/new/review` | Review 快照；不再生成 `operationId` |
| `/artifacts/operations/{txid}` | 结果页；路径参数为 64 位小写十六进制 txid |

- 删除 `operations/{operationId}` 的 UUID 约束与未决恢复入口。
- 结果页只展示成功回执：`txid`、`kind`、`bapId`、`inscriptionId`、`observedAt`、详情入口。
- 失败只展示后端 `error.code` 与一句说明，不做阶段机、不显示待核实/部分成功。

## 2. 端口与 API

`ArtifactOperationPort`（`lib/artifact/api.ts`）：

- `POST /api/v1/artifact-operations/sync`
  - 请求：`{ kind, bapId, rawTx, inscriptionId?, origin?, outpoint? }`。
  - 不发送 `operationId`、`txid`、`Idempotency-Key`。
  - 200 返回 `{ txid, kind, bapId, inscriptionId, origin, observedAt }`；没有 201/202。
- `GET /api/v1/artifact-operations/{txid}`
  - 64 位小写十六进制校验；200 回执、400、404、503。
- 删除 `GET /api/v1/artifact-operations?bapId=` 与 `readUnresolvedArtifactOperations`。

## 3. 执行与状态

- Review 快照只保留本地有效性字段（`draftId`、`epoch`、内容/名称/图片摘要、保存代数）；不生成或校验 `operationId`。
- 创建与绑定：
  1. 钱包签名/广播；
  2. sync 成功 200；
  3. 用响应 `txid` 跳 `/artifacts/operations/{txid}` 或刷新详情；
  4. 失败保留材料，用户返回修改并重新 Review；不自动换键重试。
- 单次提交锁只防双击；不再有 pending、未决操作、恢复卡或本地 Journal。
- 资格判定删除 `unresolvedOperation` 字段与 `UNRESOLVED_OPERATION` 原因；仍保留 Origin/ownership/双向唯一。
- 代理白名单只放行 `artifact-operations/sync`（POST）与 `artifact-operations/{64hex}`（GET）；列表与 `?bapId=` 返回 404。

## 4. 错误映射

| 状态 | 错误码 | 页面 |
| --- | --- | --- |
| 400 | `INVALID_REQUEST`/`INVALID_IDENTIFIER` | 请求不可修正提示，保留草稿 |
| 409 | `ARTIFACT_OPERATION_CONFLICT`/`ARTIFACT_BINDING_CONFLICT` | 冲突提示，不自动重试 |
| 413 | `REQUEST_TOO_LARGE` | 内容过大 |
| 422 | `ARTIFACT_PROTOCOL_INVALID`/`ARTIFACT_SIGNATURE_INVALID`/`ARTIFACT_ELIGIBILITY_FAILED`/`ARTIFACT_OPERATION_UNSUPPORTED` | 按错误码一句说明 |
| 404 | `ARTIFACT_OPERATION_NOT_FOUND` | 结果页不存在；不提供恢复 |
| 502 | `UPSTREAM_UNAVAILABLE` | 可重试 |
| 503 | `STORAGE_UNAVAILABLE` | 可重试 |

202 不再属于 Artifact 写侧；编号/观测接口的 202 语义仍按 v0.1.0。

## 5. 验收

| 检查 | 期望 |
| --- | --- |
| sync 请求 | 无 operationId/txid/Idempotency-Key；body 键集精确 |
| 成功 | 200，按响应 txid 跳结果页；刷新仍可读 |
| 同 txid 重放 | 200，body 与首次一致；不重复写 |
| 同 txid 换内容 | 409 |
| 422/400/413 | 显示错误码；保留草稿与 Review 材料 |
| 结果页 | 只读回执；404 不恢复 |
| 状态 | 无未决列表、恢复卡、阶段机 |
| 验证 | `typecheck`、`lint`、`test` 通过；真实 E2E 另行执行 |

## 6. 未变更

详情、库存、按编号查找、观测、内容读取、钱包边界、原型结构与读侧路由仍按 v0.1.0。
