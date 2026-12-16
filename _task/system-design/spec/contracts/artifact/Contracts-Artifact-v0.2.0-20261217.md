# Contracts / Artifact v0.2.0（v1.0-refactor 增量）

> 状态：**frozen v2**（2026-12-17）。仅替换 [v0.1.0 冻结稿](Contracts-Artifact-v0.1.0-20261205.md) 中
> `F-API-AR-04`、`F-API-AR-05`、`F-API-AR-08` 与 Artifact 写侧幂等；其余 API、信封、错误码、Binding v1
> 与数据契约仍以 v0.1.0 为准。两者冲突时，本文优先。

## 1. 变更摘要

| 项 | v0.1.0 | v0.2.0 |
| --- | --- | --- |
| 同步幂等键 | `operationId` + `Idempotency-Key` | `txid`，由服务端解码 `rawTx` 派生 |
| 请求 `txid` | 客户端传入 | 删除，服务端重算 |
| 成功状态 | 200/201/202 | 统一 200 |
| 操作台账 | `artifact_operation` | 删除；读侧从 `idempotency_record` 回放 |
| 结果查询 | `/artifact-operations/{operationId}` | `/artifact-operations/{txid}` |
| 未决列表 | `F-API-AR-08` | 删除 |
| `binding_id` | BIND operationId / 重建 v5 | 一律 `UUID v5(txid)` |

## 2. `F-API-AR-04` 操作同步

`POST /api/v1/artifact-operations/sync`

请求体键集恰好为：

```json
{
  "kind": "CREATE|BIND|REMOVE",
  "bapId": "...",
  "rawTx": "...",
  "inscriptionId": "...",
  "origin": "...",
  "outpoint": "..."
}
```

- `kind`、`bapId`、`rawTx` 必填；`inscriptionId` 在 BIND/REMOVE 必填；`origin`、`outpoint` 可选。
- 不带 `operationId`、`txid`、`Idempotency-Key`；`TRANSFER` 返回 422 `ARTIFACT_OPERATION_UNSUPPORTED`。
- `txid` 由服务端解码 `rawTx`（raw/EF/BEEF）后重算；请求里的 `rawTx` 与派生 txid 不再交叉校验。

成功 200：

```json
{
  "data": {
    "txid": "...",
    "kind": "CREATE",
    "bapId": "...",
    "inscriptionId": "...",
    "origin": null,
    "observedAt": "..."
  },
  "meta": { "scope": "mainnet", "coverage": "COMPLETE" }
}
```

- `txid`：64 位小写十六进制。
- `kind`：`CREATE`/`BIND`/`REMOVE`。
- `inscriptionId`：CREATE 为 `txid_vout`；BIND/REMOVE 为请求资产。
- `origin`：无 Origin 时为 `null`。
- `observedAt`：记录时点，RFC 3339 UTC。

状态码：

| 状态 | 错误码 | 说明 |
| --- | --- | --- |
| 400 | `INVALID_REQUEST` | 键集、类型、`kind`、`inscriptionId` 不合法 |
| 400 | `INVALID_IDENTIFIER` | `bapId`/`inscriptionId` 形态非法 |
| 409 | `ARTIFACT_OPERATION_CONFLICT` | 同 txid 但 operation/hash 不同 |
| 409 | `ARTIFACT_BINDING_CONFLICT` | `ACTIVE` 双向唯一冲突 |
| 413 | `REQUEST_TOO_LARGE` | 过滤器请求体超限 |
| 422 | `ARTIFACT_PROTOCOL_INVALID` | 协议、prevout 缺失、证据不成立 |
| 422 | `ARTIFACT_SIGNATURE_INVALID` | 签名确定不成立 |
| 422 | `ARTIFACT_ELIGIBILITY_FAILED` | Origin/ownership/唯一性不成立 |
| 422 | `ARTIFACT_OPERATION_UNSUPPORTED` | `TRANSFER` |
| 502 | `UPSTREAM_UNAVAILABLE` | 上游不可用 |
| 503 | `STORAGE_UNAVAILABLE` | 存储不可用 |

幂等：

- 首次成功：业务写入与 `idempotency_record` 同事务；记录 `operation=ARTIFACT_<kind>`、`request_hash`、`response_status=200`、`response_body`。
- 同 txid 再次提交：operation 与 hash 一致 → 回放原 200 body；不一致 → 409。
- 并发同 txid：唯一索引兜底，后到事务回滚后重读赢家。
- 409/422 不记录；修正后可重试。

删除：201/202、`evidence-pending`、`unattributed`、`operationId`、未决 gate、`advance`。

## 3. `F-API-AR-05` 操作结果查询

`GET /api/v1/artifact-operations/{txid}`

- 路径参数：64 位小写十六进制 txid。
- 200：回放 `idempotency_record.response_body`，字段同 `F-API-AR-04` 成功响应。
- 400 `INVALID_IDENTIFIER`：非 64 位十六进制。
- 404 `ARTIFACT_OPERATION_NOT_FOUND`：无记录，或记录 operation 不是 `ARTIFACT_*`。
- 503 `STORAGE_UNAVAILABLE`：存储不可用。

## 4. `F-API-AR-08` 删除

`GET /api/v1/artifact-operations?bapId=` 与未决操作查询删除；前端不再保存或查询未决操作。

## 5. 数据

- 删除 `artifact_operation` 表及其索引；迁移见 `artifact-v0.2.0-drop-operation.sql`。
- 保留 `artifact_projection`、`artifact_number_observation`、`artifact_binding`；后两者按需重建。
- `artifact_binding.binding_id` 使用 `UUID v5(txid)`；`replaced_by` 同样记录 v5。
- 新增 `idempotency_record`（`txid` 主键、`operation`、`request_hash`、`response_status/body`、`observed_at`、`create_time`）。

## 6. 验收

| 检查 | 期望 |
| --- | --- |
| sync 首次 | 200，写投影/关联与幂等记录 |
| sync 同 txid 重放 | 200，不重复写，body 与首次一致 |
| sync 同 txid 换内容 | 409，不写业务数据 |
| sync 签名/协议/资格失败 | 422，不记录 |
| 结果查询 | 按 txid 200；不存在 404 |
| 前端 | 无 operationId/Idempotency-Key/202/未决恢复；结果页按 txid |
| 数据库 | 无 `artifact_operation`；txid 唯一 |

## 7. 未变更

除上述条目外，`F-API-AR-01`～`03`、`06`、`07` 的路径、字段、信封、错误码、Binding v1 编码、内容读取与
上游依赖仍按 [v0.1.0](Contracts-Artifact-v0.1.0-20261205.md) 执行。
