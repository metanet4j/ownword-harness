# Identity 领域设计（OwnWord v0.4.0）

> 口径变更：后端本地同步记录已按 2026-12-01 决策删除；本文的“回执/操作结构”只描述领域与前端恢复语义，不再要求后端保存同步记录。实现以[简化设计](实现设计-Identity-单一模式与简化存储-v0.5.0-20261201-124500.md)为准。

> 状态：needs-review。本文是 `SD-01` Identity 的唯一领域设计，合并原跨端契约、客户端领域设计与服务侧领域设计；一个子域一个模型，运行位置用「承载方」表达，不按执行端分节。
> 定位：术语、产品实体/属性、关系、业务状态、事件契约与不变量由[核心认知 · Identity](核心认知-Identity.md)和[核心认知 · 共有](../核心认知-共有.md)定义，两文件保留原 `§a.b` 编号；本文只回答为什么这样、谁来编排、失败怎么办、范围到哪，不复制定义表。
> 合并说明：`F-ID`、`E-ID`、`V-ID`、`Q-ID`、`ID-nn`、`EV-ID`、`REL-ID` 与端口名沿用既有编号；本地对象统一为 `D-ID-NN`，待确认统一为 `OQ-ID-NN`，原编号在文末「编号迁移」逐条对应，无条目丢失。三份文档重复处只保留一处；冲突处以核心认知为准并注明依据，`§5.1.2` 已按领域登记单一 Identity 上下文，本文与其一致。
> 运行与仓库：运行位置、部署与代码仓库安排见[职责结构](../../职责结构.md)，本文不展开。

## 一、目的

### 1.1 职责依据（SD-01 与核心认知目标）

| 项 | 内容 |
| --- | --- |
| 子域编号与类型 | [§5.1.1](../核心认知-共有.md#511-子域类型) `SD-01` Identity，核心域 |
| 模块职责 | [§5.1](../核心认知-共有.md#51-模块) Identity 行：身份生命周期、Profile、BAP ID、全部链上业务数据的身份归属判定，以及当前有效数字 ID 的引用 |
| 支撑能力责任 | [§5.4](../核心认知-共有.md#54-支撑能力与产品领域的责任)：本人身份、密钥与签名委托 Wallet；链上事实经 Transaction 与 Chain Query 观测；OwnWord 负责 Review 冻结、恢复材料、结果校验与归属判定 |
| 权威来源 | Bitcoin、公共 BAP 与平台可用性记录（[§5.1.2](../核心认知-共有.md#512-限界上下文)）；本人钱包身份与能力经 Wallet 观测，本域不自行查询节点 |
| 投入深度 | 深模型：归属判定、签名时路径、销毁与可用性边界按核心认知 §7、§9 完整表达，不做“够用即可”的简化 |
| 分类依据 | 去掉本域，[§3](../核心认知-共有.md#3-目标) 第 2、4、5、10 项能力消失，Content、Artifact、Relationship 也没有可消费的作者归属 |
| 上下文登记 | [§5.1.2](../核心认知-共有.md#512-限界上下文) 已按领域登记单一 Identity 上下文；本文与其一致，运行位置由承载方表达，不另立模型 |

### 1.2 支撑的产品目标

本域支撑 [§3](../核心认知-共有.md#3-目标) 的身份相关能力，并为其他域提供作者归属。逐条对应如下，功能定义见[§6.1](核心认知-Identity.md#61-mvp)：

- `F-ID-01` ResolveMyIdentity：连接后分别得到钱包观测（`Q-ID-02`）、公共结果（`Q-ID-01`）与资料完整度（`V-ID-04`），不合并为单一状态。
- `F-ID-02` PublishIdentity：经 Review 与钱包授权请求已有发布能力，跟踪原执行并独立回读；不新增 OwnWord 初始化许可协议。
- `F-ID-03` UpdateBapProfile：校验并更新资料，新声明生效后更新公共投影；组合首次身份与资料时逐笔跟踪。
- `F-ID-04` RotateIdentityKey：钱包执行轮换，验证稳定 BAP ID 与有效历史；不自行管理钱包密钥序号。
- `F-ID-05` GetPublicIdentity：按完整 BAP ID 返回 Identity、Profile、Proof 与来源覆盖，供本人视图与公开读取消费。
- `F-ID-06` ManageIdentityAvailability：平台按完整 BAP ID 停用或启用，只追加记录并执行门禁，不改变链上事实。
- `ID-15`：为每条进入业务模型的链上数据输出唯一归属结论（`V-ID-06`），其他域只消费。
- `ID-14`：验证 root 签名销毁交易与链序，派生 `DESTROYED` 终态；本域不发起销毁。

去掉本域会消失的用户能力是：证明某条链上记录属于某个身份、独立验证历史签名、按 BAP ID 得到可验证的公开身份（[§3](../核心认知-共有.md#3-目标) 第 2、4、5、10 项）。

### 1.3 明确不追求

- 不构造、签名或广播交易；Wallet 是唯一执行入口，本域不持有 Private Key、Seed Phrase 或 WIF，也不请求用户输入。
- 不接收原交易，不做形状与 TxID 校验、同步幂等或原始证据持久化（Transaction）；不自行查询节点，不判定主链归属与确认数（Chain Query）。
- 不维护 Artifact 的编号、Origin、ownership 或 Binding，也不判断 Binding 是否有效。
- 不维护钱包密钥生命周期与授权；不把钱包连接称为登录账号，也不用 `Verified Identity` 表示签名为该身份。
- 不实现后台管理功能、运营账号体系、登录、角色管理或申诉流程；本期可用性只经受控数据维护追加记录，无管理接口。
- 不发起销毁，不判定维护决策是否合理，不对外宣称协议级撤销或链上事实变化。
- 不用停用删除已存证据、改写 `IdentityStatus` 或 `IdentityResolution`，也不伪造 404、未发布与空列表。
- 不因索引器缺少销毁支持、地址 `0` 解析失败、`REVOKE` 交易或本地停用记录推断 `DESTROYED`。
- 不为无身份签名、验签失败或历史不足的数据伪造作者，也不用付款地址、owner、creator、Binding 或自报 `bapId` 推断归属。
- 不把 HTTP 成功、钱包回执或本地 Journal 写入当作公开身份已发布；公共结果必须回读。
- 不写页面结构、组件、Token 与文案细节（PRD、原型、实现设计）；不定义接口形状、错误码与传输字段（Contracts）。

### 1.4 与相邻领域的边界（Wallet、Transaction、Chain Query、Content、Artifact、Relationship、Explorer）

| 相邻领域 | 归它（不归本域） | 本域提供或消费 | 交叉点与翻译位置 |
| --- | --- | --- | --- |
| Wallet | 会话、账户上下文、权限、密钥派生、签名与执行、广播 | 意图、Review、执行引用、恢复材料、归属与门禁结论 | `WalletIdentityPort`、`WalletExecutionPort`；Wallet Adapter 归一化错误与结果未知，不复制钱包状态机 |
| Transaction | 接收已签原交易、形状与 TxID 校验、幂等、原始证据、提交回执 | 证据引用、验签结论、归属、投影、门禁结论 | `TransactionEvidenceReader`、`SignedTransactionSyncPort`；本域不重复接收 |
| Chain Query | 原交易、主链归属、确认数、reorg、Ordinal 观测 | 覆盖判定、签名时路径、销毁终态的判定输入 | `ChainObservationReader`；参数变化不改投影键 |
| Content | 草稿、发布、Revision、内容规则；消费归属 | `V-ID-06` 归属结论、`EV-ID-09`、`EV-ID-10` | `IdentityAttributionReader`、`IdentityAvailabilityReader`、`IdentityDestructionReader` |
| Artifact | Inscription 编号、Origin、ownership、Binding 与转移 | 当前有效 Binding 摘要；销毁身份的 Binding 复核由 Artifact 执行 | `BindingQueryPort`、`IdentityAttributionReader`；只读，不写 Binding |
| Relationship | Follow/Friend 规则、关系派生与人数 | 关系端点的 BAP ID 归属与可用性 | 归属与可用性端口，关系规则留在对方 |
| Explorer | 标识查找入口、公开主页读取组合 | 公共解析、Proof、来源覆盖、可用性与销毁表达 | `GetPublicIdentity`；读模型组合方式见[子域清单](../子域清单.md) §4 |
| Contracts | API 形状、错误码、事件 schema、BDD 场景 | 领域语义、幂等键、失败分类 | 契约以 Contracts 为准，本文不改写 |

以上是协作面划分，不改变各领域自己的模型。同一对端在不同协作面上可以既是上游又是下游：Transaction 提供原交易证据，同时消费可用性与销毁门禁。

## 二、结构

### 2.1 结构清单（本域无可写聚合；证据引用、可重建投影、只追加可用性记录）

合并后本域不再有执行端模型之分，也**没有可写聚合**。链上事实的写侧权威在 Wallet（签名与执行）、Transaction（原交易、幂等与回执）与 Chain Query（链上观测）；本域只有三类业务结构（证据引用、可重建投影、只追加可用性记录）和一组操作结构（会话、意图、Review、Journal、Draft）。

合并前客户端文档把会话与意图列为聚合根；合并后二者降为**操作结构**（不承载业务事实、不产生业务写权），证据、投影与可用性记录才是本域的结构对象。这是按「一个领域一个模型」与「无可写聚合」作的调整，业务规则与不变量不变；原编号对应关系见文末迁移表。

| 结构 | 标识 | 成员与内容 | 存在理由 | 核心引用 |
| --- | --- | --- | --- | --- |
| 操作结构（无业务写权） | `IdentitySession`、`IdentityIntent`（`D-ID-01`、`D-ID-02`），成员含 `ReviewSnapshot`、`OperationJournal`、`ProfileDraft` | 会话代次、账户与网络；一次操作的冻结输入、执行引用与恢复材料 | 用户意图必须先于 Wallet 授权被冻结并可恢复，且不能因账户切换串号 | [§6.3](../核心认知-共有.md#63-统一高影响操作流)、[§9.2.4](核心认知-Identity.md#924-本人操作与结果边界) |
| 身份可用性记录（唯一可写） | `IdentityAvailabilityRecord`（`D-ID-16`），按 `network+scope+bapId` 形成序列 | 无内部实体；只追加记录 | 平台维护决定必须留不可变审计，且不能由链上证据重建 | [§7.2 `ID-A09`](核心认知-Identity.md#72-bapidentity)、[§9.2.5](核心认知-Identity.md#925-身份可用性)、`ID-13` |
| 身份、资料与密钥历史投影（读模型） | `IdentityProjection`、`ProfileProjection`、`IdentityKeyHistoryProjection`（`D-ID-10`~`D-ID-12`），按 `network+scope+bapId` 定位 | 无内部实体 | 可丢弃并从证据引用重建的公共读取结果 | [§7.10 `Q-ID-01`](核心认知-Identity.md#710-identity-证明与查询模型)、[§9.2](核心认知-Identity.md#92-identity) |
| 证据引用（只读） | `AttributionEvidence`、`IdentityDestructionProof`（`D-ID-08`、`D-ID-19`） | 无内部实体 | 保存对 Transaction 证据与 Chain Query 观测的引用，不复制原交易正文 | [§7.10 `V-ID-03`/`V-ID-05`](核心认知-Identity.md#710-identity-证明与查询模型) |
| 归属结果（派生） | `IdentityAttribution`（`D-ID-20`） | 无内部实体 | 按 `V-ID-06` 只输出一个归属结论，供其他域消费 | [§6.6](核心认知-Identity.md#66-全部链上业务数据的身份归属)、[§7.10 `V-ID-06`](核心认知-Identity.md#710-identity-证明与查询模型) |

**聚合边界说明：**

- 本域没有可写聚合：证据引用只登记、投影可重建、可用性记录只追加；不存在“身份聚合”持有链上事实。
- 操作结构（会话与意图）保护会话代次与单次操作的一致性，是操作状态载体，不是业务事实聚合；账户切换时它失效，而业务证据不动。
- `IdentityAvailabilityRecord` 不来自链上、不能由链上证据推导、不参与 BAP ID 不变性，只记录平台维护决定与审计。
- 投影可丢弃重建；重建不得清除可用性记录。公共读取在组合视图时应用可用性，不把状态写入 `IdentityProjection`，避免重建时丢失或伪造停用。
- `DESTROYED` 是链上事实，从 `V-ID-05` 与链序派生，只读、可重放，不写入本地控制记录；销毁优先于停用，且不因启用记录恢复。

### 2.2 领域对象与本地对象（编号、类别、职责、承载方、事实源；含 D-ID 编号）

产品实体与查询结果使用核心认知编号，本文只补本域角色；本地对象用 `D-ID-NN`。承载方列取 `Wallet`、`OwnWord`、`Indexer`，`→` 表示权威在左、本域只保存视图；本域没有 `Indexer` 承载的对象，Indexer 只作为观测来源出现在事实源列。

| 编号 | 对象 | 类别 | 本域角色 | 承载方 | 事实源 | 核心引用 |
| --- | --- | --- | --- | --- | --- | --- |
| `E-ID-01` | `BapIdentity` | 实体 | 钱包管理本人身份，本域只保存可重建视图 | `Wallet` → `OwnWord` | Wallet 与 Bitcoin | [§7.2](核心认知-Identity.md#72-bapidentity) |
| `E-ID-02` | `BapProfile` | 实体 | 当前有效资料投影，本域派生并回读 | `OwnWord` | Bitcoin | [§7.3](核心认知-Identity.md#73-bapprofile) |
| `V-ID-01` | `BapId` | 值对象 | 全域唯一定位键，不产生第二份身份 | `Wallet` → `OwnWord` | Wallet 与公共解析 | [§7.2](核心认知-Identity.md#72-bapidentity) |
| `V-ID-02` | `IdentityKeyHistory` | 值对象（证据视图） | 签名时路径核验的输入 | `OwnWord` | Bitcoin、Indexer | [§7.10](核心认知-Identity.md#710-identity-证明与查询模型) |
| `V-ID-03` | `IdentitySignatureProof` | 值对象（证据） | 验签与归属的证据单元 | `OwnWord` | Transaction 与验证器 | [§7.10](核心认知-Identity.md#710-identity-证明与查询模型) |
| `V-ID-04` | `ProfileCompleteness` | 派生值 | 资料完整度，不存为身份生命周期 | `OwnWord` | 已读资料与 `PR-A02`/`PR-A05` | [§9.2.3](核心认知-Identity.md#923-资料完整度) |
| `V-ID-05` | `IdentityDestructionProof` | 值对象（证据） | 销毁终态的唯一依据 | `OwnWord` | Bitcoin | [§7.10](核心认知-Identity.md#710-identity-证明与查询模型) |
| `V-ID-06` | `IdentityAttribution` | 值对象（归属结果） | 对外唯一的归属结论 | `OwnWord` | Bitcoin 与签名时路径 | [§6.6](核心认知-Identity.md#66-全部链上业务数据的身份归属) |
| `Q-ID-01` | `IdentityResolution` | 查询结果 | 公共查询结论，不加入业务生命周期 | `OwnWord` | Bitcoin 与公共 BAP | [§9.2.2](核心认知-Identity.md#922-公共身份查询) |
| `Q-ID-02` | `WalletIdentityState` | 查询结果 | 钱包观测，不证明公共已发布 | `Wallet` | Wallet | [§7.10](核心认知-Identity.md#710-identity-证明与查询模型) |

本域本地对象共 21 个，编号与职责如下；具体字段见 §5.4。

| 编号 | 对象 | 类别 | 职责 | 承载方 | 事实源 |
| --- | --- | --- | --- | --- | --- |
| `D-ID-01` | `IdentitySession` | 操作结构 | 当前 Wallet 会话、账户、网络与会话代次 | `OwnWord` | Wallet |
| `D-ID-02` | `IdentityIntent` | 操作结构 | 一次身份操作的冻结意图、Review 引用、执行与恢复状态 | `OwnWord` | 用户意图与 Wallet 结果引用 |
| `D-ID-03` | `ReviewSnapshot` | 值对象 | 冻结的操作 BapId、scope、账户、业务字段、目标与执行路径 | `OwnWord` | 意图与检查时点读取结果 |
| `D-ID-04` | `OperationJournal` | 持久化实体 | operationId、flowId、钱包引用、TxID/rawTx、同步与恢复证据 | `OwnWord` | Wallet 回执与同步结果 |
| `D-ID-05` | `ProfileDraft` | 编辑态值对象 | 用户正在编辑的资料字段，验证后才能进入 Review | `OwnWord` | 用户输入 |
| `D-ID-06` | `AvailabilityView` | 只读视图 | 可用性状态、生效时点、观测时点与通用说明 | `OwnWord` | 可用性记录（`D-ID-16`） |
| `D-ID-07` | `DestructionView` | 只读视图 | `DESTROYED`、销毁 TxID、root 校验与观测时点 | `OwnWord` | `V-ID-05`（`D-ID-19`） |
| `D-ID-08` | `AttributionEvidence` | 证据引用 | network/scope/txid、operationId、Proof 引用、观测引用；不保存原交易正文 | `OwnWord` | Transaction、Chain Query |
| `D-ID-09` | `SignatureAttribution` | 验证结果值对象 | 签名者、覆盖与签名时有效路径；不重定义 Proof | `OwnWord` | `V-ID-03`、[§6.4](核心认知-Identity.md#64-全部链上交易的身份归属) |
| `D-ID-10` | `IdentityProjection` | 读模型 | 公共身份、`IdentityResolution`、Proof 引用、覆盖率与观测时点 | `OwnWord` | 证据引用与观测 |
| `D-ID-11` | `ProfileProjection` | 读模型 | 当前有效 Profile 的证据引用、覆盖率与观测时点 | `OwnWord` | 资料声明证据 |
| `D-ID-12` | `IdentityKeyHistoryProjection` | 读模型 | 按 BAP ID 与有效链序的可验证签名路径历史 | `OwnWord` | `V-ID-02` |
| `D-ID-13` | `SigningPathAt` | 领域服务 | 按签名时链序返回有效路径，或 `UNKNOWN`/`CONFLICT` | `OwnWord` | `V-ID-02` 与链序 |
| `D-ID-14` | `IdentitySigningPath` | 值对象 | rootPath/currentPath/previousPath、生效链序、证据引用与来源 | `OwnWord` | 轮换与初始声明证据 |
| `D-ID-15` | `IdentityAttributionPolicy` | 领域服务 | 判定签名覆盖、身份属性、历史路径与归属可信度 | `OwnWord` | `V-ID-03`、`V-ID-06` |
| `D-ID-16` | `IdentityAvailabilityRecord` | 本地控制记录（只追加） | network/scope/bapId、变更后状态、操作方、原因、生效时点与记录引用 | `OwnWord` | 平台维护决定 |
| `D-ID-17` | `IdentityAvailabilityPolicy` | 领域服务 | 停用或启用是否生效、重复变更幂等、未知时写入口 fail-closed | `OwnWord` | 可用性记录序列 |
| `D-ID-18` | `IdentityDestructionPolicy` | 领域服务 | 销毁交易、root 归属、签名、链序与覆盖是否足以得出 `DESTROYED` | `OwnWord` | `V-ID-05` 候选证据 |
| `D-ID-19` | `IdentityDestructionProof` | 证据引用（只读） | 销毁交易、root 地址、链序裁决与观测 | `OwnWord` | Bitcoin |
| `D-ID-20` | `IdentityAttribution` | 只读结果 | dataRef、归属结果、bapId/signer、覆盖、签名时路径与观测 | `OwnWord` | 签名与路径证据 |
| `D-ID-21` | `IdentityAvailabilityView` | 只读组合视图 | 可用性的对外表达：状态、生效时点与记录引用 | `OwnWord` | 可用性记录序列 |

对象名称与字段是实现建议，不要求与 Java、TypeScript 或持久化结构同名；共享产品实体仍使用核心认知编号，不另立同名实体表。

### 2.3 稳定内核与可变策略

| 部分 | 稳定性 | 处理方式 |
| --- | --- | --- |
| 归属判定规则、签名时路径、投影键 | 稳定 | 留在 `D-ID-13`、`D-ID-15` 与投影模型内 |
| 会话代次、`operationId` 唯一性、Review 冻结 | 稳定 | 留在操作结构（`D-ID-01`~`D-ID-04`） |
| 公共覆盖门槛、来源与验证器版本 | 待确认（`OQ-ID-06`、`OQ-ID-12`） | 由观测携带，策略按参数判定；不改投影键 |
| 轮换生效链序与同块顺序 | 待确认（`OQ-ID-07`） | 由历史解析器按交易向量判决，未决保持未决 |
| 销毁判定门槛与链序裁决 | 待确认（`OQ-ID-11`） | 策略内按候选证据判决，证据不足保持未决 |
| Binding 公共验证契约与摘要 | 待确认（`OQ-ID-08`） | 只读端口，摘要未核验时组合视图降级 |
| 可用性维护操作规程 | 待确认（`OQ-ID-10`） | 记录结构固定，操作方与权限在部署侧 |
| 事件 schema 与错误码 | 待确认（`OQ-ID-13`） | 由 Contracts 定义，本文只给语义与幂等键 |
| 恢复引用与 Wallet Action 返回材料 | 待确认（`OQ-ID-01`、`OQ-ID-02`） | 恢复策略按实际材料降级，不重建交易 |

### 2.4 编号缺口

| 缺什么 | 由谁补 | 补齐前本维依据 |
| --- | --- | --- |
| 端口编号（OwnWord 未建立 `P-nn` 体系） | 核心认知维护人（若建立） | 端口按名称登记在 §4.3 与实现设计，不发明编号 |
| 新增内部领域事件编号（核心认知只定义 `EV-ID-04`~`EV-ID-10`，并把 `EV-ID-01`~`EV-ID-03` 交由本域定义） | 核心认知维护人 | 本域不扩建 `EV-ID-03` 之后的内部事件；投影修订在写事务内完成，跨边界只用集成事件 |
| `ID-A02`、`ID-A03`、`ID-A04` 签名路径字段结构已迁出核心 | 核心认知维护人确认 | [§7.2](核心认知-Identity.md#72-bapidentity) 已注明编号保留不复用；结构由 `IdentitySigningPath`（`D-ID-14`）在本域维护 |

## 三、功能

### 3.1 命令（含成功结果与失败分支：拒绝/取消/结果未知）

命令按承载方归口：`OwnWord` 承载意图、Review、执行跟踪与恢复，也承载证据登记、验签归属、投影、门禁与可用性记录；意图类与证据类命令共用同一 `operationId` 语义，不构成两个模型。Wallet 只执行，Transaction 与 Chain Query 只提供证据。

| 功能引用 | 命令 | 触发方（承载方） | 编排顺序 | 协作方 | 成功结果 | 失败分支 |
| --- | --- | --- | --- | --- | --- | --- |
| `F-ID-02` | `PublishIdentity` | 用户意图（`OwnWord`） | 门禁 → 意图与 Review 冻结 → Wallet 授权执行 → 登记 Journal → 提交同步 → 等待验签与投影 → 回读 | `WalletExecutionPort`、`IdentityAvailabilityReadPort`、`IdentityDestructionReadPort`、`SignedTransactionSyncPort`、`BackendIdentityReadPort` | 执行已知、公共结果可见、Proof 入口可用 | 拒绝：可用性、销毁或规则不允许；取消：确认未提交；未知：超时或丢回执，按原引用恢复 |
| `F-ID-03` | `UpdateBapProfile` | 用户意图（`OwnWord`） | ProfileDraft 校验 → 字段映射 → Review → Wallet 执行 → Journal → 回读 | 同上，另加 `ProfileProjection` | 资料声明结果与公开回读分别表达 | 拒绝：字段不合法；取消：钱包关闭；未知：超时；部分完成：多笔各自结论 |
| `F-ID-04` | `RotateIdentityKey` | 用户意图（`OwnWord`） | 读取当前身份与能力 → 门禁 → Review → Wallet 轮换 → 跟踪原执行 → 服务侧验证 | `WalletIdentityPort`、`WalletExecutionPort`、`RotationHistoryResolver`、`IdentityKeyHistoryProjection` | BAP ID 不变，历史路径可验证 | 拒绝：钱包拒绝或历史不足；取消；未知：保留原执行与路径引用 |
| `F-ID-06` | `DisableIdentity` | 受控数据维护（`OwnWord`，非 HTTP 管理接口） | 校验 BAP ID 与操作摘要 → 追加停用记录 → 发布 `EV-ID-09` | `IdentityAvailabilityRepository`、`DomainEventPublisher` | 停用生效，记录可追溯 | 拒绝：参数不合法、已销毁；失败：写入失败保持原状态；重复：状态不变并追加记录 |
| `F-ID-06` | `EnableIdentity` | 受控数据维护（`OwnWord`） | 追加启用记录 → 发布 `EV-ID-09` | 同上 | 恢复可用，历史保留 | 重复启用幂等；写入失败不改现状；已销毁拒绝 |
| `ID-13`、`ID-14` | `GateIdentityOperation` | 操作入口与 Review（`OwnWord`） | 读取生命周期、可用性与销毁结论 → 已销毁、停用或未知则拒绝 → 允许才生成意图与 Review | `BackendIdentityReadPort`、`IdentityAvailabilityReadPort`、`IdentityDestructionReadPort` | 允许进入下一步 | 拒绝：`DESTROYED`/`DISABLED`；未知：状态或可用性读取失败；快照过期必须重读 |
| `ID-10`、`ID-11` | `SwitchAccount` | Wallet 账户事件（`OwnWord` 响应） | 提升 `sessionEpoch` → 作废未提交意图 → 重读身份 | `WalletIdentityPort`、`OperationJournalPort` | 新账户视图 | 旧授权失效；已提交交易保留原归属；未知执行保留原账户材料 |
| `ID-11` | `ResumeOperation` | 启动、重试或账户恢复（`OwnWord`） | 读取 Journal → 按原 reference 或 TxID 恢复 → 必要时回读 | `OperationJournalPort`、`SignedTransactionSyncPort`、`BackendIdentityReadPort` | 原操作结果已知或保持未知 | 无恢复材料时不得重建交易；不得改用新账户继续 |
| — | `ConsumeVerifiedEvidence` | Transaction 证据就绪（`OwnWord`） | 读取证据引用 → 校验引用一致性 → 登记归属证据 → 标记可重放 | `TransactionEvidenceReader`、`ChainObservationReader`、`IdentityProjectionRepository` | 证据可验证、可重放 | 拒绝：引用缺失或不一致（`EVIDENCE_INCOMPLETE`）；未知：来源不可用，保留原引用 |
| `ID-15` | `AttributeChainData` | Content、Artifact、Relationship、Explorer 的数据进入业务模型时（`OwnWord`） | 取签名覆盖 → 取签名时有效路径 → 核对 identityKey 身份属性与签名一致 → 生成 `V-ID-06` | `IdentitySignatureVerifier`、`PublicBapHistoryResolver`、`IdentityAttributionReader` | `ATTRIBUTED`、`UNATTRIBUTED`、`UNKNOWN`、`CONFLICT` 之一，附证据 | 拒绝：签名缺失或无效、覆盖不符；未决：历史或来源不足；冲突：显式字段与签名不一致 |
| `F-ID-04` | `VerifyKeyRotation` | 已同步的轮换交易（`OwnWord`） | 校验旧/新路径授权 → 稳定 BAP ID → 生效链序 → 保留历史引用 | `RotationHistoryResolver`、`IdentityKeyHistoryProjection` | 轮换有效，历史保留 | 拒绝：旧路径无效；未决：链序不明；冲突：多来源互斥 |
| `F-ID-03` | `VerifyProfileDeclaration` | 已同步的资料交易（`OwnWord`） | 读取已验证证据 → 派生 Profile 更新 | `ProfileProjection`、`ChainObservationReader` | Profile 投影更新 | 未决：资料声明缺失或来源冲突；拒绝：签名无效 |
| `F-ID-01`、`F-ID-05` | `ProjectPublicIdentity` | 证据验证成功后（`OwnWord`） | 读取证据与观测 → 派生 Identity、Profile 与 Proof 投影 → 记录覆盖率与时点 | `IdentityProjectionRepository`、`ChainObservationReader` | 可查询投影 | 未决：证据不足；冲突：来源互斥；失败：写入失败保留原投影 |
| `ID-14` | `VerifyIdentityDestruction` | 已同步的销毁交易（`OwnWord`） | 解析 root 签名 `ID ... 0` → 校验 root 归属与签名 → 裁决与轮换、重组的链序 → 保留 `V-ID-05` | `IdentityDestructionResolver`、`SigningPathAt`、`DomainEventPublisher` | `DESTROYED` 或未决结论 | 拒绝：签名无效、root 不符；未决：链序冲突或覆盖不足；未知：索引不支持时保持 `ACTIVE`/`UNKNOWN` |
| — | `RebuildProjection` | 重放任务或运维（`OwnWord`） | 读取证据引用 → 重放 → 幂等写入投影 | `IdentityProjectionRepository`、`TransactionEvidenceReader` | 重建后 BAP ID 一致 | 未决：证据引用失效或来源不可用，保留旧投影并标 `STALE` |

`SyncSignedTransaction`、形状与 TxID 校验、同步幂等不属于本域，由 Transaction 完成后经 `TransactionEvidenceReader` 提供；本域不构造、签名或广播任何交易。

### 3.2 查询

| 功能引用 | 查询 | 读取来源 | 返回视图 | 未知时的表达 |
| --- | --- | --- | --- | --- |
| `F-ID-01` | `ResolveMyIdentity` | `Q-ID-02`、`Q-ID-01`、投影、资料完整度 | 本人视图：钱包观测、公共结果、资料完整度、销毁或缺失原因分别可见 | 钱包失败、公共 `UNKNOWN`、scope 不符、销毁未决分别表达，不合并 |
| `F-ID-05` | `GetPublicIdentity` | Identity、Profile、Proof 投影，可用性记录与销毁证明 | `IdentityResolution` + Profile + Proof + 可用性 + 销毁证据 | 无记录、覆盖不足、来源冲突、销毁未决分别表达；不返回 404 冒充不存在 |
| `F-ID-04`、`ID-04` | `ResolveSigningPathAt` | `IdentityKeyHistoryProjection` 与链序 | 有效签名路径 | `UNKNOWN`/`CONFLICT` 附原因，不按当前地址否定历史 |
| `F-ID-06` | `GetIdentityAvailability` | 可用性记录序列 | 状态、生效时点与记录引用 | 无记录返回 `ENABLED`；读取失败返回未知 |
| `ID-13`、`ID-14` | `CheckOperationAdmission` | 销毁结论与可用性 | 允许或拒绝，附原因码 | 已销毁、停用、未知、记录冲突均拒绝；未知时 fail-closed |

`AvailabilityView`（`D-ID-06`）与 `DestructionView`（`D-ID-07`）是上述查询在 `OwnWord` 侧的只读承载形态，不新增查询；查询结果带来源与观测时点，不缓存为权威。

### 3.3 用例编排（F-ID-01~06 端到端：门禁→Review→Wallet 授权执行→同步→验签/归属→投影→回读；明确各步证据不可互相替代）

`F-ID-01`~`F-ID-06` 共用一条端到端链路；每一段由不同承载方提供不同证据，任一段成功不能替代后续段。

```text
用户意图（OwnWord）
  → 门禁：IdentityStatus + IdentityAvailability + IdentityDestruction
  → Review 冻结（ReviewSnapshot / operationId）
  → Wallet 授权与执行（唯一交易入口）
  → 原交易同步（Transaction：接收、校验、幂等、回执）
  → 证据观测（Chain Query：主链归属、确认、reorg）
  → 验签与归属（Identity：覆盖、签名时路径、归属结论）
  → 投影（Identity / Profile / KeyHistory）
  → 公共回读（OwnWord 查询）
  → 本人视图与公开读取
```

| 功能 | 端到端编排 | 成功判据 | 关键失败点 | 证据不可替代点 |
| --- | --- | --- | --- | --- |
| `F-ID-01` | 连接或账户事件 → 读 `Q-ID-02` → 并行读 `Q-ID-01`、可用性与销毁 → 派生资料完整度 → 组合本人视图 | 钱包观测、公共结果、完整度、销毁或缺失原因分别可见 | 钱包不可用、公共 `UNKNOWN`、scope 不符、读取超时 | 钱包观测不证明公共已发布；公共 `UNKNOWN` 不证明未发布 |
| `F-ID-02` | 意图 → 门禁 → Review → Wallet → Journal → 同步 → 验签与归属 → 投影 → 回读 | 执行已知、公共结果可见、Proof 可查 | 拒绝、取消、结果未知、同步或投影未完成 | 钱包签名不证明网络接收；提交回执不证明投影与可发现性 |
| `F-ID-03` | ProfileDraft 校验 → 映射 → 门禁 → Review → Wallet（可能多笔）→ 每笔 Journal → 同步 → 验签 → Profile 投影 → 回读 | 资料结果与公开回读分别表达，BAP ID 不变 | 字段不合法、钱包拒绝、多笔部分完成、后续取消 | 本地编辑态不证明公开资料；单笔成功不代表整体成功 |
| `F-ID-04` | 读当前身份与能力 → 门禁 → Review → Wallet 轮换 → 跟踪原执行 → 同步 → 验签与签名时路径 → KeyHistory 投影 → 回读 | BAP ID 不变，旧交易仍按签名时路径可验证 | 钱包拒绝、结果未知、历史不足、链序冲突 | 轮换交易本身不证明历史归属；历史验证不证明当前权限 |
| `F-ID-05` | 查询请求（本人或公开读取）→ 投影与可用性、销毁证明 → 组合 `IdentityResolution` → 表达来源、覆盖与时点 | 公开结果与证据可查，结论与来源一致 | 404、超时、覆盖不足、来源冲突 | 索引缺失不等于未发布；停用与销毁结论优先于投影内容 |
| `F-ID-06` | 受控数据维护 → 校验 → 追加记录 → 发布 `EV-ID-09` → 门禁与公开读取生效 | 记录可追溯、门禁拒绝新操作、公开表达不可用 | 参数不合法、已销毁、写入失败 | 记录不证明链上状态变化；启用不伪造停用期间的事实 |

各步证据不可互相替代：

| 证据 | 由谁提供 | 能证明 | 不能证明 |
| --- | --- | --- | --- |
| 钱包授权与签名结果 | Wallet | 用户同意，且签名为该身份 | 网络接收、公共发布、内容可发现 |
| 已签原交易与 TxID | Wallet | 存在一份可提交的原材料 | 已被网络接受或确认 |
| 提交回执 | Transaction | 广播或节点返回了可追溯结果 | 确认、索引、投影完成 |
| 链上观测与确认数 | Chain Query | 主链归属、覆盖与重组情况 | 签名归属有效、身份可发现 |
| 验签与签名时路径 | Identity | 载荷覆盖与身份归属成立 | 现实人物身份、当前钱包权限 |
| 投影与 Proof | Identity | 可查询的公共结论与证据引用 | 钱包仍有权操作、所有子交易完成 |
| 公共回读 | Identity 查询 | 投影与证据一致、可供展示 | 内容、关系或资产自身的业务规则 |

门禁在意图创建、Review 确认与提交同步三处重新读取，并在创建意图与提交同步两处拦阻：`OwnWord` 不能单独决定放行，服务侧也不能只依赖客户端已检查；`DESTROYED` 优先于 `DISABLED`，且不能被启用覆盖。结果未知时按原 reference 或 TxID 恢复，不自动创建另一笔交易。

### 3.4 领域服务（验签、签名时路径归属、覆盖判定、销毁验证）

本域没有跨聚合的领域服务（没有可写聚合）；验签、签名时路径、归属与覆盖判定、可用性与销毁判定都是无状态策略，跨证据来源协作，由应用层编排。

| 服务 | 编号 | 输入证据 | 判定内容 | 输出 | 事务与失败 |
| --- | --- | --- | --- | --- | --- |
| 验签（`IdentitySignatureVerifier`） | — | `V-ID-03` 材料、被签载荷与关键目标 | 签名覆盖是否有效、签名者与操作 BAP ID 是否一致 | 有效、无效、材料不足 | 只读；材料不足给 `UNKNOWN`，不折叠为无效 |
| 签名时路径归属（`SigningPathAt`） | `D-ID-13` | `V-ID-02` 与有效链序 | 签名发生时有效的密钥路径 | 路径，或 `UNKNOWN`/`CONFLICT` | 只读；历史不足不改判历史交易 |
| 归属与覆盖判定（`IdentityAttributionPolicy`） | `D-ID-15` | 身份属性形式（显式字段或身份签名）、签名覆盖、签名时路径 | 四值归属结论与原因 | `V-ID-06` | 只读；一条数据最多一个 `ATTRIBUTED` |
| 可用性判定（`IdentityAvailabilityPolicy`） | `D-ID-17` | 可用性记录序列、销毁结论 | 最后一条已生效记录、重复变更幂等、已销毁拒绝 | `ENABLED`、`DISABLED`、未知，附原因码 | 只追加；写失败不得宣称生效 |
| 销毁验证（`IdentityDestructionPolicy`） | `D-ID-18` | 销毁交易、root 归属、签名、与轮换或重组的链序、覆盖 | 证据是否足以得出 `DESTROYED` | `DESTROYED` 或未决 | 证据引用写入为单事务；不足保持 `ACTIVE`/`UNKNOWN` |

公共未发布覆盖门槛作为 `PublicBapHistoryResolver` 的输入参数，语义待 `OQ-ID-06` 关闭；本域不为无证据数据造默认作者，也不把密码学验签成功直接升级为有效 BAP 归属。

### 3.5 失败分支与恢复（Cancelled、结果未知、账户切换、重试）

| 结果类别 | 判定条件 | 本域处理 | 保留材料 | 禁止动作 |
| --- | --- | --- | --- | --- |
| 拒绝（规则） | 字段不合法、类型不支持、已销毁 | 不调用 Wallet，不创建意图 | Draft 与上次读取结果 | 不生成替代交易，不改写已存结论 |
| 拒绝（可用性） | `DISABLED` 或可用性未知 | 不进入 Review 与 Wallet，提示可重试 | 未提交内容、可用性与销毁观测时点 | 不用缓存或旧 Review 放行 |
| 取消（`Cancelled`） | 用户关闭 Wallet 或明确中止，且确认未提交 | 标记取消，保留编辑态 | Wallet 操作引用、Review 快照 | 不宣称失败，不自动重发 |
| 结果未知 | 超时、丢回执、Adapter 无法确认 | 进入 `OUTCOME_UNKNOWN`，按原 reference 或 TxID 恢复 | 原引用、TxID/rawTx、同步状态 | 不创建第二笔交易，不把未知写成失败 |
| 已销毁 | 已验证 `V-ID-05` | 拒绝新操作，展示 `DESTROYED` 与证据 | 全部历史证据 | 不提供恢复或启用入口，不解释为停用 |
| 账户切换 | Wallet 账户事件 | 作废 `EDITING`、`REVIEWED`；保留 `IN_EXECUTION`、`OUTCOME_UNKNOWN` 的原账户材料 | 原 `network`、`scope`、`accountRef` | 不用新账户继续旧提交 |
| 重试 | 读取失败、同步失败、索引未就绪 | 同一 `operationId` 重试，证据引用不变 | 原引用与时点 | 不改 `operationId` 逃逸幂等 |
| 部分成功 | 一次操作拆成多笔子交易 | 每笔独立 `operationId` 与结论 | 每笔证据 | 不合并为整体成功或整体失败 |
| 查询失败或 404 | 读取超时、索引缺失 | 表达未知与上次已核实结果 | source 与 `observedAt` | 不表达未发布或不存在 |
| 来源冲突 | 多来源互斥、链序冲突 | 保留各来源证据，投影 `CONFLICT` | 各来源证据与差异 | 不选最后写入，不静默择一 |

结果必须分成五类表达：拒绝、取消、不可用、已销毁、结果未知。钱包拒绝文本、网络超时或丢回执都不能单独证明未提交；已提交的子交易不因后续步骤取消而回滚。

## 四、关系

### 4.1 聚合内依附与聚合间引用

本域没有可写聚合，业务结构之间不存在聚合内依附；只有操作结构内部有依附，且它不产生业务写权。

| 成员 | 依附于 | 生命周期由谁决定 | 外部可否直接访问 |
| --- | --- | --- | --- |
| `ReviewSnapshot`、`OperationJournal` | `IdentityIntent`（`D-ID-02`，操作结构） | 意图与其 `sessionEpoch`；作废即终止 | 否，只经意图访问 |
| `ProfileDraft` | `IdentitySession`（`D-ID-01`，编辑态） | 会话代次；切换账户即丢弃 | 否 |
| 无内部实体 | 本域没有可写聚合（证据引用、投影、可用性记录） | 不适用 | 只经端口访问 |

聚合间只用 ID 或引用字段，不持有对方对象：

| 主体 | 客体 | 引用字段 | 方向 | 一致性 |
| --- | --- | --- | --- | --- |
| 意图与 Journal | Wallet 会话与执行引用 | `accountRef`、`walletReference`、`sessionEpoch` | 本域 → Wallet | 最终一致；只保存实际取得的材料，不复制钱包状态 |
| 证据引用与投影 | Transaction 原交易证据 | `network/scope/txid`、`operationId` | 本域 → Transaction | 最终一致；只读已保存材料，不重复接收 |
| 证据引用与投影 | Chain Query 观测 | `network/scope/txid`、观测引用 | 本域 → Chain Query | 最终一致；来源不可用返回 `UNKNOWN` |
| `IdentityAttribution` | 业务数据 | `dataRef`（`network/scope/txid/vout/protocol`） | 本域 → 消费方 | 只读消费；一条数据最多一个结论 |
| 公共身份组合视图 | Artifact Binding 摘要 | `bapId`、`origin` | 本域 → Artifact | 只读；Binding 变化不改变 BAP ID |
| 可用性记录 | BAP ID | `network/scope/bapId` | 本域内定位 | 不依赖其他域；只追加 |

本域承载的核心关系（定义见[§8](核心认知-Identity.md#8-关系)）：

| 编号 | 关系 | 基数与定位 | 本域承载 |
| --- | --- | --- | --- |
| `REL-02` | BAP Identity has current profile | 1 : 0..1；当前投影按 BAP ID 定位 | `IdentityProjection` 与 `ProfileProjection` 的组合视图 |
| `REL-ID-01` | BAP Identity has verifiable history | 1 : 0..1 当前历史视图，含 0..N 原始记录 | `IdentityKeyHistoryProjection`（`D-ID-12`） |
| `REL-ID-02` | BlockchainTransaction carries IdentitySignatureProof | 外部交易可缺；OwnWord 交易的有效归属必须满足[§6.4](核心认知-Identity.md#64-全部链上交易的身份归属) | `AttributionEvidence` 只读引用，交易本体归 Transaction |
| `REL-ID-03` | IdentityResolution observes BAP Identity 与 BAP Profile | 同一身份可有多次来源观测，网络与 scope 不混用 | `IdentityProjection` 的观测与覆盖字段 |

### 4.2 上下文映射（与 Wallet、Transaction、Chain Query、Content、Artifact、Relationship、Explorer）

| 对方 | 依赖方向 | 映射模式 | 翻译位置 | 对方变化时的影响 |
| --- | --- | --- | --- | --- |
| Wallet | 上游 | 客户-供应商 + 防腐层 | Wallet Adapter 归一化能力、拒绝与结果未知 | 钱包能力或 Action 返回变化只影响意图映射与恢复材料，不改归属规则 |
| Transaction | 上游；同时下游消费本域门禁 | 客户-供应商 + 发布语言 | `TransactionEvidenceReader`、`SignedTransactionSyncPort` | 原交易材料缺失时保持未决，不自行接收；门禁变化影响新同步准入 |
| Chain Query | 上游 | 遵奉者 + 防腐层 | `ChainObservationReader` | 确认数、reorg 与覆盖语义变化只影响判定参数，不改投影键 |
| Content | 下游只读 | 发布语言 | `IdentityAttributionReader`、`IdentityAvailabilityReader` 与 `EV-ID-09` | 作者归属与不可用表达依赖本域结论；本域不写内容模型 |
| Artifact | 下游只读；Binding 摘要为上游只读 | 客户-供应商 | `BindingQueryPort`、`IdentityAttributionReader` | Binding 契约（`OQ-ID-08`）变化影响组合视图，不影响身份投影 |
| Relationship | 下游只读 | 发布语言 | 归属与可用性端口，加 `EV-ID-09`、`EV-ID-10` | 端点归属一致性依赖本域；关系规则在对方 |
| Explorer | 下游 | 发布语言 | 查询 DTO → 视图 | 可用性与销毁表达必须一致，不用「未找到」替代「不可用」 |
| Contracts | 契约 | 共享契约 | Contracts | API 形状、错误码与事件 schema 以契约为准 |
| 受控数据维护（非 HTTP） | 上游触发 | 客户-供应商 | 维护规程直接调用仓储或内部命令 | 规程变化影响停用与启用，不改记录结构与门禁语义 |

同一对端在不同协作面上可以既是上游又是下游：Transaction 提供原交易证据，同时消费可用性与销毁门禁；方向按协作面标注。

### 4.3 端口与失败语义（端口、方向、职责、失败语义）

| 端口 | 提供方 | 方向 | 职责 | 失败语义 |
| --- | --- | --- | --- | --- |
| `WalletIdentityPort` | Wallet（定义在支撑域） | 出 | 读取本人 BapId、钱包发布记录、Profile 与轮换能力；不持有私钥 | 钱包不可用则本人视图缺失，不推断未发布 |
| `WalletExecutionPort` | Wallet | 出 | 委托 Action 或两阶段执行；`execute`/`recover`/`abort`，结果未知不重建 | 拒绝映射为取消或规则拒绝；未知保留原引用 |
| `BackendIdentityReadPort` | 本域 | 出 | 查询公共身份、Profile、Proof、覆盖与可用性 | 404 与超时都不等于未发布；返回 `UNKNOWN` 附原因 |
| `IdentityAvailabilityReadPort` | 本域 | 出 | 在意图、Review 与同步前读取 `IdentityAvailability` | 停用或未知即拒绝；不缓存为权威 |
| `IdentityDestructionReadPort` | 本域 | 出 | 读取已验证的销毁结论与证据 | 未验证或冲突按未知处理，不据缺失推断销毁 |
| `SignedTransactionSyncPort` | Transaction | 出 | 交付已签原交易、TxID 与回执 | 失败保留原材料；重试沿用同一 `operationId` |
| `ArtifactBindingReadPort` | Artifact | 出 | 读取当前有效 Binding 摘要 | 只读失败时组合视图降级，不判断 Binding 是否有效 |
| `OperationJournalPort` | 本域（本地） | 本地 | 保存与恢复 `operationId`、意图、执行引用、TxID/rawTx 与同步状态 | 无材料时表达 `UNKNOWN`，不制造 TxID 或引用 |
| `TransactionEvidenceReader` | Transaction | 入 | 读取已保存的原交易证据、签名证明与提交回执 | 缺失返回 `EVIDENCE_INCOMPLETE`；不重新接收或保存原交易 |
| `ChainObservationReader` | Chain Query | 入 | 读取主链归属、确认数、reorg 与 Ordinal 观测 | 来源不可用返回 `UNKNOWN` |
| `IdentitySignatureVerifier` | 本域适配（验证器） | 本地 | 验证 BAP 签名覆盖；不解析签名时路径 | 材料不足返回 `UNKNOWN`，无效返回 `REJECTED` |
| `PublicBapHistoryResolver` | 本域适配（公共 BAP 与 Indexer） | 入 | 解析 BAP 历史路径与生效链序 | 历史不足返回 `UNKNOWN` 或 `CONFLICT` |
| `RotationHistoryResolver` | 本域适配（公共 BAP 与 Indexer） | 入 | 解析轮换的旧/新路径与授权，供 `VerifyKeyRotation` 使用 | 未决时保留旧路径，不默认轮换成功 |
| `IdentityDestructionResolver` | Indexer 与公共 BAP | 入 | 读取 BAP ID 交易历史并返回销毁候选（root 签名 `ID ... 0`）、链序与来源 | 不支持或数据缺失时保持 `ACTIVE`/`UNKNOWN`，不判定终态 |
| `IdentityProjectionRepository` | 本域（持久化） | 本地 | 读写 Identity、Profile、KeyHistory 投影，支持重建 | 写入失败保留原投影；重建不清除可用性记录 |
| `BindingQueryPort` | Artifact | 入 | 读取 Artifact 当前有效 Binding 摘要 | 只读失败返回未核验摘要，不伪造有效 Binding |
| `DomainEventPublisher` | 本域（消息） | 出 | 发布 `EV-ID-05`、`EV-ID-06`、`EV-ID-07`、`EV-ID-09`、`EV-ID-10` | 消费方按引用幂等重放；发布失败重试，不改变业务结论 |
| `IdentityAvailabilityRepository` | 本域（持久化） | 本地 | 只追加读写可用性记录，按 `network+scope+bapId` 取当前状态与历史 | 写入失败不得宣称生效 |
| `IdentityAvailabilityReader` | 本域 | 出 | 供 Transaction、Content、Artifact、Relationship、Explorer 查询可用性 | 失败返回未知，写入口 fail-closed |
| `IdentityDestructionReader` | 本域 | 出 | 供写入口与公开读取查询销毁结论 | 失败返回未知，写入口 fail-closed，不按启用放行 |
| `IdentityAttributionReader` | 本域 | 出 | 供 Content、Relationship、Artifact、Explorer 查询 `V-ID-06` | 无证据返回 `UNATTRIBUTED` 或 `UNKNOWN`，不返回默认身份 |

Wallet 端口的完整定义在[支撑域领域设计](../supporting/领域设计-支撑域-v0.4.0-20261118-141904.md)，本文只声明 Identity 使用哪些操作；跨上下文 API 形状见 [Contracts](../../contracts/README.md)。端口名沿用合并前登记的契约标识，`BackendIdentityReadPort` 等名称中的执行端字样是历史命名，不表示本域存在两个上下文模型。

### 4.4 分层依赖

- 领域定义端口与策略接口；应用层编排用例；基础设施实现端口、持久化与外部适配。
- 依赖方向：Adapter → Application → Domain；领域不依赖框架、数据库驱动或 HTTP 客户端。
- 跨上下文只允许依赖公开端口、投影与事件；禁止直接读取其他域的集合或表作为领域证据。
- `OwnWord` 客户端不拼装待签交易；`OwnWord` 服务不构造、签名或广播交易，不接收私钥。
- 实现落点见[客户端实现设计](../../frontend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)与[服务侧代码结构设计](../../backend/identity/代码结构设计-Identity-v0.4.0-20261126-163000.md)，本文不写代码调用与存储结构。

## 五、属性

### 5.1 识别方式

前缀含义与核心编号一致：`E-` 实体、`V-` 值对象、`Q-` 查询结果、`D-ID-` 本域本地对象；本节只核对识别方式，不重述定义。

| 概念 | 核心编号 | 类型 | 靠什么判断是同一个 | 本域说明 |
| --- | --- | --- | --- | --- |
| BAP Identity | `E-ID-01` | 实体 | `bapId`（完整协议原值） | 本域只存可重建视图，不存第二份身份 |
| BAP Profile | `E-ID-02` | 实体 | `bapId`（当前投影唯一定位） | 历史版本保留证据引用，不覆盖旧交易 |
| `BapId` | `V-ID-01` | 值对象 | `bapId` 原值 | 展示可缩略，复制与协议输入用完整值 |
| `IdentityKeyHistory` | `V-ID-02` | 值对象 | `bapId` 与有效链序 | 不默认历史完整 |
| `IdentitySignatureProof` | `V-ID-03` | 值对象 | `txid` 与签名链上位置 | 只校验与引用，不重定义 Proof |
| `ProfileCompleteness` | `V-ID-04` | 派生值 | `bapId` 与读取时点 | 不存为身份生命周期 |
| `IdentityDestructionProof` | `V-ID-05` | 值对象 | `bapId` 与 `destroyTxid` | 缺失或冲突不得得出 `DESTROYED` |
| `IdentityAttribution` | `V-ID-06` | 值对象（归属结果） | `dataRef` | 一条数据最多一个 `ATTRIBUTED` |
| `IdentityResolution` | `Q-ID-01` | 查询结果 | `bapId` 与 `network/scope` | 初始 `UNKNOWN`，不加入生命周期 |
| `WalletIdentityState` | `Q-ID-02` | 查询结果 | 钱包上下文（账户与 scope） | 不证明公共存在 |
| 身份、资料与密钥历史投影 | `D-ID-10`~`D-ID-12` | 读模型 | `network+scope+bapId` | 可丢弃重建，重建后键不变 |
| 本地可用性 | `ID-A09`、[§9.2.5](核心认知-Identity.md#925-身份可用性) | 本地控制状态 | `network+scope+bapId` 的最后一条已生效记录 | 无记录为 `ENABLED`；读取失败为未知 |
| 可用性记录 | `D-ID-16` | 只追加记录 | `recordId`，按 `network+scope+bapId` 成序列 | 当前状态取最后一条已生效记录 |
| 操作意图 | `D-ID-02` | 操作结构 | `operationId` 与 `sessionEpoch` | 跨会话不重用 |
| 执行日志 | `D-ID-04` | 持久化实体 | `operationId` 与 `network/scope` | 只保存实际取得的材料 |

证据模型的属性编号组由核心认知定义，本域只登记用途，不复制字段：

| 属性组 | 所属模型 | 核心锚点 | 本域用途 |
| --- | --- | --- | --- |
| `KH-A01`、`KH-A02`、`KH-A03`、`KH-A04` | `V-ID-02` `IdentityKeyHistory` | [§7.10](核心认知-Identity.md#710-identity-证明与查询模型) | 签名时路径与历史覆盖输入 |
| `SP-A01`、`SP-A02`、`SP-A03`、`SP-A04` | `V-ID-03` `IdentitySignatureProof` | [§7.10](核心认知-Identity.md#710-identity-证明与查询模型) | 验签材料、覆盖与验证结果 |
| `IR-A01`、`IR-A02`、`IR-A03`、`IR-A04` | `Q-ID-01` `IdentityResolution` | [§7.10](核心认知-Identity.md#710-identity-证明与查询模型) | 公共查询结果与观测 |
| `WI-A01`、`WI-A02`、`WI-A03`、`WI-A04` | `Q-ID-02` `WalletIdentityState` | [§7.10](核心认知-Identity.md#710-identity-证明与查询模型) | 钱包观测与能力 |
| `DP-A01`、`DP-A02`、`DP-A03`、`DP-A04`、`DP-A05` | `V-ID-05` `IdentityDestructionProof` | [§7.10](核心认知-Identity.md#710-identity-证明与查询模型) | 销毁判定 |
| `AT-A01`、`AT-A02`、`AT-A03`、`AT-A04`、`AT-A05`、`AT-A06`、`AT-A07` | `V-ID-06` `IdentityAttribution` | [§7.10](核心认知-Identity.md#710-identity-证明与查询模型) | 归属判定与下游消费 |

### 5.2 术语唯一性

| 概念 | 统一术语 | 禁用同义词 | 跨域同名异义 |
| --- | --- | --- | --- |
| 公共查询结果 | `IdentityResolution` | status、published、是否存在 | 与 `IdentityStatus`、`IdentityAvailability` 不是一回事 |
| 身份生命周期 | `IdentityStatus` | resolution、availability | 取值见[§9.2.1](核心认知-Identity.md#921-业务生命周期) |
| 本地可用性 | `IdentityAvailability`（`ENABLED`、`DISABLED`、未知） | `REVOKED`、`INACTIVE`、`SUSPENDED`、`BLOCKED`、`DELETED`、未发布、不存在 | BAP `REVOKE` 只撤销 attestation，既不是停用也不是销毁 |
| 链上终态 | `DESTROYED` | disabled、revoked、deleted、已删除 | 只能由 `V-ID-05` 产生 |
| 归属 | `IdentityAttribution`，以及 `ATTRIBUTED`、`UNATTRIBUTED`、`UNKNOWN`、`CONFLICT` | author、owner、creator、付款地址 | 付款地址、owner、creator、Binding 都不是归属证据 |
| 技术状态 | `CURRENT`、`STALE`、`REBUILDING`、`CONFLICT` | 与业务状态共用一个 `status` | 只是投影自身的状态 |
| 证据 | `AttributionEvidence`、`IdentitySignatureProof` | 交易、附件、`valid=true` | 证据引用不保存原交易正文 |
| 未知 | `UNKNOWN` 加原因 | 未发布、不存在、404 | `UNKNOWN` 不等于 `NOT_PUBLISHED` |
| 钱包身份 | `WalletIdentityState` | `Verified Identity`、登录账号、已发布 | 钱包连接与签名能力不证明公共发布 |
| 本地日志 | `OperationJournal` | Published、已提交、已确认 | 本地写入不证明网络接收或投影 |
| 编辑态 | `ProfileDraft` | 公开 Profile、当前资料 | 编辑态不覆盖公开投影 |
| 身份已发布 | `ACTIVE`、`PUBLISHED` 按所在状态维度使用 | 当作钱包仍可操作的保证 | 钱包权限由 Wallet 观测，公共状态不推断这些 |

### 5.3 业务唯一约束

| 约束 | 保护位置 | 违反时结果 |
| --- | --- | --- |
| 同一 `network+scope+bapId` 只有一个 `IdentityProjection` | 投影写入 | 幂等更新，不新建第二份 |
| 同一 `network+scope+bapId` 只有一个当前 `ProfileProjection` | 投影写入 | 幂等更新，保留历史证据引用 |
| 同一 `bapId` 只有一个已验证销毁证明 | 销毁策略与证据引用 | 冲突时保留各证据，不选最后写入 |
| 一条链上业务数据最多一个 `ATTRIBUTED` 归属 | `IdentityAttributionPolicy` | 返回 `CONFLICT`，不选显式字段或签名之一 |
| 可用性记录只追加，当前状态取最后一条已生效记录 | `IdentityAvailabilityPolicy` 与仓储 | 重复请求追加记录但状态不变；并发按服务端序列排序 |
| 已 `DESTROYED` 的 BAP ID 不接受停用或启用写入 | `IdentityAvailabilityPolicy` | 拒绝写入，已有记录只作历史 |
| 投影重建后 BAP ID 不变 | `RebuildProjection` | 与证据不一致时转 `CONFLICT` 并保留旧投影 |
| 主网与模拟 scope 的投影、证据与观测互不混用 | 投影仓储与读取 | 模拟证据不进入主网投影 |
| 同一 `operationId` 只对应一笔原执行 | `IdentityIntent` 与 `OperationJournal` | 重复点击不产生第二次 Wallet 调用；不同交易复用同号则拒绝 |
| 一次操作一个主意图，子交易各自 `operationId` | 意图与 Journal | 多笔不合并结论；跨会话不重用 |
| 意图与会话、账户绑定 | `sessionEpoch` 与 `accountRef` | 旧意图不得改成新账户的意图 |
| 同一身份同一时刻只有一个可见结论 | 投影组合视图 | `DESTROYED` 优先于 `DISABLED`；停用不被投影覆盖 |

### 5.4 本地对象字段约束

以下只是本地逻辑字段，DTO、TypeScript 类型、Java 模型与持久化结构归实现设计；共享字段 `bapId`、`type`、`status`、`publishTxid`、`createdAt` 与 Profile 字段约束以核心认知为准，本文不另立第二套。

操作结构与只读视图（`OwnWord` 承载）：

| 对象 | 关键字段 | 必须保持的约束 |
| --- | --- | --- |
| `IdentitySession` | `sessionEpoch`、`accountRef`、`network`、`walletIdentityState` | 当前会话必填；账户切换递增代次；不保存私钥 |
| `IdentityIntent` | `operationId`、`intentType`、`sessionEpoch`、`accountRef`、`reviewSnapshot`、`journal`、`availabilityAtReview`、`destructionAtReview`、`status` | `operationId` 唯一；一次操作一个主意图；子操作独立编号；跨会话不重用；快照只证明检查时点 |
| `ReviewSnapshot` | `operationBapId`、`scope`、`accountRef`、业务字段、目标、执行路径 | 确认后冻结；字段或目标改变必须重新 Review |
| `OperationJournal` | `operationId`、`flowId`、`network`、`scope`、`accountRef`、`walletReference`、`txid?`、`rawTx?`、`businessSnapshotRef`、`lastObservedAt` | 以 `operationId` 与 `network/scope` 定位；只保存实际取得的材料；缺失表达 `UNKNOWN`，不制造 TxID 或引用 |
| `ProfileDraft` | `name`、`description`、`image`、`type`、脏字段 | 编辑态；绑定 `sessionEpoch`；切换账户即丢弃；不写入 Journal，不能直接写公开 Profile |
| `AvailabilityView` | `state`、`effectiveAt`、`observedAt`、`message` | 只读；以本次读取为准；不持久化为权威；不提供停用或启用入口；未知与停用分开表达 |
| `DestructionView` | `state`、`destroyedTxid`、`rootSignatureVerified`、`observedAt`、`message` | 只读；仅在证据充分时展示 `DESTROYED`；不提供恢复；与停用分别表达 |

证据、投影与控制记录（`OwnWord` 承载）：

| 对象 | 关键字段与内容 | 必须保持的约束 |
| --- | --- | --- |
| `AttributionEvidence` | `network/scope/txid`、`operationId`、Proof 引用、观测引用 | 不保存原交易正文；引用缺失不得登记为已核实 |
| `SignatureAttribution` | 签名者、覆盖、签名时有效路径 | 不重定义 Proof；路径不明给 `UNKNOWN` |
| `IdentityProjection` | `resolution`、`profileRef`、`proofRefs`、`coverage`、`observedAt` | 按 `network+scope+bapId` 定位；不存 `IdentityStatus`，不存可用性 |
| `ProfileProjection` | 证据引用、覆盖、时点 | 字段定义引用[§7.3](核心认知-Identity.md#73-bapprofile)，不复写；不默认完整 |
| `IdentityKeyHistoryProjection` | 按有效链序排列的路径记录 | 不默认历史完整；链序不明保留未决 |
| `IdentitySigningPath` | `rootPath`、`currentPath`、`previousPath`、生效链序、证据引用、来源 | 结构由本域维护（原 `ID-A02`~`ID-A04` 编号保留不复用）；不据当前地址改判历史 |
| `IdentityAvailabilityRecord` | `network/scope/bapId`、变更后状态、操作方、原因、生效时点、`recordId` | 只追加；`reason` 与操作方不进入公共 DTO；写失败不得宣称生效 |
| `IdentityDestructionProof` | 销毁交易、root 地址、链序裁决、观测 | 引用 `V-ID-05`；缺失或冲突不得得出 `DESTROYED` |
| `IdentityAttribution` | `dataRef`、结果、`bapId`/`signer`、覆盖、签名时路径、观测 | `ATTRIBUTED` 必须有身份属性、`V-ID-03` 证明与签名时路径；不填默认身份 |
| `IdentityAvailabilityView` | 状态、生效时点、记录引用 | 无记录为 `ENABLED`；读取失败表达未知，不默认启用 |

`ProfileCompleteness` 由本域按已读资料与 `PR-A02`、`PR-A05` 必填约束派生，不单独存储；共享字段的取值与格式以核心认知为准。

## 六、状态

本域同时存在业务状态、本地控制状态、链上终态、技术状态与操作状态。它们分别保存、分别表达，不合并为一个 `status`，也不互相派生。状态集合、取值条件与状态图以核心认知为准，本节只写本域持有哪一层、由谁迁移、在哪拒绝。

### 6.1 业务生命周期

| 层 | 状态 | 权威 |
| --- | --- | --- |
| 业务生命周期 | `IdentityStatus`：`NOT_PUBLISHED`、`PUBLISHING`、`ACTIVE`、`ROTATING`、`DESTROYED` | [§9.2.1](核心认知-Identity.md#921-业务生命周期)（状态图同章，本文不重画） |
| 公共查询 | `IdentityResolution`：`PUBLISHED`、`DESTROYED`、`NOT_PUBLISHED`、`UNKNOWN` | [§9.2.2](核心认知-Identity.md#922-公共身份查询) |
| 资料完整度 | `ProfileCompleteness`：`COMPLETE`、`INCOMPLETE`、`UNKNOWN` | [§9.2.3](核心认知-Identity.md#923-资料完整度) |
| 本地可用性 | `ENABLED`、`DISABLED`、未知 | [§9.2.5](核心认知-Identity.md#925-身份可用性)与本域记录 |
| 链上终态 | `DESTROYED` | [§9.2.6](核心认知-Identity.md#926-身份销毁)与 `V-ID-05` |
| 技术证据状态 | `NOT_OBSERVED` 至 `REJECTED` | 本文 §6.2 |
| 投影状态 | `CURRENT`、`STALE`、`REBUILDING`、`CONFLICT` | 本文 §6.2 |
| 归属结果 | `ATTRIBUTED`、`UNATTRIBUTED`、`UNKNOWN`、`CONFLICT` | `V-ID-06` 与本域策略 |

本域的迁移职责是：`PUBLISHING`、`ROTATING` 由持有当前操作的承载方结合 `Q-ID-02` 与意图派生并展示；`ACTIVE` 只依据已核实公共事实，不凭未同步操作推断；查询失败或冲突不创建新身份，也不擦除此前证据；资料更新不改变 BAP ID，不创建第二个生命周期；`DESTROYED` 只由 `V-ID-05` 派生，并作为业务终态。

### 6.2 证据与验证状态

证据状态是本域技术状态，不替代 `IdentityStatus`，也不替代 `IdentityResolution`。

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

`EVIDENCE_INCOMPLETE` 与 `UNKNOWN` 不能折叠为 `REJECTED`；`REJECTED` 只表示已核实无效。投影状态中，`CURRENT`→`STALE` 由 reorg 或来源失效触发，`STALE`→`REBUILDING`→`CURRENT` 由重放触发，`CONFLICT` 保留各来源证据、不选最后写入。投影以 `network+scope+bapId` 定位，模拟与主网严格隔离。

### 6.3 意图与执行状态（合并后为本域操作状态）

意图状态只表达用户意图与执行的生命周期，此前由客户端模型维护，合并后是本域的操作状态；Wallet 的执行与提交状态仍由 Wallet 拥有，本域只引用并映射，不复制其状态机。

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

| 意图状态 | Wallet 操作状态（[支撑域 §6.1](../supporting/领域设计-支撑域-v0.4.0-20261118-141904.md)） | 说明 |
| --- | --- | --- |
| `EDITING` | `DRAFT` | 本地编辑，未冻结 |
| `REVIEWED` | `REVIEWED` | 已冻结，未调用 Wallet |
| `REJECTED` | — | 规则或可用性不允许，未调用 Wallet；保留编辑态 |
| `IN_EXECUTION` | `WALLET_PENDING`、`PREPARED`、`SUBMITTED`、`READING_BACK` | 已调用 Wallet，具体阶段看支撑域 |
| `COMPLETED` | `COMPLETED` | 业务结果已知且回读完成 |
| `FAILED` | `FAILED` | 已核实失败 |
| `OUTCOME_UNKNOWN` | `OUTCOME_UNKNOWN` | 保留原 reference 或 TxID，恢复中 |
| `CANCELLED` | `CANCELLED` | 确认未提交后取消 |

账户切换只作废 `EDITING`、`REVIEWED`（尚未调用 Wallet）；`IN_EXECUTION`、`OUTCOME_UNKNOWN` 保留原账户的 Journal，不改成新账户，也不丢弃恢复材料。`OUTCOME_UNKNOWN` 不能直接转 `FAILED`，也不能触发第二笔交易。意图状态只用于展示；`IdentityStatus` 的 `PUBLISHING`、`ROTATING` 由本域结合 `Q-ID-02` 与意图派生，`ACTIVE` 只消费已核实的公共事实。`IdentityAvailability` 与 `DESTROYED` 不进入意图状态，只作为准入条件与不可用、已销毁的展示；两者都不能替代 `IdentityStatus` 的链上判定。`DESTROYED` 只消费已验证结果，不由停用记录、`REVOKE` 或索引缺失派生；因 reorg 退出销毁时按新回读更新。

### 6.4 资料完整度

取值与成立条件见[§9.2.3](核心认知-Identity.md#923-资料完整度)，本域只决定从哪里派生：

| 取值 | 本域派生来源 | 与发布状态的关系 |
| --- | --- | --- |
| `COMPLETE` | 已读资料满足 `PR-A02`、`PR-A05` 等必填与格式约束 | 与 `PUBLISHED` 独立，不因完整而证明已发布 |
| `INCOMPLETE` | 已确认缺必填字段或不合约束 | 不表示未发布 |
| `UNKNOWN` | 资料读取失败或不足以判定 | 不表示不存在 |

完整度不单独存储，不要求用户填写链上元数据；Proof 时点等缺失另行保留。公共身份可以已发布而资料不完整。

### 6.5 身份可用性

取值、成立条件与影响范围见[§9.2.5](核心认知-Identity.md#925-身份可用性)，本文不复制取值表，只写本域的承载与约束：

| 维度 | 本域承载 | 约束 |
| --- | --- | --- |
| 记录 | `IdentityAvailabilityRecord`（`D-ID-16`） | 只追加；至少含 BAP ID、network/scope、变更后状态、操作方、原因、生效时点与记录引用；公开响应不回传原因原文与操作方 |
| 当前状态 | `IdentityAvailabilityPolicy`（`D-ID-17`） | 取最后一条已生效记录；无记录为 `ENABLED`；读取失败为未知，不按无记录处理 |
| 门禁 | `GateIdentityOperation`、`CheckOperationAdmission` | 意图创建、Review 确认、提交同步三处重新读取；停用或未知即拒绝；服务侧不依赖客户端已检查 |
| 展示 | `AvailabilityView`（`D-ID-06`）、`IdentityAvailabilityView`（`D-ID-21`） | 表达不可用、生效时点与通用说明；不用未发布、不存在或空列表替代 |
| 优先级 | 全域名 | `DESTROYED` 优先于 `DISABLED`；缓存中的 `PUBLISHED`、`ENABLED`、`ACTIVE` 不能绕过任一状态 |
| 变更入口 | 受控数据维护 | 本期无管理接口与运营账号；已销毁拒绝写入；维护凭据不进入用户端或浏览器 |
| 作用范围 | 全域名 | 不改 BAP ID、`IdentityStatus`、`IdentityResolution` 或链上事实，不影响其他客户端 |

### 6.6 身份销毁

事实定义、判定门槛与生效范围见[§9.2.6](核心认知-Identity.md#926-身份销毁)，本文只写本域承载：

| 维度 | 本域承载 | 约束 |
| --- | --- | --- |
| 证据 | `IdentityDestructionProof`（`D-ID-19`） | 销毁交易、root 地址、链序裁决与观测；可重放，不保存私钥、不自造交易 |
| 判定 | `IdentityDestructionPolicy`（`D-ID-18`） | root 归属、签名、与轮换或重组的链序、网络与 scope 覆盖；任一不足保持未决 |
| 终态派生 | `IdentityProjection`（`D-ID-10`） | 从 `V-ID-05` 与链序派生，不写入可用性记录 |
| 优先级 | 全域名 | `DESTROYED` 优先于停用与启用；启用不恢复功能，停用记录不产生销毁 |
| 修订 | `VerifyIdentityDestruction` | reorg 或证据修订可退出 `DESTROYED`，回到 `PUBLISHED` 或 `UNKNOWN` 并保留原证据与修订原因；不提供本地恢复入口 |
| 历史 | 全域名 | 已成立的归属、内容、关系与 Proof 保留可追溯，本域不删除历史 |
| 发起 | Wallet | 需要 root 密钥，本域不发起、不持有、不代签 |

### 6.7 迁移责任

不变量均来自[§4](../核心认知-共有.md#4-全局不变量)与[§10.2](核心认知-Identity.md#102-identity)；拒绝位置写在持有该状态的模型内，应用入口只做前置校验。下表的规则行同时用于说明迁移保护的是哪条规则。

| 规则 | 本域执行责任 | 保护位置与迁移 |
| --- | --- | --- |
| `ID-01` | BAP ID 稳定，轮换不改变标识；Review 冻结展示值 | 投影键、`ReviewSnapshot` |
| `ID-02` | 区分钱包派生与公共证据；公共解析、覆盖与 Proof 分别表达 | `Q-ID-01`、`Q-ID-02`、投影 |
| `ID-03` | 资料校验、映射、Review；声明解析与投影 | `ProfileDraft`、`ProfileProjection` |
| `ID-04` | 验签、历史路径、逐笔覆盖；历史交易按签名时路径验证 | `SigningPathAt`、`IdentityKeyHistoryProjection` |
| `ID-05` | 验签与覆盖判定；不把 UTXO 花费签名当归属 | `IdentityAttributionPolicy` |
| `ID-06` | 创建者、签名者、owner、Binding 不互推；只读 Artifact 结果 | 归属边界（§1.4、§7.3） |
| `ID-07` | Current Binding 双向唯一与归属由 Artifact 判定；本域只读摘要 | 组合视图与 `BindingQueryPort` |
| `ID-08` | 不判定编号；只读 Artifact 与 Indexer 的编号状态 | 边界（§1.4） |
| `ID-09` | 未知与不存在分开表达，返回来源、覆盖与原因 | §6.9 与投影 |
| `ID-10` | 账户切换提升会话代次、作废未提交、隔离旧账户数据 | `IdentitySession` |
| `ID-11` | 单 `operationId` 单执行；按原引用恢复，不重建交易 | `IdentityIntent`、`OperationJournal`、`ResumeOperation` |
| `ID-12` | Profile 类型映射与展示；声明层类型变更待[§12.7](核心认知-Identity.md#12-待确认) | §2.3 与声明解析 |
| `ID-13` | 只追加可用性记录、三处门禁、不可用表达与审计 | §6.5、`IdentityAvailabilityPolicy` |
| `ID-14` | 验证 root 签名销毁与链序；终态、不可恢复、历史保留 | §6.6、`IdentityDestructionPolicy` |
| `ID-15` | 校验身份属性与签名一致，按签名时路径归属，输出 `V-ID-06` | §6.10、`IdentityAttributionPolicy` |

各层迁移的驱动动作、保护规则与拒绝位置：

| 层 | 迁移（从 → 到） | 驱动动作 | 保护的不变量 | 发布事件 | 拒绝位置 |
| --- | --- | --- | --- | --- | --- |
| 证据 | `NOT_OBSERVED` → `EVIDENCE_RECEIVED` | `ConsumeVerifiedEvidence` | `ID-02`、§4 不变量 14 | 无：登记不是链上事实 | 证据登记 |
| 证据 | `EVIDENCE_RECEIVED` → `EVIDENCE_INCOMPLETE` | 材料缺失或引用不一致 | `ID-02` | 无 | 证据登记 |
| 证据 | `EVIDENCE_RECEIVED` → `SIGNATURE_VERIFIED` | 签名覆盖有效并解析出签名时路径 | `ID-05`、§4 不变量 15 | 无 | `IdentityAttributionPolicy` |
| 证据 | `EVIDENCE_RECEIVED` → `REJECTED` | 签名无效或覆盖不符 | `ID-05`、§4 不变量 15 | 无 | `IdentityAttributionPolicy` |
| 证据 | `SIGNATURE_VERIFIED` → `OBSERVATION_CHECKED` | 主链归属与覆盖已观测 | `ID-02`、§4 不变量 14 | 无 | 观测读取 |
| 证据 | `SIGNATURE_VERIFIED` → `UNKNOWN` | 来源超时、历史不足 | `ID-09` | 无 | 观测读取 |
| 投影 | `OBSERVATION_CHECKED` → `PROJECTED` | 投影幂等写入 | `ID-02`、`ID-03` | `EV-ID-05`（发布），`EV-ID-06`、`EV-ID-07`（按声明类型） | 投影仓储 |
| 投影 | `OBSERVATION_CHECKED` → `CONFLICT` | 多来源互斥 | `ID-09`、§4 不变量 14 | 无 | 投影写入 |
| 投影 | `CURRENT` → `STALE` → `REBUILDING` → `CURRENT` | reorg、来源失效、重放 | §4 不变量 14、`ID-02` | 无：修复过程不是对外事实 | `RebuildProjection` |
| 投影 | `PROJECTED` → `CONFLICT` 或保留旧投影 | 重建证据与既有投影不一致 | `ID-02`、`ID-09` | 无 | 投影写入 |
| 销毁 | `ACTIVE`/`PUBLISHED` → `DESTROYED` | `VerifyIdentityDestruction` 通过 | `ID-14`、§4 不变量 18、19 | `EV-ID-10`（集成） | `IdentityDestructionPolicy` |
| 销毁 | `DESTROYED` → `PUBLISHED` | reorg 撤销销毁证明且原身份仍有效 | `ID-14`、§4 不变量 19 | `EV-ID-05`（重新核实后按 txid 幂等） | `IdentityDestructionPolicy` |
| 销毁 | `DESTROYED` → `UNKNOWN` | 销毁证据冲突或待重验 | `ID-14` | 无 | `IdentityDestructionPolicy` |
| 可用性 | `ENABLED` → `DISABLED` | `DisableIdentity` 记录生效 | `ID-13`、§4 不变量 16、17 | `EV-ID-09`（集成） | `IdentityAvailabilityPolicy` |
| 可用性 | `DISABLED` → `ENABLED` | `EnableIdentity` 记录生效 | `ID-13`、§4 不变量 16 | `EV-ID-09`（集成） | `IdentityAvailabilityPolicy` |
| 可用性 | 同状态重复停用或启用 | 重复请求 | `ID-13` | 无：追加记录但状态未变化 | `IdentityAvailabilityPolicy` |
| 可用性 | 未知 → 可判定 | 记录读取恢复或冲突消解 | §4 不变量 16、17 | 无 | `IdentityAvailabilityPolicy` |
| 归属 | → `ATTRIBUTED` | 身份属性与签名一致、路径可核验 | `ID-15`、§4 不变量 20、21 | 无：查询派生，不发事件 | `IdentityAttributionPolicy` |
| 归属 | → `UNATTRIBUTED` | 缺身份属性、签名缺失或覆盖不符 | `ID-15`、§4 不变量 20 | 无 | `IdentityAttributionPolicy` |
| 归属 | → `UNKNOWN` | 历史、来源或验证器版本不足 | `ID-09`、`ID-15` | 无 | `IdentityAttributionPolicy` |
| 归属 | → `CONFLICT` | 显式字段与签名不一致、多来源互斥 | `ID-15`、§4 不变量 20 | 无 | `IdentityAttributionPolicy` |
| 操作 | `EDITING` → `REVIEWED` | 用户确认冻结 | `ID-11`、§6.3 | `EV-ID-02`（领域） | `IdentityIntent` |
| 操作 | `EDITING` → `REJECTED` | 可用性或规则不允许 | `ID-13`、[§9.2.4](核心认知-Identity.md#924-本人操作与结果边界) | 无 | `GateIdentityOperation` |
| 操作 | `REVIEWED` → `REJECTED` | 可用性停用或未知 | `ID-13` | 无 | `GateIdentityOperation` |
| 操作 | `REJECTED` → `EDITING` | 重新读取可用性后修改 | `ID-13` | 无 | `IdentityIntent` |
| 操作 | `REVIEWED` → `IN_EXECUTION` | 请求 Wallet 授权或执行 | `ID-11`、§4 不变量 11 | `EV-ID-03`（领域，记录执行引用） | `WalletExecutionPort` |
| 操作 | `REVIEWED` → `CANCELLED` | 用户取消且确认未提交 | §4 不变量 12 | 无 | Wallet 结果映射 |
| 操作 | `IN_EXECUTION` → `COMPLETED` | 业务结果已知且回读完成 | `ID-02` | 无：结果由 `EV-ID-05`、`EV-ID-06`、`EV-ID-07` 证实 | 公共回读 |
| 操作 | `IN_EXECUTION` → `FAILED` | 核实明确失败 | `ID-09` | 无 | 执行结果映射 |
| 操作 | `IN_EXECUTION` → `OUTCOME_UNKNOWN` | 超时、丢回执或无法确认 | `ID-09`、`ID-11` | 无 | 执行结果映射 |
| 操作 | `OUTCOME_UNKNOWN` → `COMPLETED` 或 `FAILED` | 按原 reference 或 TxID 恢复 | `ID-11` | 无 | `ResumeOperation` |
| 操作 | 任意未提交状态 → 作废 | 账户切换提升 `sessionEpoch` | `ID-10` | 无 | `IdentitySession` |

操作层的迁移只描述操作状态，不写业务状态。跨维度优先级：停用优先于写入口与公开组合；销毁优先于停用与启用；重建投影不能清除停用；任何缓存中的 `PUBLISHED`、`ENABLED`、`ACTIVE` 都不能绕过其中任一状态。

### 6.8 事件分类（EV-ID-01~10，领域事件与集成事件）

事件编号、类型与载荷最小集以[§7.11](核心认知-Identity.md#711-identity-相关集成事件)为准；`EV-ID-01`~`EV-ID-03` 是本文定义的领域事件（原客户端领域设计定义），`EV-ID-04`~`EV-ID-10` 是跨域集成事件。

| 编号 | 事件 | 类型 | 方向 | 触发与可信度 | 幂等键与消费方 |
| --- | --- | --- | --- | --- | --- |
| `EV-ID-01` | `WalletIdentityObserved` | 领域事件 | 本域内 | 读取钱包本人身份与能力，附会话来源；不证明公共发布 | 本域会话与本人视图 |
| `EV-ID-02` | `IdentityPublicationRequested` | 领域事件 | 本域内 | 用户确认发布意图；不证明钱包签名或链上生效 | `operationId` |
| `EV-ID-03` | `WalletExecutionRecorded` | 领域事件 | 本域内 | 记录实际 Action、reference 与可得交易；不单独证明网络接受 | `operationId` |
| `EV-ID-04` | `BroadcastResultObserved` | 集成事件 | 消费 | Transaction 获得可追溯提交回执；仍需按链证据核实 | `operationId`/`txid`，本域 |
| `EV-ID-05` | `IdentityPublicationVerified` | 集成事件 | 发布 | 初始声明、身份签名归属与公共 BAP 事实充分 | `txid`；Content、Artifact、Explorer |
| `EV-ID-06` | `ProfileUpdateVerified` | 集成事件 | 发布 | 有效资料更新已核实，附交易与版本，不改变 BAP ID | `txid`；Explorer |
| `EV-ID-07` | `IdentityKeyRotatedVerified` | 集成事件 | 发布 | 轮换授权、旧/新路径与链序已验证，保留路径引用 | `txid`；Content、Artifact、Explorer |
| `EV-ID-08` | `ArtifactBindingVerified` | 集成事件 | 消费 | Artifact 发出的有效关联事实；须先关闭 `OQ-ID-08` | `origin`/`evidenceTxid`，本域 |
| `EV-ID-09` | `IdentityAvailabilityChanged` | 集成事件 | 发布 | 停用或启用记录生效，附 BAP ID、scope、变更后状态、记录引用与生效时点 | `recordId`；Transaction、Content、Artifact、Relationship、Explorer |
| `EV-ID-10` | `IdentityDestructionVerified` | 集成事件 | 发布 | root 签名销毁交易、链序与观测已核实，附 `V-ID-05` | `destroyTxid`；Transaction、Content、Artifact、Relationship、Explorer |

事件必须携带网络与 scope、来源、观测时点及实际交易或 Proof；交易尚未产生时不制造 TxID。消费方按原事件与交易引用幂等重放；schema 与版本策略见 `OQ-ID-13`。本域不定义其他内部事件，投影修订在写事务内完成。

### 6.9 操作状态与未知

| 情况 | 业务状态 | 操作状态 | 用户可见表达 | 保留的证据 |
| --- | --- | --- | --- | --- |
| 查询失败 | 不改 | 未知 | 稍后重试 | 上次已核实结果与时点 |
| 来源冲突 | 不改；投影 `CONFLICT` | 冲突 | 待核实，不选来源 | 各来源证据与差异 |
| 结果未知（证据未齐或执行未决） | 不改 | 待恢复 | 待核实 | 原 reference 或 TxID、观测 |
| 拒绝（规则） | 不改 | 拒绝 | 不符合条件与原因 | 编辑态、拒绝原因 |
| 取消 | 不改 | 取消 | `Cancelled`（确认未提交） | Wallet 操作引用、Review 快照 |
| 停用 | 不改链上状态 | 拒绝 | `IDENTITY_DISABLED` 与生效时点 | 可用性记录 |
| 可用性读取失败 | 不改 | 拒绝并可重试 | `IDENTITY_AVAILABILITY_UNKNOWN` | 上次可用性结论 |
| 销毁 | 不改历史 | 拒绝 | 已销毁与 `V-ID-05` | 销毁证明 |
| 销毁证据不足 | 不改 | 待核实 | `IDENTITY_DESTRUCTION_UNKNOWN` | 候选证据 |
| 归属未定 | 不改 | 未归属、未知或冲突 | 不显示作者 | 签名与路径证据 |
| 账户切换 | 不改 | 作废未提交，保留已提交 | 新账户视图，附原操作恢复入口 | 原账户 Journal |

未知、冲突与部分成功都必须保留来源与时点，不落到任何业务状态上；五类结果（拒绝、取消、不可用、已销毁、结果未知）在界面与 Journal 中分别表达。

### 6.10 归属结果

归属结果只有四种，定义与成立条件见[§6.6](核心认知-Identity.md#66-全部链上业务数据的身份归属)与 `V-ID-06`；本节只写本域的使用口径。

| 结果 | 成立条件 | 下游使用 | 不能推断 |
| --- | --- | --- | --- |
| `ATTRIBUTED` | 存在 identityKey 身份属性（协议显式字段或身份签名）、签名覆盖有效、签名时路径可核验，且唯一指向一个 BAP ID | 可作为该身份的内容、关系或资产展示 | 现实身份、当前密钥所有权 |
| `UNATTRIBUTED` | 缺身份属性、签名缺失、覆盖不符，或协议未定义身份字段且无身份签名 | 不进入个人主页、关系人数或身份时间线 | 该数据没有作者或属于其他身份 |
| `UNKNOWN` | 历史、checkpoint、来源或验证器版本不足 | 保留原因并允许重查 | 未归属 |
| `CONFLICT` | 显式字段与签名不一致、多来源互斥或链序冲突 | 保留各证据，展示待核实 | 可以选其一作为作者 |

归属按原交易与签名时密钥历史重建；reorg、轮换补齐或验证器升级后重放，不把投影中的 `bapId` 或 `valid` 当作证据。

## 七、边界

### 7.1 上下文边界

| 项 | 内容 |
| --- | --- |
| 上下文名称 | Identity，本域唯一模型 |
| 承载方 | Wallet（会话、签名与执行）、OwnWord（意图编排、证据、投影、门禁、可用性记录）、Indexer（观测来源，不承载本域对象） |
| 权威来源 | Bitcoin 与公共 BAP；本人钱包身份与能力经 Wallet 观测，见[§5.1.2](../核心认知-共有.md#512-限界上下文) |
| 承载的子域编号 | `SD-01` |
| 对应业务模块 | Identity |
| 负责 | 意图与 Review、执行引用与恢复、签名归属判定与签名时路径、公共身份与 Profile 与 Proof 的投影、操作回执查询、销毁验证与终态、本地可用性记录与门禁、全链业务数据归属结果 |
| 不负责（承担方） | 原交易接收、幂等与原始证据（Transaction）；链上观测（Chain Query）；Binding、编号与 ownership（Artifact）；内容与关系规则（Content、Relationship）；私钥、交易构造与广播（Wallet）；后台管理（不实现） |
| 绝不放在这里 | 私钥、Seed Phrase、WIF、交易构造与广播、Wallet 会话状态机副本、第二份身份表、Binding 写模型、内容规则、运营账号与权限、链上投影以外的第二份业务状态 |
| 划分依据 | 语言与模型：同一套身份语言下的意图、证据、归属与投影；运行位置不构成模型边界 |

[§5.1.2](../核心认知-共有.md#512-限界上下文) 按领域登记单一 Identity 上下文，与本文一致：一个领域一份模型，运行位置由承载方表达，不构成模型边界。本文未改写任何产品事实。

### 7.2 聚合边界与事务

| 结构 | 什么必须同时正确 | 事务边界 | 跨结构一致性手段 |
| --- | --- | --- | --- |
| 操作结构（会话、意图、Journal） | 会话代次、`operationId` 与原执行一一对应、恢复材料完整 | 意图写入与 Journal 追加在同一本地事务 | 无跨域事务；账户切换按代次作废 |
| 可用性记录 | 追加记录与状态生效、审计字段齐全 | 单记录事务，记录与事件同一事务或 Outbox | 无跨聚合事务；读取序列判定当前状态 |
| 身份、资料与密钥历史投影 | `network+scope+bapId` 唯一、重建幂等 | 单投影幂等写入 | 只依赖已存证据引用与观测 |
| 销毁证明 | 销毁交易、root 归属、签名与链序裁决 | 证据引用写入为单事务 | 与轮换或重组链序比对，必要时保持未决 |
| 归属结果 | 一条链上数据一个结论 | 派生计算，无写事务 | 只读证据与签名时路径 |

### 7.3 模块归属与术语解释权

| 归属 | 拥有内容 | 术语解释权 |
| --- | --- | --- |
| Identity（本文） | 意图、Review、Journal、Draft 的策略；签名归属、签名时路径、身份与 Profile 投影、销毁证明、可用性记录、归属结果 | BAP ID 归属、签名时路径、`IdentityResolution`、`IdentityAvailability`、`DESTROYED`、`V-ID-06`、意图状态 |
| Wallet | 会话、账户、权限、密钥派生、签名与执行 | 授权、钱包执行状态、密钥路径 |
| Transaction | 原交易接收、形状与 TxID 校验、幂等与原始证据 | rawTx、`operationId`、提交结果 |
| Chain Query | 主链归属、确认数、reorg、Ordinal 观测 | 主链归属、观测覆盖 |
| Artifact | Binding、编号、Origin、ownership | Current Binding、Current Artifact、数字 ID 状态 |
| Content、Relationship | 内容、Revision、关系规则与人数 | 内容状态、关系状态 |
| Contracts | API 形状、错误码、事件 schema | 契约字段与错误码 |

单人项目，团队边界按上下文划分，不按人员划分；运行与仓库安排见[职责结构](../../职责结构.md)。

### 7.4 数据一致性约束（会话、意图、Journal、Draft、缓存、回读、账户切换、部分成功）

同一 Identity 或 operation 在会话、意图、Journal、视图与回读之间不能互相矛盾或覆盖。数据来源分层见[§5.3](../核心认知-共有.md#53-事实来源)，状态维度见[§9.2](核心认知-Identity.md#92-identity)。设计系统负责组件、Token、交互与无障碍的一致性，本文不重复。

| 数据层 | 权威或来源 | 一致性约束 |
| --- | --- | --- |
| 会话与账户 | Wallet | 按 `sessionEpoch`、`accountRef` 隔离；账户切换提升代次、作废旧未提交意图；已提交 Journal 保留原账户 |
| 意图与 Review | 本域 | 同一 `operationId` 只对应一笔原执行；Review 确认后冻结，字段或目标改变必须重新 Review |
| Journal 与恢复材料 | 本域 | 只保存实际取得的材料；缺失表达 `UNKNOWN`，不制造 TxID 或引用；意图、Journal 与页面状态指向同一记录 |
| Draft | 本域 | 编辑态，不与公开 Profile 共用一份数据；切换账户即丢弃；保存后以回读更新 |
| 公共查询与回读 | 投影与观测 | 带 source 与 `observedAt`；旧缓存不覆盖已核实的新事实；stale 必须显示或重查 |
| 缓存 | 只读视图 | 不升级为权威；可用性与销毁缓存不得放行停用、销毁或未知状态的操作 |
| 可用性 | 记录序列 | 每次操作前重读；停用不覆盖链上证据或时点；启用不伪造停用期间的事实 |
| 销毁 | `V-ID-05` | 只来自可重放证据；缓存或停用记录不得升级为 `DESTROYED`；reorg 退出时按新回读更新 |
| 多笔子操作 | `operationId` | 每笔独立保存与结论；部分成功不合并为整体成功或失败 |
| 归属 | `V-ID-06` | 只消费归属结果；未归属、未知或冲突显示待核实，不用地址、owner、creator 或自报 `bapId` 补齐 |
| 未知与失效 | 全层 | 保留来源与时点，不把未知当空值或不存在 |

### 7.5 安全与权限

- 平台禁止获取 Private Key、保存 Seed Phrase 或要求输入 WIF；本域不持有 root 密钥。
- 所有签名由 Wallet 完成，每次高影响操作遵循 Wallet Permission；Review 必须显示当前操作 Identity、完整可复制 BAP ID、主要影响与将产生的公开结果（[§6.3](../核心认知-共有.md#63-统一高影响操作流)）。
- 服务侧只解析、验签、观测与投影，不构造待签交易、不接收私钥、不代替钱包广播。
- 账户切换或登出必须终止尚未提交的发布、资料更新、轮换等操作与旧授权；已提交交易保留原归属继续查询，不宣称已撤回；取消后不得用新账户静默继续旧动作（[§10.1](../核心认知-共有.md#101-安全与权限)）。
- 停用与启用是平台维护权限，凭据由部署方管理，不得进入用户端或浏览器，用户端不得用本地存储伪造状态（[§9.2.5](核心认知-Identity.md#925-身份可用性)）。
- 平台不能销毁身份，本域不提供本地启用或恢复入口（[§10.6](../核心认知-共有.md#106-平台责任)）。
- 归属只来自签名、签名时路径与可重放证据；地址、owner、creator、Binding 与自报 `bapId` 不能替代证明（[§4](../核心认知-共有.md#4-全局不变量) 不变量 20、21）。
- 公开响应不回传可用性记录的原因原文与操作方标识。

### 7.6 边界如何随其他六维变化

| 如果… | 边界怎么变 |
| --- | --- |
| 目的依据变化（`SD-01` 类型或 `§5.1.2` 划分变化） | 按新承载子域调整职责；投影键与归属结果不变 |
| 操作结构复杂度上升（多账户并行、离线恢复） | 仍在操作结构内扩字段与代次，不新建业务聚合 |
| 销毁证明关闭且发现可被后续事实覆盖（`OQ-ID-11`） | `DESTROYED` 终态语义按新事实调整；证据与重放模型不变 |
| 可用性扩展为后台管理功能 | 只增加管理与鉴权边界，不改变只追加记录与门禁语义 |
| 归属协议覆盖扩大（`OQ-ID-12`） | 由验证器与 fixtures 扩展，不新增第二套验签 |
| 公共覆盖门槛变化（`OQ-ID-06`） | 只改策略参数与覆盖语义，不改投影键 |
| 事件 schema 定型（`OQ-ID-13`） | 集成事件按契约版本化；领域事件仍留在本域 |
| 需要跨上下文强一致 | 不改写模型，用端口实时查询或事件幂等重放 |

## 验收映射

需求权威条目沿用核心认知的 `§a.b` 编号；Identity 分册保留 §6.1、§6.4、§6.6、§7、§8、§9.2、§10.2、§11、§12，共有分册保留 §3 至 §5、§10.1、§10.5、§10.6、§10.8，§11 的条目按编号引用，不在本文重述。

| 需求权威 | 领域规则 | 验证承载方 |
| --- | --- | --- |
| §5.4、§6.1、§10.8 | `ID-02`、`ID-09`、`ID-11` | `OwnWord`（钱包观测、Review、执行恢复）、`OwnWord`（覆盖、归属、投影） |
| §7.2、§7.3、§11.17 | `ID-01`、`ID-03`、`ID-12` | `OwnWord`（字段映射、校验、Review）、`OwnWord`（声明解析、Profile 投影） |
| §6.4、§11.17 | `ID-04`、`ID-05` | `OwnWord`（Proof 展示、历史结果消费）、`OwnWord`（验签、历史路径、覆盖） |
| §10.8、§11.10 | `ID-10`、`ID-11` | `OwnWord`（账户切换、Journal 恢复）、`Transaction`（证据引用与回执） |
| §11.2、§11.15 | `ID-06`、`ID-07` | `OwnWord`（Binding 展示）、`Artifact`（Binding 事实） |
| §11.4、§11.13、§11.14 | `ID-08` | `OwnWord`（编号展示）、`Artifact` 与 `Indexer`（编号状态） |
| §9.2.5、§11.21、§11.22 | `ID-13` | `OwnWord`（门禁与不可用展示）、`OwnWord`（记录与判定） |
| §9.2.6、§11.23、§11.24 | `ID-14` | `OwnWord`（不发起销毁、展示证据）、`OwnWord`（销毁验证与终态） |

| 编号 | 验收条目 | 领域规则 | 用例 | 场景 | 状态 |
| --- | --- | --- | --- | --- | --- |
| A1 | 证据登记可重放 | 证据引用完整才可重放 | `ConsumeVerifiedEvidence` | 无独立场景 | 应有验证 |
| A2 | 签名覆盖被篡改 | `ID-05`、§4 不变量 15 | `AttributeChainData` | `Modified signed business payload fails identity signature validation` | 应有验证 |
| A3 | 签名材料缺失 | `ID-04`、`ID-09` | `AttributeChainData` | `Missing signing-time history leaves attribution unresolved` | 应有验证 |
| A4 | 公共覆盖不足 | `ID-09`、§4 不变量 14 | `ProjectPublicIdentity` | `Wallet identity action can be requested while public history is unknown`；`Insufficient mainnet history does not become simulated proof` | 应有验证 |
| A5 | 来源冲突 | `ID-09` | `ProjectPublicIdentity` | `Known public identity conflict requires recovery before initialization`；`Ambiguous signing address stays in conflict` | 应有验证 |
| A6 | reorg 后重建 | §4 不变量 14、`ID-02` | `RebuildProjection` | 无独立场景 | 应有验证 |
| A7 | 模拟 scope 隔离 | §4 不变量 14、`ID-02` | `ProjectPublicIdentity` | `A successful mock broadcast is not a verified mainnet publication`；`Insufficient mainnet history does not become simulated proof` | 应有验证 |
| A8 | 停用拒绝新操作 | `ID-13`、§4 不变量 17 | `CheckOperationAdmission` | `Maintained disable blocks new operations inside OwnWord` | 应有验证 |
| A9 | 停用公开读取 | `ID-13`、§4 不变量 17 | `GetPublicIdentity` | `Disabled identity is explicitly unavailable, not missing` | 应有验证 |
| A10 | 启用恢复 | `ID-13`、§4 不变量 16 | `EnableIdentity` | `Enabling restores the same identity without republishing` | 应有验证 |
| A11 | 可用性读取失败 | `ID-13` | `CheckOperationAdmission` | `Availability failure never bypasses or fabricates a suspension` | 应有验证 |
| A12 | 重复停用 | `ID-13` | `DisableIdentity` | `Repeated disable is audited without changing state twice` | 应有验证 |
| A13 | 停用不改链上事实 | `ID-13`、§4 不变量 16 | `DisableIdentity` | `Disable does not change chain facts or other clients` | 应有验证 |
| A14 | 销毁验证 | `ID-14`、`V-ID-05` | `VerifyIdentityDestruction` | `Verified root-signed destruction yields a terminal DESTROYED state` | 应有验证 |
| A15 | 销毁公开读取 | `ID-14`、§4 不变量 19 | `GetPublicIdentity` | `Destroyed identity is reported as destroyed, not missing or disabled` | 应有验证 |
| A16 | 销毁证据不足 | `ID-14`、§4 不变量 18 | `VerifyIdentityDestruction` | `Destruction is never inferred from local state or missing indexer support` | 应有验证 |
| A17 | 已销毁拒绝启用 | `ID-14`、§4 不变量 19 | `EnableIdentity` | `A destroyed identity cannot be re-enabled` | 应有验证 |
| A18 | 销毁冲突与 reorg | `ID-14` | `VerifyIdentityDestruction` | `Conflicting or reorged destruction evidence stays unresolved` | 应有验证 |
| A19 | 归属成功 | `ID-15`、`V-ID-06` | `AttributeChainData` | `Every projected on-chain record has one verified identity attribution` | 应有验证 |
| A20 | 签名缺失或覆盖不符 | `ID-15`、§4 不变量 20 | `AttributeChainData` | `Missing or mismatched signature cannot produce an author` | 应有验证 |
| A21 | 地址、owner、creator 推断 | `ID-15`、§4 不变量 21 | `AttributeChainData` | `Address, owner or self-declared identity cannot replace attribution` | 应有验证 |
| A22 | 轮换后历史归属 | `ID-04`、`ID-15` | `ResolveSigningPathAt` | `Historical signatures remain attributed after a valid key rotation`；`Rotation preserves historical attribution` | 应有验证 |
| A23 | 显式身份字段一致 | `ID-15`、§4 不变量 20 | `AttributeChainData` | `Explicit identityKey attribute agrees with the signature` | 应有验证 |
| A24 | 显式身份字段冲突 | `ID-15`、§4 不变量 20 | `AttributeChainData` | `Explicit identityKey attribute conflicts with the signature` | 应有验证 |
| A25 | 仅签名形式 | `ID-15`、`V-ID-06` | `AttributeChainData` | `Signature-only identity attribute is allowed where the protocol defines no field` | 应有验证 |
| A26 | 状态映射 | `Q-ID-01`、§9.2.2 | `GetPublicIdentity` | `Transport identity result maps to the correct public domain meaning` | 应有验证 |
| A27 | 投影幂等 | `ID-02` | `ProjectPublicIdentity` | `Re-synchronizing identical operation and transaction is idempotent` | 应有验证 |
| A28 | 钱包本地缺失不等于公共不存在 | `ID-02`、`ID-09` | `ProjectPublicIdentity` | `Wallet local absence is not public absence` | 应有验证 |
| A29 | 资料不完整不等于未发布 | `ID-03`、§9.2.3 | `VerifyProfileDeclaration` | `Incomplete public profile is not the same as an unpublished identity` | 应有验证 |
| A30 | 仅 UTXO 花费签名不构成归属 | `ID-05`、§4 不变量 15 | `AttributeChainData` | `UTXO spending proof alone does not establish BAP authorship` | 应有验证 |
| A31 | 后续资料交易取消不回滚前序 | `ID-03` | `VerifyProfileDeclaration` | `Cancelling a later profile transaction does not undo previous transactions` | 应有验证 |
| A32 | 资料 DTO 一一映射 | `ID-03`、§7.3 | `VerifyProfileDeclaration` | `Profile DTO fields map to one domain profile without changing identity type` | 应有验证 |
| A33 | 钱包拒绝或关闭授权 | §9.2.4、§4 不变量 12 | `PublishIdentity` | 无独立场景（契约待补） | 应有验证 |
| A34 | 账户切换时存在未提交意图 | `ID-10`、§4 不变量 11 | `SwitchAccount` | `Switching wallet identity invalidates unsubmitted authorization` | 应有验证 |
| A35 | 账户切换时执行结果未知 | `ID-10`、`ID-11` | `SwitchAccount`、`ResumeOperation` | `Unknown broadcast outcome must be recovered by the original transaction` | 应有验证 |
| A36 | 重复点击发布 | 同一 `operationId` 只一次 Wallet 调用 | `PublishIdentity` | 无独立场景 | 应有验证 |
| A37 | 丢回执或超时 | `ID-11`、§6.3 | `ResumeOperation` | `Unknown broadcast outcome must be recovered by the original transaction` | 应有验证 |
| A38 | HTTP 成功但公共回读未完成 | `ID-02` | `GetPublicIdentity` | 无独立场景 | 应有验证 |
| A39 | Journal 恢复 | `ID-11` | `ResumeOperation` | 无独立场景 | 应有验证 |
| A40 | 意图、Journal 与页面状态一致 | `ID-11`、§7.4 | `PublishIdentity` | 无独立场景 | 应有验证 |
| A41 | 本地缓存与公共回读 | `ID-02`、§7.4 | `GetPublicIdentity` | 无独立场景 | 应有验证 |
| A42 | ProfileDraft 与公开 Profile | `ID-03` | `UpdateBapProfile` | 无独立场景 | 应有验证 |
| A43 | 多笔子操作 | `ID-03`、§7.4 | `UpdateBapProfile` | 无独立场景 | 应有验证 |
| A44 | 可用性缓存 | `ID-13` | `CheckOperationAdmission` | 无独立场景 | 应有验证 |
| A45 | 已销毁身份存在停用记录 | `ID-14`、`ID-13` | `GetPublicIdentity` | 无独立场景 | 应有验证 |
| A46 | Profile 类型声明变更 | `ID-12`、§12.7 | `VerifyProfileDeclaration` | `Changing profile type requires an explicit identity declaration policy` | 应有验证 |

BDD 场景文件：[identity.feature](../../contracts/acceptance/identity.feature)、[artifact.feature](../../contracts/acceptance/artifact.feature)、[supporting.feature](../../contracts/acceptance/supporting.feature)。状态列区分「应有验证」与「已通过」；以上均为设计断言，尚未执行。

## 待确认事项

| 编号 | 事项 | 拥有方 | 关闭证据 | 未关闭的影响 |
| --- | --- | --- | --- | --- |
| `OQ-ID-01` | 当前 Wallet Action 不返回 actionId 或 reference，跨会话恢复未实现 | Wallet Adapter | 固定版本 Action 的实际返回材料，或补持久关联适配 | 恢复只能依赖 TxID，跨会话可能长期保持未知 |
| `OQ-ID-02` | `operationId` 与 Wallet 记录的关联方式未定 | Identity 与 Wallet Adapter | 实际调用样例与恢复测试 | 同一 `operationId` 的去重与恢复无法验证 |
| `OQ-ID-03` | Profile 多笔交易的恢复顺序与部分成功展示未验证 | Identity | 多笔 fixtures 与账户切换测试 | 部分成功可能被误表达为整体成功 |
| `OQ-ID-04` | 停用状态的用户可见说明、申诉引导与维护通知渠道未定 | Identity 与平台维护 | 文案与流程评审、可用性状态样例 | 不可用表达可能被理解为未发布 |
| `OQ-ID-05` | 销毁状态的公开文案、历史内容展示与作者标记未定；参考实现无销毁 Action | Identity 与 BAP 验证器 | 文案评审、销毁交易样例与真实回读 | 销毁展示缺少可验收样例 |
| `OQ-ID-06` | 公共未发布覆盖门槛、来源与时点语义未定 | Identity 与 Indexer | 覆盖定义与故障注入样例 | 保持 `UNKNOWN` 而非 `NOT_PUBLISHED` |
| `OQ-ID-07` | Rotation 生效链序、同块顺序与未确认交易处理未定 | Identity 与 BAP 验证器 | 旧/新签名与乱序向量 | 轮换后历史归属保持未决 |
| `OQ-ID-08` | Binding 公共验证契约与摘要读取未定 | Artifact 与 Indexer | Binding fixtures 与验证器 | 组合视图只返回未核验摘要 |
| `OQ-ID-09` | 真实 Indexer 与节点响应、reorg 观测未核实 | Chain Query | 固定版本响应与重组样例 | 观测与重建按待核实处理 |
| `OQ-ID-10` | 停用与启用的操作方标识、数据访问权限、变更审批与审计访问未定；本期无管理接口 | 平台工程与安全负责人 | 数据维护操作规程、权限矩阵与审计样例（[§12.9](核心认知-Identity.md#12-待确认)） | 只保留记录结构，不暴露入口 |
| `OQ-ID-11` | 销毁交易解析、root 归属与签名、与轮换或重组的链序、reorg、销毁是否可逆及索引支持均未核实 | BAP 验证器与 Indexer | 真实交易向量、乱序与重组样例（[§12.10](核心认知-Identity.md#12-待确认)） | 保持 `ACTIVE`/`UNKNOWN`，不显示已销毁 |
| `OQ-ID-12` | 全链归属的协议覆盖、主网历史与 checkpoint、第三方数据规则未核实 | Identity 与验证器、Indexer | 各协议真实交易向量、轮换与重组 fixtures（[§12.11](核心认知-Identity.md#12-待确认)） | 未覆盖数据保持未归属或 `UNKNOWN` |
| `OQ-ID-13` | 集成事件 schema 与版本策略未定义 | Identity 与 Contracts | 事件 schema 与兼容性样例 | 消费方按交易或记录引用幂等重放 |

## 编号迁移（D-FE/D-BE → D-ID、OQ-BE → OQ-ID）

原编号只用于追溯，不再在新文档中使用；正文只用 `D-ID-*` 与 `OQ-ID-*`。

**D-FE → D-ID**

| 原编号 | 新编号 | 对象 | 说明 |
| --- | --- | --- | --- |
| `D-FE-01` | `D-ID-01` | `IdentitySession` | 保留操作结构定位，不再是独立聚合根 |
| `D-FE-02` | `D-ID-02` | `IdentityIntent` | 保留操作结构定位，不再是独立聚合根 |
| `D-FE-03` | `D-ID-03` | `ReviewSnapshot` | 值对象，依附意图 |
| `D-FE-04` | `D-ID-04` | `OperationJournal` | 持久化实体，依附意图 |
| `D-FE-05` | `D-ID-05` | `ProfileDraft` | 编辑态，绑定会话代次 |
| `D-FE-06` | `D-ID-06` | `AvailabilityView` | 只读视图，不缓存为权威 |
| `D-FE-07` | `D-ID-07` | `DestructionView` | 只读视图，不提供恢复入口 |

**D-BE → D-ID**

| 原编号 | 新编号 | 对象 | 说明 |
| --- | --- | --- | --- |
| `D-BE-01` | `D-ID-08` | `AttributionEvidence` | 证据引用，不保存原交易正文 |
| `D-BE-02` | `D-ID-09` | `SignatureAttribution` | 验证结果值对象 |
| `D-BE-03` | `D-ID-10` | `IdentityProjection` | 读模型，可重建 |
| `D-BE-04` | `D-ID-11` | `ProfileProjection` | 读模型，可重建 |
| `D-BE-05` | `D-ID-12` | `IdentityKeyHistoryProjection` | 读模型，按有效链序 |
| `D-BE-06` | `D-ID-13` | `SigningPathAt` | 领域服务 |
| `D-BE-07` | `D-ID-14` | `IdentitySigningPath` | 值对象，承载原 `ID-A02`~`ID-A04` 结构 |
| `D-BE-08` | `D-ID-15` | `IdentityAttributionPolicy` | 领域服务 |
| `D-BE-09` | `D-ID-16` | `IdentityAvailabilityRecord` | 唯一可写结构，只追加 |
| `D-BE-10` | `D-ID-17` | `IdentityAvailabilityPolicy` | 领域服务 |
| `D-BE-11` | `D-ID-18` | `IdentityDestructionPolicy` | 领域服务 |
| `D-BE-12` | `D-ID-19` | `IdentityDestructionProof` | 证据引用，只读 |
| `D-BE-13` | `D-ID-20` | `IdentityAttribution` | 归属结果，只读 |
| `D-BE-14` | `D-ID-21` | `IdentityAvailabilityView` | 只读组合视图 |

**OQ-FE → OQ-ID**

| 原编号 | 新编号 | 事项 | 说明 |
| --- | --- | --- | --- |
| `OQ-FE-01` | `OQ-ID-01` | Wallet Action 返回材料不足，跨会话恢复未实现 | 合并后仍属本域操作状态与 Wallet 协作 |
| `OQ-FE-02` | `OQ-ID-02` | `operationId` 与 Wallet 记录关联未定 | 同上 |
| `OQ-FE-03` | `OQ-ID-03` | Profile 多笔恢复顺序与部分成功展示 | 同上 |
| `OQ-FE-04` | `OQ-ID-04` | 停用状态的用户可见说明与通知渠道 | 与可用性展示合并 |
| `OQ-FE-05` | `OQ-ID-05` | 销毁状态的公开文案与历史展示 | 与销毁展示合并 |

**OQ-BE → OQ-ID**

| 原编号 | 新编号 | 事项 | 说明 |
| --- | --- | --- | --- |
| `OQ-BE-01` | `OQ-ID-06` | 公共未发布覆盖门槛与来源语义 | 保持 |
| `OQ-BE-02` | `OQ-ID-07` | Rotation 生效链序与同块顺序 | 保持 |
| `OQ-BE-03` | `OQ-ID-08` | Binding 公共验证契约与摘要读取 | 保持 |
| `OQ-BE-04` | `OQ-ID-09` | 真实 Indexer 与节点响应、reorg 观测 | 保持 |
| `OQ-BE-05` | `OQ-ID-10` | 停用与启用的操作方、权限与审计 | 保持 |
| `OQ-BE-06` | `OQ-ID-11` | 销毁交易解析、链序与可逆性 | 保持 |
| `OQ-BE-07` | `OQ-ID-12` | 全链归属协议覆盖与历史证明 | 保持 |
| `OQ-BE-08` | `OQ-ID-13` | 集成事件 schema 与版本策略 | 保持 |


## 依据

- 核心认知：[核心认知 · Identity](核心认知-Identity.md)（§6.1、§6.4、§6.6、§7、§8、§9.2、§10.2、§11、§12）与[核心认知 · 共有](../核心认知-共有.md)（§2、§3、§4、§5.1、§5.2、§5.3、§5.4、§6.3、§10.1、§10.6、§10.8）。
- 合并来源：[Identity 跨端领域契约](领域设计-Identity-v0.4.0-20261117-175100.md)、[Identity 客户端领域设计](领域设计-Identity-前端-v0.4.0-20261120-114539.md)、[Identity 服务侧领域设计](领域设计-Identity-后端-v0.4.0-20261120-114539.md)；三份保留原文，本文取代其作为 SD-01 的领域模型。
- 协作方向：[上下文映射](../上下文映射-v0.4.0-20261117-175100.md)、[子域与上下文清单](../子域清单.md)。
- 支撑边界：[支撑域领域设计](../supporting/领域设计-支撑域-v0.4.0-20261118-141904.md)（Wallet 端口与执行状态）。
- 契约与验收：[Contracts](../../contracts/README.md)、[OpenAPI](../../contracts/openapi/ownword-generated-v0.4.0-20261126-1800.yaml)、[Identity BDD](../../contracts/acceptance/identity.feature)、[Artifact BDD](../../contracts/acceptance/artifact.feature)、[支撑域 BDD](../../contracts/acceptance/supporting.feature)。
- 实现映射：[Identity 实现设计（`OwnWord` 客户端）](../../frontend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)、[Identity 代码结构设计（`OwnWord` 服务）](../../backend/identity/代码结构设计-Identity-v0.4.0-20261126-163000.md)。
- 产品范围：[PRD v0.4.0](../../prd/v0.4.0/设计文档v0.4.0-个人主页-20260918.md)、[Identity v0.1 PRD](../../prd/v0.1/设计文档v0.1.md)。
- 协议取证：[reference 说明](../../../../../reference/README.md)与[来源锁定清单](../../../../../reference/sources.lock.json)；BAP 身份创建与销毁示例见 [BAP PROTOCOL](../../../../../reference/bap-master/bap-master/PROTOCOL.md)。
