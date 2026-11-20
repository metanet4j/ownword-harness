# Identity 前端领域设计（OwnWord v0.4.0）

> 状态：needs-review。本文是 **Frontend Identity** 限界上下文的领域设计，负责用户意图、会话、Review、执行跟踪与恢复；产品事实引用[核心认知](../../核心认知.md)，跨端契约见[Identity 跨端领域契约](领域设计-Identity-v0.4.0-20261117-175100.md)，实现映射见[前端实现设计](../../frontend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)。本文不定义链上事实、公共投影或后端验签。

## 1. 目的与边界

Frontend Identity 把用户的身份操作意图转成 Wallet 可授权的动作，冻结 Review 快照，保存执行与恢复日志，并把 Wallet 和 Backend 的结果组合成用户可见状态。它不拥有链上事实，也不判断身份是否已在公共网络发布。

### 1.1 支撑的产品目标

- [F-ID-01~04](../../核心认知.md#61-mvp)：本人身份解析、发布、资料更新与密钥轮换的前端编排。
- [F-ID-05](../../核心认知.md#61-mvp)：消费后端公共查询结果，形成本人和访客可见的身份视图。
- 用户能力：连接 Wallet、确认操作、取消、账户切换、结果未知时恢复原操作。

### 1.2 不追求

- 不构造、签名或广播交易；交易执行统一由 Wallet 上下文完成。
- 不验签、不解析链上交易、不判断公共存在性；这些属于 Backend Identity、Transaction 和 Chain Query。
- 不维护钱包密钥生命周期、Profile 公开投影或身份权威记录。
- 不把 HTTP 成功、钱包回执或本地日志当作公开身份已发布。

### 1.3 与 Backend Identity 的分工

| 问题 | Frontend Identity | Backend Identity |
| --- | --- | --- |
| 用户此刻要做什么 | 意图、Review、确认 | 不处理 |
| 操作是否可执行 | 会话、权限、账户上下文 | 不处理 |
| 执行到哪一步 | 钱包回执、日志、恢复 | 接收已签原交易并同步 |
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
| `IdentityIntent`、`ReviewSnapshot`、`OperationJournal`、`ProfileDraft` | 本文 §3，属于前端上下文本地对象 |

禁用词：不在前端领域使用 `Verified Identity` 表示钱包连接成功；不把 Wallet Connection 称为登录账号；不把本地日志称为 Published。

## 3. 结构

### 3.1 聚合与流程模型

Frontend Identity 以**会话**和**操作意图**为聚合边界，不把 Profile、Artifact 或公开身份放进同一个聚合。

```text
Frontend Identity
├── IdentitySession（聚合根）
│   ├── sessionEpoch
│   ├── accountRef / network
│   └── WalletIdentityState（Q-ID-02 引用）
├── IdentityIntent（聚合根）
│   ├── operationId
│   ├── intentType：PUBLISH_IDENTITY | UPDATE_PROFILE | ROTATE_KEY
│   ├── ReviewSnapshot
│   ├── OperationJournal
│   └── IntentStatus
└── ProfileDraft（编辑态，不进入公开模型）
```

`IdentitySession` 保护当前账户、网络和会话代次；账户切换提升 `sessionEpoch`，未提交意图失效。`IdentityIntent` 保护一次用户操作的冻结输入、Review、执行引用和恢复材料；同一 `operationId` 只对应一笔原执行。`ProfileDraft` 只是编辑态，不能直接覆盖公开 Profile。

### 3.2 上下文本地对象

以下对象只在本上下文成立，不属于核心认知的产品实体：

| 编号 | 对象 | 类型 | 责任 |
| --- | --- | --- | --- |
| D-FE-01 | IdentitySession | 聚合根 | 当前 Wallet 会话、账户、网络和会话代次 |
| D-FE-02 | IdentityIntent | 聚合根 | 一次身份操作的冻结意图、Review 引用、执行与恢复状态 |
| D-FE-03 | ReviewSnapshot | 值对象 | 冻结的操作 BapId、scope、账户、业务字段、目标与执行路径 |
| D-FE-04 | OperationJournal | 持久化实体 | 保存 operationId、flowId、钱包引用、TxID/rawTx、同步与恢复证据 |
| D-FE-05 | ProfileDraft | 编辑态值对象 | 用户正在编辑的资料字段；验证后才能进入 Review |

对象名称和字段是实现建议，不要求与 TypeScript 类型逐个同名；核心产品实体仍使用核心认知编号。

## 4. 功能

### 4.1 用例编排

| 用例 | 触发方 | 编排 | 成功结果 | 失败分支 |
| --- | --- | --- | --- | --- |
| F-ID-01 ResolveMyIdentity | Wallet 连接/账户切换 | 读取 Q-ID-02，并行请求后端公共查询，组合资料完整度 | 本人视图、公共结果和缺失原因分别可见 | 钱包失败、公共 UNKNOWN、scope 不符 |
| F-ID-02 PublishIdentity | 用户发布 | 生成 IdentityIntent → ReviewSnapshot → Wallet Action → 保存 Journal → 同步/回读 | 执行已知、业务结果可见、Proof 入口可用 | 拒绝、取消、结果未知、回执丢失 |
| F-ID-03 UpdateBapProfile | 用户保存资料 | ProfileDraft 校验 → Profile Mapper → Review → Wallet → Journal → 回读 | 资料更新结果和公开回读分别表达 | 字段不合法、钱包拒绝、多笔部分完成 |
| F-ID-04 RotateIdentityKey | 用户轮换 | 读取当前身份与能力 → Review → Wallet 轮换 → 跟踪原执行 → 后端验证 | BAP ID 不变，历史路径可验证 | 钱包拒绝、结果未知、历史不足 |
| F-ID-05 GetPublicIdentity | 本人或访客查看 | 请求后端公共查询，映射为页面视图 | 返回带来源/覆盖/时点的公开结果 | 404、超时、覆盖不足、来源冲突 |
| SwitchAccount | Wallet 事件 | 提升 sessionEpoch，作废未提交意图，重读身份 | 新账户视图 | 旧授权失效，已提交交易保留原归属 |
| ResumeOperation | 启动/账户恢复 | 读取 Journal，按原 reference/TxID 恢复 | 原操作结果已知或保持未知 | 没有恢复材料时不得重建交易 |

### 4.2 失败分支

每次操作必须区分三类结果：

- **拒绝**：用户或规则不允许，不产生提交；保留 Draft/编辑态。
- **取消**：用户关闭 Wallet 或明确中止；可在确认未提交时显示 Cancelled。
- **结果未知**：超时、丢回执、Adapter 无法确认；先按原 reference/TxID 恢复，不自动创建另一笔交易。

前端不得把 HTTP 200、钱包返回 TxID 或本地 Journal 写入当作公开身份已发布；公共结果仍由 Backend Identity 回读。

## 5. 关系

### 5.1 上下文与端口

| 关系 | 方向 | 协作 |
| --- | --- | --- |
| Wallet | 上游 | 会话、授权、签名、执行、恢复；前端唯一交易执行入口 |
| Backend Identity | 下游只读 | 公共 Identity/Profile/Proof、来源与覆盖 |
| Artifact | 下游只读 | 当前有效关联摘要，用于身份页展示；不写 Binding |
| Contracts | 契约 | 请求/响应形状、错误码、BDD 场景 |

| 端口 | 用途与失败语义 |
| --- | --- |
| `WalletIdentityPort` | 读取本人 BapId、钱包发布记录、Profile 与轮换能力；不持有私钥 |
| `WalletExecutionPort` | 委托 Wallet Action 或两阶段执行，恢复原 reference/TxID；结果未知不重建 |
| `BackendIdentityReadPort` | 查询公共身份、Profile、Proof、覆盖；404/超时不等于未发布 |
| `OperationJournalPort` | 保存/恢复 operationId、意图、执行引用、TxID/rawTx 与同步状态 |

钱包能力的实际调用顺序和材料限制见[支撑域](../supporting/README.md)；跨端 API 形状见 [Contracts](../../contracts/README.md)。

### 5.2 前端与后端的数据所有权

前端拥有会话、意图、Review、Journal 和编辑态；后端拥有原交易证据、验签结果、公开投影和 Proof。前端可以缓存后端读取结果，但缓存不能升级为权威事实；后端不接收前端的 UI 状态或 Draft。

## 6. 属性

以下只是本地逻辑字段，具体 DTO、TypeScript 类型和持久化结构归实现设计；共享实体属性引用核心认知，不在此重写。

| 对象 | 字段 | 约束 |
| --- | --- | --- |
| IdentitySession | `sessionEpoch`、`accountRef`、`network`、`walletIdentityState` | 当前会话必填；账户切换递增；不保存私钥 |
| IdentityIntent | `operationId`、`intentType`、`reviewSnapshot`、`journalRef`、`status` | operationId 唯一；一次操作一个主意图；多笔子操作独立 operationId |
| ReviewSnapshot | `operationBapId`、`scope`、`accountRef`、业务字段、目标、执行路径 | 确认后冻结；字段或目标改变必须重新 Review |
| OperationJournal | `operationId`、`flowId`、`walletReference`、`txid?`、`rawTx?`、`syncState`、`attempts`、`lastObservedAt` | 只保存实际取得的材料；缺失表达 UNKNOWN，不制造 TxID/引用 |
| ProfileDraft | `name`、`description`、`image`、`type`、脏字段 | 编辑态；按核心认知 PR-A02~A05 校验，不能直接写公开 Profile |

共享字段 `bapId`、`type`、`status`、`publishTxid`、`createdAt` 以及 Profile 字段约束以核心认知为准；前端只做映射和展示，不定义第二套字段约束。

## 7. 状态

### 7.1 意图状态

```plantuml
@startuml
[*] --> EDITING
EDITING --> REVIEWED : 用户确认冻结
REVIEWED --> AWAITING_WALLET : 请求 Wallet 授权
AWAITING_WALLET --> EXECUTING : Wallet 开始执行
AWAITING_WALLET --> CANCELLED : 明确拒绝且未提交
EXECUTING --> OUTCOME_KNOWN : 取得可确认结果
EXECUTING --> OUTCOME_UNKNOWN : 超时、丢回执或无法确认
OUTCOME_UNKNOWN --> OUTCOME_KNOWN : 按原 reference/TxID 恢复
OUTCOME_UNKNOWN --> FAILED : 核实明确失败
REVIEWED --> CANCELLED : 用户取消且未提交
@enduml
```

`OUTCOME_UNKNOWN` 不能直接转 `FAILED`，也不能触发第二笔交易。账户切换使 `EDITING`、`REVIEWED`、`AWAITING_WALLET` 失效；已经提交的意图保留原账户归属。钱包执行和提交的详细阶段由[支撑域](../supporting/README.md)定义，本节只到意图业务阶段。

### 7.2 会话与操作的关系

`IdentitySession` 负责会话代次；`IdentityIntent` 负责单次操作。会话切换不是意图状态，不能把旧意图改成新账户的意图。Profile 编辑态与会话绑定，切换账户后丢弃或隔离旧 Draft。

### 7.3 领域事件

EV-ID-01~03 是前端上下文内部领域事件，契约在此定义；EV-ID-04~08 是跨上下文集成事件，契约见[核心认知 §7.11](../../核心认知.md#711-identity-相关集成事件)。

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
- 失败必须说明发生了什么、影响什么、下一步做什么；未知与拒绝、取消分开表达。

## 9. 验收与待确认

- BDD：[Identity](../../contracts/acceptance/identity.feature)、[支撑域](../../contracts/acceptance/supporting.feature)。
- 前端验证重点：账户切换、取消、重复点击、响应丢失、HTTP 200 但业务未成功、Wallet 拒绝、Journal 恢复。
- 未关闭项：Wallet Action 是否返回可持久恢复的 reference；operationId 与 Wallet 记录的关联方式；Profile 多笔交易的恢复顺序。实现前以实际 Wallet/SDK 和 fixtures 验证。

## 10. 依据

- [核心认知](../../核心认知.md)
- [Identity 跨端领域契约](领域设计-Identity-v0.4.0-20261117-175100.md)
- [上下文映射](../上下文映射-v0.4.0-20261117-175100.md)
- [支撑域](../supporting/README.md)
- [前端实现设计](../../frontend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)
