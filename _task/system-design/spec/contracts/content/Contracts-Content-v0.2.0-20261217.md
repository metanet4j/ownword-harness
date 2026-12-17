# Contracts / Content v0.2.0（v1.0-refactor 增量）

> 状态：**frozen v2**（2026-12-17）。本文新增 `F-API-10` 内容同步，并替换 `transactions/sync`（`F-ID-02`）的内容路由；
> 内容读侧 `F-API-06/07/08/09`、字段顺序、golden 与读取侧 202/422 语义不变。与旧实现设计冲突时，本文优先。

## 1. 变更摘要

| 项 | v0.1.0 | v0.2.0 |
| --- | --- | --- |
| 内容写入口 | `POST /api/v1/transactions/sync` 内容路由 | `POST /api/v1/contents/sync`（`F-API-10`） |
| 幂等键 | `txid` + `bsocial_tx_record.tx_id` | `idempotency_record.txid`，operation=`CONTENT_SYNC` |
| 请求 | `bapId`、`txid`、`rawTx` + `Idempotency-Key` | 恰好 `bapId`、`rawTx`；`txid` 服务端派生 |
| 成功状态 | 200/201/202 | 统一 200 |
| 未归属内容 | 202 `unattributed`，不落库 | 422 `IDENTITY_UNATTRIBUTED`，不落库 |
| 通用同步 | 同时写内容、身份与头像 | 只写身份与头像；内容路由 422 `CONTENT_SYNC_REQUIRED` |
| 前端操作状态 | Journal + operationId + 恢复 | 无；只保留草稿与一次提交 |

## 2. `F-API-10` 内容同步

`POST /api/v1/contents/sync`

请求体键集恰好为：

```json
{
  "bapId": "...",
  "rawTx": "..."
}
```

- `bapId`：完整 BAP ID；形态非法返回 400 `INVALID_IDENTIFIER`。
- `rawTx`：已签名原交易十六进制；非十六进制或超过 12 MiB 返回 400 `INVALID_TRANSACTION`。
- 不带 `txid`、`operationId`、`Idempotency-Key`；`txid` 由服务端解码 `rawTx` 派生。
- 成功统一 200：

```json
{
  "data": {
    "txid": "...",
    "kind": "content-post | content-revision",
    "bapId": "...",
    "observedAt": "..."
  },
  "meta": {
    "requestId": "...",
    "network": "main",
    "respondedAt": "...",
    "source": "storage",
    "observedAt": "..."
  }
}
```

- `txid`：64 位小写十六进制。
- `kind`：`previousTxid` 为空为 `content-post`，否则为 `content-revision`。
- `bapId`：已验证的签名归属作者。
- `observedAt`：本次同步观测时间，RFC 3339 UTC；`data.observedAt` 与 `meta.observedAt` 同源。
- 成功与幂等重放都返回 200，响应体一致；没有 201/202。

### 2.1 状态与错误码

| 状态 | 错误码 | 触发 |
| --- | --- | --- |
| 400 | `INVALID_REQUEST` | 键集不符、字段缺失或类型错误 |
| 400 | `INVALID_IDENTIFIER` | `bapId` 形态非法 |
| 400 | `INVALID_TRANSACTION` | `rawTx` 非十六进制或超过 12 MiB |
| 409 | `OPERATION_CONFLICT` | 同 txid 的 `bapId` 与幂等记录不一致；旧内容行归属其他 BAP |
| 422 | `INVALID_TRANSACTION` | `rawTx` 不是合法交易 |
| 422 | `INVALID_PROTOCOL` | Post 协议字段、输出布局或单 OP_RETURN 不成立 |
| 422 | `SIGNATURE_INVALID` | AIP 验签失败 |
| 422 | `CONTENT_UNSUPPORTED` | MIME 不是 Markdown 或支持的媒体类型 |
| 422 | `CONTENT_TOO_LARGE` | 正文或媒体超过协议上限 |
| 422 | `CONTENT_ENCODING_INVALID` | 非 UTF-8、含 NUL 或编码字段不符 |
| 422 | `CONTENT_EMPTY` | 正文或媒体载荷为空 |
| 422 | `INVALID_REVISION` | 修订引用或 legacy 字段不合法 |
| 422 | `REVISION_CONFLICT` | 前版已有可判定有效后继，或同根多叶子 |
| 422 | `REVISION_UNCHANGED` | 正文摘要与前版相同 |
| 422 | `IDENTITY_MISMATCH` | 签名归属与请求 `bapId` 不同 |
| 422 | `IDENTITY_UNATTRIBUTED` | 签名地址没有唯一 BAP 归属 |
| 503 | `STORAGE_UNAVAILABLE` | 数据库或投影写入失败 |

- 400/409/422/503 使用错误信封 `{error:{code,retryable,field},meta}`；`retryable` 仅 5xx 为 true。
- 未归属内容在写入前拒绝，不落库，也不写幂等记录。
- 响应体上限 64 KiB；内容回执字段固定为 4 个，不返回正文。

## 3. `F-ID-02` 通用交易同步变更

`POST /api/v1/transactions/sync` 保留身份与头像语义：

- 已应用/并发/顺序重放统一 200，新写入 201，未归属 202；幂等记录保留首次 201，回放映射 200；请求三键与 `Idempotency-Key` 不变。
- `CONTENT`、`UNSUPPORTED_MIME` 路由不再写 `bsocial_tx_record`：Markdown、音视频等内容返回 422 `CONTENT_SYNC_REQUIRED`。
- B+MAP+AIP 图片与内容媒体同形；身份头像流程继续走该入口，按 `ASSET` 兼容路由校验并写头像资产（201）。
- 删除内容专属错误分支：`INVALID_REVISION`、`REVISION_CONFLICT`、`REVISION_UNCHANGED`、`CONTENT_*` 不再由该入口返回。
- 内容写侧迁出后，`transactions/sync` 的副作用只含 `bap_id`、头像 `bsocial` 行与头像资产文件。

## 4. 幂等与事务

1. 入口按 `txid` 查 `idempotency_record`：operation=`CONTENT_SYNC` 且 requestHash=`SHA-256(bapId)` 一致 → 回放 200；不一致 → 409。
2. 未命中 → 执行内容校验与投影写入；成功且已归属后登记幂等记录并返回 200；业务 4xx 不写记录。
3. 并发同 txid 由 `bsocial_tx_record.tx_id` 主键收敛：后到者按既有行作者返回 200 或 409；幂等记录同 operation/hash 为 no-op。
4. 投影写入与幂等记录不跨表事务；投影行自身幂等，记录是回放缓存。崩溃在两者之间时，下一次重放按既有行补记，不产生第二行。
5. 投影主键仍为 `bsocial_tx_record.tx_id`，每个 txid 至多一行。

## 5. 前端消费

- 前端 `syncContent(bapId, rawTx)` 只发两个键，无 `Idempotency-Key`。
- 成功 200 后按响应 `txid` 进入 `/content/operations/{txid}`，结果页用 `GET /contents/{txid}` 读取只读回执。
- 前端不保存 `operationId`、Journal、rawTx 或恢复状态；失败只显示错误码并保留草稿。

## 6. 验收

| 检查 | 期望 |
| --- | --- |
| 请求形状 | 键集恰好 `bapId`、`rawTx`；无 txid/operationId/Idempotency-Key |
| txid | 由 `rawTx` 派生；响应 txid 与派生一致 |
| 成功 | 200；`kind`/`bapId`/`observedAt` 完整 |
| 重放 | 同 txid 同 bapId 返回同一 200 响应，不重复写 |
| 冲突 | 同 txid 换 bapId 409 `OPERATION_CONFLICT` |
| 未归属 | 422 `IDENTITY_UNATTRIBUTED`，0 行写入 |
| 协议/签名/修订 | 422 对应错误码，0 行写入 |
| 通用同步回归 | 身份/头像 200/201/202 不变；内容路由 422 `CONTENT_SYNC_REQUIRED` |
| 读取 | `GET /contents/{txid}` 成功后 200，刷新可读 |
| 契约 | OpenAPI 23 条路由；`x-fid=F-API-10` |
