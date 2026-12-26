# Contracts / Artifact v0.3.0（BAP 归属、Transfer v2 与库存增量）

> 状态：**frozen v3（D1 目标契约，2026-12-19）**。本文替换 [v0.2.0](Contracts-Artifact-v0.2.0-20261217.md) 中与 Artifact 归属、Transfer、BAP Artifact 地址和库存相关的部分；其余接口、信封、错误码与 Binding v1 仍按 v0.2.0。
> 当前代码已实现 `OWB2|` 编码、旧 BIND 迁移、库存 held 与轮换验签；生产主网、严格签名时点链序与第三方互通仍按外部门槛保留。
> 协议治理见 [ADR-Artifact Transfer 协议族 v2](<../../decisions/ADR-Artifact Transfer协议族v2-20261219-111500.md>)。

## 1. 变更摘要

| 项 | v0.2.0 | v0.3.0 |
| --- | --- | --- |
| 转移入口 | `TRANSFER` 在 `/artifact-operations/sync` 返回 422 | 新增 `POST /artifact-transfers/sync` |
| 归属 | 按 owner 地址/操作记录 | `ownerBapId`：CREATE 创建者 BAP 或最新 TRANSFER 的 `toBapId` |
| 转移载荷 | 无 | `OWB2\|` canonical JSON；MAP 可选且非权威 |
| 接收地址 | 无 | 接收方 BAP 的 Artifact 地址，按身份签名历史校验 |
| 转移签名 | owner 花费签名 | BAP 身份签名 + owner 花费签名 |
| BIND | 关联/Current | 仅 Current；`binding.bapId == ownerBapId` |
| 账本 | 无 | `artifact_transfer`（TRANSFER/BIND/REMOVE 输出移动） |
| 库存 | 只读 binding | `current + held + associationHistory`，按账本推导 ownerBapId |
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
  - BAP 身份签名，覆盖去除 `sig` 后的 `OWB2|` canonical JSON；
  - owner 花费签名，覆盖整笔交易。
- 1-sat 输出必须锁到 `toBapId` 当前可签名的 BAP Artifact 地址；历史地址仅用于输入侧 `fromBapId` 的签名验证。
- MAP `app=ownword/type=artifact-transfer` 可选；携带时必须与载荷一致，冲突返回 422。

### 2.1 `OWB2|` canonical JSON

字段顺序固定：

```text
action,fromBapId,origin,outpoint,signer,toBapId,version,sig
```

- `action=TRANSFER`，`version=2`。
- UTF-8、无空白；字段值仅限十六进制、Base58 与 Base64 字符集，禁止控制字符、转义序列、重复键与 Unicode 归一化。
- 签名覆盖 `OWB2|` 前缀加精确删除 `,"sig":"..."` 后的 JSON 字节。
- `sig` 为 Base64 编码的 65 字节 BSM compact 签名。
- `signer` 必须属于 `fromBapId` 在签名锚点有效的 BAP 签名地址集合；已确认交易以所在块高为锚点，未确认交易以校验时链尖为锚点。不得使用 `BapId.derive(signer)==fromBapId` 作为轮换后的唯一判据；历史不足返回 `SIGNATURE_HISTORY_UNAVAILABLE`。
- `fromBapId` 由后端按当前归属推导并比对；`toBapId` 只取签名载荷。
- 未知版本返回 422 `PAYLOAD_VERSION_UNSUPPORTED`；字段缺失或冲突返回 422 `PAYLOAD_FIELD_MISMATCH`。

### 2.2 成功响应

```json
{
  "data": {
    "txid": "...",
    "origin": "...",
    "fromBapId": "...",
    "toBapId": "...",
    "ownerBapId": "...",
    "currentOutpoint": "...",
    "currentAddress": "...",
    "bindingState": "HISTORICAL"
  },
  "meta": { "scope": "mainnet", "coverage": "COMPLETE" }
}
```

- 同一 txid 同内容回放 200；不同内容 409。
- 广播即生效；后端实时查询仅升级 `CONFIRMED`，不作为响应前置条件。
- 本轮不处理重组；`REORGED` 只预留。

### 2.3 错误

| 状态 | 错误码 | 说明 |
| --- | --- | --- |
| 400 | `INVALID_REQUEST` | 键集/字段非法 |
| 404 | `ARTIFACT_NOT_FOUND` | origin 未登记 |
| 409 | `ARTIFACT_TRANSFER_CONFLICT` | 同 txid 换内容，或 outpoint 已被其他 transfer 消费 |
| 422 | `ARTIFACT_TRANSFER_INVALID` | BAP 签名、owner 花费、输出、地址校验失败 |
| 422 | `BAP_ADDRESS_UNAVAILABLE` | 接收 BAP 无可用 Artifact 地址 |
| 422 | `BAP_SIGNATURE_REQUIRED` | 缺少 BAP 身份签名 |
| 422 | `SIGNATURE_HISTORY_UNAVAILABLE` | 无法确定签名锚点或签名时有效密钥路径，证据不足 |
| 422 | `PAYLOAD_VERSION_UNSUPPORTED` | `OWB2\|` 版本不受支持 |
| 422 | `PAYLOAD_FIELD_MISMATCH` | canonical 字段缺失、顺序错误或与请求/归属冲突 |
| 503 | `STORAGE_UNAVAILABLE` | 本地存储失败 |

## 3. `F-API-AR-10` BAP Artifact 地址

`GET /api/v1/identities/{bapId}/artifact-address`

响应：

```json
{ "bapId": "...", "address": "...", "source": "signing" }
```

- 返回 BAP 当前可签名的 Artifact 地址：默认当前 signing address，不使用 rootAddress。
- TRANSFER 输出只接受当前 signing address；历史签名地址仅用于验证输入侧 fromBapId 的身份签名。
- `bapId` 非法 400；BAP 不存在或完全无可用签名地址 422 `BAP_ADDRESS_UNAVAILABLE`。
- 旧输出的可花费性由 Wallet 在签名前证明；后端不根据地址变化推断归属。

## 4. 归属、BIND 与库存

- `ownerBapId =` 无 TRANSFER 时为 `created_bap_id`，否则最新有效 TRANSFER 的 `to_bap_id`。
- 地址不参与归属比较；BAP 轮换不改变归属。
- `BIND` 只做 Current：`binding.bap_id == ownerBapId` 才有效。
- 旧数据无法证明或反证归属时保留原 Current，并将对应 held 项的 `ownerBapId` 置空、coverage 置 `PARTIAL`；不得合成“已转移”历史。
- 转移成功后旧 binding 转 `HISTORICAL`，原因 `TRANSFERRED`；接收方重新 BIND 才能设 Current。
- `GET /api/v1/artifact-inventory?bapId={bapId}` 返回：
  - `current`：当前有效 Current，可为空；
  - `held`：账本推导 `ownerBapId == bapId` 的全部资产，含已接收未 BIND；无法证明归属时保留占位项，`ownerBapId` 为空；
  - `associationHistory`：该 BAP 的历史关联；
  - `meta.coverage`：投影与账本均完整时为 `COMPLETE`，候选资产缺投影时为 `PARTIAL`，读取失败返回 503。
- `current ⊆ held`；其他持有 = `held − current`。

## 5. 数据、迁移与幂等

- `artifact_projection` 保存 `created_txid/created_outpoint/created_owner_address/created_bap_id`；不保存可变 owner/status/source/observedAt。
- `artifact_transfer` 记录 TRANSFER/BIND/REMOVE；`from_outpoint` 在同一 origin 内唯一，当前 outpoint 从创建输出沿 `from→to` 推导。
- 旧 BIND/REMOVE 迁移必须先 preflight；无法安全回填时整笔回滚，不回填伪造的创建输出。
- 幂等键为 `txid`；同 txid 同内容回放，不同内容 409。
- 执行 `artifact-v0.3.1-inventory-indexes.sql` 新增 `idx_artifact_transfer_to_bap (to_bap_id)` 与 `idx_artifact_projection_created_bap (created_bap_id)`，再启用库存查询。

## 6. 协议例外与互通

- 本契约的 `OWB2|` TRANSFER 是 [ADR-Artifact Transfer 协议族 v2](<../../decisions/ADR-Artifact Transfer协议族v2-20261219-111500.md>) 登记的第二个受限临时例外，只覆盖 Artifact ownerBapId 变更。
- OwnWord 私有扩展不是公开标准；不要求第三方适配，但必须发布字段、canonical 规则与验证器，允许独立解析和验签。
- 上游注册公开类型后停止写入 v2，保留历史读取并迁移。

## 7. 待办

- 重组回退与 `REORGED` 重算。
- 定时任务扫描钱包外发起的转移。
- BAP 历史签名地址解析与 Wallet 旧密钥签名能力实测。
- 上游公开协议注册与独立解析验证。
- DDL/迁移与 Contracts v0.2.0 的 BIND/REMOVE 兼容性。

## 8. 未变更

`F-API-AR-01`～`03`、`06`、`07`，以及 CREATE/BIND/REMOVE 的既有字段、错误码、Binding v1 编码仍按 v0.2.0。

`POST /artifact-operations/sync` 的 `kind=TRANSFER` 仍返回 422，并指向 `/artifact-transfers/sync`；v0.2.0 中 Transfer 关闭与 v0.1.1 表述由本文替换。
