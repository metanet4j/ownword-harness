# 实现设计：Identity 单一模式与简化存储（v0.1.0）

> 存储引擎：PostgreSQL 18.7（平台一套表），2026-12-02 按用户裁决切换；Mongo 不再默认。
> 状态：已按 2026-12-01 用户确认收敛，取代 v0.4.0 中与本文冲突的条款；存储引擎按 2026-12-02 裁决改为平台 PostgreSQL；2026-12-02 新增按 TxID 只读 proof，其余行为条款不变。
> 日期：2026-12-01（存储引擎与 proof 修订 2026-12-02）。
> 版本口径：v0.1.0（Identity-only 产品目标）；事项 id 保留 identity-single-mode-storage-simplification-v050 作为稳定标识。
> 范围：Identity 同步、身份/头像存储与读路径；v0.1.0 只交付身份与头像，内容同步章节保留为后续目标，不纳入本目标验收。
> 依据：[核心认知-Identity](核心认知-Identity.md)、[领域设计-Identity v0.4.0](领域设计-Identity-v0.4.0-20261126-150643.md)、[代码结构设计-Identity v0.4.0](../../backend/identity/代码结构设计-Identity-v0.4.0-20261126-163000.md)。
> 存储实现：[存储-PostgreSQL平台-v0.6.0](../../backend/存储-PostgreSQL平台-v0.6.0-20261202-0055.md)（库表布局、访问层、写语义与运维）；DDL：[DDL-平台PostgreSQL-v0.6.0](../../../../backend-worktree/ownword-identity-refactor/doc/DDL-平台PostgreSQL-v0.6.0-20261201-2100.sql)。
> 冲突处理：核心认知优先；其次本文；v0.4.0 实现设计、代码结构设计、前端 v0.2.0 设计与 E2E 中与本文冲突的内容按本文执行。

## 1. 确认结论

| 决策 | 结果 |
| --- | --- |
| 运行模式 | 只有 `live` 一种。删除 `simulated` 模式、模拟库、模拟资产目录、`broadcast-mock` scope 与相关配置分支 |
| 同步记录 | 删除本地同步记录；不以任何等价中间记录保存 `operationId`、`projectionStatus`、PENDING 或原始交易的同步状态 |
| 幂等 | 只按 `txid`。同一 `txid` 重复同步时检查业务数据是否已存在，已存在返回 200；不按 `operationId` 做幂等映射 |
| 操作查询/刷新恢复 | 删除 `operationId` 字段及 `/identity-operations/{id}`、`/operations/{id}`；不要求刷新页面后由后端恢复同步 |
| 交易证据接口 | 删除 `/transactions/{txid}` 的存储回执语义；新增只读 `GET /transactions/{txid}/proof`，按 txid 实时返回 rawTx 与链上证据，不要求交易已同步；`/contents` proof 复用同一证据 |
| 待完成状态 | 删除 `projectionStatus`、`PENDING`、`SKIPPED` 回执状态；未归属内容保留同步 202，但不保存记录，之后读 404；失败直接返回错误，用户按 `txid` 重试 |
| proof/观测 | 不落库；`/contents` 读取时实时查 live 链上证据；不再保存 `networkAccepted`/`confirmations`/`blockTime`/`observation` |
| identityTxids | 删除；内容响应和 proof 都不再返回该字段 |
| 存储引擎 | **PostgreSQL 18.7**，平台一个库 `bap_user`、一套表；PostgreSQL 为默认实现，Mongo 实现只作可选兼容、不再 `@Primary` |
| 数据迁移 | 不迁移数据；项目未上线、无历史数据，切换后新库从空表开始 |
| 旧存储 | MySQL 表与 Mongo 集合不再作为数据面；旧库保留只读一个迭代，不做迁移、备份或对账 |
| 作者归属 | 按内容签名地址查 `bap_signer.address`；一个地址全局只属于一个 BAP ID；作者取该记录的 `identity_key` |
| BAP ID 确定 | 只用 `identityKey`/`bapId`；profile 的 `name`、显示名、请求自报 `bapId` 都不能替代 |
| 当前地址 | `bap_signer` 中 `is_current=1` 的地址；不再从投影、操作或同步记录兜底 |
| 头像文件缺失 | 不回填；文件不存在返回 404 |
| identityEvidenceStatus | 只保留 `verified`（签名地址唯一命中 BAP）和 `missing`（未命中） |
| scope | 单一 live 下固定 `mainnet`，删除所有模式分支 |
| proof | 保留证明对象，不含 `identityTxids`；`/contents/{txid}` 与 `/transactions/{txid}/proof` 实时查链，不落库；`rawTx` 缺失用 `status=unknown` 表达，不用空值或 storage receipt 伪造 |
| 部分失败 | 不做自动重试、对账或恢复；失败返回对应错误，客户端按 `txid` 重试 |

## 2. 存储模型

### 2.1 库与表

Identity 只使用 PostgreSQL 库 `bap_user` 的三张表：

| 表 | 用途 |
| --- | --- |
| `bap_id` | BAP 身份、当前 ALIAS 资料、根字段与首次观测时间 |
| `bap_signer` | 签名地址历史与当前签名地址（原身份文档内的签名者数组拆出） |
| `bsocial_tx_record` | 内容与头像交易记录；`data` 为完整 `BsocialDto` JSON，生成列作查询投影 |

- 内容与头像共用 `bsocial_tx_record`；`is_asset` 生成列（`data.asset` 是否存在）区分头像行与内容行，不另建表。
- 同库其余 5 张表（`bap_attest`、`bap_tx_record`、`tx_utxo`、`tx_rawkey_index`、`block_task`）属平台既有能力，Identity 不读不写；库表清单见[平台存储实现设计](../../backend/存储-PostgreSQL平台-v0.6.0-20261202-0055.md) §3。
- 存储实现边界：SQL 与表结构只在 `metanet4j-store-sql`；`component-bap`/`component-bsocial` 与 ownword 只调用 store 的窄接口，业务层不直接使用 Mapper/Repository。
- 不存在的存储对象：同步回执表、操作记录表、`identity_projection` 投影与旧内容/头像/关系集合均已删除，不建表也不建索引。

### 2.2 `bap_id` 与 `bap_signer`

`bap_id` 列：

| 列 | 规则 |
| --- | --- |
| `identity_key` | BAP ID，`text` 主键，唯一 |
| `root_address` | 根 ID 签名地址；仅缺失时补齐 |
| `tx_id` | 根 ID 交易 ID；仅缺失时补齐 |
| `identity` | ALIAS 原始资料 schema（JSON 文本），按 `identity_event_time` 条件覆盖 |
| `identity_txid` | 最近一次被接受的 ALIAS 交易 ID |
| `identity_event_time` | 最近一次被接受的 ALIAS 观测时间（epoch ms） |
| `timestamp` | 首次观测时间（epoch ms）；后续写入只 `COALESCE` 补齐 |
| `is_destroy` | 销毁标记，0/1 |

`bap_signer` 列（签名者数组拆表）：

| 列 | 规则 |
| --- | --- |
| `address` | 签名地址，`text` 主键 `idx_signer_address`；一个地址全局只属于一个 BAP ID |
| `identity_key` | 所属 BAP ID，外键到 `bap_id.identity_key` |
| `tx_id` | 产生该签名者的 ID 交易 ID |
| `signature_address` | 该交易的实际签名地址；缺失时按根地址兜底 |
| `is_current` | 当前签名地址标记，0/1；部分唯一索引 `uq_bap_signer_current` 保证每身份最多一个 |
| `timestamp` | 写入该签名者时的观测时间（epoch ms）；读取按 `(timestamp, address)` 稳定排序 |

`block`、`create_time`、`update_time` 为平台既有列，Identity 不新增语义。

**归属查询**：

```sql
select identity_key from bap_signer where address = :signerAddress
```

恰好命中一行，作者为该 `identity_key`；没有命中表示未归属。主键保证不会多命中。不查询 profile 的 `name`，不按请求自报 `bapId` 推断。

**当前地址**：

```sql
select address from bap_signer where identity_key = :identityKey and is_current = 1
```

没有命中表示身份没有当前地址；多于一个属于数据异常（部分唯一索引在数据库层已阻止），不猜测。

### 2.3 `bsocial_tx_record`

内容字段沿用 v0.4.0 §7.4，删除 `identityTxids`，`scope` 只写 `mainnet`，不再有 `broadcast-mock`。`data` 保存完整 `BsocialDto` JSON，是唯一事实源；写入不拆列。

| 列 | 规则 |
| --- | --- |
| `tx_id` | 内容或头像交易 ID，`text` 主键；`^[0-9a-f]{64}$` 检查 |
| `identity_key` | 作者 BAP ID（只写已归属数据） |
| `data` | 完整 `BsocialDto` JSON 文本：`bList`/`mapList`/`aipList`/`asset`/`network`/`scope`/`rootTxid`/`previousTxid`/`contentDigest`/`byteLength`/`title`/`summary` 等 |
| `timestamp` | 同步观测时间（epoch ms），列表排序键 |
| `type` / `block` | 平台既有列（交易类型与区块高度） |

JSON 内位置与存储约定：

- 正文：`data.bList[0].content`；MIME、编码在该元素内，字节数取 `data.byteLength`。
- 修订关系：`data.rootTxid`、`data.previousTxid`。
- AIP 签名：`data.aipList[0].signature` 按 **Base64** 存（AIP 协议本身即 Base64），避免原始签名字节中的 NUL 被 PostgreSQL `jsonb` 拒绝；`signatureAddress`、`algorithm` 原样保留。
- 头像元数据：`data.asset`（`assetId`、哈希、存储键、公开地址、`ownerBapId`）；该对象存在即头像行。
- `data` 必须是合法 JSON：生成列按 `data::jsonb` 解析，非法 JSON 在写入时报错，不允许落库。

生成列（`GENERATED ALWAYS AS ... STORED`，只负责查询投影，应用不写）：

| 列 | 取值 |
| --- | --- |
| `root_txid` | `data.rootTxid` |
| `previous_txid` | `data.previousTxid` |
| `content_digest` | `data.contentDigest` |
| `title` | `data.title` |
| `summary` | `data.summary` |
| `byte_length` | `data.byteLength`（bigint） |
| `network` | `data.network` |
| `scope` | `data.scope` |
| `signer` | `data.signatureAddress` |
| `content_type` | `data.bList[0].contentType` |
| `is_asset` | `data.asset` 是否存在 |
| `asset_owner_bap_id` | `data.asset.ownerBapId` |

头像文件：

```text
${OWNWORD_ASSET_DIR}/${txid}
publicUrl = ${OWNWORD_ASSET_BASE_URL}/${txid}
```

不再按 `live/`、`simulated/` 分目录；不保存 `networkAccepted`、确认数或观测文档。

### 2.4 索引

Identity 依赖的 SQL DDL 索引（PostgreSQL 名称）：

| 索引 | 表与列 | 作用 |
| --- | --- | --- |
| `idx_signer_address` | `bap_signer.address` 主键 | 一个签名地址只属于一个 BAP ID |
| `uq_bap_signer_current` | `bap_signer (identity_key) WHERE is_current = 1` | 每身份最多一个当前地址 |
| `idx_bap_signer_identity_key` | `bap_signer (identity_key)` | 身份内签名者列表 |
| `idx_signer_tx` | `bap_signer (tx_id)` | 按交易幂等检查 |
| `idx_author_time` | `bsocial_tx_record (identity_key, timestamp DESC, tx_id DESC) WHERE NOT is_asset` | 作者内容 keyset 分页 |
| `idx_root_txid` | `bsocial_tx_record (root_txid)` | 修订/版本列表 |
| `idx_previous_txid` | `bsocial_tx_record (previous_txid)` | 修订关系 |
| `idx_bap_id_root_address` | `bap_id (root_address)` | 根地址反查 |

- 平台 DDL 另含 `bap_id` 的 `idx_bap_id_identity_txid`、`idx_bap_id_timestamp` 与 `bsocial_tx_record` 的 `idx_bsocial_type_time`，属平台查询需要，Identity 不依赖其语义。
- 唯一性由主键与部分唯一索引在数据库层保证；项目未上线、无历史数据，空库建表即生效，不做存量清理迁移。

## 3. 同步流程

`POST /api/v1/transactions/sync`

1. 校验请求形状、`bapId`、`txid`、`rawTx`，复算 TxID；
2. 按 `txid` 检查业务数据是否已应用：
   - BAP：`bap_signer.tx_id` 或 `bap_id.identity_txid` 是否已有该 txid；
   - 内容/头像：`bsocial_tx_record.tx_id` 是否为该 txid；
   - 已应用返回 200，不重复写；
3. 验签、分类、归属和业务校验；
4. 按分类写 `bap_id` / `bap_signer` / `bsocial_tx_record` / 头像文件；
5. 任意一步失败直接返回对应错误，不写“待完成”、不自动重试、不做后台恢复。

### 3.1 幂等与失败

- 只按 `txid` 幂等；不保存 `operationId`，请求/响应不再携带该字段；同一 txid 不区分来源操作。
- 同一 `txid` 重复请求可能重跑验签和写入；写入按 `bap_id.identity_key`、`bap_signer.address`、`bsocial_tx_record.tx_id` 主键 upsert，`bap_signer.address` 主键天然去重签名地址，文件用 `CREATE_NEW` + 哈希校验保证不重复。
- 失败返回 4xx/5xx。已部分写入的数据保留，客户端按 `txid` 重试；不提供 PENDING/202 恢复，也不做自动对账。
- 未归属内容不写 `bsocial_tx_record`；同步返回 202，之后 `GET /contents/{txid}` 返回 404。该行为已由用户确认接受。

## 4. 读路径

### 4.1 身份

`GET /api/v1/identities/{bapId}` 只读 `bap_id` 与 `bap_signer`：

- 命中：`bapId`、profile、`currentAddress`（`is_current=1` 的签名地址）、`idTxid`、`profileTxid`、`signatureStatus` 等；
- 未命中：`unknown`；
- 不访问 live 上游，不读同步记录/旧投影。

### 4.2 内容

`GET /api/v1/contents/{txid}`、列表、versions 只读 `bsocial_tx_record`：

- 由 `identity_key` 取作者；
- 修订关系由生成列 `root_txid`/`previous_txid` 计算；
- 正文从 `data.bList[0].content` 取；列表与 versions 的投影字段读同表生成列；
- 不合并同步回执；没有该表的记录就没有可读内容；
- `identityTxids` 不返回。

### 4.3 作者归属

`signer`（内容签名地址）→ `bap_signer.address`：

- 命中一个：作者为该行 `identity_key`；
- 未命中：未归属；
- 不重建原始交易授权链，不返回 `identityTxids`。

### 4.4 头像

`GET /api/v1/assets/{txid}` 只读 `bsocial_tx_record` 的 `is_asset=1` 行（`data.asset`）和文件；文件缺失直接 404，不回填。

### 4.5 proof 与链上观测

`/contents/{txid}` 返回的 `proof` 对象：

| 字段 | 来源 |
| --- | --- |
| `signatureStatus` | 内容已通过验签并写入时 `valid`；未归属为 `unverified` |
| `aipSignatureStatus` | 内容验签通过时 `valid` |
| `signer` | 内容签名地址 |
| `identityEvidenceStatus` | 归属命中 `verified`，未命中 `missing` |
| `networkAccepted` / `confirmations` / `blockTime` / `observation` | live 读取时实时调用链上证据服务；未受理或未知为 null；查询失败返回 502/503 |

不保存这些字段，不提供离线 proof 缓存；删除 `identityTxids`。

#### 4.5.1 按 TxID 读取交易 proof

`GET /api/v1/transactions/{txid}/proof`

契约注解：`operationId=getTransactionProof`，`x-fid=F-API-04`（沿用交易证据读取函数），`x-side-effect=无，链上只读`，`x-compatibility=新增 v1 子路径，旧 /transactions/{txid} 不恢复`。

只读接口，按 txid 实时调用链上证据服务，不要求该交易已同步。用途限于前端 journal 缺少 accepted 回执、换设备或清缓存后只剩 txid、按 txid 查看身份交易链上状态；正常发布和 journal 完整恢复不调用。前端不直连链上客户端。`/contents/{txid}` 的 `proof.observation` 与本接口 `data` 同源；本接口把 `rawTx`、`status`、`applied` 提到顶层，便于恢复。

响应 `data`：

| 字段 | 规则 |
| --- | --- |
| `txid` | 请求的 64 位小写十六进制 |
| `rawTx` | 上游实际交易 hex；取不到为 `null`；必须复算 TxID，不得把 BEEF 或 storage receipt 当 rawTx |
| `applied` | 业务表是否已有该 txid：`bap_signer.tx_id`/`bap_id.identity_txid`/`bsocial_tx_record.tx_id`；不新增同步记录；查询失败返回 503 |
| `networkAccepted` | 链上观测；`confirmations > 0` 为 `true`；未观测为 `null` |
| `confirmations` | 上游确认数；未知为 `null` |
| `blockTime` | 保留字段；当前证据模型未含，返回 `null` |
| `identitySignature` | `valid`/`unverified`/`invalid`，按交易内 BAP 输出验签 |
| `outputs` | 逐输出身份证据；可为空数组 |
| `observedAt` | 本次链上观测时间 |
| `status` | `observed`/`unknown`；`unknown` 只表示上游暂未取到，不表示未广播 |

`meta` 沿用 `{requestId, network, respondedAt, source, observedAt}`。错误与状态：

- `400 INVALID_IDENTIFIER`：txid 不是 64 位小写 hex；
- `200 + status=unknown`：上游无记录或 404；不使用 404 表达，避免把“未观测”说成“未广播”；
- `502 UPSTREAM_UNAVAILABLE` / `TXID_MISMATCH`：上游超时、5xx、坏响应或 rawTx 复算不符；
- `503 STORAGE_UNAVAILABLE`：`applied` 查询失败；
- 429 与请求大小沿用网关策略；不返回 PENDING、`operationId` 或 storage receipt。

实现边界：

- 复用 `TransactionEvidenceReader.read(txid)`；`/contents/{txid}` 与 `/transactions/{txid}/proof` 共用证据读取，不各写一套。
- 上游 404 与 5xx 必须分开；当前 `WhatsOnChainTransactionReader` 把非 200 都映射为 502，需在适配器内区分。
- `TransactionEvidence.rawTx` 允许缺失，或另设 proof 视图；不得用空串、全零或 BEEF 伪造。
- `applied` 复用 `BapQueryRepository.existsAnyIdentityTxid`/`existsAnySignerTxid` 与 `BsocialQueryRepository.findIdentityKeyByTxId`，不新增表或同步记录。
- 公开只读、无钱包鉴权；按部署限流，避免按 txid 放大上游查询。

前端使用边界：

- journal 有 `broadcastReceipt.status=accepted`：直接 `POST /transactions/sync`，不调用 proof。
- journal 缺 accepted 回执（广播后崩溃窗口）：用 txid 调 proof；`rawTx` 存在且复算一致时记录 `chainObserved`，不伪造 `broadcastReceipt`，再 sync。
- 换设备或清缓存只剩 txid：同上；txid 也没有时保持 UNKNOWN，不做猜测。
- `networkAccepted`/`confirmations` 是链上观测；广播 accepted 仍以钱包回执为准，两者不能互相替代。
- `status=unknown` 继续等待或重试查询，不判为未广播，不重新签名或新建交易。

## 5. 接口变化

| 接口 | 处理 |
| --- | --- |
| `POST /transactions/sync` | 保留；请求仅 `bapId`/`txid`/`rawTx`，`Idempotency-Key: txid`；按 `txid` 幂等；未归属返回 202 但不保存；不再返回 PENDING |
| `GET /identities/{bapId}` | 保留；只读 `bap_id` + `bap_signer` |
| `GET /contents/{txid}`、列表、versions | 保留；只读 `bsocial_tx_record`；不再回退同步记录 |
| `GET /assets/{id}` | 保留；文件缺失 404，不回填 |
| `GET /transactions/{txid}/proof` | 新增；只读交易 proof，返回 rawTx/链上证据/`applied`；不依赖已同步内容 |
| `GET /transactions/{txid}` | 删除；不保留 storage receipt 语义 |
| `GET /identity-operations/{id}` | 删除 |
| `GET /operations/{id}` | 删除 |

## 6. 验收影响

旧 E2E 的 simulated 批次、回执/operation 查询、ID-04/05 重放冲突、CT-04/RD-05 未归属回读、CTL-01 `projectionStatus` 等不再适用，需要按本文重写。保留的场景：

- 单一 live 模式下 BAP/内容/头像写入；
- 按 `txid` 重试的幂等（已存在返回 200）；
- 作者按 `bap_signer.address` 命中；
- `currentAddress` 取 `is_current=1` 的签名者；
- 内容/身份/头像读路径；
- live proof 实时查询；
- `GET /transactions/{txid}/proof`：rawTx 可取、`status=unknown`、上游 502、`applied` 派生，未知不等于未广播；前端 journal 缺回执时按 txid 补交。

proof 的 BDD 场景见[supporting.feature](../../contracts/acceptance/supporting.feature) `SUP-07`。本设计新增的路由在代码注解落地后由 springdoc 重新生成 OpenAPI；当前 0.4.0 生成态 YAML 不含该路径，不手写契约。

E2E 已按 PostgreSQL 执行（2026-12-02）：Java HTTP 24/24、Python 18/18、Java DB 22/22（库 `bap_user`）；DB 用例核对 `bap_id`/`bap_signer`/`bsocial_tx_record` 的字段、生成列与索引名。证据 `/home/haodev/ownword/.tmp/test-evidence/20261202-0045-pg-e2e-final/`，执行链见[跨工程测试计划](../../../../iteration-tests-java/tasks/identity_storage_routing/docs/测试计划-Identity-单一live与简化存储-20261201-1730.md)。
