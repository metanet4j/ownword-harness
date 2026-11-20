# Identity 跨端领域契约（OwnWord 统一目标 v0.4.0）

> 状态：needs-review。文件名保留以兼容既有链接。本文只保留 **Frontend Identity** 与 **Backend Identity** 必须共同遵守的上下文边界、功能端归属、共享规则、集成事件与验收映射；产品事实以[核心认知](../../核心认知.md)为准。前端模型见[Identity 前端领域设计](领域设计-Identity-前端-v0.4.0-20261120-114539.md)，后端模型见[Identity 后端领域设计](领域设计-Identity-后端-v0.4.0-20261120-114539.md)。本文不定义聚合、端口、本地状态机或实体属性表。

## 1. 上下文边界

同一子域在前端和后端是两个上下文、两套模型和两个权威来源，见[核心认知 §5.1.2](../../核心认知.md#512-限界上下文)。本契约只定义两端协作面，不把两端合并为一个模型。

| 上下文 | 权威来源 | 负责 | 不负责 |
| --- | --- | --- | --- |
| Frontend Identity | Wallet + 用户意图 | 会话、意图、Review、执行跟踪、恢复、页面视图 | 验签、链上解析、公共投影 |
| Backend Identity | Bitcoin + 公共 BAP/Indexer | 原交易验证、历史归属、公共 Identity/Profile 投影、查询覆盖 | 私钥、钱包授权、Draft、UI 状态 |

上下文依赖方向见[上下文映射](../上下文映射-v0.4.0-20261117-175100.md)。跨端只通过稳定标识、已签原交易、Proof、公开查询和契约协作，不共享可变实体或数据库。

## 2. 通用语言

本文直接引用核心认知中的产品术语和编号，不维护第二套释义表。

| 所用概念 | 唯一权威 |
| --- | --- |
| `BapId`、`BapIdentity`、`BapProfile` | [核心认知 §2、§7.2–7.3](../../核心认知.md#72-bapidentity) |
| `IdentityKeyHistory`、`IdentitySignatureProof`、`IdentityResolution`、`WalletIdentityState` | [核心认知 §7.10](../../核心认知.md#710-identity-证明与查询模型) |
| `IdentityStatus`、公共查询、资料完整度、本人操作边界 | [核心认知 §9.2](../../核心认知.md#92-identity) |
| `BlockchainTransaction`、交易与编号状态 | [核心认知 §7.9](../../核心认知.md#79-blockchaintransaction)、[§9.4](../../核心认知.md#94-artifact-与-binding) |

前端本地对象（`IdentitySession`、`IdentityIntent`、`ReviewSnapshot`、`OperationJournal`、`ProfileDraft`）由前端领域设计定义；后端本地对象（`TransactionEvidence`、`SignatureAttribution`、`IdentityProjection`、`ProfileProjection`、`SyncOperation`）由后端领域设计定义。

## 3. 功能编号与端归属

功能定义与输入/业务结果以[核心认知 F-ID-01~05](../../核心认知.md#61-mvp)为准；下表只分配跨端职责。

| 功能编号 | Frontend Identity | Backend Identity |
| --- | --- | --- |
| F-ID-01 ResolveMyIdentity | 读取 Q-ID-02，请求公共查询，组合本人视图与资料完整度 | 返回 Q-ID-01 IdentityResolution、Profile 与来源覆盖 |
| F-ID-02 PublishIdentity | 意图、Review、Wallet 执行、Journal、同步与恢复 | 接收原交易，验签、归属验证、同步、投影 |
| F-ID-03 UpdateBapProfile | ProfileDraft、字段映射、Review、Wallet 执行、回读 | 解析资料声明、验签、派生 Profile 投影 |
| F-ID-04 RotateIdentityKey | 钱包轮换、执行跟踪、旧路径失效处理 | 验证轮换授权、签名时路径与历史归属 |
| F-ID-05 GetPublicIdentity | 消费查询结果，形成本人/访客视图 | 公共解析、Proof、来源与覆盖 |

跨端顺序：用户意图 → Review → Wallet 授权/执行 → 原交易同步 → 后端验签/归属 → 公共回读 → 前端展示。任一步成功不能替代后续步骤；结果未知时按原 reference/TxID 恢复。

## 4. 模型分工

| 模型 | 归属 | 说明 |
| --- | --- | --- |
| 产品实体、共享属性、关系基数和全局不变量 | [核心认知 §7–§10](../../核心认知.md#7-实体与属性) | 两端共同引用，不复制 |
| 前端会话、意图、Review、Journal、Draft | [前端领域设计 §3](领域设计-Identity-前端-v0.4.0-20261120-114539.md) | 只在前端成立 |
| 后端身份聚合、交易证据、验签归属、投影 | [后端领域设计 §3](领域设计-Identity-后端-v0.4.0-20261120-114539.md) | 只在后端成立 |
| 跨端 API 形状、错误码、事件 schema | [Contracts](../../contracts/README.md) | 可验证的系统交互 |

同一名词可以同时出现在两端：核心定义它是什么，两端分别定义它在本上下文担任什么角色。聚合根、端口和本地状态机不在本契约中重复。

## 5. 共享规则与责任

[核心认知 §10.2](../../核心认知.md#102-identity)保存 ID-01~12 的规则索引；下表只分配执行责任。

| 规则 | Frontend Identity | Backend Identity |
| --- | --- | --- |
| ID-01 BAP ID 稳定 | 展示、Review 冻结 | 验签与投影保持 BapId 不变 |
| ID-02 本地派生与公共证据 | 区分钱包观测与公共结果 | 公共解析、覆盖与 Proof |
| ID-03 Profile 有效更新 | 表单校验、映射、Review | 资料声明解析与投影 |
| ID-04/05 签名历史与逐笔覆盖 | 展示 Proof，不判定有效 | 验签、历史路径、覆盖验证 |
| ID-06/07/08 创建者/签名者/owner/Binding | 展示，不互推 | 读取 Artifact 结果，不写 Binding |
| ID-09 未知与不存在 | UNKNOWN 展示，不猜测 | 返回来源、覆盖与 UNKNOWN |
| ID-10/11 账户切换与原执行恢复 | 作废未提交意图、恢复原执行 | 保留原交易证据与同步记录 |
| ID-12 类型声明待确认 | 映射与展示 | 声明解析与类型映射 |

## 6. 状态与查询分工

| 状态/结果 | 定义位置 | 使用方式 |
| --- | --- | --- |
| `IdentityStatus`（NOT_PUBLISHED/PUBLISHING/ACTIVE/ROTATING） | [核心认知 §9.2.1](../../核心认知.md#921-业务生命周期) | 两端共同引用；前端展示，后端派生投影 |
| `IdentityResolution`（PUBLISHED/NOT_PUBLISHED/UNKNOWN） | [核心认知 §9.2.2](../../核心认知.md#922-公共身份查询) | 后端产生，前端消费 |
| `ProfileCompleteness`（COMPLETE/INCOMPLETE/UNKNOWN） | [核心认知 §9.2.3](../../核心认知.md#923-资料完整度) | 后端/前端按已读资料派生 |
| 前端意图状态 | [前端领域设计 §7](领域设计-Identity-前端-v0.4.0-20261120-114539.md) | 不替代链上或业务状态 |
| 后端同步/投影状态 | [后端领域设计 §7](领域设计-Identity-后端-v0.4.0-20261120-114539.md) | 不替代 `IdentityStatus` |
| 钱包执行与提交状态 | [支撑域 §6](../supporting/领域设计-支撑域-v0.4.0-20261118-141904.md) | 前端操作状态引用，不复制 |

## 7. 集成事件

事件分领域事件与集成事件。跨上下文集成事件契约在[核心认知 §7.11](../../核心认知.md#711-identity-相关集成事件)定义；EV-ID-01~03 是前端上下文内部领域事件，定义见[前端领域设计 §7.3](领域设计-Identity-前端-v0.4.0-20261120-114539.md#73-领域事件)。

| 事件 | 类型 | 生产方 | 主要消费方 |
| --- | --- | --- | --- |
| EV-ID-04 BroadcastResultObserved | 集成事件 | Wallet / Transaction | 前端恢复、后端同步 |
| EV-ID-05 IdentityPublicationVerified | 集成事件 | Backend Identity | 前端视图、Explorer |
| EV-ID-06 ProfileUpdateVerified | 集成事件 | Backend Identity | 前端视图、Explorer |
| EV-ID-07 IdentityKeyRotatedVerified | 集成事件 | Backend Identity | 前端 Proof、历史验证 |
| EV-ID-08 ArtifactBindingVerified | 集成事件 | Artifact | 后端 Identity、Explorer |

事件必须携带网络/scope、来源、观测时点及实际交易/Proof；消费方按引用幂等重放。

## 8. 跨端协作与端口归属

| 端口归属 | 位置 |
| --- | --- |
| 前端 `WalletIdentityPort`、`WalletExecutionPort`、`BackendIdentityReadPort`、`OperationJournalPort` | [前端领域设计 §5](领域设计-Identity-前端-v0.4.0-20261120-114539.md) |
| 后端 `RawTransactionVerifier`、`IdentitySignatureVerifier`、`PublicIdentityResolver`、`BlockchainObservationPort`、`IdentityProjectionRepository`、`DomainEventPublisher` | [后端领域设计 §5](领域设计-Identity-后端-v0.4.0-20261120-114539.md) |
| 跨端 API 路径、请求/响应、错误码、BDD step | [Contracts](../../contracts/README.md) |

数据所有权：前端拥有会话、意图、Review、Journal、Draft；后端拥有原交易证据、验签结果、公共投影和 Proof；Wallet 拥有私钥、会话和授权；Artifact 拥有 Binding 与资产规则。数据库记录、缓存和 UI 状态不能提升为链上事实。

## 9. 验收映射

| 需求权威 | 跨端规则 | 前端责任 | 后端责任 |
| --- | --- | --- | --- |
| 核心认知 §5.4、§6.1、§10.8 | ID-02/09/11 | 钱包状态、Review、执行恢复 | 公共覆盖、同步、幂等 |
| 核心认知 §7.2/7.3 | ID-01/03/12 | 字段映射、表单校验、Review | 资料声明解析、Profile 投影 |
| 核心认知 §6.4、§11.17 | ID-04/05 | Proof 展示、历史结果消费 | 验签、历史路径、覆盖验证 |
| 核心认知 §10.8、§11.10 | ID-10/11 | 账户切换、Journal 恢复 | 原交易证据、同步记录 |
| 核心认知 §11.2/§11.15 | ID-06/07/08 | Binding 展示 | 只读 Artifact 结果 |

| 场景 | 应有结果 | 验收来源 |
| --- | --- | --- |
| 钱包本地计算 BAP ID，公共覆盖不足 | UNKNOWN，不进入已确认未发布 | 核心认知 §6.1、§10.8 |
| 链上已发布且签名归属有效 | 可验证公开身份，BAP ID 可完整查询 | 核心认知 §11.1、§11.17 |
| 交易结果未知或 HTTP 404 | 先按原 TxID 查询，不自动重签重发 | 前端实现设计 |
| Profile 多笔更新中取消 | 保留已提交子交易，不伪造整体撤销 | 前端/后端实现设计 |
| Key Rotation 后读取旧交易 | 按签名时有效路径验证，BAP ID 不变 | 核心认知 §11.17 |
| 编号已分配但无有效 Binding | 只解析 Artifact，禁止冒充身份 | 核心认知 §11.2、§11.15 |
| 模拟 scope 成功 | 不进入主网公开投影或可发现性结论 | 核心认知 §10.8 |

BDD：[Identity](../../contracts/acceptance/identity.feature)、[Artifact](../../contracts/acceptance/artifact.feature)、[支撑域](../../contracts/acceptance/supporting.feature)。以上映射定义开发应做的验证，并非宣称已通过。

## 10. 待验证事项

待确认产品/协议事实统一见[核心认知 §12](../../核心认知.md#12-待确认)；下表只记录跨端实施映射。

| 核心依据 | 跨端影响 | 实施拥有方 |
| --- | --- | --- |
| §12.1/§12.4 编号与 Binding | 前端展示、后端只读摘要 | Artifact / Indexer |
| §12.2 全交易身份签名 | 前端 Review、后端验签 | Wallet Adapter / metanet4j |
| §12.7 类型声明 | 前端映射、后端投影 | 产品 / Protocol / Wallet Adapter |
| §12.8 公共覆盖与历史归属 | 前端 UNKNOWN 展示、后端覆盖判定 | Identity / Indexer / Verifier |
| 原执行恢复与钱包回执 | 前端 Journal、后端同步 | Frontend Wallet / Backend Transaction |

上述实施门禁保持开放；文档拆分不代表技术契约、真实钱包或主网已经验收。

## 11. 依据

- [核心认知](../../核心认知.md)
- [Identity 前端领域设计](领域设计-Identity-前端-v0.4.0-20261120-114539.md)
- [Identity 后端领域设计](领域设计-Identity-后端-v0.4.0-20261120-114539.md)
- [上下文映射](../上下文映射-v0.4.0-20261117-175100.md)
- [前端实现设计](../../frontend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)
- [后端实现设计](../../backend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)
- [支撑域](../supporting/README.md)
