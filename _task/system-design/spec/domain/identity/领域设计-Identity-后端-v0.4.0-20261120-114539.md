# Identity 后端领域设计（OwnWord v0.4.0）

> 状态：needs-review。本文是 **Backend Identity** 限界上下文的领域设计，负责已验证交易的签名归属、历史路径和公共身份投影，验证 BAP 销毁交易并维护 `DESTROYED` 终态边界，以及平台维护挂起/启用身份所需的本地可用性记录与门禁；原交易接收、形状/TxID 校验、幂等和原始证据由 Backend Transaction 负责。产品事实引用[核心认知](../../核心认知.md)，跨端契约见[Identity 跨端领域契约](领域设计-Identity-v0.4.0-20261117-175100.md)，实现映射见[后端实现设计](../../backend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)。旧版后端草案[Identity v0.1.0 领域设计](../../backend/领域设计-Identity-v0.1.0-20261117-165000.md)仅作迁移输入，不作为当前模型。

## 1. 目的与边界

Backend Identity 从 Backend Transaction 与 Backend Chain Query 提供的已验证事实出发，判定签名归属与历史路径，维护可重建的公共身份与 Profile 投影，并向其他上下文和前端提供带来源、覆盖和时点的查询结果。它同时为所有进入业务模型的链上业务数据提供统一的身份归属判定（ID-15）：Content、Relationship、Artifact、Explorer、Reading 只能消费其结果，不得各自实现验签或地址映射。它不接收私钥，不构造或广播交易，不重复接收原交易，也不处理用户的编辑态和 Review。

同时，本上下文维护 OwnWord 本地的身份可用性记录（F-ID-06）：平台维护停用或启用身份时追加不可变审计记录，并向写入入口、公开读取和其他后端上下文提供门禁判定。该记录不是链上事实，不进入公共身份投影，也不是身份生命周期的替代；本期只保留状态与记录入口，通过受控数据维护追加记录，不实现后台管理功能。

另外，本上下文验证 BAP 协议销毁事实（第 9.2.6 节）：解析 root 签名的 `ID <bapId> 0` 销毁交易，按链序与覆盖判定 `DESTROYED` 终态，并向写入口和公开读取提供与停用不同的销毁结论。销毁是链上事实，不可由本地记录或停用状态产生。

### 1.1 支撑的产品目标

- [F-ID-01、F-ID-02、F-ID-03、F-ID-04](../../核心认知.md#61-mvp) 的后端归属验证、历史路径与投影。
- [F-ID-05](../../核心认知.md#61-mvp)：按 BAP ID 返回公共 Identity/Profile/Proof 与来源覆盖。
- [F-ID-06](../../核心认知.md#61-mvp)：平台维护停用/启用身份的本地记录、门禁与维护审计。
- [ID-14](../../核心认知.md#102-identity)：验证 root 签名销毁交易与链序，维护 `DESTROYED` 终态边界。
- [ID-15](../../核心认知.md#102-identity)：为全部链上业务数据提供 V-ID-06 归属结果与可重放证据。
- 为 Backend Content 作者、Backend Artifact Binding、Frontend Reading 提供已验证的 BAP ID 与 Proof。

### 1.2 不追求

- 不接收原交易、不做形状/TxID 校验、不做同步幂等或原始证据持久化；这些属于 Backend Transaction。
- 不做 Wallet 会话、用户 Review、取消或前端恢复。
- 不构造、签名、广播交易，不持有私钥或 Seed。
- 不维护 Artifact 的编号、Origin、ownership 或 Binding；只读取 Artifact 的已验证关联摘要。
- 不维护前端 Draft、页面状态或本地 Journal。
- 不把数据库投影、缓存或 HTTP 请求当作链上事实本身。
- 不实现后台管理功能、运营账号体系、登录、角色管理或申诉流程；只保留维护操作方引用，数据访问权限与审计程序由部署约束（核心认知 §12.9）。
- 不发起销毁、不持有 root 私钥、不构造或广播销毁交易；只验证已存在的链上销毁事实。
- 不判定维护决策是否合理，也不对外宣称协议级撤销或链上事实变化。
- 不用停用删除已存证据、改写 `IdentityStatus`/`IdentityResolution`，或伪造 404、未发布与空列表。
- 不因索引器缺少销毁支持、地址 `0` 解析失败、`REVOKE` 交易或本地停用记录推断 `DESTROYED`。
- 不为无身份签名、验签失败、历史不足或地址歧义的数据伪造作者；不用付款地址、owner、creator、Binding 或自报 `bapId` 推断归属。
- 不把未归属数据作为任何身份的内容、关系或资产展示；对外必须能区分未归属、未知与冲突。

### 1.3 与上下游的分工

| 问题 | Frontend Identity | Backend Identity |
| --- | --- | --- |
| 权威来源 | Wallet + Backend 只读 | Bitcoin + 公共 BAP，经 Transaction/Chain Query 观测 |
| 用户意图与 Review | 拥有 | 不处理 |
| 原交易接收、幂等、原始证据 | 只持有回执与恢复引用 | 不处理，消费 Transaction 证据 |
| 交易归属、签名路径 | 消费结果 | 拥有判定 |
| 公共身份/Profile 投影 | 消费查询 | 拥有 |
| Artifact Binding | 展示摘要 | 只读 Artifact 结果 |
| 身份可用性（停用/启用） | 只消费门禁结果与不可用展示；不提供入口 | 拥有记录、门禁判定与维护审计 |
| 身份销毁 | 不发起销毁；消费 DESTROYED 与证据，不解释为停用 | 验证销毁交易、链序与终态；不持有 root 密钥 |

| 上游能力 | 负责上下文 | Backend Identity 的边界 |
| --- | --- | --- |
| 原交易接收、形状与 TxID、operationId 幂等、原始证据 | Backend Transaction | 只读 `TransactionEvidenceReader`，不重复接收或保存原交易 |
| 主链归属、确认数、reorg、Ordinal 观测 | Backend Chain Query | 只读 `ChainObservationReader`，不自行查询节点 |
| Binding、Origin、ownership | Backend Artifact | 只读 `BindingQueryPort`，不写 Binding |

| 下游消费方 | 方向 | 协作 | Backend Identity 的边界 |
| --- | --- | --- | --- |
| Backend Transaction | 下游消费 | `IdentityAvailabilityReader` 提供门禁判定 | 判定拒绝原因；不接收原交易 |
| Backend Content / Artifact / Relationship / Reading | 下游只读 | 查询可用性、销毁状态与身份归属，消费 EV-ID-09/10 | 只给状态、归属结果与证据引用，不提供内容/关系规则，不代做验签 |
| 受控数据维护（非 HTTP 管理接口） | 上游触发 | 维护操作方按操作规程追加可用性记录 | 只校验并保存记录，不提供管理功能或登录 |

同一子域两端是两个上下文、两套模型和两个权威来源，见[核心认知 §5.1.2](../../核心认知.md#512-限界上下文)与[上下文映射](../上下文映射-v0.4.0-20261117-175100.md)。

## 2. 通用语言

本文直接使用核心认知中的产品术语和编号，不维护第二份释义表。

| 所用概念 | 唯一权威 |
| --- | --- |
| `BapId`、`BapIdentity`、`BapProfile` | [核心认知 §2、§7.2–7.3](../../核心认知.md#72-bapidentity) |
| `IdentityKeyHistory`、`IdentitySignatureProof`、`IdentityResolution` | [核心认知 §7.10](../../核心认知.md#710-identity-证明与查询模型) |
| 公共查询与资料完整度 | [核心认知 §9.2](../../核心认知.md#92-identity) |
| `IdentityAvailability`、停用门禁与维护审计 | [核心认知 §9.2.5](../../核心认知.md#925-身份可用性)、[§10.2 ID-13](../../核心认知.md#102-identity) |
| `IdentityDestruction`、`DESTROYED`、V-ID-05 | [核心认知 §7.10、§9.2.6](../../核心认知.md#926-身份销毁)、[§10.2 ID-14](../../核心认知.md#102-identity) |
| `IdentityAttribution`、V-ID-06、全链归属 | [核心认知 §6.6、§7.10](../../核心认知.md#66-全部链上业务数据的身份归属)、[§10.2 ID-15](../../核心认知.md#102-identity) |
| `BlockchainTransaction`、链上观测 | [核心认知 §7.9](../../核心认知.md#79-blockchaintransaction)、[链上状态](../supporting/领域设计-支撑域-v0.4.0-20261118-141904.md) |
| `AttributionEvidence`、`SignatureAttribution`、`IdentityProjection`、`IdentitySigningPath` | 本文 §3.2，属于后端上下文本地对象 |

禁用词：不在后端领域使用 UI 的 `Not connected / Connecting`；不把 `ACTIVE` 当作钱包可以继续操作的保证；不把 `UNKNOWN` 写成 `NOT_PUBLISHED`；不把 `IdentityResolution` 当作身份生命周期；不把 `DISABLED` 写成 `REVOKED`、`NOT_PUBLISHED`、`INACTIVE` 或“不存在”；不把 `DESTROYED` 写成 `DISABLED`，也不把 BAP `REVOKE`（attestation）当作身份销毁。

## 3. 结构

### 3.1 只读投影与本地控制记录

本上下文的**链上事实部分**没有可写聚合。`BapIdentity` 是核心认知的产品实体，在本端作为只读投影视图使用；写侧事实来自 Backend Transaction 的证据和 Backend Chain Query 的观测。这样避免把可重建投影当作聚合根，也避免与 Transaction 争抢原交易写权限。

`IdentityAvailabilityRecord` 是本上下文唯一的可写记录：它不来自链上、不能由链上证据推导，也不参与 BAP ID 不变性；它只记录平台维护对 OwnWord 内可用性的决定及审计。因此本上下文不是纯只读投影上下文，但仍不接收原交易、不持有私钥、不改写任何链上投影。公共读取在组合视图时应用可用性，**不把状态写入 `IdentityProjection`**，避免重建投影时丢失或伪造停用。

`DESTROYED` 与可用性相反，是**链上事实**：它从 root 签名的销毁交易（V-ID-05）与链序派生，只读、可重放，不写入本地控制记录。公共读取把销毁结论与可用性分开组合；销毁优先，且不因可用性记录启用而恢复。

```text
Backend Identity
├── BapIdentity（核心产品实体，本端只读投影）
├── 证据引用（只读）
│   ├── AttributionEvidence
│   └── IdentityDestructionProof（V-ID-05）
├── 读模型
│   ├── IdentityProjection
│   ├── ProfileProjection
│   └── IdentityKeyHistoryProjection
├── 本地控制记录（可写、只追加）
│   └── IdentityAvailabilityRecord
└── 领域服务
    ├── SigningPathAt
    ├── IdentityAttributionPolicy
    ├── IdentityAvailabilityPolicy
    └── IdentityDestructionPolicy
```

`AttributionEvidence` 只保存对 Transaction 证据、Proof 和观测的引用；`IdentityProjection`、`ProfileProjection` 可丢弃并从引用证据重建；`SigningPathAt` 负责按签名时链序解析有效路径。Artifact Binding 不属于本上下文。可用性记录不可由链上证据重建，重建投影时不得清除它。

### 3.2 上下文本地对象

以下对象只在本上下文成立，不属于核心认知的产品实体：

| 编号 | 对象 | 类型 | 责任 |
| --- | --- | --- | --- |
| D-BE-01 | AttributionEvidence | 值对象/证据引用 | `network/scope/txid`、operationId、Proof 引用、观测引用；不保存原交易正文 |
| D-BE-02 | SignatureAttribution | 验证结果值对象 | 引用 V-ID-03 的签名者/覆盖；附加签名时有效路径与验证结果，不重定义 Proof |
| D-BE-03 | IdentityProjection | 读模型 | `network/scope/bapId` 的公共身份、`IdentityResolution`（含 DESTROYED）、Proof、覆盖率与观测时点 |
| D-BE-04 | ProfileProjection | 读模型 | 当前有效 Profile 的证据引用、覆盖率与观测时点；字段定义引用核心 §7.3 |
| D-BE-05 | IdentityKeyHistoryProjection | 读模型 | 按 BAP ID 与链序的可验证签名路径历史 |
| D-BE-06 | SigningPathAt | 领域服务 | 按签名时链序返回有效路径或 UNKNOWN/CONFLICT |
| D-BE-07 | IdentitySigningPath | 值对象 | `rootPath/currentPath/previousPath`、生效链序、证据引用与来源；原 ID-A02~A04 的承接结构 |
| D-BE-08 | IdentityAttributionPolicy | 领域服务 | 判定签名覆盖、历史路径与归属是否满足可信门槛 |
| D-BE-09 | IdentityAvailabilityRecord | 本地控制记录（只追加） | `network/scope/bapId`、变更后状态、操作方、原因、生效时点与记录引用；不来自链上，不进入公共投影 |
| D-BE-10 | IdentityAvailabilityPolicy | 领域服务 | 判定停用/启用是否生效、重复变更幂等、可用性未知时写入口 fail-closed；不判定维护决策合理性 |
| D-BE-11 | IdentityDestructionPolicy | 领域服务 | 判定销毁交易、root 归属、签名、链序与覆盖是否足以得出 DESTROYED；不足时保持 ACTIVE/UNKNOWN |
| D-BE-12 | IdentityDestructionProof | 证据引用（只读） | 引用核心 V-ID-05；保存销毁交易、root 地址、链序裁决与观测，不保存私钥或自造交易 |
| D-BE-13 | IdentityAttribution | 读模型 | 引用核心 V-ID-06：`dataRef`、归属结果、`bapId`/`signer`、覆盖、签名时路径与观测；供 Content/Relationship/Artifact/Reading 消费 |

对象名称和字段是实现建议；共享产品实体仍使用核心认知编号，不另行定义同名实体表。

## 4. 功能

### 4.1 用例编排

| 用例 | 类型 | 功能引用 | 编排 | 成功结果 | 失败分支 |
| --- | --- | --- | --- | --- | --- |
| ConsumeVerifiedEvidence | 命令 | F-ID-02/03/04 | 读取 Transaction 证据与 Chain Query 观测，登记 Attributions | 证据可验证、可重放 | 证据缺失、引用不一致 |
| AttributeChainData | 命令 | ID-15 | 取任意链上业务数据的签名覆盖 → 取签名时有效路径 → 校验归属 → 生成 V-ID-06 | ATTRIBUTED / UNATTRIBUTED / UNKNOWN / CONFLICT + 证据 | 签名缺失或无效、覆盖不符、历史不足、地址歧义、链序冲突 |
| VerifyKeyRotation | 命令 | F-ID-04 | 验证旧/新路径授权、稳定 BapId、生效链序 | 轮换有效，保留历史引用 | 旧路径无效、链序不明、冲突 |
| VerifyProfileDeclaration | 命令 | F-ID-03 | 从已验证证据派生 Profile 更新 | Profile 投影更新 | 资料声明缺失、来源冲突 |
| ProjectPublicIdentity | 命令 | F-ID-01/05 | 从证据派生 Identity/Profile/Proof 投影 | 可查询投影 | 证据不足、投影失败 |
| GetPublicIdentity | 查询 | F-ID-05 | 按 `network/scope/bapId` 读取投影，补来源、覆盖、可用性与销毁结论 | IdentityResolution + Profile + Proof + 可用性 + 销毁证据 | 无记录、覆盖不足、来源冲突、销毁未决 |
| RebuildProjection | 命令 | — | 从引用证据重放投影 | 与重建前 BapId 一致 | 证据引用失效、来源不可用 |
| ResolveSigningPathAt | 查询 | F-ID-04/ID-04 | 按交易签名时点解析历史 | ValidPath | UNKNOWN / CONFLICT |
| VerifyIdentityDestruction | 命令 | ID-14 | 解析 root 签名销毁交易 → 校验 root 归属与签名 → 裁决与轮换/重组链序 → 保留 V-ID-05 | DESTROYED 或未决结论 | 签名无效、root 不符、链序冲突、覆盖不足 |
| DisableIdentity | 命令 | F-ID-06 | 校验目标 BAP ID 与操作摘要 → 追加停用记录 → 发布 EV-ID-09 | 停用生效，记录可追溯 | 参数不合法、写入失败保持原状态、重复停用状态不变、已销毁拒绝 |
| EnableIdentity | 命令 | F-ID-06 | 追加启用记录 → 发布 EV-ID-09 | 恢复可用，历史保留 | 重复启用幂等、写入失败不改现状、已销毁拒绝 |
| GetIdentityAvailability | 查询 | F-ID-06 | 按 `network/scope/bapId` 读取当前可用性与记录 | 状态、生效时点与记录引用 | 无记录返回 `ENABLED`；读取失败返回未知 |
| CheckOperationAdmission | 查询 | ID-13/14 | 读取销毁结论与可用性 → DESTROYED/DISABLED/未知拒绝 → 允许交由 Transaction 继续 | 允许/拒绝 + 原因码 | 已销毁、停用、未知、记录冲突 |

`SyncSignedTransaction`、形状/TxID 校验和幂等不属于本上下文；由 Backend Transaction 完成后通过 `TransactionEvidenceReader` 提供。停用/启用命令本期只由受控数据维护触发，不暴露 HTTP 管理接口或后台管理功能。

### 4.2 失败分支

- **拒绝**：签名无效、签名覆盖不匹配、路径与归属不符；不建立投影。
- **未决**：证据材料缺失、历史不足、链序不明、来源超时；返回 `EVIDENCE_INCOMPLETE` 或 `UNKNOWN`，不推断不存在。
- **冲突**：多来源互斥、同 BAP ID 的路径证据冲突；保留各自证据，不选“最后写入”。
- **可降级**：reorg 或解析器升级使当前结论失效；保留旧证据，投影进入 `STALE` 并重建。
- **停用拒绝**：目标身份为 `DISABLED` 时拒绝新操作准入和公开组合，不进入验签、不落新证据，不改写已有投影；拒绝不等于身份不存在。
- **销毁拒绝**：目标身份为 `DESTROYED` 时优先拒绝新操作与新增同步，公开读取返回销毁结论与证据；销毁优先于停用，任何启用记录都不能恢复。
- **销毁未决**：销毁交易、root 归属、签名或链序任一不足时保持 `ACTIVE`/`UNKNOWN` 并标注待核实，不显示已销毁。
- **可用性未知**：读取失败或记录冲突时，写入口 fail-closed 返回可重试错误（`IDENTITY_AVAILABILITY_UNKNOWN`），公开读取表达“可用性未知”，不按启用放行，也不冒充停用。
- **销毁未知**：销毁证据缺失、冲突或覆盖不足时，写入口 fail-closed 返回可重试错误（`IDENTITY_DESTRUCTION_UNKNOWN`），公开读取保持待核实，不显示已销毁。
- **重复与并发变更**：同一状态重复请求状态不变并追加维护记录；并发变更按服务端序列排序，全部记录保留，当前状态取最后一条已生效记录。

## 5. 关系

### 5.1 上下文映射与端口

| 对端 | 方向 | 映射模式 | 翻译位置 | 协作 |
| --- | --- | --- | --- | --- |
| Backend Transaction | 上游 | 客户-供应商/发布语言 | `TransactionEvidenceReader` 做证据引用与错误归一化 | 原交易证据、签名证明、提交回执 |
| Backend Chain Query | 上游 | 遵奉者 + 防腐层 | `ChainObservationReader` 做观测归一化 | 主链归属、确认数、reorg、Ordinal |
| Backend Artifact | 下游只读 | 客户-供应商 | `BindingQueryPort` 做摘要映射 | 当前有效 Binding 摘要 |
| Frontend Reading / Explorer | 下游 | 发布语言 | 查询 DTO→视图 | 公开身份、Profile、Proof |
| Frontend Identity | 下游只读 | 发布语言 | `IdentityResolution` 映射 | 本人视图与 Proof 展示 |
| Backend Transaction | 下游消费 | 发布语言 | `IdentityAvailabilityReader` 归一化拒绝原因 | 新 operationId 准入判定 |
| Backend Content / Artifact / Relationship / Reading | 下游只读 | 发布语言 | 可用性/销毁查询、`IdentityAttributionReader` + EV-ID-09/10 | 公开读取不可用/已销毁/未归属表达 |
| 受控数据维护（非 HTTP） | 上游触发 | 客户-供应商 | 维护操作规程直接调用 Repository 或内部命令 | 追加停用/启用记录与审计；不提供管理功能 |
| Contracts | 契约 | 共享契约 | Contracts | API 形状、错误码、事件 schema |

同一对端在不同协作面上可以既是上游又是下游：Backend Transaction 提供原交易证据，同时消费可用性与销毁门禁；方向按协作面标注，不按组织关系推断。

| 端口 | 用途与失败语义 |
| --- | --- |
| `TransactionEvidenceReader` | 读取 Transaction 已保存的原交易证据、签名证明与提交回执；不重新接收或保存原交易 |
| `ChainObservationReader` | 读取主链归属、确认数、reorg 与 Ordinal 观测；来源不可用返回 UNKNOWN |
| `IdentitySignatureVerifier` | 验证 BAP 签名覆盖；不解析签名时路径 |
| `PublicBapHistoryResolver` | 解析 BAP 历史路径与生效链序；历史不足返回 UNKNOWN/CONFLICT |
| `RotationHistoryResolver` | 解析轮换旧/新路径与授权；供 VerifyKeyRotation 使用 |
| `IdentityDestructionResolver` | 读取 BAP ID 交易历史并返回销毁候选（root 签名 `ID ... 0`）、链序与来源；不判定终态 |
| `IdentityProjectionRepository` | 读写 Identity/Profile/KeyHistory 投影；支持重建 |
| `BindingQueryPort` | 读取 Artifact 当前有效 Binding 摘要；只读 |
| `DomainEventPublisher` | 发布 EV-ID-05/06/07/09/10；消费方按引用幂等重放 |
| `IdentityAvailabilityRepository` | 只追加读写可用性记录；按 `network/scope/bapId` 取当前状态与历史；写入失败不得宣称生效 |
| `IdentityAvailabilityReader` | 供 Transaction、Content、Artifact、Relationship、Reading 查询可用性；失败返回未知，写入口 fail-closed |
| `IdentityDestructionReader` | 供写入口与公开读取查询销毁结论；失败返回未知，写入口 fail-closed，绝不按启用放行 |
| `IdentityAttributionReader` | 供 Content、Relationship、Artifact、Explorer、Reading 查询 V-ID-06 归属结果；无证据时返回 UNATTRIBUTED/UNKNOWN，不返回默认身份 |

### 5.2 数据所有权

Backend Transaction 拥有原交易接收、幂等和原始证据；Backend Chain Query 拥有链上观测；Backend Artifact 拥有 Binding 与资产规则；Backend Identity 拥有签名归属、历史路径、公共身份与 Profile 投影、销毁证明与终态判定，以及本地身份可用性记录与维护审计；前端拥有意图、Review、Journal 和 Draft。其他上下文只读消费可用性与销毁结论，不保存第二份状态。投影可以重建，证据引用与可用性记录不可由投影反推。

## 6. 属性

以下只是本地逻辑字段，具体 Java/Mongo/HTTP 结构归实现设计；共享实体属性引用核心认知，不在此重写。

| 对象 | 字段 | 约束 |
| --- | --- | --- |
| AttributionEvidence | `network`、`scope`、`txid`、`operationId`、`proofRef`、`observationRef` | `network+scope+txid` 定位；只引用 Transaction 已保存材料；不保存原交易正文 |
| SignatureAttribution | `identitySignatureProofRef`、`signingPath`、`verification` | Proof 字段引用核心 V-ID-03；本文只附加签名时路径和验证结果 |
| IdentityProjection | `network`、`scope`、`bapId`、`resolution`、`reason?`、`profileRef`、`proofRefs`、`coverage`、`observedAt` | 按 `network+scope+bapId` 定位；`resolution` 取核心 §9.2.2（含 DESTROYED）；不存 `IdentityStatus`，不存可用性 |
| ProfileProjection | `network`、`scope`、`bapId`、`profileEvidenceRef`、`coverage`、`observedAt` | Profile 字段引用核心 §7.3 PR-A01~A06；本文只存证据引用、覆盖与时点 |
| IdentityKeyHistoryProjection | `network`、`scope`、`bapId`、`records`、`coverage`、`observedAt` | 记录按有效链序排列；不默认历史完整 |
| IdentitySigningPath | `rootPath`、`currentPath`、`previousPath?`、`effectiveChainOrder`、`evidenceRefs`、`source` | 原 ID-A02~A04 承接；路径由钱包提供，历史归属按签名时链序验证 |
| IdentityAvailabilityRecord | `recordId`、`network`、`scope`、`bapId`、`state`、`operatorRef`、`reason`、`effectiveAt`、`requestRef?` | 只追加；`network+scope+bapId` 定位序列；当前状态取最后一条已生效记录；`reason` 仅供审计，不进入公共 DTO；已销毁身份拒绝新增 |
| IdentityDestructionProof | `bapId`、`destroyTxid`、`rootAddress`、`signedCoverage?`、`rootSignatureVerified`、`chainOrder`、`coverage`、`observedAt` | 引用核心 V-ID-05；缺失或冲突不得得出 DESTROYED |
| IdentityAttribution | `dataRef`、`result`、`bapId?`、`signer?`、`identityAttribute`、`signedCoverage?`、`signingPath?`、`verification`、`coverage`、`observedAt` | 引用核心 V-ID-06；`ATTRIBUTED` 必须有身份属性、V-ID-03 与签名时路径；显式字段与签名不一致为 CONFLICT；不填默认身份 |
| IdentityAvailabilityView | `state`、`effectiveAt`、`recordRef?`、`observedAt` | 只读组合结果；无记录为 `ENABLED`；读取失败表达未知，不默认启用 |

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
| EV-ID-09 IdentityAvailabilityChanged | 停用或启用记录生效 | 附 `network/scope/bapId`、变更后状态、记录引用与生效时点；不证明链上状态变化，消费方按记录幂等应用 |

EV-ID-04 由 Backend Transaction 发出，EV-ID-08 由 Backend Artifact 发出；本上下文只消费。

### 7.4 可用性与门禁状态

`IdentityAvailability` 只有 `ENABLED`、`DISABLED` 与“未知”，取值和条件见[核心认知 §9.2.5](../../核心认知.md#925-身份可用性)。它与 §7.1 证据状态、§7.2 投影状态以及 `IdentityStatus` 分别保存，不互相派生。

- 停用优先于写入口与公开组合；组合读取时应用可用性，不把状态写入可重建投影，重建投影不能清除停用。
- 写入口（新 `operationId`、以该身份发起的业务写操作）在停用时拒绝，在未知时拒绝并可重试（fail-closed）；已存 `operationId` 的幂等重放保留原回执，不产生新投影结论。
- 启用不补造停用期间的事实；原证据按原链序重放，停用前已广播但未同步的交易可按原 `operationId`/TxID 补同步。
- 记录只追加；当前状态取最后一条已生效记录。并发变更按服务端序列排序并全部保留，不以“最后写入”覆盖审计。
- 本期没有 HTTP 管理接口或后台界面：停用/启用由受控数据维护按同一记录结构写入，必须保留维护操作方、原因与时点；维护凭据不进用户端。

### 7.5 销毁状态与终态

`DESTROYED` 只从 V-ID-05 与链序派生，见[核心认知 §9.2.6](../../核心认知.md#926-身份销毁)。它与 §7.4 可用性、§7.2 投影状态和 `IdentityStatus` 的其他取值分别保存，不互相派生。

- 销毁判定要求完整销毁交易、root 与首次 ID 归属一致、root 签名有效、与轮换/重组的链序可裁决、网络/scope 覆盖充分；任一不足保持 `ACTIVE`/`UNKNOWN`，不显示已销毁。
- 销毁优先于停用与启用：已 `DESTROYED` 时写入口拒绝、公开读取返回销毁证据；停用/启用记录只保留为历史，不改变结论。
- 已销毁身份不再接受停用或启用维护写入；不得据停用记录、`REVOKE` 交易、索引缺失或地址 `0` 解析失败推断销毁。
- 销毁不删除已存证据、已发布内容或历史关系；销毁结论按证据重放。reorg 撤销销毁证明时回到 ACTIVE/PUBLISHED，证据冲突时回退为 UNKNOWN，均保留原销毁证据与修订原因；这不等于提供本地恢复入口。

### 7.6 归属结果

`IdentityAttribution` 只有 `ATTRIBUTED`、`UNATTRIBUTED`、`UNKNOWN`、`CONFLICT`，定义见[核心认知 §6.6、§7.10](../../核心认知.md#66-全部链上业务数据的身份归属)。

- `ATTRIBUTED`：存在 identityKey 身份属性（协议显式字段或身份签名）、签名覆盖有效、签名时路径可核验，且唯一指向一个 BapId；下游才可把它展示为该身份的数据。
- `UNATTRIBUTED`：缺少 identityKey 身份属性、签名缺失、覆盖不符或协议未定义身份字段且无身份签名；该数据不得进入个人主页、关系人数或身份时间线。
- `UNKNOWN`：历史、checkpoint、来源或验证器版本不足；保留原因并允许重查，不降级为未归属结论。
- `CONFLICT`：协议显式 identityKey/BAP ID 字段与签名归属不一致、同一签名地址对应多个 BapId、多来源互斥或链序冲突；保留各证据，不按“最后写入”选作者，也不选择字段或签名之一。
- 归属结果按原交易与签名时密钥历史重建；reorg、轮换补齐或验证器升级后重放，不能把投影中的 `bapId`/`valid` 当作证据。

## 8. 边界

- 不接收原交易、不做形状/TxID 校验、不做 operationId 幂等或原始证据持久化。
- 不接收私钥、Seed、WIF；不构造、签名、广播交易。
- 不持有 Wallet 会话、用户 Review、Draft 或页面状态。
- 不定义 Artifact 的编号、Origin、ownership 或 Binding 规则。
- 不定义 Content 的 Post/Revision 规则；只提供作者归属与 Proof。
- 不把数据库记录、缓存、HTTP 请求或前端回执当作链上事实。
- 不把投影当作原始证据；投影必须可丢弃并从引用证据重建。
- 主网与模拟的观测、证据引用和投影必须隔离；模拟成功不得进入公开身份投影。
- 不实现后台管理功能、运营账号体系、角色管理、申诉流程或管理界面；只保存维护操作方引用与审计。
- 不发起销毁、不持有 root 私钥、不构造或广播销毁交易；只验证已存在的链上销毁事实。
- 不用停用改写 `IdentityStatus`、`IdentityResolution`、链上证据或已发布内容，也不用停用伪造 404、未发布或空列表。
- 不把可用性状态写入可重建投影；维护凭据不得出现在前端、日志或公共响应。
- 不把索引器缺少销毁字段、地址 `0` 解析失败或 `REVOKE` 交易当作 `DESTROYED`；销毁未决时保持 `ACTIVE`/`UNKNOWN`。
- 停用不删除已存交易证据，也不影响同一 BAP ID 在其他网络/scope 或其他客户端的可见性。
- 停用不是安全控制或密钥保护手段：身份控制权仍在钱包，不能声称已阻止该身份在其他客户端继续使用链上身份。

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
| 停用身份请求新身份操作 | 拒绝 `IDENTITY_DISABLED`，不落新证据、不改写已有投影 | Backend Identity / Transaction | 应有验证 |
| 停用身份公开读取 | 显式“不可用”与生效时点，不返回可展示 Profile/内容/关系结论 | Backend Identity / Reading | 应有验证 |
| 启用身份 | 同一 BapId 恢复，原有证据可按原链序重放 | Backend Identity | 应有验证 |
| 可用性读取失败 | 写入口拒绝并可重试；读取表达未知，不冒充启用或停用 | Backend Identity | 应有验证 |
| 重复或并发停用/启用 | 状态取最后一条生效记录，历史记录全部保留 | Backend Identity | 应有验证 |
| 已验证 root 签名销毁交易 | DESTROYED + V-ID-05，拒绝新操作与新增同步 | Backend Identity / Transaction | 应有验证 |
| 销毁身份公开读取 | 显示已销毁与证据，不显示为未找到、未发布或停用 | Backend Identity / Reading | 应有验证 |
| 销毁证据不足或索引不支持 | 保持 ACTIVE/UNKNOWN，不显示已销毁 | Backend Identity / Chain Query | 应有验证 |
| 已销毁身份收到启用记录 | 记录保留为历史，结论仍为 DESTROYED | Backend Identity | 应有验证 |
| 任意链上业务数据签名有效 | ATTRIBUTED + 唯一 BapId + V-ID-06 证据 | Backend Identity | 应有验证 |
| 签名缺失、覆盖不符或地址歧义 | UNATTRIBUTED/UNKNOWN/CONFLICT，不显示作者 | Backend Identity / Content / Relationship | 应有验证 |
| 以 owner/creator/付款地址推断作者 | 拒绝归属，保持未归属 | Backend Identity | 应有验证 |
| Rotation 后的旧数据 | 按签名时路径仍归属原 BapId | Backend Identity | 应有验证 |

BDD：[Identity](../../contracts/acceptance/identity.feature)、[Artifact](../../contracts/acceptance/artifact.feature)、[支撑域](../../contracts/acceptance/supporting.feature)。

### 9.2 待确认

| 编号 | 事项 | 拥有方 | 关闭证据 |
| --- | --- | --- | --- |
| OQ-BE-01 | 公共未发布覆盖门槛、来源与时点语义未定 | Backend Identity / Indexer | 覆盖定义与故障注入样例 |
| OQ-BE-02 | Rotation 生效链序、同块顺序、未确认交易处理未定 | Backend Identity / BAP 验证器 | 旧/新签名与乱序向量 |
| OQ-BE-03 | Binding 公共验证契约与摘要读取未定 | Backend Artifact / Indexer | Binding fixtures 与验证器 |
| OQ-BE-04 | 真实 Indexer/节点响应与 reorg 观测未核实 | Backend Chain Query | 固定版本响应与重组样例 |
| OQ-BE-05 | 停用/启用的数据维护操作方标识、数据访问权限、变更审批与审计访问未定；本期无管理接口 | 平台工程 / 安全负责人 | 数据维护操作规程、权限矩阵与审计样例（核心认知 §12.9） |
| OQ-BE-06 | 销毁交易解析、root 归属与签名、与轮换/重组的链序、reorg、销毁是否可逆及索引支持均未核实 | BAP 验证器 / Indexer | 真实交易向量、乱序/重组样例（核心认知 §12.10） |
| OQ-BE-07 | 全链归属的协议覆盖（BAP ATTEST/REVOKE/DATA、Follow/Friend、Artifact/Binding）、主网历史与 checkpoint、地址歧义及第三方数据规则未核实 | Backend Identity / 验证器 / Indexer | 各协议真实交易向量、轮换/重组、歧义地址 fixtures（核心认知 §12.11） |

## 10. 依据

- [核心认知](../../核心认知.md)
- [Identity 跨端领域契约](领域设计-Identity-v0.4.0-20261117-175100.md)
- [上下文映射](../上下文映射-v0.4.0-20261117-175100.md)
- [支撑域](../supporting/README.md)
- [后端实现设计](../../backend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)
- [旧版后端领域草案](../../backend/领域设计-Identity-v0.1.0-20261117-165000.md)
