# Identity 代码结构设计（OwnWord v0.1.0）

> 状态：部分结构已被[简化设计 v0.1.0](../../domain/identity/实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md)取代；回执、模拟模式与 operation 查询相关结构以新设计为准。
> 范围：`metanet4j-component` 单模块 `metanet4j-ownword` 内 Identity 域整体重构（模块与包改名、`web/app/domain/port/adapter/persist` 分层）；外部 HTTP/JSON/Mongo 契约零变化。
> 依据：[Identity 领域设计](../../domain/identity/领域设计-Identity-v0.1.0-20261126-150643.md)（结构、端口、状态）、[核心认知 · Identity](../../domain/identity/核心认知-Identity.md) 与[共有核心认知](../../domain/核心认知-共有.md) §5~§9（术语与边界）、[重构计划](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Identity代码结构重构-20261126-160500.md)（已定决策与阶段）。
> 存储与分流：当前实现见[实现设计-Identity-单一模式与简化存储](../../domain/identity/实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md)；v0.4.0 的存储统一与分流旧稿已于 2026-12-04 删除，本文只管分层、包与 HTTP 契约。
> 格式参照 [S01 代码结构](../../../../../../worksapces/_tasks/long-term-care-insurance-design/docs/代码设计/S01-服务履约与过程留痕/reference/code-structure.md)；模块定位见[职责结构](../../职责结构.md)，上下文协作见[上下文映射](../../domain/上下文映射-20261117-175100.md)。本文只写落类、落包、依赖方向与验证 seam。

## 1. 分层与依赖规则

```text
web (Controller + 查询/回执 DTO)
  -> app (UseCase 接口 + 实现，编排与事务边界)
     -> domain (值对象、协议验证器、归属策略)
     -> port (跨上下文读写接口 + 不可变 model)
  persist (Mongo 读取/写入) 实现 port
  adapter (外部 HTTP、文件系统) 实现 port
```

- `web` 只依赖 `app` 与 `common`；不出现 `org.bson.Document`，不引 `domain`/`persist`/`adapter`。
- `app` 依赖 `domain`、`port`；不依赖其他上下文的 `web`/`app`。
- `domain` 只依赖 JDK、BSV SDK 与 `common.api` 的错误语义；禁 `org.bson`、`org.springframework`、`com.mongodb`、`java.net.http`、Jackson。
- `port` 只放接口与不可变 model，可引用 `domain` 的值对象；`domain` 不反向依赖 `port`。
- `persist`、`adapter` 实现 `port`，由 Spring 注入 `app`；`web` 不直接调用。
- Content、Transaction 只经 `identity.port` 与 `common` 助手协作；不直读 identity 的 Mongo 集合作为领域证据。
- 不建 controller → service → manager → repository 的转发链：UseCase 编排分支与幂等，协议与归属规则置于 `domain`。
- 本仓没有 `@Profile("local")` 桩；环境差异由 `common.runtime.OwnWordRuntime` 的 mode 表达，见 §11。
- 以上依赖方向由 `ArchitectureRulesTest` 源码扫描校验，见 §12。

## 2. 包结构

```text
com.metanet4j.ownword
├── OwnWordApplication.java
├── common
│   ├── api/ApiError.java                      # status / code / field
│   ├── web/RequestBoundary.java               # Origin 白名单与请求体上限
│   ├── web/ApiResponses.java                # {data,meta} 与 {error,meta} 构造
│   ├── runtime/OwnWordRuntime.java            # mode、资产目录、HttpClient、OWNWORD_* 环境
│   ├── protocol/ProtocolCodec.java            # BAP/AIP/MAP/B 常量与 bytes/text/hash/identifier/compactJson
│   └── health/HealthController.java, HealthPort.java, MongoHealthAdapter.java
├── identity
│   ├── web
│   │   ├── IdentityController.java            # /identities/{bapId}、/identity-operations/{id}、/operations/{id}
│   │   └── IdentityAssetController.java       # /assets/{id}
│   ├── app
│   │   ├── ResolvePublicIdentityUseCase.java（+Impl）
│   │   ├── QueryIdentityOperationUseCase.java（+Impl）
│   │   ├── ReadIdentityAssetUseCase.java（+Impl）
│   │   ├── VerifyIdentityTransactionUseCase.java（+Impl）
│   │   ├── ResolveIdentityAttributionUseCase.java（+Impl）
│   │   └── dto/IdentityDtos.java              # 唯一 Web DTO 容器，静态 record
│   ├── domain
│   │   ├── BapId.java
│   │   ├── IdentityProfile.java
│   │   ├── VerifiedTransaction.java, VerifiedOutput.java
│   │   ├── IdentityProtocolVerifier.java
│   │   ├── AvatarProtocol.java, AvatarAsset.java
│   │   ├── AuthorOwnership.java, IdentityAttributionResolver.java
│   │   └── IdentityResolution.java
│   ├── port
│   │   ├── IdentityProjectionReader.java, IdentityOperationReader.java
│   │   ├── SyncReceiptReader.java, IdentityCurrentAddressReader.java
│   │   ├── ChainObservationReader.java, PublicBapProfileReader.java
│   │   ├── AvatarAssetReader.java, AvatarAssetStore.java
│   │   ├── IdentityAttributionPort.java
│   │   └── model/*.java                       # IdentityProjectionView、OperationView、TransactionEvidence、ChainObservation 等
│   ├── persist
│   │   ├── MongoIdentityProjectionReader.java, MongoIdentityOperationReader.java
│   │   ├── MongoSyncReceiptReader.java, MongoIdentityCurrentAddressReader.java
│   │   ├── MongoAvatarAssetReader.java
│   │   └── record/*Record.java                # 显式记录类承接 Mongo 结果，见 §7
│   ├── adapter
│   │   ├── WhatsOnChainTransactionReader.java
│   │   ├── OneSatPublicBapReader.java
│   │   └── FileAvatarAssetStore.java
│   └── CONTEXT.md
├── content
│   ├── ContentApi.java, PostProtocol.java, ContentRelations.java
│   └── CONTEXT.md
└── transaction
    ├── web/TransactionController.java          # GET /transactions/{txid}
    ├── app/ReadTransactionEvidenceUseCase.java（+Impl）
    ├── TransactionSyncApi.java                 # POST /transactions/sync
    └── CONTEXT.md
```

- `identity/app/dto/IdentityDtos` 是唯一 Web DTO 容器；不新建 `identity/common` 包，共享能力上移到 `common`。
- `GET /api/v1/transactions/{txid}` 本轮迁到 `transaction/web/TransactionController` + `transaction/app/ReadTransactionEvidenceUseCase`，契约不变；Transaction 上下文其余能力继续在 `transaction` 内演进。
- `content`、`transaction` 本轮只做机械迁移与调用适配，不重构其业务规则；`ContentApi` 改为注入 `IdentityAttributionPort`。

## 3. 能力类职责

| 能力 | 公开面 | 领域承载 | 说明 |
| --- | --- | --- | --- |
| 公共身份读取 | `ResolvePublicIdentityUseCase`、`IdentityController` | `IdentityResolution`、`IdentityProtocolVerifier`、`BapId` | 已实现三路分支（投影、模拟存储、上游未知）；本次重构只把分支搬进用例，覆盖判定仍为 TODO |
| 操作与回执查询 | `QueryIdentityOperationUseCase`、`IdentityController` | `OperationView`（无领域对象） | 已实现（回执优先、操作兜底、字段白名单）；本次重构保持字段与顺序 |
| 头像资产读取 | `ReadIdentityAssetUseCase`、`IdentityAssetController` | `AvatarAsset`、`AvatarProtocol` | 已实现（新旧集合回退与三个响应头）；本次重构把读取搬进用例 |
| 交易证据读取 | `ReadTransactionEvidenceUseCase`、`TransactionController` | `TransactionEvidence`、`ChainObservation` | 已实现（存储优先、链上回读）；本次重构抽到 transaction 侧，契约不变 |
| 同步写侧身份段 | `VerifyIdentityTransactionUseCase` | `VerifiedTransaction`、`VerifiedOutput`、`IdentityProfile` | 已实现于 `TransactionSyncApi` 内联；本次重构抽出，分支顺序与错误码不变 |
| 作者归属 | `ResolveIdentityAttributionUseCase`、`IdentityAttributionPort` | `IdentityAttributionResolver`、`AuthorOwnership` | 已实现（simulated 限量原型，live 未验证）；本次重构把 `ContentAuthors` 移入 identity |
| 健康检查 | `HealthController` | 无 | 已实现于 `IdentityApi`；本次重构移入 `common/health` |
| 身份可用性 | 无 HTTP 面 | `IdentityAvailabilityPolicy`（未落地） | TODO：只留端口与规则占位，不暴露管理接口 |
| 身份销毁 | 无 | `IdentityDestructionPolicy`（未落地） | TODO：不新增路径与字段 |
| 投影写入 | 无 | `IdentityProjectionRepository`（未落地） | TODO：`identity_projection` 本轮只读 |
| 密钥历史与轮换 | 无 | `SigningPathAt`、`RotationHistoryResolver`（未落地） | TODO：live 模式保持 `history-coverage-unknown` |

## 4. 领域结构

本域没有可写聚合：链上事实的写侧权威在 Wallet、Transaction 与 Chain Query，本域只有证据引用、可重建投影与只追加可用性记录（[领域设计 §2.1](../../domain/identity/领域设计-Identity-v0.1.0-20261126-150643.md)）。下表只映射当前代码实际落地的子集；编号引用领域设计，不复制定义表。

| 结构 | 领域编号 | 当前代码落点 | 本轮处理 |
| --- | --- | --- | --- |
| 身份标识 | `V-ID-01` `BapId` | `IdentityProtocol.identifier`、`IdentityProtocol.bapId` | 本次重构：值对象 `BapId`，不接受裸 `String` |
| 声明验签与签名证明 | `V-ID-03`、`D-ID-09` | `IdentityProtocol.verify` | 本次重构：`VerifiedOutput`（逐输出）加 `VerifiedTransaction` |
| 资料与摘要 | `E-ID-02`、`PR-A02`~`PR-A05` | `IdentityProtocol.profile`、`IdentityProtocol.profileDigest` | 本次重构：`IdentityProfile`；摘要需 golden 对齐，见 §10 |
| 图片证据 | `V-ID-03`、`D-ID-08` 原型 | `AvatarProtocol.decode`、`AvatarProtocol.Asset` | 本次重构：`AvatarAsset`，去 BSON |
| 归属结论 | `V-ID-06`、`D-ID-20` | `ContentAuthors.resolve`、`ContentApi.bindAuthor` | 本次重构：`AuthorOwnership`；只落 `ATTRIBUTED`、`UNATTRIBUTED`、`UNKNOWN`，`CONFLICT` 仅地址歧义分支，其余 TODO |
| 公共查询结果 | `Q-ID-01` | `identity_projection` 读取与上游探测 | 本次重构：`IdentityResolution` 按现有代码实际取值映射：`unknown`、`stored`、`incomplete`、`empty`；live 投影的 `kind` 原样透传；`published`、`destroyed`、`not-published` 属设计目标，本轮不新增、不推断 |
| 身份与资料投影 | `D-ID-10`、`D-ID-11` | 只读消费 | 本轮保持只读；写入管线 TODO |
| 可用性记录 | `D-ID-16`、`D-ID-17`、`D-ID-21` | 无 | TODO：只留端口 |
| 销毁证明 | `V-ID-05`、`D-ID-18`、`D-ID-19` | 无 | TODO：只留端口 |
| 会话、意图与当前输入 | `D-ID-01`、`D-ID-02`、`D-ID-05` | 不在本仓，由前端与 Wallet 持有 | 不落地；原 `D-ID-03`/`D-ID-04` 已按 2026-12-18 决策删除 |

- 一条链上数据最多一个 `ATTRIBUTED`；地址歧义时返回空，不擅选其一。
- 投影可丢弃重建，重建不得清除可用性记录；本轮不写投影，也不伪造投影。
- `domain` 不出现 `org.bson.Document`；投影未映射字段的透传只发生在 `persist` 的 record 到 view 转换处，见 §7。
- simulated 结果不得提升为主网证明；live 归属保持未验证原因 `history-coverage-unknown`。

## 5. 端口

| 端口（领域设计 §4.3 名） | 本仓接口与主方法 | 提供方 → 使用方 | 状态 |
| --- | --- | --- | --- |
| `IdentitySignatureVerifier` | `IdentityProtocolVerifier.verify(List<String> scripts, BapId expected, IdentityProfile profile, String currentAddress)` | domain → app | Implemented（现 `IdentityProtocol.verify`） |
| `TransactionEvidenceReader` | `TransactionEvidence delivered(String txid)` | Transaction → identity app | TODO；本仓暂以回执读取端口直读，待 Transaction 提供后切换 |
| `ChainObservationReader` | `ChainObservation observe(String txid)` | Chain Query → identity app | Partial（现 WhatsOnChain details 分支） |
| `PublicBapProfileReader` | `PublicBapObservation read(BapId bapId)` | 公共 BAP → identity app | Partial（上游只取状态码，不解析正文） |
| `PublicBapHistoryResolver` | `KeyHistory resolve(BapId bapId)` | 公共 BAP 与 Indexer → identity app | TODO |
| `RotationHistoryResolver` | `Rotation resolve(BapId bapId, String txid)` | 公共 BAP 与 Indexer → identity app | TODO |
| `IdentityDestructionResolver` | `DestructionCandidate resolve(BapId bapId)` | Indexer → identity app | TODO |
| `BindingQueryPort` | `BindingSummary read(BapId bapId)` | Artifact → identity app | TODO |
| `DomainEventPublisher` | `void publish(IntegrationEvent event)` | identity app → 消息 | TODO（本轮不发布事件） |
| `IdentityProjectionRepository` | `save`、`rebuild` | identity app → persist | TODO（无写管线） |
| `IdentityAvailabilityRepository` | `append(Record)`、`current(BapId)` | identity app → persist | TODO |
| `IdentityAvailabilityReader` | `AvailabilityView read(BapId bapId)` | identity → Transaction、Content 等 | TODO |
| `IdentityDestructionReader` | `DestructionView read(BapId bapId)` | identity → Transaction、Content 等 | TODO |
| `IdentityAttributionReader` | `IdentityAttributionPort.resolve(AuthorEvidenceQuery query)` | identity → Content、Transaction | Partial（simulated 可 `ATTRIBUTED`，live 仅未验证） |
| `-` | `IdentityProjectionReader.byBapId(BapId)` | persist → app | Partial（只读路径已用） |
| `-` | `IdentityOperationReader.byOperationId(String)` | persist → app | Partial |
| `-` | `SyncReceiptReader.byOperationId(String)`、`byTxId(String)` | persist → app | Partial |
| `-` | `IdentityCurrentAddressReader.currentAddress(BapId)` | persist → app | Partial（三路兜底已实现） |
| `-` | `AvatarAssetReader.byAssetId(String)` | persist → app | Partial（含旧集合回退） |
| `-` | `AvatarAssetStore.read(String assetId)`、`write(String assetId, byte[] bytes)`、`exists(String assetId)` | adapter → app | Partial（读已实现，写仍走 `transaction`） |

- 端口 model 放 `identity/port/model`，不建 `PortModels` 大容器；`model` 内的记录类不依赖 Spring 与 BSON。
- 领域设计的 `IdentitySignatureVerifier` 由 `identity.domain.IdentityProtocolVerifier` 承担，不另建只有一个实现的接口，避免纯转发层。
- 领域设计的 `IdentityAttributionReader` 在本仓接口名为 `IdentityAttributionPort`，是同一出口，不做两个归属接口。
- 失败语义沿用领域设计：来源不可用返回 `UNKNOWN`，材料缺失返回 `EVIDENCE_INCOMPLETE`；本轮不产出该错误码，见 §8。

## 6. 查询模型与写侧校验结果

本域没有 `CommandAck`。写侧只做身份校验与证据登记，不产生"命令已受理"的通用回执；回执就是既有 `GET`、`POST` 返回的 JSON 视图。

| 结果类型 | 位置 | 承载内容 | 对应现有 JSON 字段 |
| --- | --- | --- | --- |
| `IdentityResolution` | domain | 公共查询结论 | `kind`、`bapId`、`scope`、`profile`、`idTxid`、`profileTxid`、`signatureStatus`、`indexCoverage`、`currentAddress`、`missingFields`、`networkAccepted` |
| `OperationView` | port/model | 白名单操作视图（`/operations/{id}`） | `operationId`、`kind`、`bapId`、`txid`、`status`、`broadcastMode`、`identitySignature`、`networkAccepted`、`contentDigest`、`revision`、`observation`、`createdAt`、`updatedAt` |
| `IdentityOperationView` | port/model | 完整公开投影（`/identity-operations/{id}`、同步回执的 `data`） | 回执文档去掉 `_id`、`createActionArgsJson`、`activeIdentity` 后的剩余字段 |
| `TransactionEvidence` | port/model | 交易证据视图 | `txid`、`rawTx`、`visibility`、`networkAccepted`、`confirmations`、`identitySignature`、`outputs`、`observedAt` |
| `AvatarAsset` | domain | 图片资产与字节 | `assetId`、`txid`、`vout`、`bapId`、`signer`、`uri`、`contentType`、`byteLength`、`contentHash` |
| `VerifiedTransaction`、`VerifiedOutput` | domain | 写侧身份校验结论 | 落库键 `identitySignature`、`currentAddress`、`profile`、`profileDigest`；逐输出 `vout`、`bapId`、`type`、`signer`、`signatureStatus`、`lockingScript`、`rootAddress`、`currentAddress`、`profile` |

- 不新增字段：上表右列即当前可用字段全集；契约草案中的 `availability`、`destroyedTxid`、`attributionStatus`、`attributionBapId` 当前代码不产出，本轮不新增。
- 顺序与空值：已知字段按现有构造顺序输出；`null` 字段显式保留（如 `profile: null`、`observedAt: null`），不省略、不换默认值。
- `meta` 不是领域模型字段：普通响应分支的 `observedAt` 取响应时点，模拟存储分支取最新 `updatedAt`，上游未知分支的 `source` 与 `observedAt` 都为 `null`；重构后逐分支保留。

## 7. 持久化

Mongo 承担已同步回执、身份投影与资产记录。本仓没有 MyBatis DO、Mapper 或 XML，不套用 S01 的 `*DO`、`*Mapper` 结构。

| 集合 | 用途与索引 | 本仓访问 | 本轮 |
| --- | --- | --- | --- |
| `identity_operations`、`simulated_operations` | 操作与当前地址兜底；`operationId` 唯一，`activeIdentity` 部分唯一 | 只读（`MongoIdentityOperationReader`） | 查询条件与排序不变；本模块无写入 |
| `chain_sync_receipts`、`simulated_sync_receipts` | 同步回执；`operationId` 唯一、`txid` 唯一 | 读（`MongoSyncReceiptReader`），写仍归 `transaction` | identity 侧只读，写入路径与索引不变 |
| `identity_projection` | 公共身份投影；`bapId` 唯一 | 只读（`MongoIdentityProjectionReader`） | 不新增写入管线，不伪造投影 |
| `chain_avatar_assets`、`simulated_avatar_assets`、`avatar_assets` | 资产记录；`assetId` 唯一 | 只读（`MongoAvatarAssetReader`） | 保留新旧集合回退；旧集合不再写 |
| `chain_events` | 同步事件；`network`+`txid`+`vout` 唯一 | 写（`transaction`） | 行为不变，不迁入 identity |
| `chain_contents`、`simulated_contents` 等 | 内容与关系 | `content` | 不在本轮范围 |

- `org.bson.Document` 只允许出现在 `persist` 与 `adapter` 内部；`domain`、`app`、`web` 均不出现，控制器与 UseCase 不返回 `Document`。
- 查询结果用显式记录类承接（`persist/record/*Record`），不用 `Map` 承接数据库结果；唯一例外是投影与回执的未映射字段透传，用一个 `extraFields` 有序容器，集中在 record 到 port model 的转换处，字段定型后删除。**该例外已获批准**（2026-11-26 用户裁决：保外部契约零变化）：与 `code-rules.md`「数据库返回的数据必须用实体类接受，不允许使用 Map」有张力，仅限 persist 内的未映射字段透传，登记删除条件——`identity_projection` schema 定型后改为显式字段并删除该容器。
- 索引创建由 `persist` 内的实现负责，不再写在控制器构造器里：身份读侧 4 个（操作 `operationId`、操作 `activeIdentity` 部分索引、`chain_events` 三元组、投影 `bapId`），同步回执 3 个（回执 `operationId`、回执 `txid`、资产 `assetId`）。
- 事务边界：本域查询不开事务；写侧证据登记沿用单文档写入加唯一索引兜底，本轮不引入多文档事务。

## 8. DTO 与契约

- 响应信封 `{data, meta{requestId, network, respondedAt, source, observedAt}}`；错误信封 `{error{code, retryable, field}, meta}`，`retryable` 等于 `status >= 500`。
- `RequestBoundary` 直写的错误 JSON 没有 `field` 键，与 `ApiError` 信封不同；这是现存的故意差异，重构后保持，并作为契约快照的已知样例登记。
- 字段名、字段顺序、空值字段、数组顺序、状态码、错误码、响应头全部冻结；不改路径，不改 header。
- DTO 用 `IdentityDtos` 的静态 record 承接；未定型投影字段的透传允许一个 `Map` 字段，不跨三层。
- 契约由本模块代码注解生成：springdoc 3.1.1 在运行期产出 `target/openapi/ownword-api.yml`，`@OwnWordApi` 提供 `x-*` 扩展；生成物见 [OpenAPI](../../contracts/openapi/ownword-generated-v0.4.0-20261126-1800.yaml)，不手写契约字段。
- 不为"更类型化"改 JSON 形态，也不虚构契约字段。

| 调用端 | 模块 | 功能点 | Method | Path | 请求 VO | 响应 VO | 副作用 | 幂等 | 兼容说明 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| ownword-web | identity | `F-ID-05` 公共身份 | GET | `/api/v1/identities/{bapId}` | 路径参数 | `IdentityDtos.IdentityResponse` | 无写库；向上游发 GET | 是 | 不变 |
| ownword-web | identity | 操作回执（兼容） | GET | `/api/v1/identity-operations/{id}` | 路径参数 | `IdentityDtos.OperationResponse` | 无 | 是 | 不变；客户端迁移前不可删 |
| ownword-web | identity | 操作白名单 | GET | `/api/v1/operations/{id}` | 路径参数 | `IdentityDtos.OperationResponse` | 无 | 是 | 不变 |
| ownword-web | identity | 资产读取 | GET | `/api/v1/assets/{id}` | 路径参数 | `byte[]` 加 3 个响应头 | 缺文件时按回执回写本地缓存 | 是 | 不变 |
| ownword-web | transaction | 交易证据 | GET | `/api/v1/transactions/{txid}` | 路径参数 | `IdentityDtos.OperationResponse` 或 `IdentityDtos.TransactionResponse` | 无，链上只读 | 是 | 不变 |
| wallet | transaction | 同步写 | POST | `/api/v1/transactions/sync` | `TransactionSyncRequest`（契约 schema）加 `Idempotency-Key` | `IdentityDtos.OperationResponse`（复用身份侧回执视图，与现行为一致） | 写回执、`chain_events`、资产文件 | `operationId`、`txid` 双键 | 不变 |
| ops | common | 健康检查 | GET | `/health` | 无 | 健康视图（`ready`、`mongo`、`chain`、`broadcastMode`） | 无 | 是 | 不变 |

| 状态 | 错误码 | 触发点 | 本轮 |
| --- | --- | --- | --- |
| 400 | `INVALID_IDENTIFIER`、`INVALID_REQUEST`、`INVALID_PROFILE`、`INVALID_TRANSACTION` | 标识格式、请求体键集、资料字段、交易体格式 | 冻结 |
| 403 | `ORIGIN_MISMATCH` | POST 的 `Origin` 不在允许集合，过滤器直写 | 冻结；该信封无 `field` |
| 404 | `OPERATION_NOT_FOUND`、`TRANSACTION_NOT_FOUND`、`ASSET_NOT_FOUND` | 回执、操作、交易、资产均未命中 | 冻结 |
| 409 | `OPERATION_CONFLICT` | 同 `operationId` 换 TxID，或同 TxID 换 `rawTx`、`bapId` | 冻结 |
| 413 | `REQUEST_TOO_LARGE`、`ASSET_TOO_LARGE` | 请求体超限、图片超过 5 MiB | 冻结 |
| 415 | `ASSET_UNSUPPORTED` | 图片格式不在 PNG、JPEG、WebP | 冻结 |
| 422 | `INVALID_PROTOCOL`、`SIGNATURE_INVALID`、`SIGNATURE_MISSING`、`IDENTITY_MISMATCH`、`PROFILE_CHANGED`、`ASSET_INVALID`、`ASSET_NOT_VERIFIED`、`TXID_MISMATCH` | 协议结构、验签、身份不符、资料变更、资产证据 | 冻结 |
| 429 | `ASSET_QUOTA_EXCEEDED` | 资产目录超出配额 | 冻结 |
| 502 | `UPSTREAM_UNAVAILABLE`、`TXID_MISMATCH` | 上游不可用、链上回读 TxID 不符 | 冻结 |
| 503 | `STORAGE_UNAVAILABLE`、`ASSET_STORAGE_UNAVAILABLE` | Mongo 异常、文件读写失败、哈希不符 | 冻结 |

## 9. CONTEXT.md

`identity/CONTEXT.md` 一份，不超过 80 行，模板如下。

```markdown
# identity

## Purpose
按 BAP ID 提供公共身份读取、操作回执、头像资产与写侧身份验签，并向其他上下文输出唯一归属结论。

## Domain language
| Term | Meaning |
| --- | --- |
| BapId | 身份稳定标识，协议原值，不派生第二份身份 |
| IdentityProfile | 当前资料投影的校验视图，含 name、type、bio、imageUrl |
| VerifiedOutput | 单个输出上的 BAP 声明与验签结果 |
| IdentityResolution | 公共查询结论，不等于身份实体或可用性 |
| AvatarAsset | 由 B+MAP+AIP 输出解析出的图片与元数据 |
| AuthorOwnership | 签名地址到 BAP ID 的历史归属结论 |

## Boundaries
- Public surface: ResolvePublicIdentityUseCase、QueryIdentityOperationUseCase、ReadIdentityAssetUseCase、ReadTransactionEvidenceUseCase、VerifyIdentityTransactionUseCase、ResolveIdentityAttributionUseCase
- Depends on: common、identity.port、identity.domain
- Used by: content（归属）、transaction（写侧身份段）、explorer（后续）

## Invariants
- 无签名、验签失败、历史不足、地址歧义时不填作者。
- 投影只读，不写 identity_projection；可用性与销毁本轮未实现。
- 不构造、签名或广播交易，不保存私钥。
- domain 不出现 BSON，web 不返回 Document，JSON 字段与顺序不变。

## Key flows
- 公共身份：IdentityController → ResolvePublicIdentityUseCase → 投影读取、模拟存储、上游探测三选一。
- 操作回执：回执集合优先，操作集合兜底，白名单裁剪字段。
- 资产：资产记录加本地文件，缺文件时按回执回写并校验哈希。
- 写侧验签：TransactionSyncApi → VerifyIdentityTransactionUseCase → 分派 protocol 分支，产出 VerifiedTransaction。
```

必须写对的内容：`Purpose` 说清"给谁什么"；`Domain language` 覆盖 `BapId`、`IdentityProfile`、`VerifiedOutput`、`IdentityResolution`、`AvatarAsset`、`AuthorOwnership`；`Boundaries` 只列 6 个 UseCase 与端口依赖，不列实现类；`Invariants` 写不可修复的故意取舍（投影只读、无可用性、无销毁）；`Key flows` 给 3 到 4 条并指向 UseCase 方法。`content/CONTEXT.md` 重建时同样处理。

## 10. 骨架范围

已完成：

- 目标结构、现类迁移映射与验证 seam（本文档 §1~§13）。
- P0 契约基线：`baseline-src` 在 `6bdeaaf`；模块 `clean test` 6/6；simulated 19 / live 18 快照，两次独立采集逐字节一致。
- P1 结构重命名已完成（commit `9f8eb40`，groupId `0836fd4`）：模块目录与 POM、包名 `com.metanet4j.ownword`、`common` 与 `identity` 骨架已建，Content、Transaction、测试机械移动；6/6，Checkstyle 194。
- P2 领域纯化已完成（commit `cfe2304`）：`BapId`、`IdentityProfile`、`VerifiedOutput`、`IdentityProtocolVerifier`、`AvatarAsset`、`AuthorOwnership`、`IdentityAttributionResolver`、`IdentityResolution`、`ProtocolCodec`；domain 禁用 import 与 `Document` 引用均为 0；摘要 16 条 golden；32/32，Checkstyle 134。
- P3 读侧分层已完成（commit `11cdc7c`）：`IdentityController`/`IdentityAssetController`/`TransactionController` 只做 HTTP；读用例、`identity/port`、`persist`、`adapter`、`OwnWordRuntime`、`ApiResponses`、`common/health` 落位；`GET /transactions/{txid}` 迁 transaction 侧；74/74，Checkstyle 43；契约 `diff -r` 为空。
- P4 写侧身份收拢已完成（commit `dddd9e0`）：`VerifyIdentityTransactionUseCase`、`VerifiedTransaction`、`ResolveIdentityAttributionUseCase` + `IdentityAttributionPort`；`TransactionSyncApi` 身份段、`ContentApi` 归属改经 identity 端口；94/94，Checkstyle 43；契约 `diff -r` 为空。
- P5 架构与契约验证已完成（commit `cfa8a76` + `c60394a`）：`ArchitectureRulesTest` 12/12；读侧控制器异常映射收敛到 `common/web/ApiExceptionHandler`；`ContentApiAttributionTest` 4/4；117/117，Checkstyle 43；最终契约 simulated 19 / live 18 `diff -r` 与基线逐字节一致；报告 `doc/评审-identity-结构重构-20261126-182500.md`；追加 `a247367` 用 google-java-format 统一格式并启用模块级 Checkstyle 硬门禁（0 违规）。
- P6 springdoc API 契约已完成（commit `2c8072f` + `f6e20e4`）：`OwnWordApi`/`OpenApiConfig`，10 条路径全部 `@Operation/@OwnWordApi/@Tag`，5 类 `x-*` 与 `x-api-panorama` 10 行；生成契约作为单独文档 `spec/contracts/openapi/ownword-generated-v0.4.0-20261126-1800.yaml`，不手写契约；95/95，Checkstyle 43。

未生成 / 未验证：

- 身份可用性与门禁、销毁验证、Wallet 端口、`identity_projection` 写入管线、KeyHistory、Rotation、Binding 解析。
- 真实 OSS 与 1sat 完整适配；sync 4xx、assets 503/429、health 503、live indexing 分支未进契约基线。
- Content GET 端点（`/api/v1/contents*`）无 HTTP 基线；已有 `ContentApiAttributionTest` 覆盖归属边界。
- springdoc 生成的 schema 为 `Map→object`/`byte[]→string` 粒度，未逐字段建模；后续由类型化 DTO 注解驱动。
- `F-API-01..08` 是 API 面编号，尚无产品功能编号，待领域设计登记；`RequestBoundary` 的 403/413 不进入操作响应。
- `/v3/api-docs` 与 swagger-ui 默认暴露；生产需显式关闭或加访问控制。

残余风险（S5 已裁决）：

- ALIAS schema 由 BSON `Document.parse` 改为标准 JSON 严格解析；Mongo Extended JSON 或畸形 schema 的错误码与字段可能不同，记录不改行为。
- 资产回填路径对损坏回执的 null/非法 `bapId` 由旧 200 变 400，已用单测锁定当前行为。
- `ResolvePublicIdentityUseCase.resolve(String)` 由 app 入口 `BapId.of` 校验（web 不引 domain），与 §11「跨层不传裸 String」字面有张力，保留。
- 投影/回执未映射字段在 persist 内用有序容器透传（已批准），schema 定型后删除。
- 读侧 web 的 `MongoException` 依赖已修复（`cfa8a76`），控制器异常映射统一到 `common/web/ApiExceptionHandler`。
- `identity/domain` 依赖 `common.protocol.ProtocolCodec`（纯 JDK/BSV），与 §1「只依赖 JDK、BSV SDK 与 common.api」字面有张力，保留。

本节是目标与缺口，不表示已完成；不得把 TODO 当作已实现。

## 11. 命名

- 模块坐标 `com.metanet4j.ownword:metanet4j-ownword`，包根 `com.metanet4j.ownword`；分层包用小写单数（`web`、`app`、`domain`、`port`、`adapter`、`persist`）。
- 类名 UpperCamel，方法名与变量名 lowerCamel，不含数字与下划线；既有类 `ApiError`、`RequestBoundary` 保留原名，改名不属于本轮范围。
- UseCase 用动宾结构加 `UseCase` 后缀，方法用业务动词：`resolve`、`query`、`read`、`verify`、`resolveAttribution`。
- 值对象至少 `BapId`：跨层不传裸 `String`；`txid`、`assetId` 本轮仍以 `String` 承载，但入口必须先过格式校验，引入 `TransactionId`、`AssetId` 不在本轮范围。
- 端口后缀固定：读 `XxxReader`，文件与字节 `XxxStore`，跨上下文出口 `XxxPort`，可写持久化 `XxxRepository`（本轮仅 TODO）。
- Mongo 集合用小写 snake_case 复数，保持现名；模拟集合加 `simulated_` 前缀；`avatar_assets` 只作旧集合回退，不再写入。
- 错误码 UPPER_SNAKE，本轮冻结；新增错误码需先改契约再改代码。
- 事件用过去式（如 `IdentityPublicationVerified`），本轮不发布，只在 `DomainEventPublisher` 留 TODO。
- local 桩：本仓没有 `@Profile("local")` 桩与 `Local` 前缀规则；环境差异由 `OwnWordRuntime` 的 mode 表达，`simulated` 分支仍执行真实验签，不得当作假数据桩。

## 12. 测试 seam

- 存量：`PostProtocolTest` 的 6 个用例全部保留在同一测试类内；原直接使用 `ContentAuthors` 的用例（`resolvesRotatedAndHistoricalAuthorsFromSignaturesWithoutProjectionFlags`）改为调用 `IdentityAttributionResolver`，不删用例、不改断言口径。
- Domain：`IdentityProtocolVerifierTest` 用 `post-vectors.json` 的 identity 与 rotation 向量锁字段顺序、管道符、CRLF；`IdentityProfileTest` 锁资料校验与摘要金标准；`IdentityAttributionTest` 锁 root 到轮换到历史作者、地址歧义返回空；`AvatarProtocolTest` 锁图片校验。全部纯单测，不启动 Spring。
- App：mock `port` 验证分支顺序（投影优先、模拟存储、上游未知；回执优先、操作兜底；存储优先、链上回读；写侧 `ownershipVerified` 分派），用假端口，不起容器。
- Persist：`@SpringBootTest` 加本地 Mongo，验证集合回退、索引与字段形状；本轮不强制作为门禁。
- Controller：MockMvc standalone 加端口桩，断言路径、状态码、字段顺序、空值字段与三个响应头，并与 P0 基线快照逐项 diff。
- `ArchitectureRulesTest` 的规则清单：
  - `identity.domain` 不引 `org.bson`、`org.springframework`、`com.mongodb`、`java.net.http`、Jackson。
  - `identity.web` 不引 `persist`、`adapter`、`domain`。
  - `identity.app` 不引 `web`。
  - `content`、`transaction` 不出现 `identity_projection`、`identity_operations`、`chain_sync_receipts` 集合名字面量。
  - 领域签名不出现 `String bapId`。
  - 控制器与 UseCase 不返回 `org.bson.Document`。
  - 源码不残留 `com.metanet4j.api.ownword` 包引用。
  - 每个 UseCase 接口只有一个实现。
- 可执行命令：

```bash
export JAVA_HOME=$HOME/.sdkman/candidates/java/25.0.4.1-tem
MVN="$HOME/.sdkman/candidates/maven/3.9.16/bin/mvn -s $HOME/.m2/metanet4j-settings.xml -B"
cd metanet4j-component
$MVN -o -pl metanet4j-ownword clean test
$MVN -o -pl metanet4j-ownword verify -DskipTests
ls metanet4j-ownword/target/surefire-reports/
```

判定看 `target/surefire-reports/` 的执行数：原有 6 个 `PostProtocolTest` 用例必须仍在执行，`verify` 的 Checkstyle 以 194 条基线不新增为准。

## 13. 附录：现类迁移映射（当前 → 目标）

| 现文件（行数） | 目标落点 | 处理 |
| --- | --- | --- |
| `IdentityApi`（434） | `identity/web/IdentityController`、`IdentityAssetController`、`transaction/web/TransactionController`、`transaction/app/ReadTransactionEvidenceUseCase`、`common/web/ApiResponses`、`common/runtime/OwnWordRuntime`、`common/health/*` | 拆分；读侧分支与错误映射逐项保留；交易证据端点迁到 transaction 侧 |
| `TransactionSyncApi`（394） | `transaction/TransactionSyncApi`、`identity/app/VerifyIdentityTransactionUseCase`、`identity/port/IdentityCurrentAddressReader`、`AvatarAssetStore` | 交易编排不动，身份段抽出 |
| `ContentApi`（446） | `content/ContentApi` | 规则不动；改注入 `IdentityAttributionPort` 与 `common` 助手 |
| `IdentityProtocol`（186） | `identity/domain/IdentityProtocolVerifier`、`BapId`、`IdentityProfile`、`VerifiedOutput`、`common/protocol/ProtocolCodec` | 去 BSON 与 Spring，保留验签与字段顺序 |
| `PostProtocol`（181） | `content/PostProtocol` | 规则不动；改用 `ProtocolCodec` |
| `AvatarProtocol`（112） | `identity/domain/AvatarProtocol`、`AvatarAsset` | 去 BSON，图片校验保留 |
| `ContentAuthors`（78） | `identity/domain/IdentityAttributionResolver`、`AuthorOwnership`、`identity/port/IdentityAttributionPort` | 归属移入 identity，Content 经端口调用 |
| `ContentRelations`（78） | `content/ContentRelations` | 不动 |
| `RequestBoundary`（53） | `common/web/RequestBoundary` | 移动；信封差异保持 |
| `OwnWordApplication`（30） | 根包 `OwnWordApplication` | 只改包名 |
| `ApiError`（18） | `common/api/ApiError` | 移动；错误码冻结 |
| `PostProtocolTest`（6 用例） | `content/PostProtocolTest`，新增 `identity/domain` 领域测试 | 6 个用例留在原类；涉及 `ContentAuthors` 的用例改用 `IdentityAttributionResolver`，另补 `IdentityAttributionTest` |
