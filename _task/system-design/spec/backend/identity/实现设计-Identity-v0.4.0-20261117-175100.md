# Backend / Identity 实现设计（OwnWord v0.4.0 目标）

> **状态：needs-review。** 对应[Backend Identity 领域设计](../../domain/identity/领域设计-Identity-后端-v0.4.0-20261120-114539.md)和[Identity 跨端契约](../../domain/identity/领域设计-Identity-v0.4.0-20261117-175100.md)。本文件从已核实 Java 实现及[原后端 DDD 草案](../领域设计-Identity-v0.1.0-20261117-165000.md)提取后端职责，不以本次文档整理宣称 Java 重构已经完成。
>
> 边界：`TransactionSyncApi`、原交易接收、形状/TxID 校验、幂等和原始证据归 **Backend Transaction**；Backend Identity 只消费已同步证据和回执，完成签名归属、历史路径与投影。

## 1. 代码基线与职责

仓库：[metanet4j/metanet4j-component](https://github.com/metanet4j/metanet4j-component/tree/dev)，核实 `dev` HEAD 为 `fbb048eab9ff565ea2f4aff1bd01720b9240d407`；其 Maven `0.2.0` 是组件构建版本，不随 OwnWord v0.4.0 目标自动修改。

现有模块 `metanet4j-api-ownword/src/main/java/com/metanet4j/api/ownword/`：

| 类 | 已观察到的职责 | 后续领域分层建议 |
| --- | --- | --- |
| `IdentityApi` | `GET /api/v1/identities/{bapId}`、操作查询、来源与 Mongo 投影 | HTTP/Query Adapter；公共 IdentityResolution 不由 Controller 发明 |
| `TransactionSyncApi` | 原交易四字段校验、TxID、协议分派、幂等与同步 | TransactionSync Application + Adapter；交易协议规则通过 Verifier Port |
| `IdentityProtocol` | BAP 声明与签名解析/校验 | IdentitySignatureVerifier / BapProtocol Adapter |
| `AvatarProtocol` | 图片交易解析 | Profile 图片证据及缓存适配 |
| `ContentApi / PostProtocol` | 公开 Post/Revision 读写验证 | Content Context，复用通用交易同步与身份签名归属 |
| Mongo 集合与源模式 | 操作日志、原交易、身份与图片投影；simulated/live 隔离 | Projection Repositories + Blockchain Observation Ports |

本节是**只读代码审阅**，尚未检查当前全部运行服务与真实网络表现；不要假设新建的 Java Domain 包已经存在。

## 2. 后端领域应用服务

| Use Case / Port | 后端行为 | 核心不变量 |
| --- | --- | --- |
| `ResolvePublicIdentity` | 公共 BAP 来源 + 链上观测 + 覆盖，派生 published/not-published/unknown | 覆盖不足不能声称不存在 |
| `QueryTransaction / OrdinalEvidence` | 通过链与 Ordinal 查询支撑读取原交易、Proof、主链、输出及花费证据 | 钱包资产列表不是公共历史；字段缺失保持未知 |
| `SyncSignedTransaction` | 校验原交易、重新计算 TxID、精确幂等、逐笔身份签名与 BAP 归属 | 前端传入 `bapId` 只是期望值，不是作者证据 |
| `AttributeChainData` | 对任意链上业务数据定位签名位置与载荷 → 验签 → 按签名时路径归属 → 生成 V-ID-06 | 一条数据最多一个 BapId；无证据不填作者 |
| `BuildIdentityProjection` | 从已验证 ID/ALIAS/图片与密钥历史派生当前 Identity/Profile | 本地存储不是公共链真相 |
| `VerifyKeyRotation` | 依据签名发生时有效路径核验并保留历史 | BAP ID 稳定，不能只按当前地址判旧交易 |
| `ResolveCurrentBinding` | 通过 Artifact 公开证据查询 Current Binding | Identity 不维护第二套 Binding 写模型 |
| `DisableIdentity / EnableIdentity` | 按 BAP ID 追加可用性记录并发布 EV-ID-09；本期由受控数据维护触发，不提供管理接口 | 只追加、可审计；不改写链上证据 |
| `ResolveIdentityAvailability` | 向 Transaction、Reading 与公开查询提供可用性与门禁结果 | 停用或未知时写入口拒绝；不得用缓存放行 |
| `VerifyIdentityDestruction` | 解析 root 签名 `ID ... 0` 交易、校验 root 归属与签名、裁决链序并保留销毁证据 | 证据不足保持 ACTIVE/UNKNOWN |
| `ReplayObservedTransactions` | 幂等重放 rawTx 与可靠观测，修正投影 | 支持历史回放、重组与升级 |

设计建议是将端口和领域策略逐步从现有 Controller 拆出，保持已通过的测试、运行约束和外部 API 兼容；并不要求一次性更换模块、Mongo 或 Spring 配置。

## 3. Java 层边界

~~~text
HTTP Controller / Request Mapping
    ↓
Application Use Case（事务编排、幂等、恢复）
    ↓
Domain（BapIdentity、身份归属、不可变规则、事件）
    ↑
Ports ← Infrastructure (BAP/Bitcoin Verifier, Mongo, Indexer)
~~~

建议端口以[Backend Identity 领域设计 §5](../../domain/identity/领域设计-Identity-后端-v0.4.0-20261120-114539.md)为准：`TransactionEvidenceReader`、`ChainObservationReader`、`IdentitySignatureVerifier`、`PublicBapHistoryResolver`、`RotationHistoryResolver`、`IdentityProjectionRepository`、`BindingQueryPort`、`DomainEventPublisher`、`IdentityAvailabilityRepository`、`IdentityAvailabilityReader`、`IdentityDestructionResolver`、`IdentityDestructionReader`、`IdentityAttributionReader`。`TransactionSyncRepository` 属 Backend Transaction，不放在本上下文。端口是**目标架构**，不表示已存在同名 Java 接口。

`BapId / TransactionId / IdentitySignatureProof / ChainObservation` 采用不可混淆的值对象；格式检查不等于验证签名、所有权或公共存在性。私钥、Seed Phrase、WIF 永不进入后端。

### 3.1 钱包操作与公共查询的边界

本人身份发布、Profile 和 Rotation 执行由 Yours Wallet/SDK 管理。后端不新增 Root 控制型初始化许可接口，也不决定钱包内部授权。`GET /api/v1/identities/{bapId}` 继续只返回公共事实；unknown 不单独否决钱包已有动作，404/无投影也不能转换为公共未发布。

公共已核实身份与钱包记录不一致时，应用先恢复/匹配原身份；未决执行按原引用和 TxID 恢复，不能重复初始化。后端负责保留可查询的同步记录与链证据，前端负责钱包执行关联。

**当前缺口**：本地 `IdentityApi` 无投影时，对 BAP 上游使用 `BodyHandlers.discarding()`，随后返回 unknown；`TransactionSyncApi` 写入 chain_events，本模块未发现生成 identity_projection 的写入管线。应接通公共响应解析、原事件重放和身份/资料投影，再用真实 fixtures 验收。不能把同步 receipt 当公共身份投影。

交易执行与查询的完整分工见[支撑域](../../domain/supporting/README.md)。逻辑端口不代表已部署同名 Java 接口或 HTTP 路由。

身份可用性不是钱包能力，也不由钱包返回：它由平台在 OwnWord 内维护，经 `IdentityAvailabilityRepository` 只追加保存，并由 `IdentityAvailabilityReader` 提供给同步门禁与公开组合；本期通过受控数据维护写入，不提供 HTTP 管理接口。钱包仍以自身记录决定能否执行 Action；两者分别判断，不能用钱包回执证明已启用，也不能用停用状态修改钱包记录。销毁则必须来自链上：解析 root 签名 `ID ... 0` 交易（V-ID-05），不能用本地记录、`REVOKE` 交易或索引缺失推断。

### 3.2 Identity 与 Profile 的类型/字段边界（R-03）

领域属性及类型策略以[核心认知 ID-A01、ID-A05~08、PR-A01~06 和 §12.7](../../核心认知.md#72-bapidentity)为准；下表仅映射当前 Java 字段。

| 领域字段 | Java 当前输入/输出 | 映射 |
| --- | --- | --- |
| `BapProfile.name` | `name` | 同名，按核心认知长度验证 |
| `BapProfile.description` | `bio`，BAP ALIAS 原交易 `description` | 有效声明 → DTO `bio`；写入时相反 |
| `BapProfile.image` | `imageUrl`，BAP ALIAS 原交易 `image` | 保留原交易 URI 和图片资产证据 |
| `BapProfile.type` | `Person/Organization` | 映射 PR-A05；身份类型策略引用核心认知 §12.7 |
| `BapIdentity.type` | Java API 当前无明确独立 DTO | 按 ID-A05 单独映射，不从 Profile DTO 自动写入 |
| `BapProfile.updatedAt` | Java Profile DTO 当前未给出 | 使用链上有效资料时点与可信链序；缺失表达 unknown，不制造时间 |

Identity 领域与 DTO 的双向映射放在 Adapter/Assembler；Domain 不直接依赖 BSON `Document`。真实 Java `IdentityProtocol.profile()` 的输入校验已经实现部分字段，但**现有代码 ≠ 所有产品不变量均满足**。

### 3.3 历史签名归属验证（R-04）

~~~text
TransactionEvidence(network, rawTx, txid, minedPosition?, observedSource)
     ↓
Verify cryptographic signature + signed payload coverage
     ↓
RotationHistoryResolver(root, verified BAP history, chainOrder)
     ↓
SigningPathAt(bapId, txEvidence) = ValidPath | UNKNOWN | CONFLICT
     ↓
Verify signer belongs to valid path AT that transaction's chain position
     ↓
VerifiedBapAttribution | PendingProof | Rejected
~~~

- Root 的确定性 BAP ID、轮换事件的旧→新授权链、链序与历史来源完整性分别检查；任何一步缺证据不能得出 `VerifiedBapAttribution`。
- 同块交易顺序、未确认交易、索引乱序和 reorg 不以本地 `updatedAt` 推断；对没有确定链序的情形保持待核实。
- 重组后重放受影响历史，从原始 `rawTx`/可靠 Indexer 事实重新派生签名归属。原证明证据保留供审计。
- 当前 `IdentityApi.currentAddress()` 与 `IdentityProtocol.verify(..., currentAddress)` 并未独立实现上述历史时点查询；这属于新增验证能力的开发事项。
- 关闭需要旧签名、Rotation、新签名、不同到达顺序、冲突路径和 reorg 的真实交易向量。

### 3.4 全链业务数据归属（ID-15）

已核实源码现状（只读审阅，不等同生产验证）：

- `metanet4j-base` 的 `AipHelper.verifySign` 提供 AIP 签名验签原语，已由 ownword 模块复用。
- `IdentityProtocol.verify` 校验 BAP `ID`/`ALIAS` 输出的字段结构、AIP 签名、ID 签名链与 BAP ID 派生；目前只覆盖 `ID`/`ALIAS`，其他 BAP 类型会拒绝。
- `PostProtocol.decode` 校验 Post 的 BAP + MAP + AIP 签名覆盖并返回签名地址，但不判定 BapId。
- `ContentAuthors` 从 ID 输出重建 root→轮换地址→BapId 映射，按签名地址解析作者；同一地址歧义时返回 `null`，且明确不信任投影中的 `valid`/`currentAddress`。
- `ContentApi.bindAuthor` 仅在 simulated 模式把解析结果标为已验证；live 模式标为 `history-coverage-unknown`，`authorBapId` 为空。这说明作者归属能力已有原型，但主网历史覆盖未关闭。
- 协议显式身份字段不一致：BitcoinSchema Follow/Friend/Unfollow 在 MAP 中携带 `bapID`，属于显式 identityKey 身份属性；Post/Revision 没有该字段，只能依赖 AIP 签名。现实现未校验 `bapID` 显式字段与签名归属是否一致，也未把两者不一致判为 CONFLICT。
- `metanet4j-component-bap.DefaultBapValidator.verifySig` 只按 root 地址验签，`findIdentityKey` 依赖签名地址已注册；它不是按签名时有效路径的通用验证，不能直接作为全链归属能力。
- ownword 模块没有 Follow/Friend、Artifact/Binding 的归属实现；`metanet4j-component-bsocial` 存在但未接入该 API。

目标能力：

~~~text
任意链上业务数据
→ 协议适配器定位业务载荷与 AIP 签名位置（不判定身份）
→ 读取协议显式 identityKey/BAP ID 字段，并与身份签名比对
→ Identity 验签 + 签名时有效路径 + 唯一 BapId
→ V-ID-06（ATTRIBUTED / UNATTRIBUTED / UNKNOWN / CONFLICT）
→ Content / Relationship / Artifact / Explorer / Reading 只消费
~~~

- 归属矩阵至少覆盖：BAP `ID`/`ALIAS`/`ATTEST`/`REVOKE`/`DATA`、Post/Revision、Follow/Unfollow/Friend、Artifact/Binding 及后续协议；每类都需要真实交易向量，并记录该协议是否有显式 identityKey/BAP ID 字段。
- 显式字段与签名归属必须一致：一致才可 `ATTRIBUTED`；不一致 `CONFLICT`；协议无显式字段时只接受身份签名；不得为补字段而自造私有 DTO 或链上字段。
- 主网历史、checkpoint 与重组覆盖未满足前，live 模式保持 `history-coverage-unknown`；simulated 的归属不能提升为主网证明。
- 未归属、未知和冲突必须分别保留原因与证据；不得用付款地址、owner、creator、Binding 或自报 `bapId` 回填作者。

## 4. HTTP 合同与原交易处理

现有 `POST /api/v1/transactions/sync` 请求体必须**恰有** `operationId`（UUID）、`bapId`、`txid`（小写 64 位 hex）、`rawTx`（完整交易 hex），Header `Idempotency-Key` 与 TxID 一致。重复同步同一交易是幂等；同 operationId 换 TxID 或同 TxID 换 rawTx/BAP 返回冲突。

建议明确执行顺序：

~~~text
Validate request
→ Parse rawTx and recompute TxID
→ Check operationId/txid idempotency
→ Decode exactly one expected protocol branch
→ Verify identity signature and signed coverage
→ Verify signing-time BAP key history
→ Verify network/source/coverage
→ Persist raw evidence / observation
→ Rebuild Identity/Profile projection
→ Return source-aware result
~~~

实际代码中部分验证与网络观测尚有 `unverified/sync-pending` 分支：不能把“已收到同步请求”误写成“公共 BAP 已发布”。协议不符不得尝试猜测另一种数据格式来降级通过。

**原有接口兼容**：`GET /api/v1/identities/{bapId}`、`GET /api/v1/transactions/{txid}`、`GET /api/v1/operations/{id}`、`GET /api/v1/identity-operations/{id}` 等由现有 Controller 提供。目标 Contract 草案见 [OpenAPI](../../contracts/openapi/ownword.yaml)，请求与错误 code 以实际 Java/测试向量核对；DTO 字段仍保留待校验的可选属性，不将草案认定为已批准 SDK。

### 4.1 公共 Identity 查询 DTO 的权威转换（R-02 / R-05）

`IdentityApi` 的 `data.kind` 可能是 `published / incomplete / not-published / unknown / stored / empty` 中的一个兼容值，但不可单独决定授权和事实。转换时必须先验证 `scope`、`meta.source`、`indexCoverage` 与实际签名/网络来源；`broadcast-mock` 的 `stored/incomplete/empty` 是隔离查询。

`ResponseEntity<Document>` 当前以 `data + meta` 返回；错误以 `error.code/retryable/field + meta` 返回。OpenAPI 应覆盖这些现存字段、四字段 Sync、`Idempotency-Key`、回读与恢复接口，并将已确定的字段标强类型，未完成的 JSON 字段**明确标记候选而不扩写现有生产语义**。

### 4.2 交易同步异常与恢复

本节描述 **Backend Transaction** 的同步约束；Backend Identity 只消费其证据与回执，不实现同步。

- 同一 `operationId` 改 TxID：409 `OPERATION_CONFLICT`；同一 TxID 的原交易内容或 BapId 不符：409；不得重签形成第二笔广播。
- 缺签名或身份归属不匹配：422；未验证签名只可进入可恢复未证实状态，不得产生有效公开身份记录。
- HTTP 404 `TRANSACTION_NOT_FOUND`（模拟 scope）或上游异常不能证明该笔交易未广播；客户端先按照原 TxID 及 Wallet 回执恢复。
- 身份流程按实际交易划分：钱包可同笔产生 ID + ALIAS，头像等可另笔提交。多笔流程每笔独立 operationId，flowId 由客户端关联，不能向现有四字段 Sync 添加未支持字段。

### 4.3 状态准入、可用性维护与销毁验证

可用性记录是 **Backend Identity** 的本地控制数据，原交易接收仍是 Backend Transaction 的职责；销毁是链上事实。目标门禁顺序：

~~~text
POST /api/v1/transactions/sync
→ 基础校验与 operationId/TxID 幂等
→ IdentityDestructionReader(network, scope, bapId)
   ├─ DESTROYED → 403 IDENTITY_DESTROYED，不落新证据、不改投影
   ├─ UNKNOWN   → 503 IDENTITY_DESTRUCTION_UNKNOWN（retryable）
   └─ ACTIVE    → IdentityAvailabilityReader
        ├─ DISABLED → 403 IDENTITY_DISABLED
        ├─ UNKNOWN  → 503 IDENTITY_AVAILABILITY_UNKNOWN（retryable）
        └─ ENABLED  → 继续协议解析、验签、观测与投影
~~~

- 已存 `operationId` 的幂等重放直接返回原回执，不重新走准入，也不产生新投影结论。
- 停用不删除已存 rawTx、签名证明、观测或投影；启用后按原 `operationId`/TxID 补同步原交易。销毁不会由启用恢复；reorg 仅使投影回退并重新核实，不提供本地恢复入口。
- 公开 Identity 投影不保存可用性与销毁状态；查询时组合 `availability` 与 `kind=destroyed`，停用或销毁时抑制可展示资料，序列化层必须过滤 `reason`、`operatorRef`。
- 状态读取失败时写入口 fail-closed；不能用缓存 `ENABLED`/`ACTIVE` 放行，也不能把故障显示为停用或销毁。

**可用性维护（本期无后台管理功能）**：停用/启用只保留记录入口，通过受控数据维护按同一结构追加记录，不暴露 HTTP 管理路由、登录或管理界面。

- 记录字段：`recordId`、`network/scope/bapId`、`state`、`operatorRef`、`reason`、`effectiveAt`、`requestRef?`；服务端生成记录标识与序号。
- 维护写入必须走同一领域校验与 Repository，不得直接改投影或覆盖旧记录：只追加、必填原因与操作方、已 `DESTROYED` 拒绝。
- 只追加、不更新、不删除；当前状态取最后一条已生效记录，并发写入按服务端序列排序并全部保留。
- 停用必须有原因与维护操作方；写入失败不得宣称生效；维护凭据不得进入浏览器包、用户端配置、日志或公共响应。
- 已 `DESTROYED` 的身份拒绝新增停用/启用记录；已有记录保留为历史。

**销毁验证**（核心认知 §12.10 关闭前保持待验证）：

~~~text
BAP ID 历史（Chain Query / Indexer）
→ 找到 ID 交易且 Address = "0"
→ 校验签名者为首次 ID 交易的 root 地址
→ 校验 AIP 签名覆盖与交易完整性
→ 裁决销毁与先前轮换/重组的链序、同块顺序与覆盖
→ 生成 V-ID-05；充分则 DESTROYED，否则 ACTIVE/UNKNOWN
~~~

- 本地参考实现尚不支持该路径：`bsv-bap` 0.3.4 源码无销毁实现；1sat-stack 的 BAP lookup 按地址解析 `0` 失败并忽略记录；Yours Wallet 与 `@1sat/actions` 没有销毁 Action。因此不能依赖现有索引字段或 SDK，必须自建解析与验证，并以真实交易向量关闭。
- `REVOKE` 只撤销 attestation，与身份销毁无关；不得把 `REVOKE` 交易、地址 `0` 的解析失败、`disabled` 记录或 404 当作 `DESTROYED`。
- 销毁交易、root 归属、签名、链序或覆盖任一不足时保持 `ACTIVE`/`UNKNOWN`，公开读取标注待核实；reorg 后重放并允许回退。

## 5. 数据模型与一致性

Mongo 在此阶段承担已同步原交易、日志与可重建读投影；仓储/集合现状以真实代码为准，后续抽取 Repository 时不得自行改写语义。

| 逻辑数据 | 唯一性/定位原则 | 说明 |
| --- | --- | --- |
| 同步操作 | operationId 与 txid 的幂等关系 | 防止重复同步与不同交易覆盖 |
| BAP 身份投影 | BapId + 已核实来源/环境范围 | Profile 是由有效链上声明派生 |
| 交易及身份签名证据 | network/scope/txid/输出 | 验证器版本、来源和观测时点要可追溯 |
| 身份签名路径历史 | BapId + 可验证轮换记录 | 不能仅缓存当前 signer；需支持 `SigningPathAt(tx)`、冲突与重组重放 |
| 提交与链上观测 | network/scope/txid + source + observedAt + 可选块锚 | 接收/接受/入块独立；重组或冲突时重新派生当前结论，保留旧观测 |
| Current Binding 查询 | Artifact 公开关联和 Origin | 不在 Identity 再保存第二份当前关系 |
| 身份可用性记录 | `network/scope/bapId` + 服务端序号 | 只追加；当前状态取最后一条；不与身份投影同文档；重建投影不得清除；无管理界面，由受控数据维护写入 |
| 身份归属证据 | `network/scope/txid/vout/protocol` | 保存签名位置、覆盖、签名时路径、验证结果与来源；可重放，不存默认作者 |
| 销毁证据 | `network/scope/bapId` + 销毁 TxID | 只读、可重放；保存 root、链序、覆盖与验证结果；不得由停用或索引缺失生成 |

对现有 Mongo 实际键、部分唯一索引、scope 实现有任何修改前先写迁移与回放测试；本表是**目标逻辑约束**而不是声明已经部署了同名集合或复合键。

## 6. 链与 Ordinal 查询、验收与恢复

Java 后端沿用 JDK HttpClient，以具体 OneSatStackClient 适配 1sat HTTP API；TypeScript SDK 的 Arcade/Beef/Chaintracks/Txo/Owner/Ordfs 仅作为协议与调用依据。基址配置、JSON/二进制/SSE、Java 示例及现有代码调整点统一见[Java 查询接入](../supporting/实现设计-链与Ordinal查询-v0.4.0-20261118-164032.md)，鉴权见[上游接入依据 §3](../../contracts/upstream/接入依据-Yours与1sat-20261118-164032.md#3-访问与鉴权)。该客户端及配置尚未实施，上游方法不能直接当作 OwnWord 已有 API。`GET /api/v1/transactions/{txid}` 当前仅提供存储 receipt 或有限链观测；现有 Java 网络接受判断偏向有确认交易，不能充当完整 mempool 状态查询。

Ordinal 交易详情需结合原交易逐输出解析、getByTxid、getSpend 和 Origin/内容读取。多输出追踪按 sat 连续性解析；历史分页/断点返回 PARTIAL/UNKNOWN/CONFLICT。全局编号尚需 metanet4j 补齐；不得用 OrdFS sequence 代替。主链重查与 reorg 恢复为实施项，不能声称 Chaintracks 已实现 reorg 订阅。



- 本地无 Identity 投影时查询公共来源；覆盖不足返回 UNKNOWN，不以 404/超时当不存在。
- 原始交易可重放、幂等，不重复生成资料和内容投影。
- 缺身份签名、签名覆盖被篡改或 BAP 归属不匹配，不得产生 verified 作者身份。
- Rotation 后旧交易按历史密钥继续得到相同 BAP ID。
- 模拟广播、隔离 Mongo、真实主网分别有来源标记；不能把隔离模拟的成功当作生产发布。
- 断网、索引失败和 reorg 只改变证据可信度/投影，不能擦除原始事件。
- Binding 的双向唯一、转移后失效、公开验证协议待实际 Indexer 和 Wallet Adapter 完成，不依据本地布尔标志直接生效。

验收来源：[支撑域 BDD](../../contracts/acceptance/supporting.feature)、[Identity 领域 BDD](../../contracts/acceptance/identity.feature)、[v0.1 集成设计](../../frontend/设计文档v0.1.0-真实集成-20261013-183000.md)、[v0.2 验收报告](../../../../../知识库/前端/ownword-v0.2.0/README.md)。

## 7. 实施次序与未关闭项目

1. 接通 Wallet Adapter 的实际执行材料与公共 Identity 查询/事件投影；确认版本与回执丢失恢复，不新增 OwnWord 初始化协议。公共历史覆盖用于公共事实及历史归属核验。
2. 补 R-02/03/05 的完整 DTO fixtures、Mapper、Error schema、HTTP 契约测试；再从 Controller 抽 `IdentitySignatureVerifier`、`PublicBapResolver` 和投影端口，不破坏已有 API。
3. 依据 R-04 补 Key Rotation 历史路径、原交易回放、来源覆盖不足、链序冲突和 reorg 测试。
4. 在 Artifact 的公开 Binding 与编号契约经过实测后接入只读 `BindingQueryPort`。
5. 建可用性记录、状态门禁与公开组合；本期只通过受控数据维护写入，不实现后台管理功能或管理端路由。
6. 实现销毁交易解析、root 签名校验与链序裁决；在核心认知 §12.10 关闭前保持待验证，不依赖现有 Indexer 字段。
7. 把现有 AIP/ID/ALIAS/Post 归属实现收敛为统一 `AttributeChainData`，补齐 Follow/Friend、Artifact/Binding 与主网历史/checkpoint；在覆盖矩阵关闭前保持未归属/UNKNOWN。
8. 真实钱包扩展、公共历史和主网资金/广播门禁单独验收，不用模拟或本地测试结果代替。

**待确认**：Binding 公开协议、Ordinals 编号 API、普通 Transfer 身份签名、全链归属的协议覆盖与历史证明、公共 BAP 覆盖度、销毁证明与链序、可用性数据维护规程、现有部署运行态。详细清单见[核心认知 §12](../../核心认知.md#12-待确认)。
