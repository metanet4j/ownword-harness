# Identity 跨端领域契约（OwnWord 统一目标 v0.4.0）

> **状态：已被取代（superseded）。** 2026-11-26 起，Identity 领域设计合并为[Identity 领域设计](领域设计-Identity-v0.4.0-20261126-150643.md)；本文仅作历史追溯，不再维护，不作为当前设计依据。文件名保留以兼容既有链接。本文只保留 **Frontend Identity** 与 **Backend Identity** 必须共同遵守的上下文边界、功能端归属、共享规则、集成事件与验收映射；产品事实以[核心认知](../../核心认知.md)为准。前端模型见[Identity 前端领域设计](领域设计-Identity-前端-v0.4.0-20261120-114539.md)，后端模型见[Identity 后端领域设计](领域设计-Identity-后端-v0.4.0-20261120-114539.md)。本文不定义聚合、端口、本地状态机或实体属性表。

## 1. 上下文边界

同一子域在前端和后端是两个上下文、两套模型和两个权威来源，见[核心认知 §5.1.2](../../核心认知.md#512-限界上下文)。本契约只定义两端协作面，不把两端合并为一个模型。

| 上下文 | 权威来源 | 负责 | 不负责 |
| --- | --- | --- | --- |
| Frontend Identity | Wallet + Backend 只读 | 会话、意图、Review、执行跟踪、恢复、本人视图 | 验签、链上解析、公共投影 |
| Backend Identity | Bitcoin + 公共 BAP，经 Transaction/Chain Query 观测 | 签名归属、历史路径、公共 Identity/Profile 投影、查询覆盖、销毁证明与终态、本地身份可用性记录与门禁 | 原交易接收、私钥、钱包授权、Draft、UI 状态、后台管理功能 |

上下文依赖方向见[上下文映射](../上下文映射-v0.4.0-20261117-175100.md)。跨端只通过稳定标识、已签原交易、Proof、公开查询和契约协作，不共享可变实体或数据库。

## 2. 通用语言

本文直接引用核心认知中的产品术语和编号，不维护第二套释义表。

| 所用概念 | 唯一权威 |
| --- | --- |
| `BapId`、`BapIdentity`、`BapProfile` | [核心认知 §2、§7.2–7.3](../../核心认知.md#72-bapidentity) |
| `IdentityKeyHistory`、`IdentitySignatureProof`、`IdentityResolution`、`WalletIdentityState` | [核心认知 §7.10](../../核心认知.md#710-identity-证明与查询模型) |
| `IdentityStatus`、公共查询、资料完整度、本人操作边界 | [核心认知 §9.2](../../核心认知.md#92-identity) |
| `IdentityAvailability`、停用门禁、维护记录审计 | [核心认知 §9.2.5](../../核心认知.md#925-身份可用性)、[§10.2 ID-13](../../核心认知.md#102-identity) |
| `IdentityAttribution`、全链业务数据归属、V-ID-06 | [核心认知 §6.6](../../核心认知.md#66-全部链上业务数据的身份归属)、[§7.10](../../核心认知.md#710-identity-证明与查询模型)、[§10.2 ID-15](../../核心认知.md#102-identity) |
| `IdentityDestruction`、`DESTROYED`、销毁证据 V-ID-05 | [核心认知 §7.10、§9.2.6](../../核心认知.md#926-身份销毁)、[§10.2 ID-14](../../核心认知.md#102-identity) |
| `BlockchainTransaction`、交易与编号状态 | [核心认知 §7.9](../../核心认知.md#79-blockchaintransaction)、[§9.4](../../核心认知.md#94-artifact-与-binding) |

前端本地对象（`IdentitySession`、`IdentityIntent`、`ReviewSnapshot`、`OperationJournal`、`ProfileDraft`）由前端领域设计定义；后端本地对象（`AttributionEvidence`、`SignatureAttribution`、`IdentityProjection`、`ProfileProjection`、`IdentitySigningPath`、`IdentityAvailabilityRecord`）由后端领域设计定义。原交易证据与同步记录归 Backend Transaction。

## 3. 功能编号与端归属

功能定义与输入/业务结果以[核心认知 F-ID-01~06](../../核心认知.md#61-mvp)为准；下表只分配跨端职责。

| 功能编号 | Frontend Identity | Backend Identity |
| --- | --- | --- |
| F-ID-01 ResolveMyIdentity | 读取 Q-ID-02，请求公共查询，组合本人视图与资料完整度 | 返回 Q-ID-01 IdentityResolution、Profile、来源覆盖与可用性；销毁时返回 DESTROYED 与证据 |
| F-ID-02 PublishIdentity | 意图、Review、Wallet 执行、Journal、同步与恢复 | 消费 Transaction 证据，验签、归属验证、投影 |
| F-ID-03 UpdateBapProfile | ProfileDraft、字段映射、Review、Wallet 执行、回读 | 解析资料声明、验签、派生 Profile 投影 |
| F-ID-04 RotateIdentityKey | 钱包轮换、执行跟踪、旧路径失效处理 | 验证轮换授权、签名时路径与历史归属 |
| F-ID-05 GetPublicIdentity | 消费查询结果，形成本人视图 | 公共解析、Proof、来源覆盖、可用性与销毁状态 |
| F-ID-06 ManageIdentityAvailability | 不提供停用或启用入口；只消费可用性拒绝操作并展示不可用 | 持有可用性记录与门禁判定；本期通过受控数据维护追加记录，无后台管理接口 |

跨端顺序：用户意图 → 状态与可用性门禁 → Review → Wallet 授权/执行 → 原交易同步 → 后端验签/归属 → 公共回读 → 前端展示。任一步成功不能替代后续步骤；结果未知时按原 reference/TxID 恢复。门禁在创建意图和提交同步两处执行，前端不能单独决定，后端不能只依赖前端已检查；`DESTROYED` 优先于 `DISABLED` 且不能被启用覆盖。

## 4. 模型分工

| 模型 | 归属 | 说明 |
| --- | --- | --- |
| 产品实体、共享属性、关系基数和全局不变量 | [核心认知 §7–§10](../../核心认知.md#7-实体与属性) | 两端共同引用，不复制 |
| 前端会话、意图、Review、Journal、Draft | [前端领域设计 §3](领域设计-Identity-前端-v0.4.0-20261120-114539.md) | 只在前端成立 |
| 后端证据引用、验签归属、签名路径、投影 | [后端领域设计 §3](领域设计-Identity-后端-v0.4.0-20261120-114539.md) | 只在后端成立；链上事实无可写聚合，另有本地可用性控制记录 |
| 本地身份可用性记录与维护审计 | [后端领域设计 §3.2](领域设计-Identity-后端-v0.4.0-20261120-114539.md) | 只在后端成立；不来自链上，不进入公共投影；本期无管理接口 |
| 身份销毁证明与终态 | [后端领域设计 §7.5](领域设计-Identity-后端-v0.4.0-20261120-114539.md) | 链上事实，可重放；不等同可用性记录 |
| 全链业务数据归属结果与证据 | [后端领域设计 §3.2、§7.6](领域设计-Identity-后端-v0.4.0-20261120-114539.md) | Identity 产生；Content/Relationship/Artifact/Reading 只消费 |
| 跨端 API 形状、错误码、事件 schema | [Contracts](../../contracts/README.md) | 可验证的系统交互 |

同一名词可以同时出现在两端：核心定义它是什么，两端分别定义它在本上下文担任什么角色。聚合根、端口和本地状态机不在本契约中重复。

## 5. 共享规则与责任

[核心认知 §10.2](../../核心认知.md#102-identity)保存 ID-01~14 的规则索引；下表只分配执行责任。

| 规则 | Frontend Identity | Backend Identity |
| --- | --- | --- |
| ID-01 BAP ID 稳定 | 展示、Review 冻结 | 验签与投影保持 BapId 不变 |
| ID-02 本地派生与公共证据 | 区分钱包观测与公共结果 | 公共解析、覆盖与 Proof |
| ID-03 Profile 有效更新 | 表单校验、映射、Review | 资料声明解析与投影 |
| ID-04/05 签名历史与逐笔覆盖 | 展示 Proof，不判定有效 | 验签、历史路径、覆盖验证 |
| ID-06/07 创建者/签名者/owner/Binding | 展示，不互推 | 读取 Artifact 结果，不写 Binding |
| ID-08 编号分配与重组 | 展示编号与状态 | 不判定编号；读取 Artifact/Indexer 结果 |
| ID-09 未知与不存在 | UNKNOWN 展示，不猜测 | 返回来源、覆盖与 UNKNOWN |
| ID-10/11 账户切换与原执行恢复 | 作废未提交意图、恢复原执行 | 保留原交易证据引用与同步记录（Transaction 持有） |
| ID-12 类型声明待确认 | 映射与展示 | 声明解析与类型映射 |
| ID-13 本地可用性与停用门禁 | 操作前查询可用性，停用或未知时拒绝并保留 Draft；展示不可用，不提供停用入口 | 持有可用性记录，判定门禁；本期通过受控数据维护追加记录，无管理接口 |
| ID-14 销毁证明与终态 | 不发起销毁；消费 DESTROYED 并展示证据，不解释为停用 | 验证 root 签名销毁交易、链序与覆盖，返回 DESTROYED 并保留历史 |
| ID-15 全链数据归属 | 展示归属结果；未归属/冲突不显示作者，不用地址推断 | 校验 identityKey 显式字段或身份签名并按签名时路径归属；输出 V-ID-06 |

## 6. 状态与查询分工

| 状态/结果 | 定义位置 | 持有/派生方 |
| --- | --- | --- |
| `IdentityStatus` | [核心认知 §9.2.1](../../核心认知.md#921-业务生命周期) | 前端结合 Q-ID-02 与意图派生展示；后端不存生命周期 |
| `IdentityResolution` | [核心认知 §9.2.2](../../核心认知.md#922-公共身份查询) | 后端产生，前端只消费 |
| `ProfileCompleteness` | [核心认知 §9.2.3](../../核心认知.md#923-资料完整度) | 前端按已读资料与核心必填规则派生；后端只返回资料与证据 |
| `IdentityAvailability` | [核心认知 §9.2.5](../../核心认知.md#925-身份可用性) | 后端持有记录并产生状态；前端只消费，不缓存为权威；不改写 `IdentityStatus`/`IdentityResolution`；被 `DESTROYED` 覆盖 |
| `IdentityStatus` 的 `DESTROYED` | [核心认知 §9.2.1、§9.2.6](../../核心认知.md#926-身份销毁) | 后端从 V-ID-05 派生公共结果；前端只消费；不可由停用或数据维护产生 |
| 前端意图状态 | [前端领域设计 §7](领域设计-Identity-前端-v0.4.0-20261120-114539.md) | 前端持有；不替代链上或业务状态 |
| 后端证据/验证/投影状态 | [后端领域设计 §7](领域设计-Identity-后端-v0.4.0-20261120-114539.md) | 后端持有；不替代 `IdentityStatus` |
| 钱包执行与提交状态 | [支撑域 §6](../supporting/领域设计-支撑域-v0.4.0-20261118-141904.md) | 前端引用并映射到意图状态，不复制 |

状态枚举取值以核心认知和两端领域设计为准，本契约不复制。

## 7. 集成事件

事件分领域事件与集成事件。跨上下文集成事件契约在[核心认知 §7.11](../../核心认知.md#711-identity-相关集成事件)定义；EV-ID-01~03 是前端上下文内部领域事件，定义见[前端领域设计 §7.3](领域设计-Identity-前端-v0.4.0-20261120-114539.md#73-领域事件)。

| 事件 | 类型 | 生产方 | 主要消费方 |
| --- | --- | --- | --- |
| EV-ID-04 BroadcastResultObserved | 集成事件 | Backend Transaction | Frontend Identity、Backend Identity |
| EV-ID-05 IdentityPublicationVerified | 集成事件 | Backend Identity | Frontend Identity、Frontend Reading |
| EV-ID-06 ProfileUpdateVerified | 集成事件 | Backend Identity | Frontend Identity、Frontend Reading |
| EV-ID-07 IdentityKeyRotatedVerified | 集成事件 | Backend Identity | Frontend Identity、Backend Identity |
| EV-ID-08 ArtifactBindingVerified | 集成事件 | Backend Artifact | Backend Identity、Frontend Reading |
| EV-ID-09 IdentityAvailabilityChanged | 集成事件 | Backend Identity | Backend Transaction、Backend Content、Backend Artifact、Backend Relationship、Frontend Identity、Frontend Reading |
| EV-ID-10 IdentityDestructionVerified | 集成事件 | Backend Identity | Backend Transaction、Backend Content、Backend Artifact、Backend Relationship、Frontend Identity、Frontend Reading |

事件契约见[核心认知 §7.11](../../核心认知.md#711-identity-相关集成事件)，本表只列生产/消费方；事件必须携带网络/scope、来源、观测时点及实际交易/Proof，消费方按引用幂等重放。

## 8. 跨端协作与端口归属

| 端口归属 | 位置 |
| --- | --- |
| 前端端口清单与使用方式 | [前端领域设计 §5](领域设计-Identity-前端-v0.4.0-20261120-114539.md) |
| 后端端口清单与失败语义 | [后端领域设计 §5](领域设计-Identity-后端-v0.4.0-20261120-114539.md) |
| 跨端 API 路径、请求/响应、错误码、BDD step | [Contracts](../../contracts/README.md) |

本文不重复端口名；Wallet 端口定义在支撑域，后端端口定义在 Backend Identity 领域设计。

数据所有权：前端拥有会话、意图、Review、Journal、Draft；Backend Transaction 拥有原交易证据、幂等和提交回执；Backend Identity 拥有验签结果、签名归属、公共投影和 Proof；Wallet 拥有私钥、会话和授权；Backend Artifact 拥有 Binding 与资产规则。数据库记录、缓存和 UI 状态不能提升为链上事实。

## 9. 验收映射

| 需求权威 | 跨端规则 | 前端责任 | 后端责任 |
| --- | --- | --- | --- |
| 核心认知 §5.4、§6.1、§10.8 | ID-02/09/11 | 钱包状态、Review、执行恢复 | 公共覆盖、归属验证、投影 |
| 核心认知 §7.2/7.3 | ID-01/03/12 | 字段映射、表单校验、Review | 资料声明解析、Profile 投影 |
| 核心认知 §6.4、§11.17 | ID-04/05 | Proof 展示、历史结果消费 | 验签、历史路径、覆盖验证 |
| 核心认知 §10.8、§11.10 | ID-10/11 | 账户切换、Journal 恢复 | 消费 Transaction 的证据引用与回执 |
| 核心认知 §11.2/§11.15 | ID-06/07 | Binding 展示 | 只读 Artifact 结果 |
| 核心认知 §11.4/§11.13/§11.14 | ID-08 | 编号展示 | 只读 Artifact/Indexer 编号状态 |
| 核心认知 §9.2.5、§11.21/§11.22 | ID-13 | 操作前门禁、不可用展示、不提供运营入口 | 可用性记录、门禁判定与维护审计 |
| 核心认知 §9.2.6、§11.23/§11.24 | ID-14 | 不发起销毁、展示 DESTROYED 与证据、不解释为停用 | 验证销毁交易、终态判定、历史保留 |

| 场景 | 应有结果 | 验收来源 |
| --- | --- | --- |
| 钱包本地计算 BAP ID，公共覆盖不足 | UNKNOWN，不进入已确认未发布 | 核心认知 §6.1、§10.8 |
| 链上已发布且签名归属有效 | 可验证公开身份，BAP ID 可完整查询 | 核心认知 §11.1、§11.17 |
| 交易结果未知或 HTTP 404 | 先按原 TxID 查询，不自动重签重发 | 前端实现设计 |
| Profile 多笔更新中取消 | 保留已提交子交易，不伪造整体撤销 | 前端/后端实现设计 |
| Key Rotation 后读取旧交易 | 按签名时有效路径验证，BAP ID 不变 | 核心认知 §11.17 |
| 编号已分配但无有效 Binding | 只解析 Artifact，禁止冒充身份 | 核心认知 §11.2、§11.15 |
| 模拟 scope 成功 | 不进入主网公开投影或可发现性结论 | 核心认知 §10.8 |
| 身份已被平台停用 | 写操作与新增同步被拒，公开读取表达“不可用”而非未找到；启用后原 BAP ID 与事实恢复 | 核心认知 §9.2.5、§11.21 |
| 可用性读取失败 | 写操作拒绝并可重试；读取显示“可用性未知”，不冒充启用或停用 | 核心认知 §9.2.5 |
| 已验证 root 签名销毁交易 | 返回 DESTROYED 与证据，拒绝新操作；历史内容与 Proof 保留 | 核心认知 §9.2.6、§11.23 |
| 链上数据缺少 identityKey 身份属性、字段与签名不一致、覆盖不符或地址歧义 | 未归属/冲突，不显示为任何身份的内容或关系 | 核心认知 §6.6、§11.25 |
| 以 owner/creator/付款地址推断作者 | 拒绝归属，保持未归属 | 核心认知 §4.21、§11.26 |
| 索引器或参考实现不支持销毁 | 保持 ACTIVE/UNKNOWN，不显示已销毁 | 核心认知 §11.24、§12.10 |

BDD：[Identity](../../contracts/acceptance/identity.feature)、[Artifact](../../contracts/acceptance/artifact.feature)、[支撑域](../../contracts/acceptance/supporting.feature)。以上映射定义开发应做的验证，并非宣称已通过。

## 10. 待验证事项

待确认产品/协议事实统一见[核心认知 §12](../../核心认知.md#12-待确认)；下表只记录跨端实施映射。

| 核心依据 | 跨端影响 | 实施拥有方 |
| --- | --- | --- |
| §12.1/§12.4 编号与 Binding | 前端展示、后端只读摘要 | Artifact / Indexer |
| §12.2 全交易身份签名 | 前端 Review、后端验签 | Wallet Adapter / metanet4j |
| §12.7 类型声明 | 前端映射、后端投影 | 产品 / Protocol / Wallet Adapter |
| §12.8 公共覆盖与历史归属 | 前端 UNKNOWN 展示、后端覆盖判定 | Identity / Indexer / Verifier |
| §12.9 平台维护入口与审计 | 数据维护生效、审计字段与凭据边界；无后台管理接口 | 平台工程 / 安全负责人 |
| §12.10 销毁证明与终态 | 销毁证据解析、链序裁决与公共展示；未关闭前不显示已销毁 | BAP 验证器 / Indexer |
| §12.11 全链归属覆盖与历史证明 | 各协议归属、主网历史与歧义规则；未关闭前保持未归属/UNKNOWN | Identity / 验证器 / Indexer |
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
