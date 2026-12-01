# 实现设计：Identity 单一模式与简化存储（v0.5.0）

> 状态：已按 2026-12-01 用户确认收敛，取代 v0.4.0 中与本文冲突的条款。
> 日期：2026-12-01。
> 范围：Identity 同步、身份/内容/头像存储与读路径。
> 依据：[核心认知-Identity](核心认知-Identity.md)、[领域设计-Identity v0.4.0](领域设计-Identity-v0.4.0-20261126-150643.md)、[代码结构设计-Identity v0.4.0](../../backend/identity/代码结构设计-Identity-v0.4.0-20261126-163000.md)。
> 冲突处理：核心认知优先；其次本文；v0.4.0 实现设计、代码结构设计和 E2E 中与本文冲突的内容按本文执行。

## 1. 确认结论

| 决策 | 结果 |
| --- | --- |
| 运行模式 | 只有 `live` 一种。删除 `simulated` 模式、模拟库、模拟资产目录、`broadcast-mock` scope 与相关配置分支 |
| 同步记录 | 删除本地同步记录及 `chain_sync_receipts`/`simulated_sync_receipts`；不以任何等价中间记录保存 `operationId`、`projectionStatus`、PENDING 或原始交易的同步状态 |
| 幂等 | 只按 `txid`。同一 `txid` 重复同步时检查业务数据是否已存在，已存在返回 200；不按 `operationId` 做幂等映射 |
| 操作查询/刷新恢复 | 删除 `/identity-operations/{id}`、`/operations/{id}` 的后端查询与恢复能力；不要求刷新页面后由后端恢复同步 |
| 待完成状态 | 删除 `projectionStatus`、`PENDING`、`SKIPPED` 回执状态与 202“待完成”语义；失败直接返回错误，用户按 `txid` 重试 |
| proof/观测 | 不落库；`/contents` 读取时实时查 live 链上证据；不再保存 `networkAccepted`/`confirmations`/`blockTime`/`observation` |
| identityTxids | 删除；内容响应和 proof 都不再返回该字段 |
| 作者归属 | 按内容签名地址查 `bap_id.signers.address`；一个地址全局只属于一个 BAP ID；作者取该文档的 `identityKey` |
| BAP ID 确定 | 只用 `identityKey`/`bapId`；profile 的 `name`、显示名、请求自报 `bapId` 都不能替代 |
| 当前地址 | `bap_id.signers` 中 `isCurrent=1` 的地址；不再从投影、操作或同步记录兜底 |
| 头像文件缺失 | 不回填；文件不存在返回 404 |
| 部分失败 | 不做自动重试、对账或恢复；失败返回对应错误，客户端按 `txid` 重试 |

## 2. 存储模型

### 2.1 集合

只保留业务数据集合：

| 集合 | 用途 |
| --- | --- |
| `bap_id` | BAP 身份、资料、签名地址历史 |
| `bsocial` | 内容与头像元数据 |
| `chain_events` | live 链上 ID 事件证据（如仍需要） |

删除：

- `chain_sync_receipts` / `simulated_sync_receipts`；
- `identity_operations` / `simulated_operations` 的后端同步记录；
- `identity_projection`、旧内容/头像/关系集合；
- `simulated_*` 集合与 `simulated_` 前缀。

### 2.2 `bap_id`

| 字段 | 规则 |
| --- | --- |
| `_id` / `identityKey` | BAP ID，唯一；`_id = identityKey` |
| `rootAddress` | 根 ID 签名地址；仅缺失时补齐 |
| `txId` | 根 ID 交易 ID；仅缺失时补齐 |
| `signers[]` | 根 ID 与每次轮换追加；按 `address` 去重；每文档最多一个 `isCurrent=1` |
| `signers[].address` | 签名地址；全局唯一，普通索引改为唯一索引 |
| `signers[].txId` | 产生该签名者的 ID 交易 ID |
| `signers[].isCurrent` | 当前签名地址标记 |
| `identity` | ALIAS 原始资料 schema，按 `identityEventTime` 条件更新 |
| `identityTxId` / `identityEventTime` | 资料来源交易与观测时间 |
| `eventTime` / `block` / `isDestroy` | 观测与生命周期字段，沿用现有写入语义 |

**归属查询**：

```text
bap_id.find({ "signers.address": <内容签名地址> })
```

恰好命中一个文档，作者为文档的 `identityKey`；没有命中表示未归属。不查询 profile 的 `name`，不按请求自报 `bapId` 推断。

**当前地址**：

```text
bap_id.signers 中 isCurrent = 1 的 address
```

没有或存在多个 `isCurrent=1` 时视为数据异常，不猜测。

### 2.3 `bsocial`

内容字段沿用 v0.4.0 §7.4，删除 `identityTxids`，`scope` 只写 `mainnet`，不再有 `broadcast-mock`：

| 字段 | 规则 |
| --- | --- |
| `_id` / `txId` | 内容或头像交易 ID |
| `identityKey` | 作者 BAP ID（只写已归属数据） |
| `bList` | 内容正文/MIME/编码/字节数；头像 MIME 与字节数 |
| `mapList` / `aipList` | 协议字段与签名信息 |
| `network` / `scope` | `main` / `mainnet` |
| `rootTxid` / `previousTxid` | 内容修订关系 |
| `contentDigest` / `byteLength` / `title` / `summary` | 内容字段 |
| `eventTime` | 同步观测时间（毫秒） |
| `asset` | 头像元数据；`ownerBapId` 为作者 BAP ID |

头像文件：

```text
${OWNWORD_ASSET_DIR}/${txid}
publicUrl = ${OWNWORD_ASSET_BASE_URL}/${txid}
```

不再按 `live/`、`simulated/` 分目录；不保存 `networkAccepted`、确认数或观测文档。

### 2.4 索引

```javascript
db.bap_id.createIndex({ "signers.address": 1 }, { name: "idx_signer_address", unique: true })
db.bap_id.createIndex({ rootAddress: 1 }, { name: "idx_root_address" })
db.bsocial.createIndex({ identityKey: 1, eventTime: -1, _id: -1 }, { name: "idx_author_time" })
db.bsocial.createIndex({ rootTxid: 1 }, { name: "idx_root_txid" })
db.bsocial.createIndex({ previousTxid: 1 }, { name: "idx_previous_txid" })
```

`signers.address` 唯一索引用于保证“一个签名地址只属于一个 BAP ID”。上线前必须检查存量重复地址；有重复时先清理，不能带病建索引。

删除同步记录的 `operationId`、`txid` 唯一索引及旧集合索引。

## 3. 同步流程

`POST /api/v1/transactions/sync`

1. 校验请求形状、`bapId`、`txid`、`rawTx`，复算 TxID；
2. 按 `txid` 检查业务数据是否已应用：
   - BAP：`bap_id.signers[].txId` 或 `identityTxId` 是否已有该 txid；
   - 内容/头像：`bsocial._id` 是否为该 txid；
   - 已应用返回 200，不重复写；
3. 验签、分类、归属和业务校验；
4. 按分类写 `bap_id` / `bsocial` / 头像文件；
5. 任意一步失败直接返回对应错误，不写“待完成”、不自动重试、不做后台恢复。

### 3.1 幂等与失败

- 只按 `txid` 幂等；`operationId` 仅回显，不持久化、不作为幂等键；同一 `operationId` 换 txid 不再返回 409。
- 同一 `txid` 重复请求可能重跑验签和写入；写入使用 `_id` upsert、签名地址去重、文件 `CREATE_NEW` + 哈希校验保证不重复。
- 失败返回 4xx/5xx。已部分写入的数据保留，客户端按 `txid` 重试；不提供 PENDING/202 恢复，也不做自动对账。
- 未归属内容不写 `bsocial`。同步响应如何表达未归属、以及之后是否可读，见 §6 待确认。

## 4. 读路径

### 4.1 身份

`GET /api/v1/identities/{bapId}` 只读 `bap_id`：

- 命中：`bapId`、profile、`currentAddress`（isCurrent signer）、`idTxid`、`profileTxid`、`signatureStatus` 等；
- 未命中：`unknown`；
- 不访问 live 上游，不读同步记录/旧投影。

### 4.2 内容

`GET /api/v1/contents/{txid}`、列表、versions 只读 `bsocial`：

- 由 `identityKey` 取作者；
- 修订关系由 `rootTxid`/`previousTxid` 计算；
- 不合并同步回执；没有 `bsocial` 的记录没有可读内容；
- `identityTxids` 不返回。

### 4.3 作者归属

`signer` → `bap_id.signers.address`：

- 命中一个：作者为该 `bap_id.identityKey`；
- 未命中：未归属；
- 不重建原始交易授权链，不返回 `identityTxids`。

### 4.4 头像

`GET /api/v1/assets/{txid}` 只读 `bsocial.asset` 和文件；文件缺失直接 404，不回填。

### 4.5 proof 与链上观测

`/contents` 返回的 `proof` 对象：

| 字段 | 来源 |
| --- | --- |
| `signatureStatus` | 内容已通过验签并写入时 `valid`；未归属为 `unverified` |
| `aipSignatureStatus` | 内容验签通过时 `valid` |
| `signer` | 内容签名地址 |
| `identityEvidenceStatus` | 归属命中 `verified`，未命中 `missing` |
| `networkAccepted` / `confirmations` / `blockTime` / `observation` | live 读取时实时调用链上证据服务；未受理或未知为 null；查询失败返回 502/503 |

不保存这些字段，不提供离线 proof 缓存；删除 `identityTxids`。

## 5. 接口变化

| 接口 | 处理 |
| --- | --- |
| `POST /transactions/sync` | 保留；按 `txid` 幂等；不再返回 202/PENDING；`operationId` 仅回显 |
| `GET /identities/{bapId}` | 保留；只读 `bap_id` |
| `GET /contents/{txid}`、列表、versions | 保留；只读 `bsocial`；不再回退同步记录 |
| `GET /assets/{id}` | 保留；文件缺失 404，不回填 |
| `GET /transactions/{txid}` | 保留 live 实时查链；没有本地记录，查询失败返回 404/502 |
| `GET /identity-operations/{id}` | 删除 |
| `GET /operations/{id}` | 删除 |

## 6. 待确认

1. **未归属内容的同步响应**：不落库后，首次同步返回 202 但之后读 404 是否可接受；还是直接返回 422/失败。需产品确认。
2. **`operationId` 请求字段**：保留仅回显，还是从请求/响应中删除。
3. **`/transactions/{txid}`**：是否保留 live 实时查询；保留时前端“交易证据”链接可用，simulated 测试不再覆盖。
4. **proof 对象形状**：`identityEvidenceStatus` 用 `verified`/`missing`，还是沿用旧枚举值；需要契约确认。
5. **`signers.address` 唯一索引迁移**：存量重复地址的清理方案；无重复才能建唯一索引。
6. **旧集合清理**：旧 `identity_projection`、内容/头像/回执集合删除或保留只读的历史边界。

## 7. 验收影响

旧 E2E 的 simulated 批次、回执/operation 查询、ID-04/05 重放冲突、CT-04/RD-05 未归属回读、CTL-01 `projectionStatus` 等不再适用，需要按本文重写。保留的场景：

- 单一 live 模式下 BAP/内容/头像写入；
- 按 `txid` 重试的冪等（已存在返回 200）；
- 作者按 `bap_id.signers` 命中；
- `currentAddress` 取 isCurrent signer；
- 内容/身份/头像读路径；
- live proof 实时查询。

