# Identity 后端领域设计（OwnWord v0.4.0）

> 状态：needs-review。本文是 **Backend Identity** 限界上下文的领域设计，负责原交易验签、历史签名归属、公共身份投影与查询；产品事实引用[核心认知](../../核心认知.md)，跨端契约见[Identity 跨端领域契约](领域设计-Identity-v0.4.0-20261117-175100.md)，实现映射见[后端实现设计](../../backend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)。旧版后端草案[Identity v0.1.0 领域设计](../../backend/领域设计-Identity-v0.1.0-20261117-165000.md)仅作迁移输入，不作为当前模型。

## 1. 目的与边界

Backend Identity 从钱包已签原交易和公共链上事实出发，验证身份归属，维护可重建的公共身份与 Profile 投影，并向其他上下文和前端提供带来源、覆盖和时点的查询结果。它不接收私钥，不构造或广播交易，也不处理用户的编辑态和 Review。

### 1.1 支撑的产品目标

- [F-ID-01、F-ID-02、F-ID-03、F-ID-04](../../核心认知.md#61-mvp) 的后端验签、同步、历史归属与回读。
- [F-ID-05](../../核心认知.md#61-mvp)：按 BAP ID 返回公共 Identity/Profile/Proof 与来源覆盖。
- 为 Content 作者、Artifact Binding、Explorer 公开读取提供已验证的 BAP ID 与 Proof。

### 1.2 不追求

- 不做 Wallet 会话、用户 Review、取消或前端恢复。
- 不构造、签名、广播交易，不持有私钥或 Seed。
- 不维护 Artifact 的编号、Origin、ownership 或 Binding；只读取 Artifact 的已验证关联摘要。
- 不维护前端 Draft、页面状态或本地 Journal。
- 不把数据库投影、缓存或 HTTP 请求当作链上事实本身。

### 1.3 与 Frontend Identity 的分工

| 问题 | Frontend Identity | Backend Identity |
| --- | --- | --- |
| 用户意图与 Review | 拥有 | 不处理 |
| Wallet 授权与执行 | 委托 Wallet | 不处理 |
| 原交易验签与 BAP 归属 | 只消费结果 | 拥有 |
| 公共身份/Profile 投影 | 只消费查询 | 拥有 |
| 来源、覆盖、Proof、reorg | 展示 | 判定并保留证据 |
| Artifact Binding | 只读摘要 | 只读 Artifact 结果 |

同一子域两端是两个上下文、两套模型和两个权威来源，见[核心认知 §5.1.2](../../核心认知.md#512-限界上下文)与[上下文映射](../上下文映射-v0.4.0-20261117-175100.md)。

## 2. 通用语言

本文直接使用核心认知中的产品术语和编号，不维护第二份释义表。

| 所用概念 | 唯一权威 |
| --- | --- |
| `BapId`、`BapIdentity`、`BapProfile` | [核心认知 §2、§7.2–7.3](../../核心认知.md#72-bapidentity) |
| `IdentityKeyHistory`、`IdentitySignatureProof`、`IdentityResolution` | [核心认知 §7.10](../../核心认知.md#710-identity-证明与查询模型) |
| `IdentityStatus`、公共查询与资料完整度 | [核心认知 §9.2](../../核心认知.md#92-identity) |
| `BlockchainTransaction`、交易状态 | [核心认知 §7.9](../../核心认知.md#79-blockchaintransaction)、[§9.4](../../核心认知.md#94-artifact-与-binding) |
| `TransactionEvidence`、`SignatureAttribution`、`IdentityProjection` | 本文 §3，属于后端上下文本地对象 |

禁用词：不在后端领域使用 UI 的 `Not connected / Connecting`；不把 `ACTIVE` 当作钱包可以继续操作的保证；不把 `UNKNOWN` 写成 `NOT_PUBLISHED`。

## 3. 结构

### 3.1 聚合与投影

```text
Backend Identity
├── BapIdentity（聚合根）
│   ├── BapId（V-ID-01 引用）
│   ├── 已验证发布/轮换证据引用
│   └── IdentityStatus（核心 §9.2 派生）
├── TransactionEvidence（聚合/记录）
│   ├── network + txid
│   ├── rawTx / operationId
│   ├── IdentitySignatureProof
│   └── ChainObservation / SubmissionObservation
├── 读模型
│   ├── IdentityProjection
│   ├── ProfileProjection
│   └── IdentityKeyHistoryProjection
└── SigningPathAt（领域服务）
```

`BapIdentity` 只保护 BapId 稳定性、已验证发布/轮换事实和当前公开状态；BapProfile 是独立可重建投影，不参与 BapId 不变性事务。`TransactionEvidence` 保存原交易、签名证明和观测来源，是投影重建的输入；`IdentityProjection`、`ProfileProjection` 是可丢弃、可重建的读模型。Artifact Binding 不属于本聚合。

### 3.2 上下文本地对象

以下对象只在本上下文成立，不属于核心认知的产品实体：

| 编号 | 对象 | 类型 | 责任 |
| --- | --- | --- | --- |
| D-BE-01 | TransactionEvidence | 聚合/持久化记录 | 原交易、TxID、operationId、签名证明与观测引用 |
| D-BE-02 | SignatureAttribution | 值对象 | 交易、签名者、覆盖内容、签名时有效路径与验证结果 |
| D-BE-03 | IdentityProjection | 读模型 | 公共身份、状态、Proof 与来源覆盖 |
| D-BE-04 | ProfileProjection | 读模型 | 当前有效 Profile 及更新证据 |
| D-BE-05 | SyncOperation | 持久化记录 | operationId、固定 TxID、重试与同步结果 |
| D-BE-06 | SigningPathAt | 领域服务 | 按签名时链序返回有效路径或 UNKNOWN/CONFLICT |

对象名称和字段是实现建议；共享产品实体仍使用核心认知编号，不另行定义同名实体表。

## 4. 功能

### 4.1 用例编排

| 用例 | 触发方 | 编排 | 成功结果 | 失败分支 |
| --- | --- | --- | --- | --- |
| SyncSignedTransaction | Wallet/前端同步 | 校验形状 → 重算 TxID → 幂等检查 → 解析输出 → 验签 → 历史归属 → 网络/覆盖 → 保存证据 → 投影 | 幂等回执、证据、投影更新 | 形状错误、TxID 不符、重复冲突、验签失败、覆盖不足 |
| VerifyIdentityAttribution | 同步/查询/历史验证 | 取原交易与签名位置 → 取签名时有效路径 → 校验覆盖 → 返回归属 | 有效归属或明确的 UNKNOWN/CONFLICT | 签名缺失、历史不足、链序冲突 |
| ProjectPublicIdentity | 验证事件/重建 | 从证据派生 Identity/Profile/Proof 投影 | 可查询投影 | 证据不足、来源冲突、投影失败 |
| GetPublicIdentity | 前端/Explorer | 按 BapId + network/scope 读取投影，补来源/覆盖 | IdentityResolution + Profile + Proof | 404、超时、覆盖不足、来源冲突 |
| RebuildProjection | 运维/修复 | 清空投影后从 rawTx/公共源重放 | 与重建前 BapId 一致 | 证据缺失、来源不可用 |
| ResolveSigningPathAt | 历史验证 | 按交易签名时点解析 BAP 历史 | ValidPath | UNKNOWN / CONFLICT |

### 4.2 失败分支

- **拒绝**：形状错误、TxID 不符、签名无效、签名覆盖不匹配；不建立投影。
- **冲突**：同 operationId 换 TxID、同 TxID 换 rawTx/BAP、多来源互斥；保留冲突证据。
- **未知**：来源超时、覆盖不足、链序不明；返回 UNKNOWN，不推断不存在。
- **可降级**：reorg 或解析器升级使当前结论失效；保留旧证据，重建或重新观测。

## 5. 关系

### 5.1 上下文与端口

| 关系 | 方向 | 协作 |
| --- | --- | --- |
| Wallet / Transaction | 上游 | 接收已签原交易、回执与提交观测；后端不签名、不广播 |
| Chain Query / Indexer | 上游 | 原交易、主链归属、确认数、BAP/Ordinal 解析与覆盖 |
| Artifact | 下游只读 | 当前有效 Binding 摘要；不写 Binding |
| Explorer / Content | 下游 | 公开身份、Profile、Proof、作者归属 |
| Contracts | 契约 | API 形状、错误码、BDD 场景 |

| 端口 | 用途与失败语义 |
| --- | --- |
| `RawTransactionVerifier` | 解析原交易、重算 TxID、检查输出与协议；失败返回可分类原因 |
| `IdentitySignatureVerifier` | 验证 BAP 身份签名、覆盖内容与签名时有效路径 |
| `PublicIdentityResolver` | 查询公共 BAP 索引；返回来源、覆盖、时点；404 不等于未发布 |
| `BlockchainObservationPort` | 查询主链归属、确认数、reorg 与原始交易 |
| `IdentityProjectionRepository` | 读写可重建 Identity/Profile/KeyHistory 投影 |
| `DomainEventPublisher` | 发布已验证集成事件；消费方按引用幂等重放 |

### 5.2 数据所有权

后端拥有原交易证据、验签结果、历史归属、公开投影和 Proof；Wallet 拥有私钥、会话和授权；Artifact 拥有 Binding 与资产规则；前端拥有意图、Review、Journal 和 Draft。投影可以重建，原交易证据不可由投影反推。

## 6. 属性

以下只是本地逻辑字段，具体 Java/Mongo/HTTP 结构归实现设计；共享实体属性引用核心认知，不在此重写。

| 对象 | 字段 | 约束 |
| --- | --- | --- |
| TransactionEvidence | `network`、`scope`、`txid`、`rawTx`、`operationId`、`proof`、`observations` | network+scope+txid 定位；rawTx 字节不可变；只保存实际取得材料 |
| SignatureAttribution | `operationBapId`、`signer`、`signedCoverage`、`signingPath`、`verification` | 签名者与覆盖内容必须可追溯；不保存私钥；未验证不显示有效 |
| IdentityProjection | `bapId`、`status`、`profileRef`、`proofRefs`、`coverage`、`observedAt` | 按 BAP ID 定位；来源/覆盖/时点必填；可重建 |
| ProfileProjection | `bapId`、`name`、`image`、`description`、`type`、`updatedAt`、`evidenceRefs` | 按 BAP ID 定位；字段定义引用核心 §7.3；时点来自证据 |
| SyncOperation | `operationId`、`txid`、`retryCount`、`syncState`、`firstObservedAt` | operationId 与 TxID 固定绑定；同 operationId 换 TxID 冲突 |

共享字段 `bapId`、`type`、`status`、`publishTxid`、`createdAt` 以及 Profile 字段约束以核心认知为准；后端只做验证、派生和映射。

## 7. 状态

### 7.1 同步与验证状态

```plantuml
@startuml
[*] --> NOT_OBSERVED
NOT_OBSERVED --> RAW_TX_STORED : 收到原交易
RAW_TX_STORED --> SIGNATURE_VERIFIED : 身份签名与覆盖有效
RAW_TX_STORED --> REJECTED : 形状/TxID/签名无效
SIGNATURE_VERIFIED --> NETWORK_CHECKED : 网络与主链观测完成
SIGNATURE_VERIFIED --> UNKNOWN : 来源超时或覆盖不足
NETWORK_CHECKED --> PROJECTED : 投影写入
NETWORK_CHECKED --> CONFLICT : 多来源互斥
PROJECTED --> REBUILDING : 投影重建
REBUILDING --> PROJECTED : 证据重放完成
PROJECTED --> UNKNOWN : reorg 或来源失效
UNKNOWN --> SIGNATURE_VERIFIED : 重新观测
@enduml
```

同步/验证状态是后端技术状态，不替代核心 §9.2 的 `IdentityStatus`。`UNKNOWN` 是查询或观测结论，不等于 `NOT_PUBLISHED`；reorg 可让投影降级，但不能删除证据。

### 7.2 投影状态

`IdentityProjection`、`ProfileProjection` 只表达 `CURRENT / STALE / REBUILDING / CONFLICT`。`STALE` 必须带最近成功观测时点；`CONFLICT` 保留各来源证据，不做“最后写入获胜”。

## 8. 边界

- 不接收私钥、Seed、WIF；不构造、签名、广播交易。
- 不持有 Wallet 会话、用户 Review、Draft 或页面状态。
- 不定义 Artifact 的编号、Origin、ownership 或 Binding 规则。
- 不定义 Content 的 Post/Revision 规则；只提供作者归属与 Proof。
- 不把数据库记录、缓存、HTTP 请求或前端回执当作链上事实。
- 不把投影当作原始证据；投影必须可丢弃并从原交易与公共来源重建。

## 9. 验收与待确认

- BDD：[Identity](../../contracts/acceptance/identity.feature)、[Artifact](../../contracts/acceptance/artifact.feature)、[支撑域](../../contracts/acceptance/supporting.feature)。
- 后端验证重点：原交易形状与 TxID、签名覆盖、历史归属、幂等同步、覆盖不足、reorg、投影重建、主网/模拟隔离。
- 未关闭项：公共未发布覆盖门槛、Rotation 生效链序与同块顺序、Binding 公共验证契约、编号与 reorg、真实 Indexer 响应。实现前以固定 fixtures 与真实网络证据关闭。

## 10. 依据

- [核心认知](../../核心认知.md)
- [Identity 跨端领域契约](领域设计-Identity-v0.4.0-20261117-175100.md)
- [上下文映射](../上下文映射-v0.4.0-20261117-175100.md)
- [支撑域](../supporting/README.md)
- [后端实现设计](../../backend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)
- [旧版后端领域草案](../../backend/领域设计-Identity-v0.1.0-20261117-165000.md)
