# Identity 后端领域设计（OwnWord v0.4.0）

> 状态：needs-review。本文是 **Backend Identity** 限界上下文的领域设计，负责已验证交易的签名归属、历史路径和公共身份投影；原交易接收、形状/TxID 校验、幂等和原始证据由 Backend Transaction 负责。产品事实引用[核心认知](../../核心认知.md)，跨端契约见[Identity 跨端领域契约](领域设计-Identity-v0.4.0-20261117-175100.md)，实现映射见[后端实现设计](../../backend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)。旧版后端草案[Identity v0.1.0 领域设计](../../backend/领域设计-Identity-v0.1.0-20261117-165000.md)仅作迁移输入，不作为当前模型。

## 1. 目的与边界

Backend Identity 从 Backend Transaction 与 Backend Chain Query 提供的已验证事实出发，判定签名归属与历史路径，维护可重建的公共身份与 Profile 投影，并向其他上下文和前端提供带来源、覆盖和时点的查询结果。它不接收私钥，不构造或广播交易，不重复接收原交易，也不处理用户的编辑态和 Review。

### 1.1 支撑的产品目标

- [F-ID-01、F-ID-02、F-ID-03、F-ID-04](../../核心认知.md#61-mvp) 的后端归属验证、历史路径与投影。
- [F-ID-05](../../核心认知.md#61-mvp)：按 BAP ID 返回公共 Identity/Profile/Proof 与来源覆盖。
- 为 Backend Content 作者、Backend Artifact Binding、Frontend Reading 提供已验证的 BAP ID 与 Proof。

### 1.2 不追求

- 不接收原交易、不做形状/TxID 校验、不做同步幂等或原始证据持久化；这些属于 Backend Transaction。
- 不做 Wallet 会话、用户 Review、取消或前端恢复。
- 不构造、签名、广播交易，不持有私钥或 Seed。
- 不维护 Artifact 的编号、Origin、ownership 或 Binding；只读取 Artifact 的已验证关联摘要。
- 不维护前端 Draft、页面状态或本地 Journal。
- 不把数据库投影、缓存或 HTTP 请求当作链上事实本身。

### 1.3 与上下游的分工

| 问题 | Frontend Identity | Backend Identity |
| --- | --- | --- |
| 权威来源 | Wallet + Backend 只读 | Bitcoin + 公共 BAP，经 Transaction/Chain Query 观测 |
| 用户意图与 Review | 拥有 | 不处理 |
| 原交易接收、幂等、原始证据 | 只持有回执与恢复引用 | 不处理，消费 Transaction 证据 |
| 交易归属、签名路径 | 消费结果 | 拥有判定 |
| 公共身份/Profile 投影 | 消费查询 | 拥有 |
| Artifact Binding | 展示摘要 | 只读 Artifact 结果 |

| 上游能力 | 负责上下文 | Backend Identity 的边界 |
| --- | --- | --- |
| 原交易接收、形状与 TxID、operationId 幂等、原始证据 | Backend Transaction | 只读 `TransactionEvidenceReader`，不重复接收或保存原交易 |
| 主链归属、确认数、reorg、Ordinal 观测 | Backend Chain Query | 只读 `ChainObservationReader`，不自行查询节点 |
| Binding、Origin、ownership | Backend Artifact | 只读 `BindingQueryPort`，不写 Binding |

同一子域两端是两个上下文、两套模型和两个权威来源，见[核心认知 §5.1.2](../../核心认知.md#512-限界上下文)与[上下文映射](../上下文映射-v0.4.0-20261117-175100.md)。

## 2. 通用语言

本文直接使用核心认知中的产品术语和编号，不维护第二份释义表。

| 所用概念 | 唯一权威 |
| --- | --- |
| `BapId`、`BapIdentity`、`BapProfile` | [核心认知 §2、§7.2–7.3](../../核心认知.md#72-bapidentity) |
| `IdentityKeyHistory`、`IdentitySignatureProof`、`IdentityResolution` | [核心认知 §7.10](../../核心认知.md#710-identity-证明与查询模型) |
| 公共查询与资料完整度 | [核心认知 §9.2](../../核心认知.md#92-identity) |
| `BlockchainTransaction`、链上观测 | [核心认知 §7.9](../../核心认知.md#79-blockchaintransaction)、[链上状态](../supporting/领域设计-支撑域-v0.4.0-20261118-141904.md) |
| `AttributionEvidence`、`SignatureAttribution`、`IdentityProjection`、`IdentitySigningPath` | 本文 §3.2，属于后端上下文本地对象 |

禁用词：不在后端领域使用 UI 的 `Not connected / Connecting`；不把 `ACTIVE` 当作钱包可以继续操作的保证；不把 `UNKNOWN` 写成 `NOT_PUBLISHED`；不把 `IdentityResolution` 当作身份生命周期。

## 3. 结构

### 3.1 只读投影型上下文

本上下文没有可写聚合。`BapIdentity` 是核心认知的产品实体，在本端作为只读投影视图使用；写侧事实来自 Backend Transaction 的证据和 Backend Chain Query 的观测。这样避免把可重建投影当作聚合根，也避免与 Transaction 争抢原交易写权限。

```text
Backend Identity
├── BapIdentity（核心产品实体，本端只读投影）
├── 证据引用（只读）
│   └── AttributionEvidence
├── 读模型
│   ├── IdentityProjection
│   ├── ProfileProjection
│   └── IdentityKeyHistoryProjection
└── 领域服务
    ├── SigningPathAt
    └── IdentityAttributionPolicy
```

`AttributionEvidence` 只保存对 Transaction 证据、Proof 和观测的引用；`IdentityProjection`、`ProfileProjection` 可丢弃并从引用证据重建；`SigningPathAt` 负责按签名时链序解析有效路径。Artifact Binding 不属于本上下文。

### 3.2 上下文本地对象

以下对象只在本上下文成立，不属于核心认知的产品实体：

| 编号 | 对象 | 类型 | 责任 |
| --- | --- | --- | --- |
| D-BE-01 | AttributionEvidence | 值对象/证据引用 | `network/scope/txid`、operationId、Proof 引用、观测引用；不保存原交易正文 |
| D-BE-02 | SignatureAttribution | 验证结果值对象 | 引用 V-ID-03 的签名者/覆盖；附加签名时有效路径与验证结果，不重定义 Proof |
| D-BE-03 | IdentityProjection | 读模型 | `network/scope/bapId` 的公共身份、`IdentityResolution`、Proof、覆盖率与观测时点 |
| D-BE-04 | ProfileProjection | 读模型 | 当前有效 Profile 的证据引用、覆盖率与观测时点；字段定义引用核心 §7.3 |
| D-BE-05 | IdentityKeyHistoryProjection | 读模型 | 按 BAP ID 与链序的可验证签名路径历史 |
| D-BE-06 | SigningPathAt | 领域服务 | 按签名时链序返回有效路径或 UNKNOWN/CONFLICT |
| D-BE-07 | IdentitySigningPath | 值对象 | `rootPath/currentPath/previousPath`、生效链序、证据引用与来源；原 ID-A02~A04 的承接结构 |
| D-BE-08 | IdentityAttributionPolicy | 领域服务 | 判定签名覆盖、历史路径与归属是否满足可信门槛 |

对象名称和字段是实现建议；共享产品实体仍使用核心认知编号，不另行定义同名实体表。

## 4. 功能

### 4.1 用例编排

| 用例 | 类型 | 功能引用 | 编排 | 成功结果 | 失败分支 |
| --- | --- | --- | --- | --- | --- |
| ConsumeVerifiedEvidence | 命令 | F-ID-02/03/04 | 读取 Transaction 证据与 Chain Query 观测，登记 Attributions | 证据可验证、可重放 | 证据缺失、引用不一致 |
| VerifyIdentityAttribution | 命令 | F-ID-02/03/04 | 取签名覆盖 → 取签名时有效路径 → 校验归属 → 返回验证结果 | 有效归属或 UNKNOWN/CONFLICT | 签名无效、历史不足、链序冲突 |
| VerifyKeyRotation | 命令 | F-ID-04 | 验证旧/新路径授权、稳定 BapId、生效链序 | 轮换有效，保留历史引用 | 旧路径无效、链序不明、冲突 |
| VerifyProfileDeclaration | 命令 | F-ID-03 | 从已验证证据派生 Profile 更新 | Profile 投影更新 | 资料声明缺失、来源冲突 |
| ProjectPublicIdentity | 命令 | F-ID-01/05 | 从证据派生 Identity/Profile/Proof 投影 | 可查询投影 | 证据不足、投影失败 |
| GetPublicIdentity | 查询 | F-ID-05 | 按 `network/scope/bapId` 读取投影，补来源与覆盖 | IdentityResolution + Profile + Proof | 无记录、覆盖不足、来源冲突 |
| RebuildProjection | 命令 | — | 从引用证据重放投影 | 与重建前 BapId 一致 | 证据引用失效、来源不可用 |
| ResolveSigningPathAt | 查询 | F-ID-04/ID-04 | 按交易签名时点解析历史 | ValidPath | UNKNOWN / CONFLICT |

`SyncSignedTransaction`、形状/TxID 校验和幂等不属于本上下文；由 Backend Transaction 完成后通过 `TransactionEvidenceReader` 提供。

### 4.2 失败分支

- **拒绝**：签名无效、签名覆盖不匹配、路径与归属不符；不建立投影。
- **未决**：证据材料缺失、历史不足、链序不明、来源超时；返回 `EVIDENCE_INCOMPLETE` 或 `UNKNOWN`，不推断不存在。
- **冲突**：多来源互斥、同 BAP ID 的路径证据冲突；保留各自证据，不选“最后写入”。
- **可降级**：reorg 或解析器升级使当前结论失效；保留旧证据，投影进入 `STALE` 并重建。

## 5. 关系

### 5.1 上下文映射与端口

| 对端 | 方向 | 映射模式 | 翻译位置 | 协作 |
| --- | --- | --- | --- | --- |
| Backend Transaction | 上游 | 客户-供应商/发布语言 | `TransactionEvidenceReader` 做证据引用与错误归一化 | 原交易证据、签名证明、提交回执 |
| Backend Chain Query | 上游 | 遵奉者 + 防腐层 | `ChainObservationReader` 做观测归一化 | 主链归属、确认数、reorg、Ordinal |
| Backend Artifact | 下游只读 | 客户-供应商 | `BindingQueryPort` 做摘要映射 | 当前有效 Binding 摘要 |
| Frontend Reading / Explorer | 下游 | 发布语言 | 查询 DTO→视图 | 公开身份、Profile、Proof |
| Frontend Identity | 下游只读 | 发布语言 | `IdentityResolution` 映射 | 本人视图与 Proof 展示 |
| Contracts | 契约 | 共享契约 | Contracts | API 形状、错误码、事件 schema |

| 端口 | 用途与失败语义 |
| --- | --- |
| `TransactionEvidenceReader` | 读取 Transaction 已保存的原交易证据、签名证明与提交回执；不重新接收或保存原交易 |
| `ChainObservationReader` | 读取主链归属、确认数、reorg 与 Ordinal 观测；来源不可用返回 UNKNOWN |
| `IdentitySignatureVerifier` | 验证 BAP 签名覆盖；不解析签名时路径 |
| `PublicBapHistoryResolver` | 解析 BAP 历史路径与生效链序；历史不足返回 UNKNOWN/CONFLICT |
| `RotationHistoryResolver` | 解析轮换旧/新路径与授权；供 VerifyKeyRotation 使用 |
| `IdentityProjectionRepository` | 读写 Identity/Profile/KeyHistory 投影；支持重建 |
| `BindingQueryPort` | 读取 Artifact 当前有效 Binding 摘要；只读 |
| `DomainEventPublisher` | 发布 EV-ID-05/06/07；消费方按引用幂等重放 |

### 5.2 数据所有权

Backend Transaction 拥有原交易接收、幂等和原始证据；Backend Chain Query 拥有链上观测；Backend Artifact 拥有 Binding 与资产规则；Backend Identity 拥有签名归属、历史路径、公共身份与 Profile 投影；前端拥有意图、Review、Journal 和 Draft。投影可以重建，证据引用不可由投影反推。

## 6. 属性

以下只是本地逻辑字段，具体 Java/Mongo/HTTP 结构归实现设计；共享实体属性引用核心认知，不在此重写。

| 对象 | 字段 | 约束 |
| --- | --- | --- |
| AttributionEvidence | `network`、`scope`、`txid`、`operationId`、`proofRef`、`observationRef` | `network+scope+txid` 定位；只引用 Transaction 已保存材料；不保存原交易正文 |
| SignatureAttribution | `identitySignatureProofRef`、`signingPath`、`verification` | Proof 字段引用核心 V-ID-03；本文只附加签名时路径和验证结果 |
| IdentityProjection | `network`、`scope`、`bapId`、`resolution`、`reason?`、`profileRef`、`proofRefs`、`coverage`、`observedAt` | 按 `network+scope+bapId` 定位；`resolution` 取核心 §9.2.2；不存 `IdentityStatus` |
| ProfileProjection | `network`、`scope`、`bapId`、`profileEvidenceRef`、`coverage`、`observedAt` | Profile 字段引用核心 §7.3 PR-A01~A06；本文只存证据引用、覆盖与时点 |
| IdentityKeyHistoryProjection | `network`、`scope`、`bapId`、`records`、`coverage`、`observedAt` | 记录按有效链序排列；不默认历史完整 |
| IdentitySigningPath | `rootPath`、`currentPath`、`previousPath?`、`effectiveChainOrder`、`evidenceRefs`、`source` | 原 ID-A02~A04 承接；路径由钱包提供，历史归属按签名时链序验证 |

共享字段 `bapId`、`type`、`status`、`publishTxid`、`createdAt` 以及 Profile 字段约束以核心认知为准；后端只做验证、派生和引用。

## 7. 状态

### 7.1 证据与验证状态

```plantuml
@startuml
[*] --> NOT_OBSERVED
NOT_OBSERVED --> EVIDENCE_RECEIVED : Transaction 提供证据引用
EVIDENCE_RECEIVED --> EVIDENCE_INCOMPLETE : 材料缺失或引用不一致
EVIDENCE_INCOMPLETE --> EVIDENCE_RECEIVED : 补齐材料
EVIDENCE_RECEIVED --> SIGNATURE_VERIFIED : 签名覆盖有效
EVIDENCE_RECEIVED --> REJECTED : 签名无效或覆盖不匹配
SIGNATURE_VERIFIED --> OBSERVATION_CHECKED : 链上观测完成
SIGNATURE_VERIFIED --> UNKNOWN : 来源超时或历史不足
OBSERVATION_CHECKED --> PROJECTED : 投影写入
OBSERVATION_CHECKED --> CONFLICT : 多来源互斥
PROJECTED --> STALE : reorg 或来源失效
STALE --> PROJECTED : 证据重放完成
UNKNOWN --> SIGNATURE_VERIFIED : 重新观测
@enduml
```

证据/验证状态是后端技术状态，不替代核心 §9.2 的 `IdentityStatus`，也不替代 `IdentityResolution`。`EVIDENCE_INCOMPLETE` 与 `UNKNOWN` 不能折叠为 `REJECTED`；`REJECTED` 只表示已核实无效。

### 7.2 投影状态

`IdentityProjection`、`ProfileProjection` 只表达 `CURRENT / STALE / REBUILDING / CONFLICT`。`CURRENT→STALE` 由 reorg/来源失效触发；`STALE→REBUILDING→CURRENT` 由重放触发；`CONFLICT` 保留各来源证据，不选最后写入。投影以 `network+scope+bapId` 定位，模拟与主网严格隔离。

### 7.3 集成事件

| 事件 | 触发 | 说明 |
| --- | --- | --- |
| EV-ID-05 IdentityPublicationVerified | 初始声明、签名归属与公共事实充分 | 附 network/scope、Proof 与观测 |
| EV-ID-06 ProfileUpdateVerified | Profile 声明已验证并投影 | 附交易与版本 |
| EV-ID-07 IdentityKeyRotatedVerified | 轮换授权、旧/新路径与链序已验证 | 保留历史引用 |

EV-ID-04 由 Backend Transaction 发出，EV-ID-08 由 Backend Artifact 发出；本上下文只消费。

## 8. 边界

- 不接收原交易、不做形状/TxID 校验、不做 operationId 幂等或原始证据持久化。
- 不接收私钥、Seed、WIF；不构造、签名、广播交易。
- 不持有 Wallet 会话、用户 Review、Draft 或页面状态。
- 不定义 Artifact 的编号、Origin、ownership 或 Binding 规则。
- 不定义 Content 的 Post/Revision 规则；只提供作者归属与 Proof。
- 不把数据库记录、缓存、HTTP 请求或前端回执当作链上事实。
- 不把投影当作原始证据；投影必须可丢弃并从引用证据重建。
- 主网与模拟的观测、证据引用和投影必须隔离；模拟成功不得进入公开身份投影。

## 9. 验收与待确认

### 9.1 验收映射

| 场景 | 应有结果 | 验证责任 | 状态 |
| --- | --- | --- | --- |
| Transaction 提供完整证据，签名与路径有效 | 生成可查询投影，BapId 不变 | Backend Identity | 应有验证 |
| 签名覆盖被篡改 | 拒绝，不生成投影 | Backend Identity | 应有验证 |
| 签名材料缺失 | EVIDENCE_INCOMPLETE，保持未决 | Backend Identity | 应有验证 |
| 公共覆盖不足 | UNKNOWN + reason，不推断不存在 | Backend Identity | 应有验证 |
| 来源冲突 | CONFLICT，保留各来源证据 | Backend Identity | 应有验证 |
| reorg 后重建 | 投影 STALE→重建→CURRENT，BapId 不变 | Backend Identity | 应有验证 |
| 模拟 scope 证据 | 不进入主网投影 | Backend Identity | 应有验证 |

BDD：[Identity](../../contracts/acceptance/identity.feature)、[Artifact](../../contracts/acceptance/artifact.feature)、[支撑域](../../contracts/acceptance/supporting.feature)。

### 9.2 待确认

| 编号 | 事项 | 拥有方 | 关闭证据 |
| --- | --- | --- | --- |
| OQ-BE-01 | 公共未发布覆盖门槛、来源与时点语义未定 | Backend Identity / Indexer | 覆盖定义与故障注入样例 |
| OQ-BE-02 | Rotation 生效链序、同块顺序、未确认交易处理未定 | Backend Identity / BAP 验证器 | 旧/新签名与乱序向量 |
| OQ-BE-03 | Binding 公共验证契约与摘要读取未定 | Backend Artifact / Indexer | Binding fixtures 与验证器 |
| OQ-BE-04 | 真实 Indexer/节点响应与 reorg 观测未核实 | Backend Chain Query | 固定版本响应与重组样例 |

## 10. 依据

- [核心认知](../../核心认知.md)
- [Identity 跨端领域契约](领域设计-Identity-v0.4.0-20261117-175100.md)
- [上下文映射](../上下文映射-v0.4.0-20261117-175100.md)
- [支撑域](../supporting/README.md)
- [后端实现设计](../../backend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)
- [旧版后端领域草案](../../backend/领域设计-Identity-v0.1.0-20261117-165000.md)
