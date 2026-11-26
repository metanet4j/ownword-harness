# 后端 Identity 领域设计（OwnWord 统一目标 v0.4.0）

> **状态：已被取代（superseded）。** 2026-11-26 起，Identity 领域设计合并为[Identity 领域设计](领域设计-Identity-v0.4.0-20261126-150643.md)；本文仅作历史追溯，不再维护，不作为当前设计依据。本文按七维组织：目的、结构、功能、关系、属性、状态、边界。
> 术语、实体/属性、关系、业务状态、集成事件和不变量由[核心认知](../../核心认知.md)定义；本文只写为什么、谁来编排、失败怎么办、范围到哪。
> 接口形状见 [Contracts](../../contracts/README.md)，实现映射见[后端实现设计](../../backend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)，跨端分工见[Identity 跨端领域契约](领域设计-Identity-v0.4.0-20261117-175100.md)。
> 本文不作为第二份产品事实来源。

| 项 | 内容 |
| --- | --- |
| 执行端 | Backend |
| 所属任务 | `_task/system-design` 当前事项，见 [feature_list.json](../../../feature_list.json) |
| 状态 | needs-review |
| 权威来源 | 核心认知 §5.1.2 Backend Identity 行、§5.1.1 `SD-01` |
| 适用范围 | `F-ID-01`~`F-ID-06`、`ID-13`/`ID-14`/`ID-15`；不含原交易接收与节点观测的实现 |
| 不覆盖 | 原交易接收、形状/TxID 校验、operationId 幂等与原始证据（Backend Transaction）；节点与 Ordinal 观测（Backend Chain Query）；前端意图、Review、Draft（Frontend Identity） |
| 读者 | 后端实现、契约、验收、架构评审 |
| 审批 | 待人工复核；复核前保持 needs-review |

## 定义引用表

本文用到、但不由本文定义的每个概念，指向核心认知的章节与锚点。

| 所用概念 | 核心认知锚点 | 本文用途 |
| --- | --- | --- |
| `BapId`、`BapIdentity`、`BapProfile` | [§2、§7.2–7.3](../../核心认知.md#72-bapidentity) | 身份识别、属性与投影字段 |
| 全局不变量 1–21 | [§4](../../核心认知.md#4-全局不变量) | 状态迁移与拒绝位置保护哪条规则 |
| 全链业务数据归属、identityKey 身份属性 | [§6.6](../../核心认知.md#66-全部链上业务数据的身份归属) | `AttributeChainData` 与归属结果 |
| 全部链上交易的身份签名 | [§6.4](../../核心认知.md#64-全部链上交易的身份归属) | 签名覆盖与签名时路径 |
| `IdentityKeyHistory`、`IdentitySignatureProof` | [§7.10 `V-ID-02`/`V-ID-03`](../../核心认知.md#710-identity-证明与查询模型) | 历史路径与证据引用 |
| `IdentityDestructionProof`、`IdentityAttribution` | [§7.10 `V-ID-05`/`V-ID-06`](../../核心认知.md#710-identity-证明与查询模型) | 销毁证据与归属结果 |
| `IdentityResolution` | [§7.10 `Q-ID-01`](../../核心认知.md#710-identity-证明与查询模型) | 公共查询结果 |
| 集成事件 `EV-ID-04~10` | [§7.11](../../核心认知.md#711-identity-相关集成事件) | 事件分类与消费方 |
| 生命周期、公共查询、资料完整度 | [§9.2](../../核心认知.md#92-identity) | 业务状态引用 |
| 身份可用性（停用/启用） | [§9.2.5](../../核心认知.md#925-身份可用性)、[§10.2 `ID-13`](../../核心认知.md#102-identity) | 本地控制记录与门禁 |
| 身份销毁、`DESTROYED` | [§9.2.6](../../核心认知.md#926-身份销毁)、[§10.2 `ID-14`](../../核心认知.md#102-identity) | 销毁验证与终态 |
| 事务与链上观测 | [§7.9](../../核心认知.md#79-blockchaintransaction)、[支撑域](../supporting/领域设计-支撑域-v0.4.0-20261118-141904.md) | 上游证据与观测来源 |
| `AttributionEvidence`、`SignatureAttribution`、`IdentityProjection`、`IdentitySigningPath`、`IdentityAvailabilityView` | 本文 二、结构，属于后端上下文本地对象 | 结构、识别与约束 |

## 一、目的

### 职责依据

| 项 | 内容 |
| --- | --- |
| 子域编号与类型 | 核心认知 §5.1.1 `SD-01` Identity，核心域 |
| 模块职责 | 核心认知 §5.1.2 Backend Identity：身份投影、全链业务数据归属、历史签名验证、操作回执查询 |
| 权威来源 | Bitcoin + 公共 BAP，只经 Backend Transaction 与 Backend Chain Query 观测；不自行查询节点 |
| 投入深度 | 深模型：归属判定、签名时路径、销毁与可用性边界都要建深，投影按核心认知 §7、§9 完整表达 |
| 分类依据 | 去掉本上下文，用户无法证明某个链上记录属于某个身份，Content、Artifact、Relationship 也没有可消费的作者归属 |

### 支撑的产品目标

- 为 `F-ID-01`~`F-ID-04` 提供归属验证、历史路径与投影；为 `F-ID-05` 提供按 BAP ID 查询的公共 Identity、Profile、Proof 与来源覆盖。
- 为 `F-ID-06` 维护平台停用/启用的本地记录、门禁与维护审计。
- 按 `ID-14` 验证 BAP 销毁交易并维护 `DESTROYED` 终态；按 `ID-15` 为全部链上业务数据输出 `V-ID-06` 归属结果。
- 为 Backend Content 作者、Backend Artifact Binding、Backend Relationship 与 Frontend Reading 提供已验证的 BAP ID、Proof 与不可用/已销毁结论。

### 与 Frontend Identity 的分工

| 问题 | Frontend Identity | Backend Identity |
| --- | --- | --- |
| 权威来源 | Wallet + 后端只读 | Bitcoin + 公共 BAP，经 Transaction/Chain Query 观测 |
| 用户意图与 Review | 拥有 | 不处理 |
| 原交易接收、幂等、原始证据 | 持有回执与恢复引用 | 不处理，消费 Transaction 证据 |
| 交易归属、签名路径 | 消费结果 | 拥有判定 |
| 公共身份与 Profile 投影 | 消费查询 | 拥有 |
| Artifact Binding | 展示摘要 | 只读 Artifact 结果 |
| 身份可用性 | 只消费门禁结果与不可用展示，不提供入口 | 拥有记录、门禁判定与维护审计 |
| 身份销毁 | 不发起，消费 `DESTROYED` 与证据，不解释为停用 | 验证销毁交易与链序，不持有 root 密钥 |

### 明确不追求

- 不接收原交易、不做形状/TxID 校验、不做同步幂等或原始证据持久化。
- 不构造、签名、广播交易，不持有私钥或 Seed。
- 不维护 Artifact 的编号、Origin、ownership 或 Binding。
- 不维护前端 Draft、页面状态或本地 Journal。
- 不实现后台管理功能、运营账号体系、登录、角色管理或申诉流程；只保留维护操作方引用。
- 不发起销毁，不判定维护决策是否合理，不对外宣称协议级撤销或链上事实变化。
- 不用停用删除已存证据、改写 `IdentityStatus`/`IdentityResolution`，或伪造 404、未发布与空列表。
- 不因索引器缺少销毁支持、地址 `0` 解析失败、`REVOKE` 交易或本地停用记录推断 `DESTROYED`。
- 不为无身份签名、验签失败、历史不足或地址歧义的数据伪造作者，也不用付款地址、owner、creator、Binding 或自报 `bapId` 推断归属。

## 二、结构

### 结构清单

链上事实部分没有可写聚合。`BapIdentity` 是核心认知的产品实体，在本端只作只读投影；写侧证据由 Backend Transaction 拥有。

| 结构 | 标识 | 成员与内容 | 存在理由 | 核心引用 |
| --- | --- | --- | --- | --- |
| 身份可用性记录（唯一可写） | `IdentityAvailabilityRecord`，按 `network+scope+bapId` 形成序列 | 无内部实体；只追加记录 | 平台维护决定必须留不可变审计，且不能由链上证据重建 | [§7.2 `ID-A09`](../../核心认知.md#72-bapidentity)、[§9.2.5](../../核心认知.md#925-身份可用性)、`ID-13` |
| 身份/资料/密钥历史投影（读模型） | `IdentityProjection`、`ProfileProjection`、`IdentityKeyHistoryProjection`，按 `network+scope+bapId` 定位 | 无内部实体 | 可丢弃并从证据引用重建的公共读取结果 | [§7.10 `Q-ID-01`/`V-ID-02`](../../核心认知.md#710-identity-证明与查询模型)、[§9.2](../../核心认知.md#92-identity) |
| 证据引用（只读） | `AttributionEvidence`、`IdentityDestructionProof` | 无 | 保存对 Transaction 证据与 Chain Query 观测的引用，不复制原交易正文 | [§7.10 `V-ID-03`/`V-ID-05`](../../核心认知.md#710-identity-证明与查询模型) |
| 归属结果（派生） | `IdentityAttribution` | 无 | 按 `V-ID-06` 只输出一个归属结论，供其他上下文消费 | [§6.6](../../核心认知.md#66-全部链上业务数据的身份归属)、[§7.10 `V-ID-06`](../../核心认知.md#710-identity-证明与查询模型) |

**聚合边界说明：**

- 本上下文没有可写聚合，只有证据引用、可重建投影和一份只追加的本地控制记录；写侧权威在 Backend Transaction 与 Backend Chain Query。
- `IdentityAvailabilityRecord` 不来自链上、不能由链上证据推导、不参与 BAP ID 不变性，只记录平台维护决定与审计。
- 投影可丢弃重建；重建不得清除可用性记录。公共读取在组合视图时应用可用性，不把状态写入 `IdentityProjection`，避免重建时丢失或伪造停用。
- `DESTROYED` 是链上事实，从 `V-ID-05` 与链序派生，只读、可重放，不写入本地控制记录；销毁优先于停用，且不因启用记录恢复。

### 本端值对象与策略

| 编号 | 对象 | 类型 | 规则来源 | 作用 |
| --- | --- | --- | --- | --- |
| D-BE-01 | `AttributionEvidence` | 值对象/证据引用 | [§7.10 `V-ID-03`](../../核心认知.md#710-identity-证明与查询模型) | `network/scope/txid`、operationId、Proof 引用、观测引用；不保存原交易正文 |
| D-BE-02 | `SignatureAttribution` | 验证结果值对象 | `V-ID-03`、[§6.4](../../核心认知.md#64-全部链上交易的身份归属) | 签名者、覆盖与签名时有效路径；不重定义 Proof |
| D-BE-03 | `IdentityProjection` | 读模型 | `Q-ID-01`、[§9.2](../../核心认知.md#92-identity) | 公共身份、`IdentityResolution`（含 `DESTROYED`）、Proof 引用、覆盖率与观测时点 |
| D-BE-04 | `ProfileProjection` | 读模型 | [§7.3](../../核心认知.md#73-bapprofile) | 当前有效 Profile 的证据引用、覆盖率与观测时点；字段定义引用核心 |
| D-BE-05 | `IdentityKeyHistoryProjection` | 读模型 | `V-ID-02`、`ID-04` | 按 BAP ID 与有效链序的可验证签名路径历史 |
| D-BE-06 | `SigningPathAt` | 领域服务 | `ID-04` | 按签名时链序返回有效路径，或 `UNKNOWN`/`CONFLICT` |
| D-BE-07 | `IdentitySigningPath` | 值对象 | [§7.2 `ID-A02~A04`](../../核心认知.md#72-bapidentity)（已迁出核心） | `rootPath/currentPath/previousPath`、生效链序、证据引用与来源 |
| D-BE-08 | `IdentityAttributionPolicy` | 领域服务 | `ID-15`、[§6.6](../../核心认知.md#66-全部链上业务数据的身份归属) | 判定签名覆盖、身份属性、历史路径与归属可信度 |
| D-BE-09 | `IdentityAvailabilityRecord` | 本地控制记录（只追加） | `ID-A09`、§9.2.5 | `network/scope/bapId`、变更后状态、操作方、原因、生效时点与记录引用 |
| D-BE-10 | `IdentityAvailabilityPolicy` | 领域服务 | `ID-13` | 停用/启用是否生效、重复变更幂等、可用性未知时写入口 fail-closed |
| D-BE-11 | `IdentityDestructionPolicy` | 领域服务 | `ID-14`、`V-ID-05` | 销毁交易、root 归属、签名、链序与覆盖是否足以得出 `DESTROYED` |
| D-BE-12 | `IdentityDestructionProof` | 证据引用（只读） | `V-ID-05` | 销毁交易、root 地址、链序裁决与观测；不保存私钥或自造交易 |
| D-BE-13 | `IdentityAttribution` | 读模型 | `V-ID-06`、§6.6 | `dataRef`、归属结果、`bapId`/`signer`、覆盖、签名时路径与观测 |
| D-BE-14 | `IdentityAvailabilityView` | 只读组合视图 | §9.2.5 | 可用性的对外表达：状态、生效时点、记录引用；无记录为 `ENABLED`，读取失败表达未知 |

对象名称与字段是实现建议；共享产品实体仍使用核心认知编号，不另立同名实体表。具体 Java/Mongo/HTTP 结构归实现设计。

### 稳定内核与可变策略

| 部分 | 稳定性 | 处理方式 |
| --- | --- | --- |
| 归属判定、签名时路径、身份/资料投影键 | 稳定 | 留在策略与投影模型内 |
| 公共覆盖门槛、来源与验证器版本 | 待确认（`OQ-BE-01`/`OQ-BE-07`） | 由观测携带，策略按参数判定；不改投影键 |
| 销毁判定门槛与链序裁决 | 待确认（`OQ-BE-06`） | 策略内按候选证据判决，证据不足保持未决 |
| 可用性维护操作规程 | 待确认（`OQ-BE-05`） | 记录结构固定，操作方与权限在部署侧 |
| 事件 schema 与错误码 | 待确认（`OQ-BE-08`） | 由 Contracts 定义，本文只给语义与幂等键 |

### 编号缺口

| 缺什么 | 由谁补 | 补齐前本维依据 |
| --- | --- | --- |
| 端口编号（OwnWord 未建立 `P-nn` 体系） | 核心认知维护人（若建立） | 端口按名称登记在本文 四、关系 与实现设计，不发明编号 |
| 内部领域事件编号（核心只定义 `EV-ID-04~10`） | 核心认知维护人 | 本文不新增内部事件；投影修订在写事务内完成，跨边界只用集成事件 |
| `ID-A02~A04` 签名路径字段结构已迁出核心 | 核心认知维护人确认 | 核心 §7.2 已注明编号保留不复用，结构由 `IdentitySigningPath` 在本端维护 |

## 三、功能

### 命令

| 功能引用 | 用例 | 触发方 | 编排顺序 | 协作方 | 成功结果 | 失败分支 |
| --- | --- | --- | --- | --- | --- | --- |
| — | `ConsumeVerifiedEvidence` | Backend Transaction 证据就绪 | 读取证据引用 → 校验引用一致性 → 登记 `Attributions` → 标记可重放 | `TransactionEvidenceReader`、`ChainObservationReader`、`IdentityProjectionRepository` | 证据可验证、可重放 | 拒绝：引用缺失或不一致（`EVIDENCE_INCOMPLETE`）；未知：来源不可用，保留原引用 |
| `ID-15` | `AttributeChainData` | Content/Artifact/Relationship/Reading 的数据进入业务模型时 | 取签名覆盖 → 取签名时有效路径 → 核对 identityKey 身份属性与签名一致 → 生成 `V-ID-06` | `IdentitySignatureVerifier`、`PublicBapHistoryResolver`、`IdentityAttributionReader` | `ATTRIBUTED`/`UNATTRIBUTED`/`UNKNOWN`/`CONFLICT` + 证据 | 拒绝：签名缺失或无效、覆盖不符；未决：历史或来源不足；冲突：显式字段与签名不一致、地址歧义 |
| `F-ID-04` | `VerifyKeyRotation` | 已同步的轮换交易 | 校验旧/新路径授权 → 稳定 BAP ID → 生效链序 → 保留历史引用 | `RotationHistoryResolver`、`IdentityKeyHistoryProjection` | 轮换有效，历史保留 | 拒绝：旧路径无效；未决：链序不明；冲突：多来源互斥 |
| `F-ID-03` | `VerifyProfileDeclaration` | 已同步的资料交易 | 读取已验证证据 → 派生 Profile 更新 | `ProfileProjection`、`ChainObservationReader` | Profile 投影更新 | 未决：资料声明缺失或来源冲突 |
| `F-ID-01`/`F-ID-05` | `ProjectPublicIdentity` | 证据验证成功后 | 读取证据与观测 → 派生 Identity/Profile/Proof 投影 → 记录覆盖率与时点 | `IdentityProjectionRepository`、`ChainObservationReader` | 可查询投影 | 未决：证据不足；冲突：来源互斥；失败：写入失败保留原投影 |
| `ID-14` | `VerifyIdentityDestruction` | 已同步的销毁交易 | 解析 root 签名 `ID ... 0` → 校验 root 归属与签名 → 裁决与轮换/重组的链序 → 保留 `V-ID-05` | `IdentityDestructionResolver`、`SigningPathAt`、`DomainEventPublisher` | `DESTROYED` 或未决结论 | 拒绝：签名无效、root 不符；未决：链序冲突或覆盖不足；未知：索引不支持时保持 `ACTIVE`/`UNKNOWN` |
| `F-ID-06` | `DisableIdentity` | 受控数据维护（非 HTTP 管理接口） | 校验 BAP ID 与操作摘要 → 追加停用记录 → 发布 `EV-ID-09` | `IdentityAvailabilityRepository`、`DomainEventPublisher` | 停用生效，记录可追溯 | 拒绝：参数不合法、已销毁；失败：写入失败保持原状态；重复：状态不变并追加记录 |
| `F-ID-06` | `EnableIdentity` | 受控数据维护 | 追加启用记录 → 发布 `EV-ID-09` | 同上 | 恢复可用，历史保留 | 重复启用幂等；写入失败不改现状；已销毁拒绝 |
| — | `RebuildProjection` | 重放任务或运维 | 读取证据引用 → 重放 → 幂等写入投影 | `IdentityProjectionRepository`、`TransactionEvidenceReader` | 重建后 BAP ID 一致 | 未决：证据引用失效或来源不可用，保留旧投影并标 `STALE` |

`SyncSignedTransaction`、形状/TxID 校验和幂等不属于本上下文；由 Backend Transaction 完成后经 `TransactionEvidenceReader` 提供。

### 查询

| 功能引用 | 用例 | 读取来源 | 返回视图 | 未知时的表达 |
| --- | --- | --- | --- | --- |
| `F-ID-05` | `GetPublicIdentity` | Identity/Profile/Proof 投影、可用性记录、销毁证明 | `IdentityResolution` + Profile + Proof + 可用性 + 销毁证据 | 无记录、覆盖不足、来源冲突、销毁未决分别表达；不返回 404 冒充不存在 |
| `F-ID-04`/`ID-04` | `ResolveSigningPathAt` | `IdentityKeyHistoryProjection` 与链序 | 有效签名路径 | `UNKNOWN`/`CONFLICT` + 原因，不按当前地址否定历史 |
| `F-ID-06` | `GetIdentityAvailability` | 可用性记录序列 | 状态、生效时点与记录引用 | 无记录返回 `ENABLED`；读取失败返回未知 |
| `ID-13`/`ID-14` | `CheckOperationAdmission` | 销毁结论与可用性 | 允许/拒绝 + 原因码 | 已销毁、停用、未知、记录冲突均拒绝；未知时 fail-closed |

### 领域服务

本上下文没有跨聚合的领域服务；跨上下文动作由应用层编排，规则落在下列无状态策略与核心不变量内。

| 服务 | 跨哪些聚合 | 为何不能放进单个聚合 | 事务 |
| --- | --- | --- | --- |
| `SigningPathAt` | 不跨聚合 | 只有策略与证据引用，没有可写聚合 | 只读 |
| `IdentityAttributionPolicy` | 不跨聚合 | 归属判定要同时使用签名覆盖、身份属性与路径证据 | 只读 |
| `IdentityAvailabilityPolicy` | 不跨聚合 | 只读记录序列，按最后一条已生效记录判定 | 只读 |
| `IdentityDestructionPolicy` | 不跨聚合 | 需要综合销毁交易、root 归属、签名与链序裁决 | 只读 |

## 四、关系

### 聚合内依附

| 成员 | 依附于 | 生命周期由谁决定 | 外部可否直接访问 |
| --- | --- | --- | --- |
| 无内部实体 | 本上下文没有可写聚合 | 不适用 | 可用性记录与投影只经端口访问 |

可用性记录没有内部实体，投影没有成员；本上下文不存在聚合内依附关系。

### 聚合间引用

| 主体 | 客体 | 引用字段 | 方向 | 一致性 |
| --- | --- | --- | --- | --- |
| 证据引用与投影 | Backend Transaction 证据 | `network/scope/txid`、`operationId` | 本上下文 → Transaction | 最终一致；只读 Transaction 已保存材料，不重复接收 |
| 证据引用与投影 | Backend Chain Query 观测 | `network/scope/txid`、观测引用 | 本上下文 → Chain Query | 最终一致；来源不可用返回 `UNKNOWN` |
| `IdentityAttribution` | Content/Relationship/Artifact 数据 | `dataRef`（`network/scope/txid/vout/protocol`） | 本上下文 → 消费方 | 只读消费；一条数据最多一个结论 |
| 公共身份组合视图 | Backend Artifact Binding 摘要 | `bapId`、`origin` | 本上下文 → Artifact | 只读；Binding 变化不改变 BAP ID |
| 可用性记录 | BAP ID | `network/scope/bapId` | 本上下文内定位 | 不依赖其他上下文；只追加 |

### 上下文映射

| 对方上下文 | 依赖方向 | 映射模式 | 翻译位置 | 对方变化时的影响 |
| --- | --- | --- | --- | --- |
| Backend Transaction | 上游；本上下文同时向下游提供门禁 | 客户-供应商 / 发布语言 | `TransactionEvidenceReader` 做证据引用与错误归一化 | 原交易材料缺失时保持未决，不自行接收；门禁变化影响新同步准入 |
| Backend Chain Query | 上游 | 遵奉者 + 防腐层 | `ChainObservationReader` 做观测归一化 | 确认数、reorg、覆盖语义变化只影响判定参数，不改投影键 |
| Backend Artifact | 下游只读 | 客户-供应商 | `BindingQueryPort` 做摘要映射 | Binding 公共契约（`OQ-BE-03`）变化影响组合视图，不影响身份投影 |
| Frontend Identity | 下游只读 | 发布语言 | `IdentityResolution` 映射 | 前端意图与恢复不进入本端；公共结果只读 |
| Frontend Reading / Explorer | 下游 | 发布语言 | 查询 DTO → 视图 | 可用性与销毁结论的表达需保持一致 |
| Backend Content / Artifact / Relationship / Reading | 下游只读 | 发布语言 | `IdentityAvailabilityReader`、`IdentityDestructionReader`、`IdentityAttributionReader` + `EV-ID-09`/`EV-ID-10` | 消费方按记录或交易引用幂等；不可用/未归属表达依赖本端结论 |
| 受控数据维护（非 HTTP） | 上游触发 | 客户-供应商 | 维护操作规程直接调用 Repository 或内部命令 | 操作规程变化影响停用/启用，不改变记录结构与门禁语义 |
| Contracts | 契约 | 共享契约 | Contracts | API 形状、错误码、事件 schema 以契约为准，本文不改写 |

同一对端在不同协作面上可以既是上游又是下游：Backend Transaction 提供原交易证据，同时消费可用性与销毁门禁；方向按协作面标注。

### 端口与失败语义

| 端口 | 用途与失败语义 |
| --- | --- |
| `TransactionEvidenceReader` | 读取 Transaction 已保存的原交易证据、签名证明与提交回执；不重新接收或保存原交易 |
| `ChainObservationReader` | 读取主链归属、确认数、reorg 与 Ordinal 观测；来源不可用返回 `UNKNOWN` |
| `IdentitySignatureVerifier` | 验证 BAP 签名覆盖；不解析签名时路径 |
| `PublicBapHistoryResolver` | 解析 BAP 历史路径与生效链序；历史不足返回 `UNKNOWN`/`CONFLICT` |
| `RotationHistoryResolver` | 解析轮换旧/新路径与授权，供 `VerifyKeyRotation` 使用 |
| `IdentityDestructionResolver` | 读取 BAP ID 交易历史并返回销毁候选（root 签名 `ID ... 0`）、链序与来源；不判定终态 |
| `IdentityProjectionRepository` | 读写 Identity/Profile/KeyHistory 投影；支持重建 |
| `BindingQueryPort` | 读取 Artifact 当前有效 Binding 摘要；只读 |
| `DomainEventPublisher` | 发布 `EV-ID-05/06/07/09/10`；消费方按引用幂等重放 |
| `IdentityAvailabilityRepository` | 只追加读写可用性记录，按 `network+scope+bapId` 取当前状态与历史；写入失败不得宣称生效 |
| `IdentityAvailabilityReader` | 供 Transaction、Content、Artifact、Relationship、Reading 查询可用性；失败返回未知，写入口 fail-closed |
| `IdentityDestructionReader` | 供写入口与公开读取查询销毁结论；失败返回未知，写入口 fail-closed，不按启用放行 |
| `IdentityAttributionReader` | 供 Content、Relationship、Artifact、Explorer、Reading 查询 `V-ID-06`；无证据返回 `UNATTRIBUTED`/`UNKNOWN`，不返回默认身份 |

### 分层依赖

- 领域定义仓储与端口接口；应用层编排用例；基础设施实现端口、持久化与外部适配。
- 依赖方向：Adapter → Application → Domain；领域不依赖 Spring/MyBatis/Mongo/HTTP。
- 跨上下文只允许依赖公开端口、投影与事件；禁止直接读取其他上下文的集合作领域证据。
- 实现落点见[后端实现设计](../../backend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)。

## 五、属性

### 识别方式

| 概念 | 核心编号 | 类型 | 靠什么判断是同一个 | 本上下文特有说明 |
| --- | --- | --- | --- | --- |
| BAP Identity | `E-ID-01` | 实体 | `bapId`（完整协议原值） | 本端只读投影，不存第二份身份 |
| `IdentityResolution` | `Q-ID-01` | 查询结果 | `bapId + network/scope` 查询键 | 初始 `UNKNOWN`，不加入生命周期 |
| `IdentityAvailability` | `ID-A09`、§9.2.5 | 本地控制状态 | `network+scope+bapId` 的最后一条已生效记录 | 无记录为 `ENABLED`；读取失败为未知 |
| `IdentityKeyHistory` | `V-ID-02` | 值对象 | `bapId` + 有效链序 | 不默认历史完整 |
| `IdentitySignatureProof` | `V-ID-03` | 值对象 | `txid` + 签名链上位置 | 只校验与引用，不重定义 Proof |
| `IdentityAttribution` | `V-ID-06` | 查询结果 | `dataRef` | 一条数据最多一个 `ATTRIBUTED` |
| `IdentityDestructionProof` | `V-ID-05` | 值对象 | `bapId + destroyTxid` | 缺失或冲突不得得出 `DESTROYED` |
| 身份/资料/密钥历史投影 | 本文 `D-BE-03`~`D-BE-05` | 读模型 | `network+scope+bapId` | 可丢弃重建，重建后键不变 |
| 可用性记录 | 本文 `D-BE-09` | 只追加记录 | `recordId`，按 `network+scope+bapId` 形成序列 | 当前状态取最后一条已生效记录 |

### 术语唯一性

| 概念 | 统一术语 | 禁用同义词 | 跨上下文同名异义 |
| --- | --- | --- | --- |
| 公共查询结果 | `IdentityResolution` | status、published、是否存在 | 与 `IdentityStatus`、`IdentityAvailability` 不是一回事 |
| 身份生命周期 | `IdentityStatus` | resolution、availability | 取值见核心认知 §9.2.1 |
| 本地可用性 | `IdentityAvailability`（`ENABLED`/`DISABLED`/未知） | 用 `REVOKED`、`INACTIVE`、`NOT_PUBLISHED` 或“不存在”表达停用 | BAP `REVOKE` 只撤销 attestation，既不是停用也不是销毁 |
| 链上终态 | `DESTROYED` | disabled、revoked、deleted | 只能由 `V-ID-05` 产生 |
| 归属 | `IdentityAttribution`、`ATTRIBUTED`/`UNATTRIBUTED`/`UNKNOWN`/`CONFLICT` | 用 author、owner、creator 或付款地址代替归属 | 付款地址、owner、creator、Binding 都不是归属证据 |
| 技术状态 | `CURRENT`/`STALE`/`REBUILDING`/`CONFLICT` | 与业务状态共用一个 `status` | 只是投影自身的状态 |
| 身份已发布 | `ACTIVE`/`PUBLISHED` 按所在状态维度使用 | 当作钱包仍可操作的保证 | 钱包权限、签名能力由 Wallet 观测；公共状态不推断这些 |
| 证据 | `AttributionEvidence`、`IdentitySignatureProof` | 用“交易”“附件”“`valid=true`”概括证据 | 证据引用不保存原交易正文 |
| 未知 | `UNKNOWN` + 原因 | 未发布、不存在、404 | `UNKNOWN` 不等于 `NOT_PUBLISHED` |

### 业务唯一约束

| 约束 | 保护位置 | 违反时结果 |
| --- | --- | --- |
| 同一 `network+scope+bapId` 只有一个 `IdentityProjection` | 投影写入 | 幂等更新，不新建第二份 |
| 同一 `network+scope+bapId` 只有一个当前 `ProfileProjection` | 投影写入 | 幂等更新，保留历史证据引用 |
| 同一 `bapId` 只有一个已验证销毁证明 | 销毁策略 + 证据引用 | 冲突时保留各证据，不选最后写入 |
| 一条链上业务数据最多一个 `ATTRIBUTED` 归属 | `IdentityAttributionPolicy` | 返回 `CONFLICT`，不选显式字段或签名之一 |
| 可用性记录只追加，当前状态取最后一条已生效记录 | `IdentityAvailabilityPolicy` + 仓储 | 重复请求追加记录但状态不变；并发按服务端序列排序 |
| 已 `DESTROYED` 的 BAP ID 不接受停用或启用写入 | `IdentityAvailabilityPolicy` | 拒绝写入，已有记录只作历史 |
| 投影重建后 BAP ID 不变 | `RebuildProjection` | 与证据不一致时转 `CONFLICT` 并保留旧投影 |
| 主网与模拟 scope 的投影、证据与观测互不混用 | 投影仓储与读取 | 模拟证据不进入主网投影 |

### 本地对象的字段约束

| 对象 | 必须保持的约束 |
| --- | --- |
| `IdentityProjection` | 按 `network+scope+bapId` 定位；只存 `resolution`、`profileRef`、`proofRefs`、`coverage`、`observedAt`；不存 `IdentityStatus`，不存可用性 |
| `ProfileProjection` | 只存证据引用、覆盖与时点；字段定义引用核心认知 §7.3，不复写 |
| `IdentityKeyHistoryProjection` | 记录按有效链序排列；不默认历史完整 |
| `IdentityAvailabilityRecord` | 只追加；含变更后状态、操作方、原因、生效时点；`reason` 不进入公共 DTO |
| `IdentityDestructionProof` | 引用 `V-ID-05`；缺失或冲突不得得出 `DESTROYED` |
| `IdentityAttribution` | `ATTRIBUTED` 必须有身份属性、`V-ID-03` 证明与签名时路径；不填默认身份 |
| `IdentityAvailabilityView` | 无记录为 `ENABLED`；读取失败表达未知，不默认启用 |

## 六、状态

本节引用核心认知的状态集合与状态图，只补迁移责任、技术状态与拒绝位置。业务状态、本地控制状态、链上终态和技术状态分别保存，不互相派生。

| 层 | 状态 | 权威 |
| --- | --- | --- |
| 业务生命周期 | `IdentityStatus`：`NOT_PUBLISHED`/`PUBLISHING`/`ACTIVE`/`ROTATING`/`DESTROYED` | 核心认知 [§9.2.1](../../核心认知.md#92-identity) |
| 公共查询 | `IdentityResolution`：`PUBLISHED`/`DESTROYED`/`NOT_PUBLISHED`/`UNKNOWN` | 核心认知 [§9.2.2](../../核心认知.md#92-identity) |
| 资料完整度 | `ProfileCompleteness`：`COMPLETE`/`INCOMPLETE`/`UNKNOWN` | 核心认知 [§9.2.3](../../核心认知.md#92-identity) |
| 本地可用性 | `ENABLED`/`DISABLED`/未知 | 核心认知 [§9.2.5](../../核心认知.md#925-身份可用性) + 本端记录 |
| 链上终态 | `DESTROYED` | 核心认知 [§9.2.6](../../核心认知.md#926-身份销毁) + `V-ID-05` |
| 技术证据状态 | `NOT_OBSERVED`~`REJECTED` | 本文本节 |
| 投影状态 | `CURRENT`/`STALE`/`REBUILDING`/`CONFLICT` | 本文本节 |
| 归属结果 | `ATTRIBUTED`/`UNATTRIBUTED`/`UNKNOWN`/`CONFLICT` | 核心认知 `V-ID-06` + 本端策略 |

### 证据与验证状态

证据状态是后端技术状态，不替代 `IdentityStatus`，也不替代 `IdentityResolution`。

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

`EVIDENCE_INCOMPLETE` 与 `UNKNOWN` 不能折叠为 `REJECTED`；`REJECTED` 只表示已核实无效。

投影状态见上表：`CURRENT→STALE` 由 reorg 或来源失效触发，`STALE→REBUILDING→CURRENT` 由重放触发，`CONFLICT` 保留各来源证据，不选最后写入。投影以 `network+scope+bapId` 定位，模拟与主网严格隔离。

### 迁移责任

不变量均来自核心认知 §4 与 §10.2；拒绝位置写在持有该状态的模型内，应用入口只做前置校验。

| 迁移（从 → 到） | 驱动动作 | 保护的不变量 | 发布事件 | 拒绝位置 |
| --- | --- | --- | --- | --- |
| 证据：`NOT_OBSERVED` → `EVIDENCE_RECEIVED` | `ConsumeVerifiedEvidence` | `ID-02`、§4 不变量 14 | 无：登记不是链上事实 | 证据登记 |
| 证据：`EVIDENCE_RECEIVED` → `EVIDENCE_INCOMPLETE` | 材料缺失或引用不一致 | `ID-02` | 无 | 证据登记 |
| 证据：`EVIDENCE_RECEIVED` → `SIGNATURE_VERIFIED` | 签名覆盖有效并解析出签名时路径 | `ID-05`、§4 不变量 15 | 无 | `IdentityAttributionPolicy` |
| 证据：`EVIDENCE_RECEIVED` → `REJECTED` | 签名无效或覆盖不符 | `ID-05`、§4 不变量 15 | 无 | `IdentityAttributionPolicy` |
| 证据：`SIGNATURE_VERIFIED` → `OBSERVATION_CHECKED` | 主链归属与覆盖已观测 | `ID-02`、§4 不变量 14 | 无 | 观测读取 |
| 证据：`SIGNATURE_VERIFIED` → `UNKNOWN` | 来源超时、历史不足 | `ID-09` | 无 | 观测读取 |
| 投影：`OBSERVATION_CHECKED` → `PROJECTED` | 投影幂等写入 | `ID-02`、`ID-03` | `EV-ID-05`（发布）、`EV-ID-06`/`EV-ID-07`（按声明类型） | 投影仓储 |
| 投影：`OBSERVATION_CHECKED` → `CONFLICT` | 多来源互斥 | `ID-09`、§4 不变量 14 | 无 | 投影写入 |
| 投影：`CURRENT` → `STALE` → `REBUILDING` → `CURRENT` | reorg、来源失效、重放 | §4 不变量 14、`ID-02` | 无：修复过程不是对外事实 | `RebuildProjection` |
| 销毁：`ACTIVE`/`PUBLISHED` → `DESTROYED` | `VerifyIdentityDestruction` 通过 | `ID-14`、§4 不变量 18/19 | `EV-ID-10`（集成） | `IdentityDestructionPolicy` |
| 销毁：`DESTROYED` → `PUBLISHED` | reorg 撤销销毁证明且原身份仍有效 | `ID-14`、§4 不变量 19 | `EV-ID-05`（重新核实后按 txid 幂等） | `IdentityDestructionPolicy` |
| 销毁：`DESTROYED` → `UNKNOWN` | 销毁证据冲突或待重验 | `ID-14` | 无 | `IdentityDestructionPolicy` |
| 可用性：`ENABLED` → `DISABLED` | `DisableIdentity` 记录生效 | `ID-13`、§4 不变量 16/17 | `EV-ID-09`（集成） | `IdentityAvailabilityPolicy` |
| 可用性：`DISABLED` → `ENABLED` | `EnableIdentity` 记录生效 | `ID-13`、§4 不变量 16 | `EV-ID-09`（集成） | `IdentityAvailabilityPolicy` |
| 可用性：同状态重复停用/启用 | 重复请求 | `ID-13` | 无：追加记录但状态未变化 | `IdentityAvailabilityPolicy` |
| 可用性：未知 → 可判定 | 记录读取恢复或冲突消解 | §4 不变量 16、§4 不变量 17 | 无 | `IdentityAvailabilityPolicy` |
| 归属：→ `ATTRIBUTED` | 身份属性与签名一致、路径可核验 | `ID-15`、§4 不变量 20/21 | 无：查询派生，不发事件 | `IdentityAttributionPolicy` |
| 归属：→ `UNATTRIBUTED` | 缺身份属性、签名缺失或覆盖不符 | `ID-15`、§4 不变量 20 | 无 | `IdentityAttributionPolicy` |
| 归属：→ `UNKNOWN` | 历史、来源或验证器版本不足 | `ID-09`、`ID-15` | 无 | `IdentityAttributionPolicy` |
| 归属：→ `CONFLICT` | 显式字段与签名不一致、地址歧义、多来源互斥 | `ID-15`、§4 不变量 20 | 无 | `IdentityAttributionPolicy` |

跨维度优先级：停用优先于写入口与公开组合；销毁优先于停用与启用；重建投影不能清除停用；任何缓存中的 `PUBLISHED`、`ENABLED`、`ACTIVE` 都不能绕过其中任一状态。

### 事件分类

事件编号、类型与载荷最小集以核心认知 §7.11 为准；本表只补发布/消费、幂等键与消费方。

| 事件 | 类型 | 方向 | 触发 | 幂等键 | 消费方 |
| --- | --- | --- | --- | --- | --- |
| `EV-ID-04` BroadcastResultObserved | 集成 | 消费 | Backend Transaction 获得提交回执 | `operationId`/`txid` | 本上下文 |
| `EV-ID-05` IdentityPublicationVerified | 集成 | 发布 | 初始声明、归属与公共事实充分 | `txid` | Content、Explorer、Reading、Frontend |
| `EV-ID-06` ProfileUpdateVerified | 集成 | 发布 | Profile 声明已验证并投影 | `txid` | Explorer、Frontend |
| `EV-ID-07` IdentityKeyRotatedVerified | 集成 | 发布 | 轮换授权、旧/新路径与链序已验证 | `txid` | Content、Artifact、Frontend |
| `EV-ID-08` ArtifactBindingVerified | 集成 | 消费 | Backend Artifact 发出有效关联事实 | `origin`/`evidenceTxid` | 本上下文 |
| `EV-ID-09` IdentityAvailabilityChanged | 集成 | 发布 | 停用或启用记录生效 | `recordId` | Transaction、Content、Artifact、Relationship、Reading、Frontend |
| `EV-ID-10` IdentityDestructionVerified | 集成 | 发布 | root 签名销毁交易、链序与观测已核实 | `destroyTxid` | Transaction、Content、Artifact、Reading、Frontend |

本上下文不定义内部领域事件；投影修订在写事务内完成。事件 schema 与版本策略待在 Contracts 定义（`OQ-BE-08`），当前消费方按交易或记录引用幂等重放。

### 操作状态与未知

| 情况 | 业务状态 | 操作状态 | 用户可见表达 | 保留的证据 |
| --- | --- | --- | --- | --- |
| 查询失败 | 不改 | 未知 | 稍后重试 | 上次已核实结果与时点 |
| 来源冲突 | 不改；投影 `CONFLICT` | 冲突 | 待核实，不选来源 | 各来源证据与差异 |
| 结果未知（证据未齐） | 不改 | 待恢复 | 待核实 | 原交易引用与观测 |
| 停用 | 不改链上状态 | 拒绝 | `IDENTITY_DISABLED` 与生效时点 | 可用性记录 |
| 可用性读取失败 | 不改 | 拒绝并可重试 | `IDENTITY_AVAILABILITY_UNKNOWN` | 上次可用性结论 |
| 销毁 | 不改历史 | 拒绝 | 已销毁 + `V-ID-05` | 销毁证明 |
| 销毁证据不足 | 不改 | 待核实 | `IDENTITY_DESTRUCTION_UNKNOWN` | 候选证据 |
| 归属未定 | 不改 | 未归属/未知/冲突 | 不显示作者 | 签名与路径证据 |

### 归属结果

`IdentityAttribution` 只有四种结果，定义见核心认知 §6.6 与 `V-ID-06`。

| 结果 | 成立条件 | 下游使用 | 不能推断 |
| --- | --- | --- | --- |
| `ATTRIBUTED` | 存在 identityKey 身份属性（协议显式字段或身份签名）、签名覆盖有效、签名时路径可核验，且唯一指向一个 BAP ID | 可作为该身份的内容、关系或资产展示 | 现实身份、当前密钥所有权 |
| `UNATTRIBUTED` | 缺身份属性、签名缺失、覆盖不符，或协议未定义身份字段且无身份签名 | 不进入个人主页、关系人数或身份时间线 | 该数据没有作者或属于其他身份 |
| `UNKNOWN` | 历史、checkpoint、来源或验证器版本不足 | 保留原因并允许重查 | 未归属 |
| `CONFLICT` | 显式字段与签名不一致、同一地址对应多个 BAP ID、多来源互斥或链序冲突 | 保留各证据，展示待核实 | 可以选其一作为作者 |

归属按原交易与签名时密钥历史重建；reorg、轮换补齐或验证器升级后重放，不把投影中的 `bapId`/`valid` 当作证据。

## 七、边界

### 上下文边界

| 项 | 内容 |
| --- | --- |
| 本上下文名称 | Backend Identity |
| 执行端 | Backend |
| 权威来源 | 核心认知 §5.1.2 Backend Identity 行（Bitcoin + 公共 BAP） |
| 承载的子域编号 | `SD-01` |
| 对应业务模块 | Identity |
| 负责 | 签名归属判定与签名时路径、公共身份/Profile/Proof 投影、销毁验证与终态、本地可用性记录与门禁、全链业务数据归属结果 |
| 不负责（承担方） | 原交易接收/幂等/原始证据（Backend Transaction）；链上观测（Backend Chain Query）；Binding、编号与 ownership（Backend Artifact）；内容与关系规则（Backend Content/Relationship）；意图、Review、Draft（Frontend Identity）；后台管理（不实现） |
| 绝不放在这里 | 私钥/Seed、交易构造与广播、Wallet 会话、Review/Draft、Binding 写模型、内容规则、运营账号与权限、链上投影以外的第二份业务状态 |
| 划分依据 | 语言与模型：已验证链上事实及其归属；不按部署方式划分 |

### 聚合边界与事务

| 结构 | 什么必须同时正确 | 事务边界 | 跨聚合一致性手段 |
| --- | --- | --- | --- |
| 可用性记录 | 追加记录与状态生效、审计字段齐全 | 单记录事务，记录与事件同一事务或 Outbox | 无跨聚合事务；读取序列判定当前状态 |
| 身份/资料/密钥历史投影 | `network+scope+bapId` 唯一、重建幂等 | 单投影幂等写入 | 只依赖已存证据引用与观测 |
| 销毁证明 | 销毁交易、root 归属、签名与链序裁决 | 证据引用写入为单事务 | 与轮换/重组链序比对，必要时保持未决 |
| 归属结果 | 一条链上数据一个结论 | 派生计算，无写事务 | 只读证据与签名时路径 |

### 模块归属与术语解释权

| 归属 | 拥有内容 | 术语解释权 |
| --- | --- | --- |
| Backend Identity（本文） | 签名归属、签名时路径、身份/Profile 投影、销毁证明、可用性记录、归属结果 | BAP ID 归属、签名时路径、`IdentityResolution`、`IdentityAvailability`、`DESTROYED`、`V-ID-06` |
| Backend Transaction | 原交易接收、形状/TxID 校验、幂等与原始证据 | rawTx、operationId、提交结果 |
| Backend Chain Query | 主链归属、确认数、reorg、Ordinal 观测 | 主链归属、观测覆盖 |
| Backend Artifact | Binding、编号、Origin、ownership | Current Binding、Current Artifact |
| Frontend Identity | 意图、Review、Journal、Draft | 意图状态、执行恢复 |

单人项目，团队边界按上下文划分，不按人员划分。

### 数据一致性（Frontend 上下文）

不适用。本文只覆盖 Backend；前端会话、意图、Journal、Draft 与缓存之间的一致性约束由 [Frontend Identity 领域设计](领域设计-Identity-前端-v0.4.0-20261120-114539.md)定义，本端不复刻其状态机。

### 边界如何随其他六维变化

| 如果… | 边界怎么变 |
| --- | --- |
| 子域类型或上下文划分变化（§5.1.1/§5.1.2） | 按新承载子域调整职责；投影键与归属结果不变 |
| 销毁证明关闭且发现可被后续事实覆盖（`OQ-BE-06`） | `DESTROYED` 终态语义按新事实调整；证据与重放模型不变 |
| 可用性扩展为后台管理功能 | 只增加管理与鉴权边界，不改变只追加记录与门禁语义 |
| 归属协议覆盖扩大（`OQ-BE-07`） | 由验证器与 fixtures 扩展，不新增第二套验签 |
| 公共覆盖门槛变化（`OQ-BE-01`） | 只改策略参数与覆盖语义，不改投影键 |
| 需要跨上下文强一致 | 不改写模型，用端口实时查询或事件幂等重放 |

## 待确认事项

| 编号 | 事项 | 拥有方 | 关闭证据 | 未关闭的影响 |
| --- | --- | --- | --- | --- |
| `OQ-BE-01` | 公共未发布覆盖门槛、来源与时点语义未定 | Backend Identity / Indexer | 覆盖定义与故障注入样例 | 保持 `UNKNOWN` 而非 `NOT_PUBLISHED` |
| `OQ-BE-02` | Rotation 生效链序、同块顺序、未确认交易处理未定 | Backend Identity / BAP 验证器 | 旧/新签名与乱序向量 | 轮换后历史归属保持未决 |
| `OQ-BE-03` | Binding 公共验证契约与摘要读取未定 | Backend Artifact / Indexer | Binding fixtures 与验证器 | 组合视图只返回未核验摘要 |
| `OQ-BE-04` | 真实 Indexer/节点响应与 reorg 观测未核实 | Backend Chain Query | 固定版本响应与重组样例 | 观测与重建按待核实处理 |
| `OQ-BE-05` | 停用/启用的操作方标识、数据访问权限、变更审批与审计访问未定；本期无管理接口 | 平台工程 / 安全负责人 | 数据维护操作规程、权限矩阵与审计样例（§12.9） | 只保留记录结构，不暴露入口 |
| `OQ-BE-06` | 销毁交易解析、root 归属与签名、与轮换/重组的链序、reorg、销毁是否可逆及索引支持均未核实 | BAP 验证器 / Indexer | 真实交易向量、乱序/重组样例（§12.10） | 保持 `ACTIVE`/`UNKNOWN`，不显示已销毁 |
| `OQ-BE-07` | 全链归属的协议覆盖（BAP ATTEST/REVOKE/DATA、Follow/Friend、Artifact/Binding）、主网历史与 checkpoint、地址歧义及第三方数据规则未核实 | Backend Identity / 验证器 / Indexer | 各协议真实交易向量、轮换/重组、歧义地址 fixtures（§12.11） | 未覆盖数据保持未归属或 `UNKNOWN` |
| `OQ-BE-08` | 集成事件 schema 与版本策略未定义 | Backend Identity / Contracts | 事件 schema 与兼容性样例 | 消费方按交易或记录引用幂等重放 |

## 验收映射

| 验收条目 | 领域规则 | 用例 | BDD 场景（[identity.feature](../../contracts/acceptance/identity.feature)） | 测试责任 | 状态 |
| --- | --- | --- | --- | --- | --- |
| A1 证据登记可重放 | 证据引用完整才可重放 | `ConsumeVerifiedEvidence` | 无独立场景 | Backend Identity | 应有验证 |
| A2 签名覆盖被篡改 | `ID-05`、§4 不变量 15 | `AttributeChainData` | `Modified signed business payload fails identity signature validation` | Backend Identity | 应有验证 |
| A3 签名材料缺失 | `ID-04`、`ID-09` | `AttributeChainData` | `Missing signing-time history leaves attribution unresolved` | Backend Identity | 应有验证 |
| A4 公共覆盖不足 | `ID-09`、§4 不变量 14 | `ProjectPublicIdentity` | `Wallet identity action can be requested while public history is unknown`；`Insufficient mainnet history does not become simulated proof` | Backend Identity | 应有验证 |
| A5 来源冲突 | `ID-09` | `ProjectPublicIdentity` | `Known public identity conflict requires recovery before initialization`；`Ambiguous signing address stays in conflict` | Backend Identity | 应有验证 |
| A6 reorg 后重建 | §4 不变量 14、`ID-02` | `RebuildProjection` | 无独立场景 | Backend Identity | 应有验证 |
| A7 模拟 scope 隔离 | §4 不变量 14、`ID-02` | `ProjectPublicIdentity` | `A successful mock broadcast is not a verified mainnet publication`；`Insufficient mainnet history does not become simulated proof` | Backend Identity | 应有验证 |
| A8 停用拒绝新操作 | `ID-13`、§4 不变量 17 | `CheckOperationAdmission` | `Maintained disable blocks new operations inside OwnWord` | Backend Identity / Transaction | 应有验证 |
| A9 停用公开读取 | `ID-13`、§4 不变量 17 | `GetPublicIdentity` | `Disabled identity is explicitly unavailable, not missing` | Backend Identity / Reading | 应有验证 |
| A10 启用恢复 | `ID-13`、§4 不变量 16 | `EnableIdentity` | `Enabling restores the same identity without republishing` | Backend Identity | 应有验证 |
| A11 可用性读取失败 | `ID-13` | `CheckOperationAdmission` | `Availability failure never bypasses or fabricates a suspension` | Backend Identity | 应有验证 |
| A12 重复停用 | `ID-13` | `DisableIdentity` | `Repeated disable is audited without changing state twice` | Backend Identity | 应有验证 |
| A13 停用不改链上事实 | `ID-13`、§4 不变量 16 | `DisableIdentity` | `Disable does not change chain facts or other clients` | Backend Identity | 应有验证 |
| A14 销毁验证 | `ID-14`、`V-ID-05` | `VerifyIdentityDestruction` | `Verified root-signed destruction yields a terminal DESTROYED state` | Backend Identity | 应有验证 |
| A15 销毁公开读取 | `ID-14`、§4 不变量 19 | `GetPublicIdentity` | `Destroyed identity is reported as destroyed, not missing or disabled` | Backend Identity / Reading | 应有验证 |
| A16 销毁证据不足 | `ID-14`、§4 不变量 18 | `VerifyIdentityDestruction` | `Destruction is never inferred from local state or missing indexer support` | Backend Identity / Chain Query | 应有验证 |
| A17 已销毁拒绝启用 | `ID-14`、§4 不变量 19 | `EnableIdentity` | `A destroyed identity cannot be re-enabled` | Backend Identity | 应有验证 |
| A18 销毁冲突与 reorg | `ID-14` | `VerifyIdentityDestruction` | `Conflicting or reorged destruction evidence stays unresolved` | Backend Identity | 应有验证 |
| A19 归属成功 | `ID-15`、`V-ID-06` | `AttributeChainData` | `Every projected on-chain record has one verified identity attribution` | Backend Identity | 应有验证 |
| A20 签名缺失或覆盖不符 | `ID-15`、§4 不变量 20 | `AttributeChainData` | `Missing or mismatched signature cannot produce an author` | Backend Identity / Content / Relationship | 应有验证 |
| A21 地址/owner/creator 推断 | `ID-15`、§4 不变量 21 | `AttributeChainData` | `Address, owner or self-declared identity cannot replace attribution` | Backend Identity | 应有验证 |
| A22 轮换后历史归属 | `ID-04`、`ID-15` | `ResolveSigningPathAt` | `Historical signatures remain attributed after a valid key rotation`；`Rotation preserves historical attribution` | Backend Identity | 应有验证 |
| A23 显式身份字段一致 | `ID-15`、§4 不变量 20 | `AttributeChainData` | `Explicit identityKey attribute agrees with the signature` | Backend Identity | 应有验证 |
| A24 显式身份字段冲突 | `ID-15`、§4 不变量 20 | `AttributeChainData` | `Explicit identityKey attribute conflicts with the signature` | Backend Identity | 应有验证 |
| A25 仅签名形式 | `ID-15`、`V-ID-06` | `AttributeChainData` | `Signature-only identity attribute is allowed where the protocol defines no field` | Backend Identity | 应有验证 |
| A26 状态映射 | `Q-ID-01`、核心认知 §9.2.2 | `GetPublicIdentity` | `Transport identity result maps to the correct public domain meaning` | Backend Identity | 应有验证 |
| A27 投影幂等 | `ID-02` | `ProjectPublicIdentity` | `Re-synchronizing identical operation and transaction is idempotent` | Backend Transaction / Identity | 应有验证 |
| A28 钱包本地缺失不等于公共不存在 | `ID-02`、`ID-09` | `ProjectPublicIdentity` | `Wallet local absence is not public absence` | Backend Identity | 应有验证 |
| A29 资料不完整不等于未发布 | `ID-03`、核心认知 §9.2.3 | `VerifyProfileDeclaration` | `Incomplete public profile is not the same as an unpublished identity` | Backend Identity | 应有验证 |
| A30 仅 UTXO 花费签名不构成归属 | `ID-05`、§4 不变量 15 | `AttributeChainData` | `UTXO spending proof alone does not establish BAP authorship` | Backend Identity | 应有验证 |
| A31 后续资料交易取消不回滚前序 | `ID-03` | `VerifyProfileDeclaration` | `Cancelling a later profile transaction does not undo previous transactions` | Backend Identity | 应有验证 |
| A32 资料 DTO 一一映射 | `ID-03`、核心认知 §7.3 | `VerifyProfileDeclaration` | `Profile DTO fields map to one domain profile without changing identity type` | Backend Identity / Contracts | 应有验证 |

状态列区分「应有验证」与「已通过」；以上均为设计断言，尚未执行。

## 依据

- 核心认知：[核心认知](../../核心认知.md)，§5.1.1/§5.1.2 上下文、§4 不变量、§6.4/§6.6、§7.2/§7.3、§7.9/§7.10/§7.11、§9.2、§10.2。
- 跨端契约：[Identity 跨端领域契约](领域设计-Identity-v0.4.0-20261117-175100.md)、[上下文映射](../上下文映射-v0.4.0-20261117-175100.md)。
- 支撑边界：[支撑域领域设计](../supporting/领域设计-支撑域-v0.4.0-20261118-141904.md)。
- 契约与验收：[Contracts](../../contracts/README.md)、[OpenAPI](../../contracts/openapi/ownword.yaml)、[Identity BDD](../../contracts/acceptance/identity.feature)。
- 实现映射：[后端实现设计](../../backend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)、[Java 链与 Ordinal 查询实现设计](../../backend/supporting/实现设计-链与Ordinal查询-v0.4.0-20261118-164032.md)。
- PRD 范围：[PRD v0.4.0](../../prd/v0.4.0/设计文档v0.4.0-个人主页-20260918.md)、[Identity v0.1 PRD](../../prd/v0.1/设计文档v0.1.md)。
- 协议依据：[BAP PROTOCOL](../../../../../reference/bap-master/bap-master/PROTOCOL.md)、[Yours Wallet Provider](../../../../../reference/yours-wallet-main/yours-wallet-main/docs/provider-api.md)、[BitcoinSchema Social Schema](../../../../../reference/schema-master/schema-master/docs/social_schema.md)、[1Sat Ordinals](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/README.md)。
