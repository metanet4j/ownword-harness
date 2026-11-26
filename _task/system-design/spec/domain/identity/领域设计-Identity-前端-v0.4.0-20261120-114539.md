# Identity 前端领域设计（OwnWord v0.4.0）

> **状态：已被取代（superseded）。** 2026-11-26 起，Identity 领域设计合并为[Identity 领域设计](领域设计-Identity-v0.4.0-20261126-150643.md)；本文仅作历史追溯，不再维护，不作为当前设计依据。本文是 **Frontend Identity** 限界上下文的领域设计，负责用户意图、会话、Review、执行跟踪与恢复；产品事实引用[核心认知](../../核心认知.md)，跨端契约见[Identity 跨端领域契约](领域设计-Identity-v0.4.0-20261117-175100.md)，实现映射见[前端实现设计](../../frontend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)。本文不定义链上事实、公共投影或后端验签。

## 1. 目的与边界

Frontend Identity 把用户的身份操作意图转成 Wallet 可授权的动作，冻结 Review 快照，保存执行与恢复日志，并把 Wallet 和 Backend 的结果组合成用户可见状态。它不拥有链上事实，也不判断身份是否已在公共网络发布。

### 1.1 支撑的产品目标

职责依据：SD-01 核心域（[核心认知 §5.1.1](../../核心认知.md#511-子域类型)），投入方式为深模型，覆盖会话、意图、Review、执行恢复和本地状态；链上验证与公共投影不进入本上下文。

- [F-ID-01~04](../../核心认知.md#61-mvp)：本人身份解析、发布、资料更新与密钥轮换的前端编排。
- [F-ID-05](../../核心认知.md#61-mvp)：消费后端公共查询结果，形成**本人身份视图**；访客公开主页由 Frontend Reading 负责。
- 用户能力：使用 Wallet 已建立的连接、确认操作、取消、账户切换、结果未知时恢复原操作。

### 1.2 不追求

- 不构造、签名或广播交易；交易执行统一由 Wallet 上下文完成。
- 不验签、不解析链上交易、不判断公共存在性；这些属于 Backend Identity、Transaction 和 Chain Query。
- 不维护钱包密钥生命周期、Profile 公开投影或身份权威记录。
- 不提供身份停用或启用入口，不判定维护决策是否合理；只消费后端可用性结果并展示不可用。
- 不发起身份销毁，也不持有 root 密钥；只消费已验证的 `DESTROYED` 结论并展示销毁证据。
- 不把 HTTP 成功、钱包回执或本地日志当作公开身份已发布。

### 1.3 与 Backend Identity 的分工

| 问题 | Frontend Identity | Backend Identity |
| --- | --- | --- |
| 权威来源 | Wallet + Backend 只读 | Bitcoin + 公共 BAP/Indexer |
| 用户此刻要做什么 | 意图、Review、确认 | 不处理 |
| 操作是否可执行 | 会话、权限、账户上下文 | 不处理 |
| 执行到哪一步 | 钱包回执、日志、恢复 | 消费已同步证据，验证归属并投影 |
| 交易归属是否有效 | 只消费结果 | 验签、BAP 历史归属、覆盖 |
| 公共身份是否可信 | 只消费查询结果 | 投影、Proof、来源与覆盖 |

同一子域两端是两个上下文、两套模型和两个权威来源，见[核心认知 §5.1.2](../../核心认知.md#512-限界上下文)与[上下文映射](../上下文映射-v0.4.0-20261117-175100.md)。

## 2. 通用语言

本文直接使用核心认知中的产品术语和编号，不维护第二份释义表。

| 所用概念 | 唯一权威 |
| --- | --- |
| `BapId`、`BapIdentity`、`BapProfile` | [核心认知 §2、§7.2–7.3](../../核心认知.md#72-bapidentity) |
| `IdentityResolution`、`WalletIdentityState`、`ProfileCompleteness` | [核心认知 §7.10、§9.2](../../核心认知.md#710-identity-证明与查询模型) |
| `IdentityStatus`、本人操作边界 | [核心认知 §9.2](../../核心认知.md#92-identity) |
| `IdentityAvailability`、停用后的可用与不可用边界 | [核心认知 §9.2.5](../../核心认知.md#925-身份可用性)、[§10.2 ID-13](../../核心认知.md#102-identity) |
| `IdentityDestruction`、`DESTROYED` 与停用的区别 | [核心认知 §9.2.6](../../核心认知.md#926-身份销毁)、[§10.2 ID-14](../../核心认知.md#102-identity) |
| `IdentityAttribution`、全链业务数据归属 | [核心认知 §6.6](../../核心认知.md#66-全部链上业务数据的身份归属)、[§10.2 ID-15](../../核心认知.md#102-identity) |
| `IdentityIntent`、`ReviewSnapshot`、`OperationJournal`、`ProfileDraft` | 本文 §3，属于前端上下文本地对象 |

禁用词：不在前端领域使用 `Verified Identity` 表示钱包连接成功；不把 Wallet Connection 称为登录账号；不把本地日志称为 Published；不把停用写成未发布、不存在、已撤销或空内容。

## 3. 结构

### 3.1 聚合与流程模型

Frontend Identity 以**会话**和**操作意图**为聚合边界，不把 Profile、Artifact 或公开身份放进同一个聚合。

```text
Frontend Identity
├── IdentitySession（聚合根）
│   ├── sessionEpoch
│   └── accountRef / network
├── IdentityIntent（聚合根）
│   ├── operationId
│   ├── intentType：PUBLISH_IDENTITY | UPDATE_PROFILE | ROTATE_KEY
│   ├── ReviewSnapshot
│   ├── OperationJournal
│   └── IntentStatus
└── ProfileDraft（编辑态，不进入公开模型）
```

`IdentitySession` 保护当前账户、网络和会话代次；账户切换提升 `sessionEpoch`，未提交意图失效。`IdentityIntent` 保护一次用户操作的冻结输入、Review、执行引用和恢复材料；同一 `operationId` 只对应一笔原执行。`WalletIdentityState` 是 Q-ID-02 读取结果，不作为会话成员。`ProfileDraft` 只是编辑态，不能直接覆盖公开 Profile。

### 3.2 上下文本地对象

以下对象只在本上下文成立，不属于核心认知的产品实体：

| 编号 | 对象 | 类型 | 责任 |
| --- | --- | --- | --- |
| D-FE-01 | IdentitySession | 聚合根 | 当前 Wallet 会话、账户、网络和会话代次 |
| D-FE-02 | IdentityIntent | 聚合根 | 一次身份操作的冻结意图、Review 引用、执行与恢复状态 |
| D-FE-03 | ReviewSnapshot | 值对象 | 冻结的操作 BapId、scope、账户、业务字段、目标与执行路径 |
| D-FE-04 | OperationJournal | 持久化实体 | 保存 operationId、flowId、钱包引用、TxID/rawTx、同步与恢复证据 |
| D-FE-05 | ProfileDraft | 编辑态值对象 | 用户正在编辑的资料字段；验证后才能进入 Review |
| D-FE-06 | AvailabilityView | 只读视图 | `state`、`effectiveAt`、`observedAt` 与通用说明；只消费后端结果，不缓存为权威，不提供维护入口 |
| D-FE-07 | DestructionView | 只读视图 | `DESTROYED`、`destroyedTxid`、root 校验与观测时点；只在证据充分时展示，不提供恢复入口 |

对象名称和字段是实现建议，不要求与 TypeScript 类型逐个同名；核心产品实体仍使用核心认知编号。

## 4. 功能

### 4.1 用例编排

| 用例 | 触发方 | 编排 | 成功结果 | 失败分支 |
| --- | --- | --- | --- | --- |
| F-ID-01 ResolveMyIdentity | Wallet 连接/账户切换 | 读取 Q-ID-02，并行请求后端公共查询，组合资料完整度与销毁状态 | 本人视图、公共结果、销毁或缺失原因分别可见 | 钱包失败、公共 UNKNOWN、scope 不符、销毁未决 |
| F-ID-02 PublishIdentity | 用户发布 | 生成 IdentityIntent → ReviewSnapshot → Wallet Action → 保存 Journal → 同步/回读 | 执行已知、业务结果可见、Proof 入口可用 | 拒绝、取消、结果未知、回执丢失 |
| F-ID-03 UpdateBapProfile | 用户保存资料 | ProfileDraft 校验 → Profile Mapper → Review → Wallet → Journal → 回读 | 资料更新结果和公开回读分别表达 | 字段不合法、钱包拒绝、多笔部分完成 |
| F-ID-04 RotateIdentityKey | 用户轮换 | 读取当前身份与能力 → Review → Wallet 轮换 → 跟踪原执行 → 后端验证 | BAP ID 不变，历史路径可验证 | 钱包拒绝、结果未知、历史不足 |
| F-ID-05 GetPublicIdentity | 本人身份页 | 请求后端公共查询，映射为本人视图 | 返回带来源/覆盖/时点的公开结果与销毁结论 | 404、超时、覆盖不足、来源冲突 |
| GateIdentityOperation | 操作入口/Review | 读取生命周期与可用性 → DESTROYED/DISABLED/未知返回拒绝 → 允许才生成意图与 Review | 允许进入下一步 | 已销毁、停用、状态未知、结果过期重读 |
| SwitchAccount | Wallet 事件 | 提升 sessionEpoch，作废未提交意图，重读身份 | 新账户视图 | 旧授权失效，已提交交易保留原归属 |
| ResumeOperation | 启动/账户恢复 | 读取 Journal，按原 reference/TxID 恢复 | 原操作结果已知或保持未知 | 没有恢复材料时不得重建交易 |

### 4.2 失败分支

每次操作必须区分五类结果：

- **拒绝**：用户或规则不允许，不产生提交；保留 Draft/编辑态。身份可用性为 `DISABLED` 或未知时属于此类，不进入 Wallet 授权。
- **取消**：用户关闭 Wallet 或明确中止；可在确认未提交时显示 Cancelled。
- **结果未知**：超时、丢回执、Adapter 无法确认；先按原 reference/TxID 恢复，不自动创建另一笔交易。
- **不可用**：后端表达身份已停用时，展示不可用与生效时点，保留本地未提交内容，不解释为未发布或不存在。
- **已销毁**：后端表达 `DESTROYED` 时展示销毁状态与证据，不解释为停用、未发布或可恢复；不提供重新发布或启用入口。

前端不得把 HTTP 200、钱包返回 TxID 或本地 Journal 写入当作公开身份已发布；公共结果仍由 Backend Identity 回读。销毁与可用性判定以本次操作前重新读取的结果为准，不能用页面加载时的旧缓存放行；`DESTROYED` 优先于 `DISABLED`，且不能由本地状态或停用记录推断。

## 5. 关系

### 5.1 上下文与端口

| 对端 | 方向 | 映射模式 | 翻译位置 | 协作 |
| --- | --- | --- | --- | --- |
| Frontend Wallet | 上游 | 客户-供应商 | Wallet Adapter 做防腐与错误归一化 | 会话、授权、签名、执行与恢复；前端唯一交易执行入口 |
| Backend Identity | 下游只读 | 发布语言/只读服务 | `BackendIdentityReadPort` 做 DTO→视图映射 | 公共 Identity/Profile/Proof、来源与覆盖 |
| Backend Transaction | 下游 | 客户-供应商 | `SignedTransactionSyncPort` 提交已签原交易与回执 | 原交易同步、提交结果查询；不重做身份归属 |
| Backend Artifact | 下游只读 | 客户-供应商 | `ArtifactBindingReadPort` 做摘要映射 | 当前有效关联摘要；不写 Binding |
| Contracts | 契约 | 共享契约 | Contracts | 请求/响应形状、错误码、BDD 场景 |

| 端口 | 来源 | 用途与失败语义 |
| --- | --- | --- |
| `WalletIdentityPort` | [支撑域 §8](../supporting/领域设计-支撑域-v0.4.0-20261118-141904.md) | 读取本人 BapId、钱包发布记录、Profile 与轮换能力；不持有私钥 |
| `WalletExecutionPort` | [支撑域 §8](../supporting/领域设计-支撑域-v0.4.0-20261118-141904.md) | 委托 Wallet Action 或两阶段执行；`execute/recover/abort`，结果未知不重建 |
| `BackendIdentityReadPort` | 本文 | 查询公共身份、Profile、Proof、覆盖与可用性；404/超时不等于未发布 |
| `IdentityAvailabilityReadPort` | 本文 | 在意图、Review 与同步前读取 `IdentityAvailability`；停用或未知时拒绝，不缓存为权威 |
| `IdentityDestructionReadPort` | 本文 | 读取已验证的销毁结论与证据；未验证或冲突时按未知处理，不据缺失推断销毁 |
| `SignedTransactionSyncPort` | 本文 | 将已签原交易、TxID 和回执交给 Backend Transaction；失败保留原材料 |
| `ArtifactBindingReadPort` | 本文 | 读取当前有效 Binding 摘要；不判断 Binding 是否有效 |
| `OperationJournalPort` | 本文 | 保存/恢复 operationId、意图、执行引用、TxID/rawTx 与同步状态 |

Wallet 端口的完整定义在支撑域，本文只声明 Identity 使用哪些操作；跨端 API 形状见 [Contracts](../../contracts/README.md)。

### 5.2 前端与后端的数据所有权

前端拥有会话、意图、Review、Journal 和编辑态；Backend Transaction 拥有原交易证据、幂等与提交回执，Backend Identity 拥有验签结果、签名归属、公开投影、Proof、销毁证明和本地身份可用性。前端可以缓存后端读取结果，但缓存不能升级为权威事实；可用性与销毁缓存不得放行停用、销毁或未知状态的操作。后端不接收前端的 UI 状态或 Draft。

## 6. 属性

以下只是本地逻辑字段，具体 DTO、TypeScript 类型和持久化结构归实现设计；共享实体属性引用核心认知，不在此重写。

| 对象 | 字段 | 约束 |
| --- | --- | --- |
| IdentitySession | `sessionEpoch`、`accountRef`、`network`、`walletIdentityState` | 当前会话必填；账户切换递增；不保存私钥 |
| IdentityIntent | `operationId`、`intentType`、`sessionEpoch`、`accountRef`、`reviewSnapshot`、`journal`、`availabilityAtReview`、`destructionAtReview`、`status` | operationId 唯一；一次操作一个主意图；多笔子操作独立 operationId；跨会话不重用；快照只证明检查时点 |
| ReviewSnapshot | `operationBapId`、`scope`、`accountRef`、业务字段、目标、执行路径 | 确认后冻结；字段或目标改变必须重新 Review |
| OperationJournal | `operationId`、`flowId`、`network`、`scope`、`accountRef`、`walletReference`、`txid?`、`rawTx?`、`businessSnapshotRef`、`lastObservedAt` | 以 operationId + network/scope 定位；只保存实际取得的材料；缺失表达 UNKNOWN，不制造 TxID/引用 |
| ProfileDraft | `name`、`description`、`image`、`type`、脏字段 | 编辑态，由会话或应用层持有并绑定 `sessionEpoch`；切换账户即丢弃；不写入 Journal，不能直接写公开 Profile |
| AvailabilityView | `state`、`effectiveAt`、`observedAt`、`message` | 只读；以本次读取为准；不持久化为权威，不提供停用/启用入口；未知与停用分开表达 |
| DestructionView | `state`、`destroyedTxid`、`rootSignatureVerified`、`observedAt`、`message` | 只读；仅在证据充分时展示 `DESTROYED`；不提供恢复；与停用分别表达 |

共享字段 `bapId`、`type`、`status`、`publishTxid`、`createdAt` 以及 Profile 字段约束以核心认知为准；前端只做映射和展示，不定义第二套字段约束。`ProfileCompleteness` 由本上下文按已读资料与核心 PR-A02/PR-A05 必填约束派生，不单独存储。

## 7. 状态

### 7.1 意图状态

意图状态只表达用户意图的生命周期，不复制支撑域的钱包执行/提交状态。

```plantuml
@startuml
[*] --> EDITING
EDITING --> REVIEWED : 用户确认冻结
EDITING --> REJECTED : 可用性或规则不允许
REVIEWED --> REJECTED : 可用性停用或未知
REJECTED --> EDITING : 重新读取可用性后修改
REVIEWED --> IN_EXECUTION : 请求 Wallet 授权/执行
REVIEWED --> CANCELLED : 用户取消且未提交
IN_EXECUTION --> COMPLETED : 业务结果已知且回读完成
IN_EXECUTION --> FAILED : 核实明确失败
IN_EXECUTION --> OUTCOME_UNKNOWN : 超时、丢回执或无法确认
OUTCOME_UNKNOWN --> COMPLETED : 按原 reference/TxID 恢复
OUTCOME_UNKNOWN --> FAILED : 核实明确失败
@enduml
```

| 意图状态 | 支撑域操作状态（§6.1） | 说明 |
| --- | --- | --- |
| `EDITING` | `DRAFT` | 本地编辑，未冻结 |
| `REVIEWED` | `REVIEWED` | 已冻结，未调用 Wallet |
| `REJECTED` | — | 规则或可用性不允许，未调用 Wallet；保留 Draft/编辑态 |
| `IN_EXECUTION` | `WALLET_PENDING / PREPARED / SUBMITTED / READING_BACK` | 已调用 Wallet，具体阶段看支撑域 |
| `COMPLETED` | `COMPLETED` | 业务结果已知且回读完成 |
| `FAILED` | `FAILED` | 已核实失败 |
| `OUTCOME_UNKNOWN` | `OUTCOME_UNKNOWN` | 保留原 reference/TxID，恢复中 |
| `CANCELLED` | `CANCELLED` | 确认未提交后取消 |

账户切换只作废 `EDITING`、`REVIEWED`（尚未调用 Wallet）；`IN_EXECUTION`、`OUTCOME_UNKNOWN` 保留原账户 Journal，不改成新账户，也不丢弃恢复材料。`OUTCOME_UNKNOWN` 不能直接转 `FAILED`，也不能触发第二笔交易。意图状态用于展示；`IdentityStatus` 的 PUBLISHING/ROTATING 由本上下文结合 Q-ID-02 与意图派生，ACTIVE 只消费后端已核实公共事实。`IdentityAvailability` 与 `DESTROYED` 不进入意图状态，只作为准入条件与不可用/已销毁展示；两者均不能替代 `IdentityStatus` 的链上判定。`DESTROYED` 只消费后端已验证销毁结果，不由本端从停用记录、`REVOKE` 或索引缺失派生；后端因 reorg 退出销毁时按新回读更新。

### 7.2 会话、意图与 Journal

`IdentitySession` 负责会话代次；`IdentityIntent` 以 `sessionEpoch`、`accountRef` 绑定创建时的会话，不能把旧意图改成新账户的意图。`OperationJournal` 保留原 `network/scope/accountRef`，账户切换后只允许查询和恢复，不允许以新账户继续提交。Profile 编辑态绑定 `sessionEpoch`，切换账户即丢弃。

可用性在每个意图创建、Review 确认和同步前重新读取，快照记入 `IdentityIntent.availabilityAtReview` 并只证明检查时点。停用或未知时不得以缓存、页面加载结果或旧 Review 放行；启用后需要重新读取才恢复入口，已提交操作的 Journal 不因停用删除。销毁结论同样在操作前重读并记入 `destructionAtReview`；`DESTROYED` 是终态，不因启用、缓存或旧 Review 恢复。

### 7.3 领域事件

EV-ID-01~03 是前端上下文内部领域事件，契约在此定义；EV-ID-04~10 是跨上下文集成事件，契约见[核心认知 §7.11](../../核心认知.md#711-identity-相关集成事件)。

| 编号 | 领域事件 | 触发与可信度 |
| --- | --- | --- |
| EV-ID-01 | WalletIdentityObserved | 读取钱包本人身份/能力并附会话来源；不证明公共发布 |
| EV-ID-02 | IdentityPublicationRequested | 用户确认发布意图；不证明钱包签名或链上生效 |
| EV-ID-03 | WalletExecutionRecorded | 记录实际 Action/reference/可得交易；不单独证明网络接受 |

## 8. 边界

- 不保存 Private Key、Seed Phrase、WIF，也不请求用户输入。
- 不构造、签名或广播交易；Wallet 是唯一执行入口。
- 不验签、不解析链上交易、不判断公共身份存在性。
- 不维护公开 Profile 投影、BAP 密钥历史或 Artifact Binding。
- 不把页面路由参数、缓存、Journal 或 HTTP 成功当作权限或公开事实。
- 不提供身份停用或启用入口，不判断维护理由，不把停用解释为未发布、不存在或链上撤销。
- 不发起销毁、不提供恢复入口，不把销毁解释为停用、内容删除或可重新发布。
- 失败必须说明发生了什么、影响什么、下一步做什么；未知与拒绝、取消、停用、销毁分开表达。

### 8.1 数据一致性约束

本上下文的数据一致性指：同一 Identity 或 operation 在本地会话、意图、Journal、页面视图和后端回读之间不能互相矛盾或覆盖。设计系统负责组件、Token、交互与无障碍的一致性，本文不重复。

数据来源分层见[核心认知 §5.3](../../核心认知.md#53-事实来源)，状态维度见[§9.2](../../核心认知.md#92-identity)。

- `Q-ID-02` 钱包观测、`Q-ID-01` 公共查询、`V-ID-04` 资料完整度、`IdentityAvailability`、`DESTROYED`、`IdentityIntent`、`OperationJournal` 各自表达，不合并成单一 `status` 或本地权威记录。
- 同一 `operationId` 的意图、Journal 和页面状态必须指向同一份记录；页面显示、Journal 记录和后端回执不得分叉。
- 本地缓存与后端回读必须带 source、observedAt；旧缓存不得覆盖已核实的较新事实，stale 数据必须显示或重新查询。
- 账户切换按 `sessionEpoch`、`accountRef` 隔离数据；旧 Draft 和未提交意图不得作为新账户数据展示；已提交 Journal 保留原账户。
- 本地写入或同步后必须回读核对；未完成回读不得显示 Published 或业务成功。
- 多笔子操作按 `operationId` 独立保存，不能把部分成功合并成整体成功或整体失败。
- `ProfileDraft` 是编辑态，不与公开 Profile 投影共用一份数据；保存后以回读结果更新。
- 删除、失效和未知保留来源与时点，不把未知当空值或不存在。
- 身份可用性与链上证据分层保存：停用不覆盖 `Q-ID-01` 证据或时间，启用不伪造停用期间的事实；可用性缓存必须带 `observedAt`，每次操作前重读，不得离线放行。
- 销毁结论只能来自可重放的销毁证据；本地缓存或停用记录不得把身份升级为 `DESTROYED`，销毁后也不得因启用、重新加载或旧页面恢复操作入口。后端因 reorg 或证据修订退出 `DESTROYED` 时，前端必须按新回读更新，不保留旧销毁结论。
- 作者、关系端点与资产归属只消费后端 `IdentityAttribution` 结果；未归属、未知或冲突时显示待核实，不用签名地址、付款地址、owner 或自报 `bapId` 补齐作者。协议显式 identityKey/BAP ID 字段与签名归属不一致时按冲突展示，不选择其中一方。

## 9. 验收与待确认

### 9.1 验收映射

| 场景 | 应有结果 | 验证责任 | 状态 |
| --- | --- | --- | --- |
| Wallet 拒绝或关闭授权 | 未提交意图显示 Cancelled，Draft 保留 | Frontend Identity | 应有验证 |
| 账户切换时存在未提交意图 | 未提交意图失效，已提交 Journal 保留原账户 | Frontend Identity / Wallet Adapter | 应有验证 |
| 账户切换时执行结果未知 | 保留原 reference/TxID，按原账户查询恢复 | Frontend Identity / Wallet Adapter | 应有验证 |
| 重复点击发布 | 同一 operationId 只产生一次 Wallet 调用 | Frontend Identity | 应有验证 |
| 丢回执或超时 | 进入 OUTCOME_UNKNOWN，不自动重发 | Frontend Identity / Wallet Adapter | 应有验证 |
| HTTP 成功但公共回读未完成 | 不显示 Published，只显示处理中/未知 | Frontend Identity / Backend Identity | 应有验证 |
| Journal 恢复 | 启动后能定位原操作与原账户 | Frontend Identity | 应有验证 |
| 同一 operationId 的意图、Journal 与页面状态 | 指向同一记录，不出现分叉 | Frontend Identity | 应有验证 |
| 本地缓存与后端回读 | 带 source/observedAt；旧缓存不覆盖已核实新事实，stale 可见 | Frontend Identity / Backend Identity | 应有验证 |
| 账户切换后的本地数据 | 旧 Draft/未提交意图隔离；已提交 Journal 保留原账户 | Frontend Identity / Wallet Adapter | 应有验证 |
| ProfileDraft 与公开 Profile | 编辑态不当作公开事实；保存后以回读更新 | Frontend Identity | 应有验证 |
| 多笔子操作 | 每笔独立 operationId/记录，部分成功不合并为整体 | Frontend Identity | 应有验证 |
| 身份已停用 | 操作被拒绝、不调用 Wallet，页面展示不可用与生效时点，Draft 保留 | Frontend Identity / Backend Identity | 应有验证 |
| 可用性读取失败 | 拒绝操作并可重试，显示“可用性未知”，不放行为可用 | Frontend Identity | 应有验证 |
| 启用后 | 重新读取可用性后恢复入口，显示原 BAP ID 与既有事实 | Frontend Identity / Backend Identity | 应有验证 |
| 可用性缓存 | 带 observedAt 且不被旧缓存放行；停用不覆盖链上证据 | Frontend Identity | 应有验证 |
| 已验证销毁 | 展示 DESTROYED 与证据，拒绝操作，不提供恢复 | Frontend Identity / Backend Identity | 应有验证 |
| 销毁未验证或索引缺失 | 保持 ACTIVE/UNKNOWN，不显示已销毁 | Frontend Identity / Backend Identity | 应有验证 |
| 已销毁身份存在停用记录 | 展示销毁而非停用；启用不恢复功能 | Frontend Identity | 应有验证 |
| 内容或关系归属未通过 | 显示作者/端点未归属或待核实，不显示地址替代 | Frontend Identity / Backend Identity | 应有验证 |

BDD：[Identity](../../contracts/acceptance/identity.feature)、[支撑域](../../contracts/acceptance/supporting.feature)。

### 9.2 待确认

| 编号 | 事项 | 拥有方 | 关闭证据 |
| --- | --- | --- | --- |
| OQ-FE-01 | 当前 Wallet Action 不返回 actionId/reference，跨会话恢复未实现 | Frontend Wallet Adapter | 固定版本 Action 的实际返回材料，或补持久关联适配 |
| OQ-FE-02 | operationId 与 Wallet 记录的关联方式未定 | Frontend Identity / Wallet Adapter | 实际调用样例与恢复测试 |
| OQ-FE-03 | Profile 多笔交易的恢复顺序与部分成功展示未验证 | Frontend Identity | 多笔 fixtures 与账户切换测试 |
| OQ-FE-04 | 停用状态的用户可见说明、申诉引导与维护通知渠道未定 | Frontend Identity / 平台维护 | 文案与流程评审、可用性状态样例 |
| OQ-FE-05 | 销毁状态的公开文案、历史内容展示与作者标记未定；参考实现无销毁 Action | Frontend Identity / BAP 验证器 | 文案评审、销毁交易样例与真实回读 |

## 10. 依据

- [核心认知](../../核心认知.md)
- [Identity 跨端领域契约](领域设计-Identity-v0.4.0-20261117-175100.md)
- [上下文映射](../上下文映射-v0.4.0-20261117-175100.md)
- [支撑域](../supporting/README.md)
- [前端实现设计](../../frontend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)
