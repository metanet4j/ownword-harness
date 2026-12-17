# Contracts / Artifact v0.3.0（BAP 归属与转移增量）

> 状态：**draft v3**（2026-12-17）。仅替换 [v0.2.0](Contracts-Artifact-v0.2.0-20261217.md) 中与
> Artifact 转移、BAP 归属、BAP Artifact 地址 相关的部分；其余接口、信封、错误码与 Binding v1 仍按 v0.2.0。
> 与 v0.2.0 冲突时以本文为准。

## 1. 变更摘要

| 项 | v0.2.0 | v0.3.0 |
| --- | --- | --- |
| 转移入口 | `TRANSFER` 在 `/artifact-operations/sync` 返回 422 | 新增 `POST /artifact-transfers/sync` |
| 归属 | 按 owner 地址/操作记录 | `ownerBapId`：CREATE 创建者 BAP 或最新 TRANSFER 的 `toBapId` |
| 转移载荷 | 无 | MAP `app=ownword/type=artifact-transfer/origin/toBapId` |
| 接收地址 | 无 | 接收方 BAP 的 Artifact 地址 |
| 转移签名 | owner 花费签名 | **BAP 身份签名 + owner 花费签名**；所有 OwnWord 链上交易都必须带 BAP 身份签名 |
| BIND | 关联/Current | 仅 Current；`binding.bapId == ownerBapId` |
| 账本 | 无 | `artifact_transfer`（TRANSFER/BIND/REMOVE 输出移动） |
| 重组/定时任务 | 无 | 本轮不做，登记待办 |

## 2. `F-API-AR-09` Artifact 转移同步

`POST /api/v1/artifact-transfers/sync`

请求：

```json
{
  "origin": "...",
  "rawTx": "...",
  "toBapId": "..."
}
```

- `rawTx` 接受 raw/EF/BEEF；服务端重算 txid。
- 交易必须花费当前 Artifact outpoint。
- 必须同时携带并通过：
  - BAP 身份签名，覆盖 `OW|ARTIFACT_TRANSFER|v1|origin|fromBapId|toBapId|outpoint` canonical 载荷；签名放在独立 OP_RETURN 或 Identity 规定字段，不能只依赖 owner 花费签名；
  - 当前实现冻结的线格式为单次 push：
    `OWBAP1|ARTIFACT_TRANSFER|v1|<origin>|<fromBapId>|<toBapId>|<outpoint>|<signer>|<base64sig>`；
    `base64sig` 为 BSM compact 签名（65 字节），`signer` 为 P2PKH 地址且 `BapId.derive(signer)==fromBapId`；缺该输出返回 422 `BAP_SIGNATURE_REQUIRED`。
  - owner 花费签名，覆盖整笔交易。
- 1-sat 输出必须锁到 `toBapId` 的 BAP Artifact 地址。
- MAP 必须包含：`app=ownword`、`type=artifact-transfer`、`origin`、`toBapId`。
- 成功 200：

```json
{
  "data": {
    "txid": "...",
    "origin": "...",
    "fromBapId": "...",
    "toBapId": "...",
    "ownerBapId": "...",
    "currentOutpoint": "...",
    "bindingState": "HISTORICAL"
  },
  "meta": { "scope": "mainnet", "coverage": "COMPLETE" }
}
```

- 同一 txid 同内容回放 200；不同内容 409。
- 广播即生效；后端实时查询仅升级 `CONFIRMED`，不作为响应前置条件。
- 本轮不处理重组；`REORGED` 只预留。

错误：

| 状态 | 错误码 | 说明 |
| --- | --- | --- |
| 400 | `INVALID_REQUEST` | 键集/字段非法 |
| 404 | `ARTIFACT_NOT_FOUND` | origin 未登记 |
| 409 | `ARTIFACT_TRANSFER_CONFLICT` | 同 txid 换内容，或 outpoint 已被其他 transfer 消费 |
| 422 | `ARTIFACT_TRANSFER_INVALID` | BAP 签名、owner 花费、输出、MAP、地址校验失败 |
| 422 | `BAP_ADDRESS_UNAVAILABLE` | 接收 BAP 无 BAP Artifact 地址 |
| 422 | `BAP_SIGNATURE_REQUIRED` | 缺少 BAP 身份签名 |
| 503 | `STORAGE_UNAVAILABLE` | 本地存储失败 |

## 3. `F-API-AR-10` BAP Artifact 地址

`GET /api/v1/identities/{bapId}/artifact-address`

响应：

```json
{ "bapId": "...", "address": "...", "source": "signing" }
```

- 返回 BAP 当前可签名的 Artifact 地址：默认 signing address，Identity 可返回专用派生地址；不使用 rootAddress。
- `bapId` 非法 400；BAP 不存在或无可签名 Artifact 地址 422 `BAP_ADDRESS_UNAVAILABLE`。
- 不使用 rootAddress：BAP 协议注明 root 为身份控制/销毁地址、不应使用；默认使用 signing address，专用地址需证明可花费。

## 4. 归属与 BIND

- `ownerBapId =` 无 TRANSFER 时为 `created_bap_id`，否则最新 TRANSFER 的 `to_bap_id`。
- 地址不参与归属比较；BAP 轮换不改变归属，新转移使用当前 Artifact 地址。
- `BIND` 只做 Current：`binding.bap_id == ownerBapId` 才有效。
- 转移成功后旧 binding 转 `HISTORICAL`，原因 `TRANSFERRED`；接收方重新 BIND 才能设 Current。

## 5. 数据与幂等

- `artifact_projection` 保存 `created_txid/created_outpoint/created_owner_address/created_bap_id`；不保存可变 owner/status/source/observedAt。
- `artifact_transfer` 记录 TRANSFER/BIND/REMOVE；`from_outpoint` 唯一，`tx_index` 用于链上排序，当前 outpoint 从创建输出沿 `from→to` 推导。
- 幂等键为 `txid`；同 txid 同内容回放，不同内容 409。BAP 签名与 MAP 校验失败不写账本。
- 所有 OwnWord 链上交易必须带 BAP 身份签名；转移缺少 BAP 签名直接 422 `BAP_SIGNATURE_REQUIRED`。

## 6. 待办

- 重组回退与 `REORGED` 重算。
- 定时任务扫描钱包外发起的转移。
- BAP Artifact 地址解析与可花费性证明；signing address 不可用时改用专用地址并验证。
- SDK 普通转移 `signWithBAP` 封装；未补齐前转移不得上线。
- DDL/迁移与 Contracts v0.2.0 的 BIND/REMOVE 兼容性。

## 7. 未变更

`F-API-AR-01`～`03`、`06`、`07`，以及 CREATE/BIND/REMOVE 的既有字段、错误码、Binding v1 编码仍按 v0.2.0。
