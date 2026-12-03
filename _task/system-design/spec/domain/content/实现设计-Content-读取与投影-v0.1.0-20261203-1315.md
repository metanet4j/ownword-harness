# 实现设计：Content 读取与投影（v0.1.0）

> 状态：needs-review（2026-12-03）。P0 契约基线、P1 领域/端口、P2 读侧用例与控制器、P3 写侧投影收敛、P4 架构收口均已实现；P4b E2E 64/64 通过（runId `20261203-1437-content-p4b`）。
> 范围：`metanet4j-component` 单模块 `metanet4j-ownword` 的 Content 同步写侧内容投影，以及单条、作者列表、修订版本三条读侧路径。
> 定位：Content 不属于当前 v0.1.0 Identity-only 产品交付范围。本文只写当前行为与已确认设计；实体、属性和产品状态见[核心认知 · Content](核心认知-Content.md) §7.4、§7.5、§9.3、§10.3。本文不新增字段、状态、协议或错误码。
> 依据：[核心认知 · Content](核心认知-Content.md)、[Content 领域设计](领域设计-Content-v0.1.0-20261203-1315.md)、[共有核心认知](../核心认知-共有.md) §5.5、[实现设计-Identity-单一模式与简化存储](../identity/实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md) §4.2~§4.5、[平台 PostgreSQL 存储实现](../../backend/存储-PostgreSQL平台-v0.6.0-20261202-0055.md) §3~§6、[Content 代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)、[Content 重构计划](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md) §6、§7。
> 冲突处理：核心认知优先；其次本文与[Content 代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)、[Content 重构计划](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md)。文档只保留当前设计，变更原因写入 git commit。

## 1. 确认结论

### 1.1 决策

| 决策 | 结果 |
| --- | --- |
| 运行模式 | 只有 `live` 一种，作用域固定 `mainnet`；不存在 `simulated` 分支，不保存同步记录、操作记录或 `operationId` |
| 唯一事实源 | 内容与头像共用 `bsocial_tx_record`；`data` 保存完整 `BsocialDto` JSON；生成列只作查询投影；没有该表记录就没有可读内容 |
| 幂等 | 只按 `txid`。内容路由先查 `bsocial_tx_record.tx_id`：同一 `bapId` 已存在返回 200，属于其他 `bapId` 返回 409，未归属返回 202 且不落库 |
| 作者归属 | 内容签名地址查 `bap_signer.address`，唯一命中一行，作者取该行 `identity_key`；未命中即未归属，不按 profile 名称或请求自报 `bapId` 推断 |
| 修订关系 | 由 `rootTxid`、`previousTxid` 生成的修订图计算；分支保留、不以时间或交易 ID 判定胜者；历史 `ownword.*` 字段仅作 legacy 解析 |
| 读侧链上证据 | `proof` 的链上字段与 `observation` 不落库，读取时实时查链；`identityTxids` 不返回，也不存在回退集合 |
| 写侧投影 | 验签通过且已归属的内容写入同一张表；字段与旧 `BsocialStorageSink.applyContent` 一致；单表单行 upsert，不新增锁或事务 |
| 范围外 | 不改 HTTP 路径、状态码、字段名、错误码，不改表与索引，不新增协议；不实现 `GET /transactions/{txid}/proof`；内容不纳入 v0.1.0 产品验收 |

### 1.2 实现状态

| 阶段 | 产出 | 状态 | 证据 |
| --- | --- | --- | --- |
| P0 契约基线 | `ContentContractSnapshotTest` 与 10 份 golden（`src/test/resources/content-contract/`） | 已实现 | component `04e4a0a`；录制 10/10、回放 10/10；当时全量 143（0 失败、1 skipped），`PostProtocolTest` 6/6 |
| P1 领域与端口 | `ContentPost`、`ContentNode`、`ContentRevision`、`RevisionState`；`PostProtocol`、`ContentRelations` 返回 record；`ContentReader`、`ContentProjectionRepository`、`ContentRecord`、`ContentProjectionWrite`；`SqlContentReader`；`AuthorProfileReader`、`SqlAuthorProfileReader` | 已实现（写端口只有接口与 model） | component `11b5ed4`、`e04f5d3`；全量 150/0/1，快照 10/10 未变，Checkstyle 0 |
| P2 读侧用例与控制器 | `ContentController`、`ReadContentUseCase`、`ContentDtos`、`ContentCursor`；同步侧 `SyncContentUseCase`、`VerifiedContent` | 已实现 | component `2c60ead`、`99c56c2`；全量 170/0/1，快照 11/11，旧 10 份 golden 未变，Checkstyle 0 |
| P3 写侧投影收敛 | `SqlContentProjectionRepository`、`SyncContentUseCase`、`AvatarStorageSink` | 已实现 | component `614c78c`、`05669a5`；全量 179/0/1，快照 11/11；`Documents` 已删除，sink 只做头像 |
| P4 收口 | content 架构规则、`content/CONTEXT.md`、契约基线与 E2E 更新 | 已实现 | component `ee7c690`；`ArchitectureRulesTest` 18/18、`clean test` 183/0/1、Checkstyle 0；E2E Java HTTP 24/24、Python 18/18、Java DB 22/22（0 失败、0 跳过；证据 `.tmp/test-evidence/20261203-1437-content-p4b/`） |

> 下文未标注“已实现”的类均为计划结构，不代表已交付。

## 2. 存储模型

### 2.1 表与行

内容只使用 PostgreSQL 库 `bap_user` 的 `bsocial_tx_record` 一张表；头像行与内容行同表，由生成列 `is_asset` 区分。内容行只在作者归属命中后写入，因此内容读侧不存在“未归属但已落库”的正常数据。表结构、生成列表达式与索引定义以[平台 PostgreSQL 存储实现](../../backend/存储-PostgreSQL平台-v0.6.0-20261202-0055.md) §3 与 [DDL](../../../../backend-worktree/ownword-identity-refactor/doc/DDL-平台PostgreSQL-v0.6.0-20261201-2100.sql) 为准，本文只列内容使用的列。

### 2.2 内容使用的列

| 列 | 规则 | 内容用途 |
| --- | --- | --- |
| `tx_id` | `text` 主键，`^[0-9a-f]{64}$` 检查 | 单条读取、同步幂等、分页游标 |
| `identity_key` | 作者 BAP ID；只写已归属内容 | 作者过滤、作者列表 |
| `data` | 完整 `BsocialDto` JSON，唯一事实源；写入不拆列 | 正文、编码、AIP 签名地址 |
| `timestamp` | 同步观测时间（epoch ms）；`bigint` | 列表排序与游标位置 |

`type`、`block`、`create_time`、`update_time` 为平台既有列，内容读侧不依赖其语义；`data` 由转换器保证合法 JSON，非法 JSON 在写入时被 `data::jsonb` 生成列拒绝。

### 2.3 内容使用的生成列

| 生成列 | 取值 | 内容用途 |
| --- | --- | --- |
| `root_txid` | `data.rootTxid` | 修订图与 versions 聚合 |
| `previous_txid` | `data.previousTxid` | 修订图前版关系 |
| `content_digest` | `data.contentDigest` | 单条与列表字段 |
| `byte_length` | `data.byteLength`（bigint） | 单条与列表字段 |
| `title` | `data.title` | 单条与列表字段 |
| `summary` | `data.summary` | 单条与列表字段 |
| `network` / `scope` | `data.network` / `data.scope` | 响应 `network`、`scope` |
| `is_asset` | `data.asset` 是否存在 | 作者列表排除头像行（`not is_asset`） |
| `signer` / `content_type` | `data.signatureAddress` / `data.bList[0].contentType` | 查询投影；当前读侧取 `aipList[0]`/`bList[0]`，两处同源 |

`asset_owner_bap_id` 只服务头像读取，内容不使用。生成列由 `data::jsonb` 计算，应用只写 `data`，避免双写漂移。

### 2.4 查询与索引

内容依赖的索引均为既有 DDL，不新增：主键 `tx_id` 用于单条读取与同步幂等；`idx_author_time (identity_key, timestamp DESC, tx_id DESC) WHERE NOT is_asset` 用于作者 keyset 分页；`idx_root_txid` 用于修订图与 versions。`findByRootTxids` 按 `root_txid in (...)` 取回同根行，`pageByAuthor` 用 `(timestamp, tx_id)` 严格小于的 keyset，不使用 offset。SQL 只在 `metanet4j-store-sql`，ownword 只调用 store 窄接口。

### 2.5 访问路径

| 能力 | 当前实现（已核实） | 目标结构 | 状态 |
| --- | --- | --- | --- |
| 内容单条/根/作者读 | `content/persist/SqlContentReader` 实现 `ContentReader` | 不变 | 已实现 |
| 投影归属查 | `ContentReader.findProjectionOwner` → `select identity_key from bsocial_tx_record where tx_id = ?` | 不变 | 已实现 |
| 作者展示 | `identity/persist/SqlAuthorProfileReader` 实现 `AuthorProfileReader`，读 `bap_id.identity` | 不变 | 已实现 |
| 内容写入 | `content/persist/SqlContentProjectionRepository` 构造 `BsocialDto` | 不变 | 已实现（P3） |
| 内容 HTTP | `content/web/ContentController` + `content/app/ReadContentUseCase` | 不变 | 已实现（P2） |

## 3. 写侧：同步请求中的内容路由

### 3.1 请求与前置校验

`POST /api/v1/transactions/sync` 仍只接受 `bapId`、`txid`、`rawTx` 三个键，`Idempotency-Key` 必须等于 `txid`，三键之外的多余或缺失键直接 400 `INVALID_REQUEST`。

| 校验 | 规则 | 失败 |
| --- | --- | --- |
| `bapId` | Base58 且解码为 20 字节 | 400 `INVALID_IDENTIFIER` |
| `txid` | 64 位小写十六进制，且等于 `Idempotency-Key` | 400 `INVALID_REQUEST` |
| `rawTx` | 小写十六进制，长度不超过 12 MiB | 400 `INVALID_TRANSACTION` |
| 交易与 TxID | `Transaction.fromHex` 成功，且复算 TxID 等于请求 `txid` | 422 `INVALID_TRANSACTION` / `TXID_MISMATCH` |
| 路由分类 | SDK `ProtocolClassifier`；`CONTENT` 与 `UNSUPPORTED_MIME` 进入内容解析 | 分类异常按 422 `INVALID_PROTOCOL` |

### 3.2 幂等与冲突

内容与头像路由在内容协议解析与作者归属前，先按 `txid` 查 `bsocial_tx_record`：

| 查询结果 | 行为 |
| --- | --- |
| 无记录 | 继续解析、归属、修订校验与写入；成功返回 201 |
| 有记录且作者等于请求 `bapId` | 不重复写，返回 200 |
| 有记录且作者是其他 `bapId` | 返回 409 `OPERATION_CONFLICT`，不覆盖 |

同一 `txid` 的重放不按 `operationId` 映射，也不保存同步状态；并发重放由主键与上述前置检查兜底，不新增锁。

### 3.3 协议解析与验签

`PostProtocol.decode`（已实现，`content/domain/PostProtocol.java`）按字段位置解析首输出，失败返回 422。要点：

- 脚本以 `006a`（OP_FALSE OP_RETURN）开头，字段数为 16 或 22；`B`、MAP 固定字段与 AIP 固定字段逐项匹配，AIP 签名按 Base64 交给 `AipHelper.verifySign`；
- 正文长度不超过 102400 字节，严格 UTF-8 解码，禁止 NUL，去空白后不得为空；
- 签名消息为 `0x6a` 加 AIP 之前的全部字段（含末尾 `|`）；
- 交易必须恰有一个含 OP_RETURN 的输出，且首输出金额为 0；
- 标题取首个顶层 H1，摘要取非标题顶层块文本、压缩空白后截断 180 个码点；
- 首版 `rootTxid` 取自身 `txid`、`previousTxid` 为空；22 字段版本额外解析 legacy 修订引用。

### 3.4 作者归属

`SyncContentUseCaseImpl` 用解析出的 `signer` 调用 `IdentityAttributionPort.resolve`，实现按 `bap_signer.address` 唯一命中：

- 命中且归属性 BAP ID 等于请求 `bapId`：`authorBapId` 为该值，`identityEvidenceStatus=verified`；
- 命中但归属性 BAP ID 与请求 `bapId` 不同：422 `IDENTITY_MISMATCH`，不写入；
- 未命中：`authorBapId=null`、`identityEvidenceStatus=missing`，同步返回 202，**不写 `bsocial_tx_record`**，之后按 `txid` 读为 404。

归属结果不单独落库，只用于本次响应与写侧判定。

### 3.5 修订校验

写侧在协议解析与作者归属之后、写入之前校验修订关系：

1. 以 `post.rootTxid` 与父版（`previousTxid` 对应行）的 `rootTxid` 组成根集合；
2. `findRootTxids` 取回同根节点，加上当前节点，构造 `ContentNode` 集合，交给 `ContentRelations.requireValid`；
3. 关系为 `invalid` 时返回 422 `INVALID_REVISION`；`incomplete`、`unverified`、`conflict` 不阻止写入，缺口与分支由读侧状态表达。

> 设计待决：核心认知 §7.5 与领域设计要求发生分支时停止继续追加；当前 `requireValid` 只拦 `invalid`，`conflict` 不阻止写入。这是基线既有行为，本次未改；若裁决以核心认知为准，写侧需补“父版已有后继则拒绝追加”的判定，并明确 422/409 语义。

### 3.6 投影字段

已归属内容经 `SyncContentUseCaseImpl` 构造 `ContentProjectionWrite`，由 `SqlContentProjectionRepository.apply` 写入 `BsocialDto`，再由 bsocial 转换器写入 `bsocial_tx_record.data`：

| 字段 | 取值 |
| --- | --- |
| `txId`、`identityKey` | 交易 ID、已归属作者 BAP ID |
| `network`、`scope` | 固定 `main`、`mainnet` |
| `eventTime` | 本次同步观测时间（epoch ms），对应 `bsocial_tx_record.timestamp` |
| `bList[0]` | `content`、`contentType=text/markdown`、`encoding=utf-8`、`length=byteLength` |
| `mapList[0]` | `cmd=SET`、`app=ownword`、`type=post`、`POST` 枚举 |
| `aipList[0]` | `algorithm`、`signatureAddress`、`signature`（Base64） |
| `signatureAddress` | 内容签名地址 |
| `rootTxid`、`previousTxid` | 修订引用；首版前版为空 |
| `contentDigest`、`byteLength`、`title`、`summary` | 解析结果 |

写入是单表单行 upsert，主键 `tx_id`；行已存在时 store 只更新 `block`，`data` 不可变。投影不写头像字段，不新增表、索引或第二套写路径。

### 3.7 状态与失败不落库

| 状态 | 条件 |
| --- | --- |
| 201 / 200 | 201 新内容已写入；200 同一 `txid`、同一作者的重放 |
| 202 | 未归属内容；不写 `bsocial_tx_record` |
| 409 | `txid` 已属于其他 `bapId` |
| 400 / 422 | 请求或协议错误，见 §5.4 |
| 503 | 存储不可用 |

解析、验签、归属与修订校验都在写入前完成，任一失败直接返回，不产生内容行；唯一写入是一次 `saveOrUpdateBsocialTx`，数据库失败映射 503。同步响应 `meta.source=storage`，不保存回执、待完成状态或重试记录。

## 4. 读侧：单条、作者列表与修订版本

### 4.1 数据路径

三条读侧路径（由 `ContentController` 调用 `ReadContentUseCase`）以 `bsocial_tx_record` 为唯一内容来源：`ContentReader` 负责单行、同根行、作者分页与投影归属；`AuthorProfileReader` 批量读 `bap_id` 的当前 ALIAS 资料；`TransactionEvidenceReader` 按 `txid` 实时读链上证据。不读同步回执、不读已删除的内容/头像/关系集合、不访问旧存储；没有表记录时返回 404，不做兜底查询。

### 4.2 单条内容

`GET /api/v1/contents/{txid}`：

1. 校验 `txid` 为 64 位小写十六进制，否则 400 `INVALID_IDENTIFIER`；`findById` 未命中返回 404，`data` 为 `{txid, status: "not-found"}`；
2. 以该行 `rootTxid`（为空则用自身 `txid`）取同根节点，`ContentRelations.resolve` 计算关系；
3. 组装 `proof`（实时链上证据）、`revision` 与 `authorDisplay`；
4. 状态：关系 `invalid` → 422；作者为空或关系 `incomplete` → 202；其余 200。202/422 也返回 `{data, meta}`，不是错误信封。

`data` 字段顺序固定为：`txid`、`vout`、`markdown`、`contentDigest`、`byteLength`、`mediaType`、`encoding`、`signer`、`title`、`summary`、`rootTxid`、`previousTxid`、`parserVersion`、`authorBapId`、`identityEvidenceStatus`、`firstObservedAt`、`network`、`scope`、`proof`、`revision`、`authorDisplay`。`vout` 恒为 0，`parserVersion` 恒为 2，`firstObservedAt` 为 epoch 毫秒转 `Instant.toString()`。

### 4.3 作者列表

`GET /api/v1/contents?authorBapId=&limit=&cursor=`：`authorBapId` 校验同 BAP ID，`limit` 取 1~50，越界 400 `INVALID_LIMIT`。绑定为 `author:<bapId>`，先按 keyset 取 `limit+1` 行，再取同根修订图；过滤后只保留本页 `txid`、作者等于请求作者、修订状态不等于 `invalid` 的项。每项字段与单条相同但去掉 `markdown`，`data` 为 `{items, nextCursor}`，有下一页时 `nextCursor` 才非空。

### 4.4 修订版本

`GET /api/v1/contents/{txid}/versions`：`txid` 校验同上；`findById` 未命中或该行 `rootTxid` 为空时返回 404。以 `rootTxid` 取同根修订图，过滤同根、作者非空且与目标行作者相同、修订状态不等于 `invalid` 的项。`data` 为 `{items, nextCursor, revision}`，`revision` 是请求 `txid` 的关系结论，`items` 字段同列表项。

### 4.5 proof 与链上观测

| 字段 | 来源 |
| --- | --- |
| `signatureStatus` | 已归属为 `valid`，未归属为 `unverified`；读侧不重新验签，行存在本身表示写入时验签通过 |
| `aipSignatureStatus` | 固定 `valid`；只有验签通过的内容才写入 |
| `signer` | `data.aipList[0].signatureAddress` |
| `identityEvidenceStatus` | 存储行有作者为 `verified`，无作者为 `missing`；读侧不重新归属 |
| `networkAccepted`、`confirmations` | 读取时实时查链；未受理或未知为 `null` |
| `blockTime` | 保留字段，证据模型未含，恒为 `null` |
| `observation` | `TransactionEvidence.toOrderedMap()` 或 `null`；键序 `txid`、`rawTx`、`visibility`、`networkAccepted`、`confirmations`、`identitySignature`、`outputs`、`observedAt` |

链上读取失败映射 502 `UPSTREAM_UNAVAILABLE` 或 `TXID_MISMATCH`；存储失败映射 503 `STORAGE_UNAVAILABLE`。`proof` 与 `observation` 不落库，不提供离线缓存。

### 4.6 authorDisplay

`authorDisplay` 键序为 `profile`、`source`、`observedAt`；`profile` 键序为 `name`、`type`、`bio`、`imageUrl`，无资料时整体为 `null`。

- 按页内作者去重后调用 `AuthorProfileReader.read`，读 `bap_id.identity` 的 ALIAS 原始 schema：`@type` → `type`、`description` → `bio`、`image` → `imageUrl`；
- 资料行缺失、`identity` 为空或 JSON 不可解析时三项均为 `null`；有资料时 `source=current-profile`，`observedAt` 取 `identityEventTime`，缺失回退 `timestamp`。

### 4.7 coverage 与 nextCursor

`coverage` 表示读取覆盖不完整，不声称全量历史；字段顺序为 `status`、`scope`、`provider`、`observedAt`、`historyComplete`、`recentWindowComplete`、`checkpoint`，当前固定为 `incomplete`、`mainnet`、`verified-transactions`、本次读取时间、`false`、`false`、`null`。

`meta` 键序为 `requestId`、`network`、`respondedAt`、`source`、`observedAt`、`scope`、`coverage`；`source` 为 `verified-transactions`，`network` 为 `main`。

`nextCursor` 是 base64url（无填充）的 JSON，载荷为 `binding`、`scope`、`firstObservedAt`、`txid`；`binding` 为 `author:<bapId>` 或 `root:<rootTxid>`。解码时校验绑定、`scope=mainnet`、时间可解析、`txid` 为 64 位十六进制，任一不满足返回 400 `INVALID_CURSOR`。P2 的 `ContentCursor` 必须能解码旧版游标，编码字节不要求与旧版逐字节相同。

### 4.8 与旧模型的边界

- 内容行不存在时 404，不回退同步记录、旧集合或请求参数；
- 202 只表示“作者未归属或修订关系不完整”，不表示链上确认中，也不表示待补全任务；
- `identityTxids`、`projectionStatus`、`operationId`、同步回执字段均不返回；
- 链上 `networkAccepted`/`confirmations` 是观测，不替代钱包广播回执。

## 5. 协议与错误码

### 5.1 内容协议

内容沿用 BitcoinSchema Post：`B + MAP(type=post) + AIP`，签名与交易封装按 AIP、BSV 公开规范执行。首输出布局：

```text
006a | B | 正文字节 | text/markdown | utf-8 | 分隔符 | MAP | SET | app | ownword | type | post
     | 16 字段：分隔符 | AIP | BITCOIN_ECDSA | signer | 65 字节签名
     | 22 字段：分隔符 | ownword.revision | 1 | ownword.rootTxid | root | ownword.previousTxid | previous | 分隔符 | AIP | BITCOIN_ECDSA | signer | 65 字节签名
```

其中“分隔符”指内容为 `|` 的字段，其余 `|` 为字段边界。

- 只有 `text/markdown` + `utf-8` 被接受，其他 MIME 返回 422 `CONTENT_UNSUPPORTED`；
- 正文超过 102400 字节返回 422 `CONTENT_TOO_LARGE`；非法 UTF-8、含 NUL 返回 422 `CONTENT_ENCODING_INVALID`；空白正文返回 422 `CONTENT_EMPTY`；
- 验签失败返回 422 `SIGNATURE_INVALID`；固定字段、字段数、输出布局不符返回 422 `INVALID_PROTOCOL`；
- 签名值与 AIP 地址按交易内字段解析，不依赖数据库中的展示字段。

### 5.2 legacy `ownword.*` 修订字段

22 字段版本中的 `ownword.revision=1`、`ownword.rootTxid`、`ownword.previousTxid` 是 v0.2.0 历史私有 MAP 扩展，已按[共有核心认知](../核心认知-共有.md#55-链上协议与互通性)与[核心认知 · Content](核心认知-Content.md#75-contentrevision)标记 legacy：

- 当前实现只在遇到 22 字段版本时解析这些字段，用于兼容 v0.2.0 历史记录；不新增、不扩展这些字段，也不作为新发布依据；字段值必须与 `rootTxid`、`previousTxid` 语义一致；
- 不扩展、不新增私有字段，不作为新 Revision 发布依据；新写入的修订关系只落在 `rootTxid`、`previousTxid` 及同名字段；
- 公开协议迁移、字段映射与第三方解析方式见[核心认知 · Content](核心认知-Content.md#12-待确认)。

### 5.3 修订关系判定

`ContentRelations.resolve` 对同根节点集合逐节点计算：

| 条件 | 结论 |
| --- | --- |
| 节点无作者（`authorBapId=null`） | `unverified` |
| 无 `previousTxid` | `valid`，`revisionNo=1` |
| 自引用（`txid` 等于 `previousTxid` 或 `rootTxid`） | `invalid` |
| 父版或根缺失、父/根作者为空、路径深度超过 512 | `incomplete` |
| 作者不一致、根不一致、根自身有前版、路径成环 | `invalid` |
| 父版关系不是 `valid` | 继承父版状态 |

同根有效节点中出现多个叶子时整组为 `conflict`，`latestKnownTxid=null`，`branches` 为按字典序的叶子；只有一个叶子时 `latestKnownTxid` 为该叶子。分支不以时间或交易 ID 决定胜者，读侧保留各版本。

上述取值为当前 `revision.status` 的读模型字符串，不是产品状态；产品命名与编号见[领域设计-Content](领域设计-Content-v0.1.0-20261203-1315.md) §6.5（`OQ-07`）。

### 5.4 错误码

| 状态 | 错误码 | 触发 |
| --- | --- | --- |
| 400 | `INVALID_IDENTIFIER`、`INVALID_REQUEST` | `txid`/`bapId` 形态非法；请求三键不符、`txid` 与幂等键不一致、NPE 或类型错误 |

> P2 复核修复：旧 `ContentApi.list` 对非法 `authorBapId` 未映射 `ProtocolException`，实际返回 500；P2 新增 `ProtocolException` 处理，按本节约定返回 400 `INVALID_IDENTIFIER`。这是相对重构基线的唯一对外状态码修正，已由 `list-invalid-author` golden 与 `ContentControllerTest` 固化，并在[契约基线 §8.2](../../../../backend-worktree/ownword-identity-refactor/doc/契约基线-identity-20261126-161500.md)登记。
| 400 | `INVALID_LIMIT`、`INVALID_CURSOR` | `limit` 不在 1~50；游标解码或绑定校验失败 |
| 409 | `OPERATION_CONFLICT` | `txid` 已属于其他 `bapId` |
| 422 | `INVALID_PROTOCOL`、`SIGNATURE_INVALID`、`INVALID_REVISION` | 协议字段或输出布局不符；AIP 验签失败；修订关系为 `invalid` 或 legacy 字段不符 |
| 422 | `CONTENT_UNSUPPORTED`、`CONTENT_TOO_LARGE`、`CONTENT_ENCODING_INVALID`、`CONTENT_EMPTY` | MIME 非 `text/markdown`；正文超 102400 字节；非 UTF-8 或含 NUL；正文为空 |
| 422 | `IDENTITY_MISMATCH` | 签名地址归属的 BAP ID 与请求 `bapId` 不同 |
| 422 | `INVALID_TRANSACTION`、`TXID_MISMATCH` | `rawTx` 不是合法交易；同步复算 TxID 与请求不符 |
| 502 | `UPSTREAM_UNAVAILABLE`、`TXID_MISMATCH` | 链上证据服务不可用或坏响应；证据交易复算不符 |
| 503 | `STORAGE_UNAVAILABLE` | 数据库读取或写入失败 |

`404` 与 `202` 走 `{data, meta}`，不产生 `error` 对象；400/409/422/502/503 走 `{error, meta}`，`error` 键序为 `code`、`retryable`、`field`。内容不新增错误码，不返回 PENDING、`operationId` 或 storage receipt。

## 6. 接口变化

| 接口 | 处理 |
| --- | --- |
| `GET /api/v1/contents/{txid}` | 保留；路径、状态码、字段与顺序冻结；`operationId=readContent`，`x-fid=F-API-06` |
| `GET /api/v1/contents` | 保留；`operationId=listContents`，`x-fid=F-API-07` |
| `GET /api/v1/contents/{txid}/versions` | 保留；`operationId=readContentVersions`，`x-fid=F-API-08` |
| `POST /api/v1/transactions/sync` | 保留；请求三键、201/202/200/409 与内容分支行为不变 |
| `GET /api/v1/transactions/{txid}/proof` | 本设计不实现；属 Identity 实现设计 §4.5.1 新增能力，代码未落地，另立任务 |
| `identityTxids`、`projectionStatus`、`operationId` 字段 | 保持删除，不恢复 |

接口冻结由 11 份 golden 逐字段锁定：P0 的 `read-ok`、`read-unattributed`、`read-incomplete`、`read-invalid-revision`、`read-not-found`、`read-invalid-identifier`、`list-page`、`list-invalid-cursor`、`versions-ok`、`versions-not-found`，以及 P2 复核新增的 `list-invalid-author`。P2 把快照测试改指 `ContentController` 后旧 10 份 golden 必须逐字节不变；OpenAPI 路径、`operationId`、`x-fid`、tag 由注解生成，不手写契约。

## 7. 验收影响与未覆盖

### 7.1 验收映射

[核心认知 · Content](核心认知-Content.md#11-可验证验收) 的验收项与本文关系：

| 编号 | 验收项 | 本文对应 |
| --- | --- | --- |
| 7 | Wallet 拒绝发布时 Cancelled，Draft 不变 | 属钱包与前端发布流程；后端内容读侧不参与，未在本设计验证 |
| 8 | 已广播未挖矿可显示 Published，确认状态单独展示 | 单条读取可返回 200，`proof.networkAccepted`/`confirmations` 未观测时为 `null`；202 不用于“确认中” |
| 9 | 修改 Published 产生新 Revision 与新交易，旧版本可访问 | 新交易生成新行；旧 `txid` 仍可单条读取；versions 按 `rootTxid` 返回同根版本 |

### 7.2 未覆盖

- **链上证据与 `blockTime`**：本机无链服务，`/contents/{txid}` 的 200 正常链上 `proof` 字段只覆盖 `null`/502 分支；真实 `networkAccepted`、`confirmations`、`observation` 未验证，`blockTime` 恒为 `null`。
- **多输出、乱序与并发**：当前实现只支持每条交易一个内容输出；多内容输出、输出顺序异常、同一 `txid` 并发重放未覆盖。
- **Revision 公开协议迁移**：legacy 字段只解析不扩展；当前实现未拒绝携带 22 字段 legacy 修订的新交易，迁移设计需同时明确读取兼容与写入侧约束；字段映射与第三方解析未完成。
- **公开媒体读取**：核心 §12 第 6 条未关闭；本设计只处理 `text/markdown`，不支持图片、视频、音频的读取与 MIME 协商。
- **OpenAPI 重新生成**：P4b 只跑 `OpenApiContractTest`（1/1），未重新导出契约 YAML；内容 E2E 已于 2026-12-03 运行，见 §7.4。

### 7.3 待确认

| 编号 | 事项 | 状态与负责人 |
| --- | --- | --- |
| Q1 | Revision 公开协议迁移：目标协议、字段映射、第三方解析与测试向量 | 未关闭；Content 与 Contracts 负责人，见[核心认知 · Content](核心认知-Content.md#12-待确认) |
| Q2 | 公开媒体读取：受支持 MIME、编码、载荷获取与不可用状态 | 未关闭；Content 与 Indexer 实施任务，见[核心认知 · Content](核心认知-Content.md#12-待确认) 第 6 条 |
| Q3 | 内容是否纳入 v0.1.0 产品验收与交付范围 | 未纳入；[v0.1.0 清单](../../versions/v0.1.0.yaml) 明确 Content 在目标外 |
| Q4 | 多输出内容交易与并发重放是否需要专门验收 | 未排期；本设计按单输出、单表单行写入记录现状 |

### 7.4 已核实证据

| 证据 | 结果 |
| --- | --- |
| golden 快照 | `src/test/resources/content-contract/` 11 份，覆盖 200/202/404/422/400、列表、versions、游标、`authorDisplay` 与非法作者 |
| 测试执行 | 本机 `target/surefire-reports` 汇总 183 个用例、0 失败、0 错误、1 skipped（`E2EFixturesGeneratorTest`）；`ContentContractSnapshotTest` 11/11、`PostProtocolTest` 6/6、`ArchitectureRulesTest` 18/18 |
| 契约稳定性 | P2 复核后 11 份 golden 与 HEAD 逐字节一致，P3/P4 未重录 |
| 静态检查 | `mvn -pl metanet4j-ownword verify -DskipTests` Checkstyle 0（`ee7c690` 证据） |
| 代码来源 | `content/web/ContentController.java`、`content/app/ReadContentUseCaseImpl.java`、`content/domain/PostProtocol.java`、`content/domain/ContentRelations.java`、`content/persist/SqlContentReader.java`、`content/persist/SqlContentProjectionRepository.java`、`identity/persist/SqlAuthorProfileReader.java`、`transaction/app/AvatarStorageSink.java` |
| 内容 E2E | Java HTTP 24/24、Python 18/18（P0 8 + P1 8 + local RD-11/RD-12）、Java DB 22/22，0 失败、0 跳过；内容用例 CT-03/07/08、RD-05/06/09 全绿；证据 `.tmp/test-evidence/20261203-1437-content-p4b/` |
| 未执行 | OpenAPI 重新生成、真实链上证据查询、并发与多输出实验 |
