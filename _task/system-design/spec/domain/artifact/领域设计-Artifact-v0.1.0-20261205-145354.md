# Artifact 领域设计（OwnWord v0.1.0）

> 状态：needs-review。本文按七维组织目的、结构、功能、关系、属性、状态、边界，并附验收映射、待确认与依据；七维齐全、无占位章节，但仍是待评审草案；文中引用的 `OQ-AR-*` 在「待确认」一节给出拥有方、关闭证据与未关闭影响。
> 定位：本文是 `SD-03` Artifact 的唯一领域设计；一个领域一个上下文，不按执行端拆模型（[共有核心认知 §5.1.2](../核心认知-共有.md#512-限界上下文)）。术语、实体与属性、关系、业务状态、事件与不变量由[核心认知 · Artifact](核心认知-Artifact.md)与[核心认知 · 共有](../核心认知-共有.md)定义，两文件保留原 `§a.b` 编号；本文只回答为什么这样、谁来编排、失败怎么办、范围到哪，不复制核心定义表。
> 产品目标：`v0.1.0`（Artifact / Inscription Number / Identity Signature / Binding），属于当前 `v0.1.0` 交付范围；行为依据为 [Artifact 历史 PRD（原 v0.3.0 命名）](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md)。
> 事实来源优先级：核心认知（共有 + Artifact）> [Artifact 原型](../../../../../designs/own-word-prototype-pick/artifact-model.js)（产品事实）> Artifact 历史 PRD（原 v0.3.0）> [Identity 领域设计](../identity/领域设计-Identity-v0.1.0-20261126-150643.md)与 Content 领域设计（结构参照）> [支撑域设计](../supporting/领域设计-支撑域-20261118-141904.md) > 最新分支代码（实现基线）> `reference`（协议事实）。
> 基线：设计取证时点为 2026-12-05；四仓均在 `dev`：根仓库 `ownword` `5dd7ce60`、原型 `own-word-prototype-pick` `7e093a09`（v0.4.0-r6 载体中的 Artifact 模块）、前端 `ownword-web` `58923283`、后端 `metanet4j-component` `280ecfe5`；取证时最新 dev 仍无 Artifact 业务代码。
> 实现状态（2026-12-17）：Artifact 创建、读取、幂等与结果页已实现并合入 `dev`；BAP 归属与转移方案待实施；编号查询（SUP-10）与 Ordinal 来源仍未闭环。本文按目标结构书写，未实施部分不代表已实现或已验证。
> 环境与仓库：运行位置、部署与代码仓库安排见[职责结构](../../职责结构.md)；接口形状见 [Contracts](../../contracts/README.md)；代码映射见 Frontend / Backend 实现设计。本文不写 HTTP 路径、类名、表名、DTO 字段与组件。
> 状态归属（2026-12-10 裁决）：Artifact 操作记录由后端统一持久化并提供未决查询；前端不保存本地 `OperationJournal`。本文 `D-AR-03` 指服务端操作记录，不再是客户端 IndexedDB 实体。

## 0. 2026-12-17 归属修订

> 本节优先于后文旧归属、ownership 分层与按地址转移的表述；冲突时以本节和[改造方案](../../backend/artifact/改造方案-Artifact-BAP转移与归属-20261217-171608.md)为准。

- 归属只按 `ownerBapId`：CREATE 的创建者 BAP 为初始 owner；TRANSFER 后为最新 `toBapId`；
  无 TRANSFER 时沿用 `projection.createdBapId`。
- `artifact_projection` 只保留创建快照：`created_txid/created_outpoint/created_owner_address/created_bap_id`；
  不再保存 `owner/current_outpoint/ownership_status/source/observed_at`。
- 新增 `ArtifactTransferLedger`（`D-AR-17`）：记录 TRANSFER/BIND/REMOVE 的输出移动；
  `TRANSFER` 改变 ownerBapId，`BIND/REMOVE` 不改变 ownerBapId，但更新当前 outpoint。
- 转移为 BAP → BAP：接收方 BAP Artifact 地址 由 Identity 地址接口解析；1-sat 输出锁到该地址，
  MAP 写 `app=ownword/type=artifact-transfer/origin/toBapId`；转移必须带 BAP 身份签名 + owner 花费签名。
- BIND 只做 Current 选择；只有 `binding.bapId == ownerBapId` 时 Current 有效；转移后旧 Binding 转历史。
- 广播即视为转移生效；前端发送事件，后端实时校验 rawTx 并更新；本轮不做定时任务。
- BAP Artifact 地址按 BAP 当前可签名地址解析（默认 signing address）；不使用 rootAddress。轮换后新转移用新地址，归属不变（`OQ-AR-15`）。重组暂不处理，登记为 `OQ-AR-13` 待办。

## 定义引用表

本文使用、但不定义的编号如下；只登记含义与锚点，字段表、状态表与规则正文以核心认知为准。核心认知未提供的聚合、端口与领域事件编号见 §2.5 与 §6.6，核心编号不由本文发明。

**功能（`F-AR`）**

| 编号 | 含义 | 核心锚点 |
| --- | --- | --- |
| `F-AR-01` | ArtifactInventory：库存视图，区分 Current、其他持有与关联历史 | [§6.1](核心认知-Artifact.md#61-mvp) |
| `F-AR-02` | CreateArtifact：草稿、Review、逐笔签名与创建；不自动 BIND | [§6.1](核心认知-Artifact.md#61-mvp) |
| `F-AR-03` | SetCurrentArtifact：设为 Current，旧关联转历史 | [§6.1](核心认知-Artifact.md#61-mvp) |
| `F-AR-04` | GetArtifactDetail：详情与 Proof 分层展示 | [§6.1](核心认知-Artifact.md#61-mvp) |
| `F-AR-05` | ObserveInscriptionNumber：编号观测与状态判定 | [§6.1](核心认知-Artifact.md#61-mvp) |
| `F-AR-06` | TransferArtifact：选择接收 BAP、解析 BAP Artifact 地址、BAP → BAP 转移与归属更新 | [§6.1](核心认知-Artifact.md#61-mvp) |
| `F-AR-07` | RemoveOrReplaceBinding：移除或替换关联，只改关联 | [§6.1](核心认知-Artifact.md#61-mvp) |
| `F-AR-08` | FindArtifactByNumber：数字 ID 查找，`165` 与 `#165` 等价 | [§6.1](核心认知-Artifact.md#61-mvp) |

**实体（`E-AR`）与值对象／证据（`V-AR`）**

| 编号 | 含义 | 核心锚点 |
| --- | --- | --- |
| `E-AR-01` | `BapNFT`：Artifact 产品实体，Inscription ID 是资产身份 | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `E-AR-02` | `IdentityNFTBinding`：BAP Identity 与 Origin 资产的关联记录 | [§7.7](核心认知-Artifact.md#77-identitynftbinding) |
| `V-AR-01` | InscriptionNumberObservation：带来源、覆盖与时点的编号观测 | [§7.12](核心认知-Artifact.md#712-值对象证据与查询模型) |
| `V-AR-02` | BindingEligibility：从 Origin、ownership、编号与现有 Binding 派生的资格 | [§7.12](核心认知-Artifact.md#712-值对象证据与查询模型) |
| `V-AR-03` | ArtifactProof：创建、关联、转移各层证据引用 | [§7.12](核心认知-Artifact.md#712-值对象证据与查询模型) |
| `V-AR-04` | ContentPreviewSafety：内联预览或仅类型，附检查结论 | [§7.12](核心认知-Artifact.md#712-值对象证据与查询模型) |
| `V-AR-05` | ArtifactOperationResult：逐笔操作结果 | [§7.12](核心认知-Artifact.md#712-值对象证据与查询模型) |

**查询结果（`Q-AR`）**

| 编号 | 含义 | 核心锚点 |
| --- | --- | --- |
| `Q-AR-01` | NumberLookupResult：查找结论、阶段与来源，含输入无效与服务错误 | [§7.12](核心认知-Artifact.md#712-值对象证据与查询模型) |
| `Q-AR-02` | ArtifactInventoryView：三组库存引用与覆盖时点 | [§7.12](核心认知-Artifact.md#712-值对象证据与查询模型) |
| `Q-AR-03` | ArtifactDetailView：详情聚合视图，不拥有新事实 | [§7.12](核心认知-Artifact.md#712-值对象证据与查询模型) |

**集成事件（`EV-AR`）**

| 编号 | 含义 | 核心锚点 |
| --- | --- | --- |
| `EV-AR-01` | ArtifactCreated：创建交易已核实且资产可读 | [§7.13](核心认知-Artifact.md#713-artifact-相关集成事件) |
| `EV-AR-02` | InscriptionNumberObserved：编号观测成功且来源齐备 | [§7.13](核心认知-Artifact.md#713-artifact-相关集成事件) |
| `EV-AR-03` | ArtifactBindingChanged：`ACTIVE` 关联建立或结束 | [§7.13](核心认知-Artifact.md#713-artifact-相关集成事件) |
| `EV-AR-04` | ArtifactOwnershipObserved：ownership 在已核实与待核实之间变化 | [§7.13](核心认知-Artifact.md#713-artifact-相关集成事件) |
| `EV-AR-05` | ArtifactTransferred：转移事件校验通过或实时查询确认，ownerBapId/outpoint 更新 | [§7.13](核心认知-Artifact.md#713-artifact-相关集成事件) |

**关系（`REL`）**

| 编号 | 含义 | 核心锚点 |
| --- | --- | --- |
| `REL-06` | BAP Identity binds BapNFT：1 : N 历史关联，经 `E-AR-02` 表达 | [§8](核心认知-Artifact.md#8-关系) |
| `REL-07` | BAP Identity current artifact：同一 BAP ID 的 `ACTIVE` 唯一 | [§8](核心认知-Artifact.md#8-关系) |
| `REL-08` | BapNFT current associated identity：同一 Origin 的有效当前 BAP ID 唯一 | [§8](核心认知-Artifact.md#8-关系) |
| `REL-AR-01` | BapNFT observed as `V-AR-01`：1 : 0..N 观测 | [§8](核心认知-Artifact.md#8-关系) |
| `REL-AR-02` | BapNFT transferred by TransferEvidence：按 TxID 定位 | [§8](核心认知-Artifact.md#8-关系) |
| `REL-AR-03` | IdentityNFTBinding references BAP Identity 与 BapNFT：两侧可核实才 `ACTIVE` | [§8](核心认知-Artifact.md#8-关系) |

**规则标识（`AR`，规则本体见 [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引)）**

| 编号 | 含义 | 核心锚点 |
| --- | --- | --- |
| `AR-01` | 有效 1Sat Inscription 必须位于 1-satoshi Output | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-02` | Origin 定义；大于 1 satoshi 输出后失效并产生新 Origin | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-03` | 转移前输出新鲜性与 BEEF，禁止复用历史 outpoint | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-04` | Binding 授权、`ACTIVE` 双向唯一与历史保留 | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-05` | Current 资格与派生资格原因 | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-06` | 编号只由 Indexer 回填，禁止本地发号、预估或按时间推测 | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-07` | 确认数只统计铭文交易，转移交易确认数不替代 | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-08` | 重组只降级与重解析，不删除资产、不改变 Inscription ID | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-09` | 账户切换、旧授权与旧响应处理 | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-10` | 内容预览安全与元数据纯文本展示 | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-11` | creator、signer、owner 与 Binding 不互推 | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-12` | 转移输入为接收方 BAP ID；BAP Artifact 地址 由 OwnWord 解析并锁定 1-sat 输出；禁止用编号、任意地址或 BAP ID 字符串替代解析结果 | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-13` | 数字 ID 以十进制字符串解析与查找 | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-14` | 未知、未找到与服务错误分别表达 | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-15` | 操作记录与结果未知时阻止冲突写入 | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-16` | 创建、编号分配、编号稳定与设为 Current 是不同结果 | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-17` | BAP 归属由 Identity 判定，Artifact 不自建验签或地址映射 | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-18` | Inscription Number 不是资产主键；查找先定位资产再核验 Binding | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-19` | 平台不持有私钥与资产所有权，不本地发号 | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |
| `AR-20` | 读取失败不等于不存在，不得用空值或缓存冒充已核实事实 | [§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引) |

**`BapNFT` 属性（`AR-A`）**

| 编号 | 含义 | 核心锚点 |
| --- | --- | --- |
| `AR-A01` | `inscriptionId`：资产身份与路由定位键，唯一不可变 | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A02` | `inscriptionNumber`：十进制字符串，确认后存在，不是资产主键 | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A03` | `numberStatus`：编号派生状态，与产品、ownership、Binding 状态分开 | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A04` | `numberConfirmations`：铭文交易确认数 | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A05` | `numberObservedAt`：编号、确认数与归属的最近成功观测时点 | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A06` | `ordinalNumber`：satoshi 编号，超出安全整数范围仍须保真 | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A07` | `origin`：单聪输出链起点，关联与查询的领域定位键 | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A08` | `currentOutpoint`：当前持有输出，过期不得用于转移或资格判定 | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A09` | `currentSequence`：转移链位置，不用于推算编号、确认数或 ownership | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A10` | `contentType`：原始 MIME，用于预览安全判定 | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A11` | `contentUri`：内容读取引用，不替代内容字节或 ownership 证据 | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A12` | `inscriptionName`：铭文原始名称，创建后不随 MAP 更新 | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A13` | `mapName`：沿转移链合并的当前 MAP 名称 | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A14` | `owner`：当前输出控制者观测，不等于 BAP ID、creator 或归属 | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A15` | `creator`：创建操作的操作身份，只由 Identity 归属结果确定 | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A16` | `status`：Artifact 产品状态，不是链上或编号状态 | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A17` | `createdAt`：创建交易证据时点，不可变 | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A18` | `ownerBapId`：当前 owner BAP，CREATE 为创建者，TRANSFER 后为 toBapId | [§7.6](核心认知-Artifact.md#76-bapnft) |
| `AR-A19` | `transfer`：最近一次转移的证据引用，未知时只存待核实记录 | [§7.6](核心认知-Artifact.md#76-bapnft) |

**`IdentityNFTBinding` 属性（`AR-B`）**

| 编号 | 含义 | 核心锚点 |
| --- | --- | --- |
| `AR-B01` | `bapId`：关联身份，取完整 BAP ID 原值 | [§7.7](核心认知-Artifact.md#77-identitynftbinding) |
| `AR-B02` | `origin`：关联资产的 Origin 定位键 | [§7.7](核心认知-Artifact.md#77-identitynftbinding) |
| `AR-B03` | `inscriptionId`：关联资产定位键，与 Origin 不得互推 | [§7.7](核心认知-Artifact.md#77-identitynftbinding) |
| `AR-B04` | `state`：`ACTIVE / HISTORICAL / INVALID`；`UNBOUND` 是派生聚合状态 | [§7.7](核心认知-Artifact.md#77-identitynftbinding) |
| `AR-B05` | `startedAt`：关联生效的证据时点 | [§7.7](核心认知-Artifact.md#77-identitynftbinding) |
| `AR-B06` | `endedAt`：关联结束的证据时点 | [§7.7](核心认知-Artifact.md#77-identitynftbinding) |
| `AR-B07` | `endReason`：`REPLACED / REMOVED / TRANSFERRED / ORIGIN_INVALID / IDENTITY_UNAVAILABLE` | [§7.7](核心认知-Artifact.md#77-identitynftbinding) |
| `AR-B08` | `replacedBy`：后任资产或后任 Binding 引用，不得指向另一 BAP ID | [§7.7](核心认知-Artifact.md#77-identitynftbinding) |
| `AR-B09` | `authorization`：授权与公开证据引用，缺失不得视为有效 | [§7.7](核心认知-Artifact.md#77-identitynftbinding) |
| `AR-B10` | `observation`：网络与 scope、来源、观测时点与覆盖 | [§7.7](核心认知-Artifact.md#77-identitynftbinding) |

**状态与结果边界（核心 §9.4）**

| 编号 | 含义 | 核心锚点 |
| --- | --- | --- |
| 产品生命周期 | `DRAFT / CREATING / CREATED / CANCELLED / FAILED / UNKNOWN` | [§9.4.1](核心认知-Artifact.md#941-artifact-产品生命周期) |
| 编号状态 | `NUMBER_PENDING / NUMBER_RESOLVING / NUMBER_ASSIGNED / NUMBER_STABLE / NUMBER_REORGED / NUMBER_UNVERIFIED` | [§9.4.2](核心认知-Artifact.md#942-编号状态) |
| Binding 系统状态 | `ACTIVE / HISTORICAL / INVALID`，`UNBOUND` 为派生聚合状态 | [§9.4.3](核心认知-Artifact.md#943-binding-系统状态) |
| Binding 用户状态与资格原因 | Not Used / Current / Historical / Unavailable；4 类资格原因 | [§9.4.4](核心认知-Artifact.md#944-binding-用户状态与关联资格) |
| 归属 | `ownerBapId` + 账本状态 `BROADCAST / CONFIRMED / REORGED / INVALID` | [§9.4.5](核心认知-Artifact.md#945-bap-归属) |
| 结果边界与操作异常 | 结果分离、部分成功、未知与账户切换的处理边界 | [§9.4.6](核心认知-Artifact.md#946-结果边界与操作异常) |

**待确认条目（核心 §12）**

| 编号 | 含义 | 核心锚点 |
| --- | --- | --- |
| 第 1 条 | metanet4j 编号 API（编号解析、按编号查找、Origin 与输出追踪、确认数与重组）未定 | [§12](核心认知-Artifact.md#12-待确认) |
| 第 4 条 | OwnWord Binding 协议编码、版本、canonical 载荷与验证器 | [§12](核心认知-Artifact.md#12-待确认) |
| 第 5 条 | 普通 Ordinal 转移没有携带 BAP 身份签名的封装 | [§12](核心认知-Artifact.md#12-待确认) |
| 第 6 条 | 库存来源与覆盖：钱包持仓、公共索引或两者组合 | [§12](核心认知-Artifact.md#12-待确认) |
| 第 7 条 | 内容预览安全与内容读取的成文契约 | [§12](核心认知-Artifact.md#12-待确认) |
| 第 8 条 | 编号、ownership 与关联历史的存储与索引覆盖 | [§12](核心认知-Artifact.md#12-待确认) |
| 第 9 条 | Artifact 操作的归属证据与 Binding 的链上表达 | [§12](核心认知-Artifact.md#12-待确认) |

## 一、目的

### 1.1 职责依据

| 项 | 内容 |
| --- | --- |
| 子域编号与类型 | [§5.1.1](../核心认知-共有.md#511-子域类型) `SD-03` Artifact，核心域；判定依据为[§3](../核心认知-共有.md#3-目标)第 6、7 项 |
| 模块职责 | [§5.1](../核心认知-共有.md#51-模块) Artifact 行：资产集合、创建、数字 ID 状态、Binding 与转移 |
| 权威来源 | [§5.1.2](../核心认知-共有.md#512-限界上下文) Artifact 行：Bitcoin 与 Indexer；创建、编号与 Origin 追踪、Binding 验证、Transfer |
| 支撑能力责任 | [§5.4](../核心认知-共有.md#54-支撑能力与产品领域的责任)：Wallet 提供授权、签名与交易执行；Transaction 与 Chain Query 提供原交易、链状态、Ordinal 输出/花费/Origin/历史与覆盖；本域负责 Review 冻结、恢复材料、结果判定与数字 ID、Binding 的产品规则 |
| 投入深度 | 深模型：创建、编号观测、关联资格、双向唯一、转移后重验与结果边界按核心认知 §7、§9 完整表达，不做“够用即可”的简化 |
| 分类依据 | 去掉本域，[§3](../核心认知-共有.md#3-目标) 第 6、7 项消失：数字 ID 的可记忆性、把资产关联到身份并公开可查、离开平台后资产仍归本人且可被独立验证 |
| 上下文登记 | [§5.1.2](../核心认知-共有.md#512-限界上下文) 已按领域登记单一 Artifact 上下文；本文不按执行端拆模型，运行位置用「承载方」表达 |
| 规则索引归属 | 本域规则使用 `AR-01..20`（[§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引)）；[Identity 核心认知 §10](../identity/核心认知-Identity.md) 以 `ID-07`、`ID-08` 索引同一 Current Binding 与编号规则；这两个规则编号归属 Identity 索引体系，规则本体在 Artifact 分册，本文不改写、不另立 |

去掉本域会消失的用户能力是：用一个短数字找到某件资产、知道它当前属于哪个已验证身份、并在转移或关联失效后仍能判断“它还可用吗”。Identity 与 Content 不因本域缺失而不可用（[§4 全局不变量](../核心认知-共有.md#4-全局不变量)第 3 项）。

### 1.2 支撑的产品目标

Artifact 能力在 v0.1.0 的目标是“以 Inscription Number 作为可记忆数字 ID，让他人找到当前关联的 BAP Identity，并判断它是否已分配、是否稳定、当前关联谁、是否仍可使用”（[PRD §1](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md#1-版本目标)）。本域把它落成两条产品主张：**可记忆数字 ID** 与**可验证关联**。功能定义见[核心认知 §6.1](核心认知-Artifact.md#61-mvp)，本文只写各功能怎样服务这两条主张：

- `F-AR-01` 库存：把“当前数字 ID、其他钱包持有、关联历史”分开计数，是数字 ID 可记忆性的入口；读取失败与空库存分别表达。
- `F-AR-02` 创建：内容与名称经 Review 冻结、由钱包逐笔签名上链，产生可独立验证的资产；创建不表示编号已分配或已关联（`AR-16`）。
- `F-AR-03` 设为 Current：把资产与某个 BAP ID 关联并保持双向唯一（`REL-07`、`REL-08`），切换保留历史。
- `F-AR-04` 详情：编号状态、关联身份、内容、持有与 Proof 分层展示，让“可验证关联”可读；creator、signer、owner 不充当关联身份（`AR-11`）。
- `F-AR-05` 编号观测：数字 ID 由链上收录顺序回填，含 5/6 确认边界与重组降级；不本地发号（`AR-06`、`AR-08`）。
- `F-AR-06` 转移：离开平台后资产仍归本人的前提是所有权可转移；转移结果与关联重验分开表达。
- `F-AR-07` 移除/替换：关联失效后恢复身份页可用状态，资产、身份与历史不被删除（[§9.4.4](核心认知-Artifact.md#944-binding-用户状态与关联资格)）。
- `F-AR-08` 查找：任何人用数字串找回资产与当前关联身份；全程按字符串处理，先定位资产再核验 Binding（`AR-18`）。

三个边界决定了“支撑到什么程度”：创建成功、编号分配、编号稳定与设为 Current 是**四个独立结果**，各自反馈（[§6.7](核心认知-Artifact.md#67-结果边界)）；编号稳定阈值 6 个确认是产品策略而非链上保证（[§9.4.2](核心认知-Artifact.md#942-编号状态)）；OwnWord Binding 协议已由 2026-12-05 用户裁决（[决策记录](决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)）为上链的 OwnWord 独有协议；“可验证关联”指 OwnWord 按该协议验证，其他客户端不保证理解，不能宣称公开标准。

### 1.3 投入深度与明确不追求

深模型覆盖四处：关联资格与双向唯一（`V-AR-02`、`AR-04`、`AR-05`）；编号观测、确认边界与未知/重组的区分（`V-AR-01`、`AR-06`、`AR-08`）；BAP 归属、转移账本与 Current 失效（`AR-03`、`AR-A18`、`AR-A19`）；操作相位、部分成功与结果未知的恢复边界（[§9.4.6](核心认知-Artifact.md#946-结果边界与操作异常)）。这四处是产品差异所在，不简化。

明确不追求：

- 不做 OpNS 名称、选号发号、市场、拍卖、价格、稀有度、合集、批量铸造、Burn 或重铭刻编辑（[§6.8](核心认知-Artifact.md#68-artifact-后续能力)、[PRD §2.2](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md#2-功能范围)）。
- 不自建链上协议、私有字段或私有 Action；需要新语义时先由上游公开规范定义（[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性)）。
- 不构造、签名或广播交易，不持有 Private Key、Seed Phrase 或 WIF，不请求用户输入密钥；执行归 Wallet（[ADR-002](../../decisions/ADR-002-交易执行归属钱包-20261119-140000.md#决策)、[§10.4.1](核心认知-Artifact.md#1041-安全与权限)）。
- 不持有资产所有权，不代替钱包管理资产，不把平台记录当作持有证明（`AR-19`）。
- 不把本地 Binding 记录当作公开标准；协议编码未冻结前它只是可重建投影或索引（[§12 第 4 条](核心认知-Artifact.md#12-待确认)、[§10.4.4](核心认知-Artifact.md#1044-平台责任)）。
- 不把 Inscription Number 当资产主键，不由编号反推 Inscription ID、Origin 或身份（`AR-18`）。
- 不本地发号、不预估编号、不按时间或高度差推测编号与确认数（`AR-06`、`AR-07`）。
- 不把 creator、signer、owner、钱包持仓或路由参数推导成关联身份（`AR-11`、`AR-17`）；归属由 Identity 的 `V-ID-06` 判定。
- 不把模拟数据、样例编号、演示 TxID 写成生产事实；当前没有 Artifact 业务实现（[§10.4.5](核心认知-Artifact.md#1045-生产集成与测试事实)）。
- 不写接口形状、错误码与传输字段（Contracts），不写页面结构、组件与文案细节（PRD、原型、实现设计）。

### 1.4 与相邻领域的边界

| 相邻领域 | 归它（不归本域） | 本域提供或消费 | 交叉点与翻译位置 |
| --- | --- | --- | --- |
| Wallet | 会话、账户上下文、权限、密钥派生、授权交互、交易构造/签名/广播/回执 | 意图与 Review、新鲜输出请求、执行引用、恢复材料 | `WalletArtifactPort`、`WalletOrdinalPort`、`WalletExecutionPort`；Wallet Adapter 归一化拒绝与结果未知，不复制钱包状态机 |
| Transaction | 接收已签原交易、形状与 TxID 校验、幂等、独立验签复核、原始证据 | 证据引用、交易与签名证明；同时消费本域与 Identity 的操作门禁结论 | `TransactionEvidenceReader`；本域不重复接收、不保存原交易正文 |
| Chain Query | 原交易、主链归属、确认数、reorg、Ordinal 输出/花费/Origin/历史与覆盖 | 编号观测与 ownership 判定的输入、覆盖结论 | `OrdinalQueryPort`、`ChainObservationReader`；来源不可用只降级为待核实 |
| Identity | BAP 身份生命周期、`V-ID-06` 归属判定、可用性、销毁终态 | Binding 摘要（只读）；消费归属结论、可用性与销毁门禁 | `IdentityAttributionReader`、`IdentityAvailabilityReader`、`IdentityDestructionReader`、`ArtifactBindingReadPort`；本域不自行验签归属 |
| Content | 草稿、发布、Revision 与内容 Proof | 无直接写依赖；不提供也不消费本域能力 | 分离；共享 Identity 的归属结论（`V-ID-06`），不经本域中转 |
| Relationship | 关注/好友规则、关系派生与人数 | 无直接写依赖 | 分离；无端口 |
| Explorer | 标识查找入口、公开主页读取组合 | 详情、查找与库存只读投影、Proof 与来源覆盖 | `ArtifactProjectionReader`；组合方式见[上下文映射](../上下文映射-20261117-175100.md) |
| Contracts | API 形状、错误码、事件 schema、BDD 场景 | 领域语义、幂等键、失败分类 | 以 Contracts 为准，本文不改写 |

以上是协作面划分，不改变各领域自己的模型。同一对端在不同协作面上可既是上游又是下游：Transaction 提供证据又消费门禁；Identity 提供归属结论又只读消费 Binding 摘要（[上下文映射](../上下文映射-20261117-175100.md)明确 Identity 聚合不持有可变 Binding，历史与双向唯一由本域负责）。方向在 §四按协作面逐条标注。

## 二、结构

### 2.1 明确结论：本域没有可写业务聚合

本域**没有可写业务聚合**。链上事实的写侧权威分属三处：Wallet（构造、签名、广播与回执）、Transaction（已签原交易接收、幂等与验签复核）、Chain Query（主链归属、确认数、reorg 与 Ordinal 观测）。判断依据：

- **资产事实来自链上，本域写不了。** `BapNFT` 的 Inscription ID、Origin、编号、owner 都由 Bitcoin 与 Indexer 决定（[§7.6](核心认知-Artifact.md#76-bapnft)）；本域写库不产生资产，也不改变链上事实。
- **Binding 的公开契约未关闭。** 持有人授权、双向唯一与转移后失效的可公开验证方式尚未形成契约（[§12 第 4 条](核心认知-Artifact.md#12-待确认)），本地记录只能作为可重建投影或索引；把它建成可写聚合，等于把“未验证的本地记录”固化成公开事实，违反[§10.4.4](核心认知-Artifact.md#1044-平台责任)。
- **编号是外部索引事实，只能观测。** 编号由链上收录顺序决定，禁止本地发号、预估或按时间推测（`AR-06`）；观测结果可以保存，但保存不等于授权变更。
- **规则判定不等于事实权威。** 本域拥有 Current 资格、双向唯一、编号状态与结果边界的**判定权**，但判定输入全部来自上游证据；本域不改写输入，也不产生输入。

因此本域只有四类结构：操作结构（意图、Review、Journal、门禁、查询代次）、编辑态（草稿、图片）、可重建投影（库存、详情、编号观测、可选 Binding 索引）与派生判定（资格、查找状态、预览安全），外加证据引用（Proof、转移证据）。

若未来确实需要可写聚合，唯一候选是 Binding 索引，且写权边界必须是：只由已验证的 OwnWord Binding 证据重放写入、可全量重建、不作为公开标准事实源、不承载授权或所有权语义。本文不预置可写聚合，Binding 仍按链上协议 + 索引投影实现。

### 2.2 结构清单

| 结构类别 | 标识 | 成员与内容 | 存在理由 | 核心引用 |
| --- | --- | --- | --- | --- |
| 操作结构（无业务写权） | `ArtifactIntent`（`D-AR-01`），含 `ReviewSnapshot`（`D-AR-02`）、`OperationJournal`（`D-AR-03`）、`ArtifactGateDecision`（`D-AR-15`）；查找代次 `LookupSequence`（`D-AR-16`） | 一次操作的冻结输入、执行引用、门禁结论、恢复相位与查询代次 | 用户意图必须先于钱包授权被冻结、可恢复，且账户切换不串号 | [共有核心认知 §6.3](../核心认知-共有.md#63-统一高影响操作流)、[§9.4.6](核心认知-Artifact.md#946-结果边界与操作异常)、`AR-15` |
| 编辑态（本地） | `ArtifactDraft`（`D-AR-04`）、`ArtifactImage`（`D-AR-05`） | 内容来源、名称、校验结论、保存代数；单张图片的二进制引用与检查结果 | 创建前的内容与图片属于本地编辑事实，未进入 Review 不得提交 | [§6.1 `F-AR-02`](核心认知-Artifact.md#61-mvp)、`V-AR-04` |
| 读模型（可重建） | `ArtifactInventoryProjection`（`D-AR-06`）、`ArtifactDetailProjection`（`D-AR-07`）、`NumberObservationProjection`（`D-AR-09`） | 三组库存引用与覆盖时点；详情四层；编号观测的当前结论与历史 | 详情、库存与编号必须可查询，且可丢弃重建而不改变资产身份 | `Q-AR-02`、`Q-AR-03`、`V-AR-01`、`AR-20` |
| 关联索引投影（可重建、非权威） | `BindingProjection`（`D-AR-08`） | 按 `bapId + origin` 的 `ACTIVE / HISTORICAL / INVALID` 索引、结束原因与公开证据引用 | Current 与历史需要可查询的载体，但契约未关闭前不得充当公开事实 | `E-AR-02`、`AR-04`、`REL-07`、`REL-08` |
| 派生判定（无状态） | `ArtifactEligibility`（`D-AR-10`）、`NumberLookupState`（`D-AR-11`）、`ContentPreviewView`（`D-AR-12`） | 资格与原因、查找阶段与结论、预览模式与检查结论 | 同一规则在客户端与服务端必须得出同一结论，不能各自造一份 | `V-AR-02`、`V-AR-04`、`Q-AR-01`、`AR-05` |
| 证据引用（只读） | `ArtifactProof`（`D-AR-13`）、`TransferEvidence`（`D-AR-14`） | 各层交易、签名、确认数与来源引用；最近一次转移的 toBapId、BAP Artifact 地址 与实时确认结果 | 证据只登记引用，不复制原交易正文，也不替代链上事实 | `V-AR-03`、`AR-A19`、`REL-AR-02` |

### 2.3 本地对象与职责（`D-AR-01..16`）

产品实体与查询结果使用核心认知编号，本文只补本域角色；本地对象用 `D-AR-NN`，完整字段约束见 §5.4。承载方列表示运行位置，不表示存在两个模型；同一对象只有一份定义。

| 编号 | 对象 | 类别 | 职责 | 承载方 | 事实源 | 核心引用 |
| --- | --- | --- | --- | --- | --- | --- |
| `D-AR-01` | `ArtifactIntent` | 操作结构 | 一次 Artifact 操作的冻结意图、Review 引用、执行引用与恢复相位 | 客户端 | 用户意图与 Wallet 结果引用 | [共有核心认知 §6.3](../核心认知-共有.md#63-统一高影响操作流) |
| `D-AR-02` | `ReviewSnapshot` | 值对象 | 冻结的操作 BAP ID、scope、账户、资产或内容、目标、旧/新 Current 与执行路径 | 客户端 | 意图与检查时点读取结果 | [共有核心认知 §6.3](../核心认知-共有.md#63-统一高影响操作流)、`AR-15` |
| `D-AR-03` | `ArtifactOperationRecord` | 服务端持久化实体（只追加） | `operationId`、`kind`、`bapId`、资产引用、TxID、证据状态与结论 | 服务端 | Wallet 回执与同步结果 | [§9.4.6](核心认知-Artifact.md#946-结果边界与操作异常)、`AR-15` |
| `D-AR-04` | `ArtifactDraft` | 编辑态 | 内容来源、名称、校验结论、保存代数与所属 BAP ID | 客户端 | 用户输入 | [§6.1 `F-AR-02`](核心认知-Artifact.md#61-mvp) |
| `D-AR-05` | `ArtifactImage` | 编辑态引用 | 单张 PNG/JPEG 的本地二进制引用、MIME 与文件头/解码检查结论；不压缩、不替换 | 客户端 | 用户上传 | [§6.1 `F-AR-02`](核心认知-Artifact.md#61-mvp)、`V-AR-04` |
| `D-AR-06` | `ArtifactInventoryProjection` | 读模型 | 按 `bapId` 的 Current、其他持有、关联历史三组引用与覆盖时点 | 服务端 | 钱包库存、关联索引、Chain Query 观测 | [`Q-AR-02`](核心认知-Artifact.md#712-值对象证据与查询模型) |
| `D-AR-07` | `ArtifactDetailProjection` | 读模型 | 详情四层（内容、持有、Proof、历史）、编号观测与关联结束原因 | 服务端 | 证据引用与观测 | [`Q-AR-03`](核心认知-Artifact.md#712-值对象证据与查询模型) |
| `D-AR-08` | `BindingProjection` | 读模型（可选索引投影） | 按 `bapId + origin` 的关联索引、结束原因与公开证据引用，可全量重建 | 服务端 | Binding 证据与操作结果 | [`E-AR-02`](核心认知-Artifact.md#77-identitynftbinding)、`AR-04` |
| `D-AR-09` | `NumberObservationProjection` | 读模型 | 按 `inscriptionId` 的最近成功观测、上次结果与时点、来源与覆盖 | 服务端 | `V-AR-01`、编号来源 | [`§7.12`](核心认知-Artifact.md#712-值对象证据与查询模型)、`AR-06` |
| `D-AR-10` | `ArtifactEligibility` | 派生判定 | 关联资格结论与 4 类原因；不写回 Binding 状态 | 两端复用同一判定 | Origin、ownerBapId、现有 Binding | [`V-AR-02`](核心认知-Artifact.md#712-值对象证据与查询模型)、`AR-05` |
| `D-AR-11` | `NumberLookupState` | 派生查询阶段 | 查找阶段（定位资产、核实关联、结论）与当前结论 | 客户端 | `Q-AR-01` 与查询代次 | [`Q-AR-01`](核心认知-Artifact.md#712-值对象证据与查询模型)、`AR-14` |
| `D-AR-12` | `ContentPreviewView` | 派生值 | 内联预览或仅类型，附检查结论与失败原因 | 服务端给结论、客户端渲染 | `V-AR-04` | [`V-AR-04`](核心认知-Artifact.md#712-值对象证据与查询模型)、`AR-10` |
| `D-AR-13` | `ArtifactProof` | 证据引用 | 创建、关联、转移各交易的证据引用；不复制原交易正文 | 服务端 | Transaction、Chain Query、Identity | [`V-AR-03`](核心认知-Artifact.md#712-值对象证据与查询模型)、`AR-11` |
| `D-AR-14` | `TransferEvidence` | 证据引用 | 最近一次转移的 TxID、toBapId、接收 BAP Artifact 地址、network、提交与实时确认结果、确认数与观测时点 | 服务端 | `AR-A19`、Transaction 与 Chain Query | [`AR-A19`](核心认知-Artifact.md#76-bapnft)、`REL-AR-02` |
| `D-AR-17` | `ArtifactTransferLedger` | 只追加账本 | TRANSFER/BIND/REMOVE 的 from/to outpoint、from/to BAP、to address、BAP 身份签名验证结果、状态与观测；当前 outpoint/ownerBapId 由账本推导 | 服务端 | Wallet、Transaction、Identity 地址接口 | [`AR-A18`](核心认知-Artifact.md#76-bapnft)、`AR-A19`、`REL-AR-02` |
| `D-AR-15` | `ArtifactGateDecision` | 派生判定 | 门禁结论：允许、拒绝或未知，附原因（身份不可用、已销毁、冲突操作、资产不存在、资格不足） | 两端各自判定、结论可回读 | 身份可用性与销毁、资格与冲突 | `AR-05`、`AR-15`、[§10.4.1](核心认知-Artifact.md#1041-安全与权限) |
| `D-AR-16` | `LookupSequence` | 操作结构 | 查询代次、输入原文与发起时点，用于旧响应保护 | 客户端 | 用户输入 | [`Q-AR-01`](核心认知-Artifact.md#712-值对象证据与查询模型)、`AR-14` |

对象名称与职责是实现建议，不要求与 Java、TypeScript 或持久化结构同名；共享产品实体仍使用 `E-AR` 编号，不另立同名实体表。

### 2.4 稳定内核与可变策略

| 部分 | 稳定性 | 处理方式 |
| --- | --- | --- |
| 编号状态判定与稳定阈值 6 个确认 | 内核稳定、阈值为产品策略 | 判定逻辑留在 §3.2 策略内，阈值按参数传入；页面不自行计时变成稳定（[§9.4.2](核心认知-Artifact.md#942-编号状态)） |
| 关联资格原因集合（4 类）与双向唯一规则 | 稳定 | 留在 `ArtifactEligibility`（`D-AR-10`）与 `BindingProjection` 判定内（`AR-04`、`AR-05`） |
| Current 切换保留历史、移除只改关联 | 稳定 | 留在操作编排与投影写入顺序内（`AR-04`） |
| 操作相位、`operationId` 唯一性、Review 冻结 | 稳定 | 留在操作结构（`D-AR-01`~`D-AR-03`、`D-AR-15`） |
| 库存来源组合（钱包持仓、公共索引或两者） | 待确认（`OQ-AR-05`） | 由端口参数与覆盖字段表达；读取失败不显示为空库存（`AR-20`） |
| 编号查询来源、覆盖与重组样例 | 待确认（`OQ-AR-01`） | 策略内按观测携带的来源与覆盖判定，未决保持待核实（`AR-06`） |
| 内容预览白名单与解码检查强度 | 待确认（`OQ-AR-06`） | 结论结构固定，白名单与检查项在实现侧按契约配置（`AR-10`） |
| OwnWord Binding 协议编码/版本/验证器 | 待实现（`OQ-AR-02`） | 协议语义已裁决；字节编码与验证器由实现设计/Contracts 冻结，不写入未核验 `ACTIVE` |
| 恢复引用与 Wallet Action 返回材料 | 待确认（`OQ-AR-07`） | 按实际取得材料降级，不重建交易；缺材料表达未知（`AR-15`） |
| 事件 schema 与错误码 | 待确认（Contracts） | 本文只给语义与幂等键，schema 由 Contracts 定义 |

### 2.5 编号缺口

| 缺什么 | 由谁补 | 补齐前本维依据 |
| --- | --- | --- |
| 聚合根与聚合归属编号（核心认知只给产品实体 `E-AR-01`/`E-AR-02`，未给聚合编号） | 核心认知维护人 | 本文明确「无可写聚合」，用结构类别与 `D-AR` 表达，不自造聚合编号或聚合根 |
| 端口编号（OwnWord 未建立 `P-nn` 体系） | 核心认知维护人（若建立） | 端口按名称登记在 §4.3，不发明编号，与 Identity 领域设计同一命名风格 |
| 本域领域事件编号（`EV-AR-01..05` 均为跨上下文集成事件；Identity 侧另有 `EV-ID-08` 指向同一关联事实） | 核心认知维护人与 Contracts | 领域事件用本文登记的前缀 `DEV-AR-01..06`（§6.6），只在本域内消费；跨边界只发 `EV-AR-*`；`EV-ID-08` 与 `EV-AR-03` 的归属待 `OQ-AR-08` 裁决 |
| 本地对象字段编号（`AR-A`/`AR-B` 只覆盖核心属性，`D-AR` 字段无核心编号） | 本文 §5.4 | 字段约束写在 §5.4，不新增核心属性编号，不改写 `AR-A`/`AR-B` |

### 2.6 聚合边界说明

- **`BapNFT` 不是可写聚合。** 它没有需要与关联、编号同时保证一致的本地不变量：资产身份由 Inscription ID 决定且不可变，编号与 owner 由外部观测回填（`AR-01`、`AR-16`）；把它建成聚合会把“某次观测”误当成写权，并让投影重建变成事实重写。
- **Binding 索引从链上协议重建。** `BindingProjection` 只承载双向唯一校验所需的索引与结束原因；`ACTIVE` 由 OwnWord Binding 交易、双签名与最新顺序验证后写入，不由数据库写入自证。投影重建不改变链上事实，读取失败也不能反推关联失效（`AR-20`）。
- **投影可重建。** 重建输入是证据引用（`D-AR-13`）、编号观测（`D-AR-09`）与上游操作结果；重建按 `inscriptionId`、`bapId + origin` 幂等覆盖，重建期间保留旧投影并标待核实，不清除 `OperationJournal`（恢复材料不是投影）。
- **操作结构与业务事实的区别。**

| 维度 | 操作结构（`D-AR-01`~`D-AR-03`、`D-AR-15`、`D-AR-16`） | 业务事实（可重建投影与证据引用） |
| --- | --- | --- |
| 生命周期 | 随账户、scope、会话代次与操作结束终止 | 保留到被证据重建覆盖，不随账户切换删除 |
| 写权 | 只写本地恢复材料，不产生业务事实 | 只由证据与观测写入，可丢弃重建 |
| 账户切换 | 未提交即作废，已提交保留原身份材料 | 不因账户切换改变归属 |
| 可否对外 | 不对其他上下文暴露 | 经 `ArtifactProjectionReader` 供只读组合 |

## 三、功能

### 3.1 命令与查询

命令按承载方归口：OwnWord 承载意图、Review、执行跟踪、恢复与投影，Wallet 只执行，Transaction 与 Chain Query 只提供证据。创建、BIND、REMOVE、TRANSFER 是独立操作；每条链上交易独立结论（`AR-16`、`V-AR-05`）。

| 功能引用 | 命令/查询 | 触发方（承载方） | 编排顺序 | 协作方 | 成功结果 | 失败分支 |
| --- | --- | --- | --- | --- | --- | --- |
| `F-AR-01` | `ListArtifactInventory`（查询） | 工作台打开、账户变化（OwnWord 客户端） | 门禁 → 库存 → 关联索引 → 投影组合 → 回读 | `WalletArtifactPort`、`ArtifactProjectionReader`、`IdentityAvailabilityReader` | `Q-AR-02` 三组分别计数，附来源、覆盖与时点 | 拒绝：身份不可用或已销毁，只显示原因；读取失败：错误与重试，不显示空库存；未知：标待核实并保留上次结果 |
| `F-AR-02` | `CreateArtifact`（命令） | 创建页 Review 确认（OwnWord 客户端 + Wallet） | 门禁 → 草稿校验 → Review 冻结 → 逐笔钱包授权与身份签名 → 登记 Journal → 同步 → 证据观测 → 投影 → 回读；不自动 BIND | `WalletExecutionPort`、`TransactionEvidenceReader`、`ChainObservationReader`、`ArtifactProjectionRepository` | 资产可读（Inscription ID、内容、creator）；CREATE 不产生关联结果 | 拒绝：名称或图片不合法、身份不可用；取消：保留草稿；未知：只查原操作；创建成功但未 BIND 不是部分成功 |
| `F-AR-03` | `SetCurrentArtifact`（命令） | 选择器、详情或身份页入口 | 门禁 → 库存 → 资格判定 → Review 冻结（旧/新 Current）→ OwnWord Binding 交易（OP_RETURN + 花费重锁 + BAP/owner 双签）→ Journal → 同步 → 关联索引写入 → 回读 | `WalletOrdinalPort`、`ArtifactEligibility`、`OwnWordBindingVerifier`、`BindingProjection`、`IdentityAttributionReader` | 新 Binding `ACTIVE`、原 `ACTIVE` 转 `HISTORICAL`；重复设置当前资产不触发授权；编号未分配不阻塞 | 拒绝：4 类资格原因（Origin、非 owner BAP、双向唯一、未决操作）；取消：保留原 Current；未知：禁止再次设置与转移；并发变化：旧 Review 失效并重新校验 |
| `F-AR-04` | `GetArtifactDetail`（查询） | 详情路由、列表项、查找结果跳转 | 读取投影 → 组合编号、关联、内容、持有与历史 → 回读 | `ArtifactProjectionReader`、`NumberObservationProjection`、`ArtifactContentReader` | `Q-AR-03` 四层可分开展示，标识与来源齐全 | 无关联时明确“当前没有关联身份”；读取失败或 404 显示未知与重试；内容无法预览只显示类型 |
| `F-AR-05` | `ObserveInscriptionNumber`（命令：只读上游 + 登记观测） | 详情刷新、库存与查找阶段、重放任务 | 门禁 → 读取资产与观测引用 → 编号查询 → 状态判定 → 写观测投影 → 发布 `EV-AR-02` → 回读 | `InscriptionNumberQuery`（pending）、`ChainObservationReader`、`NumberStatePolicy` | 6 值状态之一，附编号、确认数、来源与时点 | 来源不可用：`UNVERIFIED` 并保留上次结果；重组：`REORGED`；未入块：`PENDING`；失败不写稳定值或空编号冒充事实 |
| `F-AR-06` | `TransferArtifact`（命令） | 详情“持有”标签、转移页 Review | 门禁 → 选择接收 BAP → 解析 BAP Artifact 地址 → 新鲜输出校验 → Review → 钱包签名广播（BAP 身份签名 + owner 花费签名）→ 前端发送 transfer sync 事件 → 后端实时校验 → 写 `ArtifactTransferLedger` → 失效旧 Current → 回读 | `WalletOrdinalPort`、`IdentityAddressReader`、`ArtifactTransferVerifier`、`ArtifactTransferLedger`、`BindingProjection` | ownerBapId=toBapId；当前 outpoint 更新；旧 Binding 转历史；广播即生效 | 拒绝：BAP 无 BAP Artifact 地址、输出过期、非当前 owner、签名/MAP/地址不匹配；事件失败可重试上报，不重新广播 |
| `F-AR-07` | `RemoveOrReplaceBinding`（命令） | 失效关联入口、详情关联区 | 门禁 → 读取失效原因 → Review 冻结（只改关联）→ OwnWord UNBIND 或替换 BIND 交易 → Journal → 同步 → 关联索引写入（`HISTORICAL` 或替换）→ 回读 | `WalletExecutionPort`、`OwnWordBindingVerifier`、`BindingProjection`、`IdentityDestructionReader` | `ACTIVE` 转 `HISTORICAL` 并记录结束原因与时点；身份页回到无 Current 或替换为已验证资产 | 拒绝：资产或身份不可用；取消：保持原 Current；未知：只查原操作；服务临时不可用显示待核实并允许重试，不冒充永久失效 |
| `F-AR-08` | `FindArtifactByNumber`（查询） | 查找页输入（客户端） | 输入规范化 → 查询代次 → 定位资产 → 核验 Origin 与当前 `ACTIVE` → 组合结果 | `InscriptionNumberQuery`（pending）、`ArtifactProjectionReader`、`BindingProjection` | `Q-AR-01` 六类结果之一，附阶段与来源 | 输入无效：提示修正，前导零给规范形式；确定未找到与服务错误分开；来源不可用：待核实；旧响应不得覆盖新查询 |
| `—` | `GateArtifactOperation`（门禁） | 意图创建、Review 确认与提交前（两端各自判定） | 读取身份可用性与销毁 → 检查冲突操作（同 BAP ID 或同资产的未知结果）→ 生成门禁结论 | `IdentityAvailabilityReader`、`IdentityDestructionReader`、`OperationJournalPort` | 允许进入下一步，或带原因码的拒绝 | 拒绝：不可用、已销毁、冲突操作；未知：读取失败按 fail-closed；快照过期必须重读 |
| `—` | `ResumeArtifactOperation`（恢复） | 启动、刷新、账户恢复 | 读取 Journal → 按原引用或 TxID 查询 → 更新相位 → 必要时回读投影 | `OperationJournalPort`、`TransactionEvidenceReader`、`ChainObservationReader` | 原操作结果已知，或明确保持未知 | 无恢复材料时不得重建交易；不得用新账户继续旧提交；未知不得写成失败 |
| `—` | `ReconcileArtifactEvidence`（证据回读） | 同步完成、编号或 ownership 刷新、重建任务 | 读取证据引用 → 校验引用一致性 → 更新观测与投影 → 发布对应 `EV-AR-*` | `TransactionEvidenceReader`、`ChainObservationReader`、`ArtifactProjectionRepository` | 投影与证据一致，可重放 | 引用缺失：保留原投影并标待核实；来源冲突：记录各来源差异，不静默择一 |

同步、形状与 TxID 校验、同步幂等不属于本域，由 Transaction 完成后经 `TransactionEvidenceReader` 提供；本域不构造、签名或广播任何交易。

### 3.2 领域服务（无状态策略）

本域没有跨聚合的领域服务（没有可写聚合）；下列判定都是无状态策略，只读输入、不持有事务，写入由应用层按上表编排。

| 服务 | 判定输入 | 判定内容 | 输出 | 失败语义 |
| --- | --- | --- | --- | --- |
| 编号状态判定 `NumberStatePolicy` | `V-AR-01` 观测、链上归属与确认数、稳定阈值参数 | 6 值编号状态与原因；阈值是产品策略 | `AR-A03` 取值 | 来源不可用 → `UNVERIFIED` 并保留上次结果；主链归属未知不计算稳定；检测到重组 → `REORGED` |
| 关联资格判定 `BindingEligibilityPolicy` | Origin 可解析性、`ownerBapId`、现有 `ACTIVE` 集合、冲突操作 | 4 类资格原因与结论；编号状态不参与 | `V-AR-02` | 任一输入未知 → 不可关联但可重试，不解释为永久失效，也不写回 Binding 状态 |
| Binding 双向唯一判定 `BindingUniquenessPolicy` | 候选 `bapId + origin`、现有 `ACTIVE` 集合 | 是否冲突、需替换的对象 | 允许 / `DUPLICATE_ACTIVE` | 索引不可读 → 拒绝并保持原 Current，不做乐观替换 |
| 归属判定 `ArtifactOwnershipPolicy` | `created_bap_id`、`artifact_transfer` 链、当前 BAP | `ownerBapId` 与当前 outpoint 推导；地址不参与归属 | `AR-A18` 取值 | 账本缺失/冲突保留上次并标待核实；同 outpoint 冲突拒绝，不猜测归属 |
| 内容预览安全 `ContentPreviewPolicy` | contentType、内容字节、文件头与解码检查 | `INLINE_IMAGE` 或 `TYPE_ONLY` 及原因 | `V-AR-04` | 解码失败 → `TYPE_ONLY`，不替换用户内容；只影响预览，不改 Origin 与资格 |
| 操作结果判定 `OperationOutcomePolicy` | 钱包回执、提交结果、原操作查询结果 | 五类操作结果（核心 §9.4.6）与可否重试；操作相位见 §6.3，证据技术状态见 §6.2，互不替代 | `V-AR-05` | 材料不足 → unknown；不许按错误文本判为失败，也不许把回执当已确认 |

### 3.3 端到端编排（A01–A09）

`F-AR-01`~`F-AR-08` 共用一条链路；每段由不同承载方提供不同证据，任一段成功不能替代后续段。纯本地步骤（草稿、输入规范化）不进入钱包与链上段。

```text
用户意图（OwnWord）
  → 门禁：身份可用性 + 销毁 + 冲突操作
  → 库存（按需）：钱包持有与关联索引
  → Review 冻结（ReviewSnapshot / operationId）
  → 逐笔钱包授权与身份签名（Wallet，唯一执行入口）
  → 登记 Journal（先持久化再提交）
  → 原交易同步（Transaction：接收、形状与 TxID 校验、幂等）
  → 证据观测（Chain Query：主链归属、确认、reorg、编号、ownership）
  → 投影（库存 / 详情 / 编号观测 / 关联索引）
  → 回读（OwnWord 查询）
```

| 功能 | 端到端链路 | 成功判据 | 关键失败点 | 证据不可替代点 |
| --- | --- | --- | --- | --- |
| A01 工作台（`F-AR-01`） | 门禁 → 库存 → 关联索引 → 投影组合 → 回读 | 三组分别计数，Current 在前，空与错误分开 | 钱包不可用、索引缺口、身份不可用 | 钱包持仓不证明公共可发现；索引读取失败不等于没有资产 |
| A02 创建内容与预览（`F-AR-02` 前半） | 草稿校验（名称、图片、内容）→ 本地保存（按 BAP ID 隔离）→ 离开保护 → 供 Review 读取 | 刷新后恢复最后保存成功草稿；保存失败不宣称已保存 | 图片损坏或超限、存储失败、BAP ID 切换 | 本地草稿不证明资产存在；保存代数不是链上状态 |
| A03 Review、签名与创建（`F-AR-02` 后半） | 门禁 → 库存 → Review 冻结 → 逐笔签名（创建，不自动关联）→ Journal → 同步 → 观测 → 投影 → 回读 | 创建与后续 BIND 分开；编号未分配时只可查看资产 | 取消、签名无效、归属不匹配、部分成功、结果未知 | 钱包签名不证明网络接收；接收不证明编号已分配或已关联 |
| A04 详情与 Proof（`F-AR-04`） | 读取详情投影 → 组合编号、关联、内容、持有与历史 → 回读 | 四层可分开展示；无关联时明确说明 | 投影缺失、内容读取失败、404 | 详情读取不证明 ownership；编号状态不证明关联有效 |
| A05 编号追踪（`F-AR-05`） | 读取观测 → 编号查询 → 状态判定 → 写观测投影与历史 → 发布 `EV-AR-02` | 5/6 确认边界正确；重组先降级再重解析；Inscription ID 不变 | 来源不可用、重组、索引未回填 | 确认数只针对铭文交易；转移确认数不可替代 |
| A06 多 Artifact 与 Current（`F-AR-03`） | 门禁 → 库存 → 资格 → Review（旧/新 Current）→ 逐笔签名 → Journal → 同步 → 关联索引 → 回读 | 新 `ACTIVE` 唯一、旧转 `HISTORICAL`、历史保留 | 资格不足、并发变化、旧 Review 失效、取消或未知 | 签名不证明 Binding 是公开标准；关联建立不证明编号稳定 |
| A07 转移（`F-AR-06`） | 门禁 → 接收 BAP/BAP Artifact 地址 → Review → 签名广播 → transfer sync → 实时校验 → 写账本 → 失效旧 Current | ownerBapId=toBapId、outpoint 更新、旧 Current 失效 | 无 BAP Artifact 地址、输出过期、签名/MAP 不匹配、事件失败 | 接收地址不参与归属；广播即生效；重组待办 |
| A08 无效关联（`F-AR-07`） | 门禁 → 读取失效原因 → Review（只改关联）→ 逐笔签名 → Journal → 同步 → 关联索引 → 回读 | `ACTIVE` 转 `HISTORICAL`，资产、身份与 Proof 保留 | 服务暂时不可用、身份不可用、取消或未知 | 关联结束不证明资产失效；临时不可用不等于永久失效 |
| A09 查找（`F-AR-08`） | 输入规范化 → 查询代次 → 定位资产 → 核验 Origin 与当前 `ACTIVE` → 组合结果 | 六类结果分别表达；`165` 与 `#165` 一致 | 输入无效、来源不可用、重组、旧响应 | 找到资产不证明有关联；未找到不证明编号不存在 |

### 3.4 失败分支与恢复

| 结果类别 | 判定条件 | 本域处理 | 保留材料 | 禁止动作 |
| --- | --- | --- | --- | --- |
| 规则拒绝（资格） | 4 类资格原因任一成立，或 BAP Artifact 地址、输出、签名校验失败 | 不进入 Review 与钱包；给出原因与可修正动作（替换、移除、刷新输出、重试核实） | 原 Current、资产引用、原因与观测时点 | 不生成替代关联，不改写原 Binding，不显示为已取消或已失败 |
| 输入拒绝（本地） | 名称、图片、查找输入不合法 | 就地提示修正；纯本地步骤不产生操作记录 | 原草稿内容、上次保存成功版本 | 不宣称已保存、不进入 Review、不发起钱包授权 |
| 取消（`Cancelled`） | 钱包明确拒绝或用户中止，且确认未提交 | 结束本次尝试，资产与关联保持原状 | Review 快照、钱包操作引用、草稿 | 不显示为系统失败，不自动重发，不改原始 Current |
| 结果未知 | 超时、丢回执、刷新、Adapter 无法判定 | 进入未知相位，只查询原操作与投影回读 | `operationId`、钱包引用、TxID 或原材料、同步状态 | 不再次签名，不创建第二笔，不改 `operationId` 逃逸幂等 |
| 创建后未关联 | 资产已创建，用户尚未 BIND | 保留已创建资产，后续 BIND 独立发起 | 资产 Inscription ID、关联子操作引用、原 Review | 不重新创建 Artifact，不把整体标为失败 |
| 部分成功（转移 + 重验） | 转移已提交，ownership 与关联重验未完成 | 转移结果与关联重验分别表达，期间禁止冲突写 | 转移 TxID、旧新 outpoint、旧关联引用 | 不预先宣布接收者已拥有，不提前结束或改写关联 |
| 账户切换或断开钱包 | Wallet 账户事件 | 终止未提交的 Review 与旧授权；已提交交易保留原身份 | 原账户、network、scope、已提交引用 | 不用新账户继续旧操作，不宣称撤回已提交交易 |
| 并发与旧 Review 失效 | 内容、目标资产、outpoint、关联或资格在 Review 后变化 | 作废旧 Review，要求重新资格校验与重签 | 旧 Review 快照与失效原因 | 不复用旧授权，不静默换目标资产 |
| 读取失败或 404 | 投影、索引、内容读取超时或未命中 | 表达未知与上次已核实结果及来源时点 | 来源、覆盖、`observedAt` | 不表达为不存在、空库存或空编号 |
| 来源冲突 | 钱包、索引、公共查询互斥 | 保留各来源证据，投影标待核实，禁止择一写入 | 各来源材料与差异 | 不按最后写入取值，不合并为单一结论 |
| 存储失败 | Journal、草稿或投影写入失败 | Draft 与 Journal 写失败不进入提交；投影写失败保留原投影 | 恢复信息、上次成功记录 | 不显示完成后允许重复提交，不用失败写入覆盖旧记录 |

### 3.5 结果边界与证据不可替代

三条硬规则（[§9.4.6](核心认知-Artifact.md#946-结果边界与操作异常)、`AR-15`、`AR-16`）：

- **创建成功但关联失败、取消或未知：** 只重试关联，复用同一 Inscription ID；不重复创建，也不推断关联未生效。
- **转移结果待核实：** 禁止再次转移与设置 Current，先查询原操作；不宣布接收者已拥有，也不宣布原关联必已失效。
- **结果未知只查询原操作：** 刷新、重开或切换账户都不改判；确认未接收后才可重新 Review。

各步证据不可互相替代：

| 证据 | 由谁提供 | 能证明 | 不能证明 |
| --- | --- | --- | --- |
| 钱包授权与签名结果 | Wallet | 用户同意，且签名为该身份 | 网络接收、编号分配、关联有效 |
| 已签原交易与 TxID | Wallet | 存在一份可提交的原材料 | 已被网络接受、已确认 |
| 提交回执 | Transaction | 广播或节点返回了可追溯结果 | 确认、索引与投影完成 |
| 链上观测与确认数 | Chain Query | 主链归属、覆盖与重组情况 | 签名归属有效、编号已稳定 |
| 编号观测 | Indexer 与编号来源 | 编号与铭文交易确认数 | ownership、Binding、身份归属 |
| 验签与归属结论 | Identity | 载荷覆盖与 BAP 归属成立 | 现实人物身份、当前钱包权限 |
| 投影与回读 | 本域 | 可查询结论与证据一致、可供展示 | 资产仍被控制、关联已公开可验证 |

## 四、关系

### 4.1 聚合内依附与聚合间引用

本域没有可写聚合，业务结构之间不存在聚合内依附；只有操作结构内部有依附，且不产生业务写权。

| 成员 | 依附于 | 生命周期由谁决定 | 外部可否直接访问 |
| --- | --- | --- | --- |
| `ReviewSnapshot`、`OperationJournal`、`ArtifactGateDecision` | `ArtifactIntent`（`D-AR-01`，操作结构） | 意图与其 `sessionEpoch`；作废即终止，已提交材料不回滚 | 否，只经意图访问 |
| `ArtifactImage` | `ArtifactDraft`（`D-AR-04`，编辑态） | 草稿保存代数与所属 BAP ID；切换 BAP ID 即隔离 | 否 |
| `NumberLookupState`、`LookupSequence` | 查询会话（客户端） | 每次查询一代；新查询使旧代次失效 | 否 |
| 无内部实体 | 本域没有可写聚合（投影与证据引用） | 不适用 | 只经端口访问 |

跨结构只用 ID 或引用字段，不持有对方对象：

| 主体 | 客体 | 引用字段 | 方向 | 一致性 |
| --- | --- | --- | --- | --- |
| 意图与 Journal | Wallet 会话与执行引用 | `accountRef`、`walletReference`、`sessionEpoch` | 本域 → Wallet | 最终一致；只保存实际取得的材料，不复制钱包状态 |
| 证据引用与投影 | Transaction 原交易证据 | `network/scope/txid`、`operationId` | 本域 → Transaction | 最终一致；只读已保存材料，不重复接收 |
| 投影 | Chain Query 观测 | `network/scope/txid`、`output/outpoint`、观测引用 | 本域 → Chain Query | 最终一致；来源不可用返回未知 |
| `BindingProjection` | BAP Identity | `bapId` 原值 | 只读引用 | 不持有身份，不因关联改变身份 |
| `TransferEvidence` | 子操作 | `relatedOperationId` | 本域内 | 逐笔独立，不合并结论 |
| 投影与证据引用 | 资产身份 | `inscriptionId`、`origin` | 本域内定位 | 标识不因转移或重核实改变（`AR-A01`） |

本域承载的核心关系（定义见[核心认知 §8](核心认知-Artifact.md#8-关系)，不另立基数）：

| 编号 | 关系 | 本域承载位置 |
| --- | --- | --- |
| `REL-06` | BAP Identity binds BapNFT：1 : N 历史关联 | `BindingProjection` 的历史记录与结束原因，按 `bapId + origin` 定位 |
| `REL-07` | BAP Identity current artifact：同一 BAP ID 的 `ACTIVE` 唯一 | `BindingUniquenessPolicy` 与 `BindingProjection` 的 `ACTIVE` 唯一约束 |
| `REL-08` | BapNFT current associated identity：同一 Origin 的有效当前 BAP ID 唯一 | 同上，反方向校验；历史记录不参与当前解析 |
| `REL-AR-01` | BapNFT observed as `V-AR-01`：1 : 0..N 观测 | `NumberObservationProjection` 保留当前结论与历史观测 |
| `REL-AR-02` | BapNFT transferred by TransferEvidence | `TransferEvidence`（`D-AR-14`）、`ArtifactTransferLedger`（`D-AR-17`）与详情“历史”层 |
| `REL-AR-03` | IdentityNFTBinding references BAP Identity 与 BapNFT | 两侧证据均可核实时才允许 `ACTIVE`，任一失效转 `INVALID` 或 `HISTORICAL` |

### 4.2 上下文映射

| 对方 | 依赖方向 | 映射模式 | 翻译位置 | 对方变化时的影响 |
| --- | --- | --- | --- | --- |
| Wallet | 上游（授权、签名、执行） | 客户-供应商 + 防腐层 | Wallet Adapter 归一化库存、输出、执行结果、拒绝与未知 | 钱包能力或返回材料变化只影响意图映射与恢复材料，不改资格与编号规则 |
| Transaction | 上游（证据）；同时下游消费门禁 | 客户-供应商 + 发布语言 | `TransactionEvidenceReader`；门禁结论供其接收新操作前校验 | 原交易材料缺失时保持未决，不自行接收；门禁变化影响新操作准入 |
| Chain Query | 上游（观测） | 遵奉者 + 防腐层 | `OrdinalQueryPort`、`ChainObservationReader`；归一化覆盖、未知与 reorg 语义 | 确认数、reorg、Origin 语义变化只影响判定参数，不改 `inscriptionId` 与投影键 |
| Identity | 上游（归属、可用性、销毁）；下游只读（Binding 摘要） | 客户-供应商 | `IdentityAttributionReader`、`IdentityAvailabilityReader`、`IdentityDestructionReader`；`ArtifactBindingReadPort` 对外提供摘要 | 归属结论变化影响 creator 展示与门禁；OwnWord Binding 协议版本变化影响组合视图，不改身份投影 |
| Explorer | 下游只读 | 发布语言 | `ArtifactProjectionReader` 的只读投影、来源与覆盖 | 投影字段或错误语义变化影响组合读取，不产生写路径 |
| Content | 无直接业务依赖 | 分离 | 无端口；只在 Identity 归属与 Explorer 组合层相交 | 内容变化不影响数字 ID、Origin 与关联判定 |
| Relationship | 无直接业务依赖 | 分离 | 无端口 | 关系变化不影响本域 |
| Contracts | 契约关系 | 共享契约 | 错误码、事件 schema、幂等键以 Contracts 为准 | 契约变化需同步适配实现，不改变领域语义 |
| 重建与修复任务 | 上游触发 | 客户-供应商 | 直接调用投影仓储与 `ReconcileArtifactEvidence` | 任务策略变化影响重建与修复节奏，不改判定规则 |

本域的公开关联事实由 `EV-AR-03` 发布；[Identity 核心认知](../identity/核心认知-Identity.md)以 `EV-ID-08` 引用同一事实，编号归属待 `OQ-AR-08` 裁决（§6.6）。OwnWord 协议编码未冻结前，该事件只作设计级事实，不得表述为已上链可验证。

### 4.3 端口与失败语义

方向按本域视角：`出` = 本域发起调用；`入` = 本域读取对端提供的结论；`本地` = 本域内实现。端口名与 [Identity 领域设计](../identity/领域设计-Identity-v0.1.0-20261126-150643.md)风格一致（`XxxPort` / `XxxReader`），不发明端口编号。

| 端口 | 提供方 | 方向 | 职责 | 失败语义 | 状态 |
| --- | --- | --- | --- | --- | --- |
| `WalletArtifactPort` | Wallet（Adapter） | 出 | 读取钱包管理的 Artifact 资产与持有输出（SUP-08），区分当前持有与历史 | 钱包不可用返回未知，不推断为空库存 | 设计级 |
| `WalletOrdinalPort` | Wallet（Adapter） | 出 | 读取当前输出、新鲜 `WalletOutput` 与所需 BEEF，供转移与资格前置校验 | 输出过期或不可得返回不可用，阻止转移与资格放行 | 设计级 |
| `WalletExecutionPort` | Wallet（Adapter） | 出 | 逐笔授权、签名、提交、恢复与中止；不持有私钥、不请求密钥输入 | 拒绝映射为取消或规则拒绝；未知保留原引用，不重建交易 | 设计级 |
| `OrdinalQueryPort` | Chain Query | 出 | 输出、花费、Origin 链、转移历史与内容引用（SUP-09） | 来源不可用返回 `UNKNOWN`，并保留覆盖范围 | 设计级 |
| `IdentityAddressReader` | Identity | 入 | 按 BAP ID 读取协议 identity 的 BAP Artifact 地址，供转移目标解析 | 缺失/不可解析返回 `BAP_ADDRESS_UNAVAILABLE`，阻止发起转移 | 设计级 |
| `ArtifactTransferVerifier` | 本域适配 | 本地 | 解析转移 MAP，校验 BAP 身份签名、owner 花费、1-sat 输出、BAP Artifact 地址 与 `toBapId` | 签名/输出/地址不成立返回 422；不写账本 | 设计级 |
| `ArtifactTransferLedger` | 本域（持久化） | 本地 | 追加 TRANSFER/BIND/REMOVE，推导当前 outpoint 与 ownerBapId | 同 outpoint 冲突拒绝；BROADCAST 即生效 | 设计级 |
| `ChainObservationReader` | Chain Query | 入 | 读取已保存的主链归属、确认数与 reorg 观测 | 缺失返回未知，不按高度差推算确认数或稳定 | 设计级 |
| `InscriptionNumberQuery` | 编号来源（metanet4j，SUP-10） | 出 | 按 Inscription ID、Origin 或十进制编号查询编号与确认证据 | 能力未提供时恒返回 `UNVERIFIED`，不本地发号、不预估 | **pending**（`OQ-AR-01`） |
| `TransactionEvidenceReader` | Transaction | 入 | 读取已保存的原交易证据、签名证明与提交回执 | 缺失返回 `EVIDENCE_INCOMPLETE`；不重新接收、不保存正文 | 设计级 |
| `IdentityAttributionReader` | Identity | 入 | 读取 `V-ID-06` 归属结论，用于 creator 与操作身份展示 | 无证据返回 `UNATTRIBUTED` 或 `UNKNOWN`，不返回默认身份 | 设计级 |
| `IdentityAvailabilityReader` | Identity | 入 | 门禁与公开读取前读取身份可用性 | 停用或未知即拒绝写操作，缓存不作权威 | 设计级 |
| `IdentityDestructionReader` | Identity | 入 | 门禁前读取已核实销毁结论 | 未决按未知拒绝，不由缺失推断销毁 | 设计级 |
| `OwnWordBindingVerifier` | 本域适配（OwnWord 协议验证器） | 本地 | 解析 OP_RETURN Binding 载荷、校验 BAP 签名、owner 花费/重锁、Origin/outpoint、最新顺序与 UNBIND | 载荷/签名/顺序不成立返回无效；来源不可用返回未知，不写 `ACTIVE` | 设计级（协议编码待冻结） |
| `ArtifactProjectionReader` | 本域 | 出 | 供 Explorer、Identity 与查找读取库存、详情与查找结论 | 读取失败返回未知与覆盖，不返回空结果冒充不存在 | 设计级 |
| `ArtifactProjectionRepository` | 本域（持久化） | 本地 | 读写与重建投影，按 `inscriptionId`、`bapId + origin` 幂等 | 写入失败保留原投影；重建不清除恢复材料 | 设计级 |
| `ArtifactBindingReadPort` | 本域 | 出 | 供 Identity、Explorer 只读当前有效 Binding 摘要 | 未核验摘要降级表达；不伪造 `ACTIVE` | 设计级 |
| `ArtifactOperationPort` | 本域（服务端） | 服务端 | 按 `operationId`/`bapId`/资产查询并登记操作，阻断未决冲突 | 无材料时表达未知，不制造 TxID 或引用 | 设计级 |
| `ArtifactContentReader` | 内容源（OrdFS 等） | 出 | 读取内容字节与类型，供受限内容读取与静态 PNG/JPEG 预览 | 不可读/不支持类型显示类型与占位；不内联 HTML/SVG/脚本 | 设计级（v0.1.0 落地） |
| `DomainEventPublisher` | 本域（消息） | 出 | 发布 `EV-AR-01`~`EV-AR-05` | 消费方按原 TxID 或 `operationId` 幂等重放；发布失败重试，不改业务结论 | 设计级 |

Wallet 端口的完整定义在[支撑域领域设计](../supporting/领域设计-支撑域-20261118-141904.md#8-上下文端口与实现导航)，本文只声明本域使用哪些操作；`InscriptionNumberQuery` 的接口路径与返回结构尚未确定（SUP-10）；`OwnWordBindingVerifier` 的协议字节编码、版本与验证器由实现设计/Contracts 冻结。跨上下文 API 形状见 [Contracts](../../contracts/README.md)；领域端口不表示已部署同名 Java 类或 HTTP 路由。

### 4.4 分层依赖

- 领域层定义端口与无状态策略（§3.2）；应用层编排用例与恢复（§3.1）；基础设施实现端口、投影持久化与外部适配。
- 依赖方向：Adapter → Application → Domain；领域不依赖框架、数据库驱动或 HTTP 客户端，端口只放接口与不可变模型。
- 跨上下文只经公开端口、投影与事件；禁止直读其他域的集合或表作为领域证据，读取身份只走 Identity 的公开端口。
- 后端不构造、签名或广播交易，不接收私钥；只做解析、验签复核与查询投影（[ADR-002](../../decisions/ADR-002-交易执行归属钱包-20261119-140000.md#决策)、[§10.4.1](核心认知-Artifact.md#1041-安全与权限)）。
- 前端不拼装待签交易，钱包只经 Provider 调用；协议编码与钱包调用集中在适配层，页面不接触 CWI。
- 实现落点与包结构见 Frontend / Backend 实现设计，本文不写代码调用、类名与存储结构。

## 五、属性

前缀含义与核心编号一致：`E-` 实体、`V-` 值对象、`Q-` 查询结果、`D-AR-` 本域本地对象；`AR-A`/`AR-B` 与 `V-AR`/`Q-AR` 的字段定义在核心认知。本节只核对识别方式、术语唯一性、业务唯一约束与本地字段，不重述核心属性表。

### 5.1 识别方式

| 概念 | 核心编号 | 类型 | 靠什么判断是同一个 | 本域说明 |
| --- | --- | --- | --- | --- |
| `BapNFT` | `E-AR-01` | 产品实体 | `inscriptionId`（`txid_vout`） | 资产身份不可变，转移、重组与重新核实都不换键；`origin` 是定位键，不是资产主键 |
| `IdentityNFTBinding` | `E-AR-02` | 关联记录 | `bapId + origin` | 一条记录恰好一个身份与一个资产；`inscriptionId` 并存但与 `origin` 不得互推 |
| `InscriptionNumberObservation` | `V-AR-01` | 观测值对象 | `inscriptionId` 与来源、观测时点 | 同一资产可有多次观测；当前结论取最近成功观测，不合并为一条 |
| `BindingEligibility` | `V-AR-02` | 派生值 | `assetRef + bapId` 与判定时点 | 不写回 Binding 状态；不同时点的结论不能互相覆盖 |
| `ArtifactProof` | `V-AR-03` | 证据视图 | `inscriptionId` 与各层 `txid` | 证据按层独立，缺一层不证明其他层无效 |
| `ContentPreviewSafety` | `V-AR-04` | 派生值 | `contentType` 与内容引用 | 只影响预览，不参与资产或关联识别 |
| `ArtifactOperationResult` | `V-AR-05` | 操作结果 | `operationId` 与 `kind` | 每笔子操作独立，不合并结论 |
| `NumberLookupResult` | `Q-AR-01` | 查询结果 | 查询代次与规范化编号 | 旧代次结果不得覆盖新查询 |
| `ArtifactInventoryView` | `Q-AR-02` | 查询结果 | 查询上下文：`bapId`、钱包会话与来源 | 视图不持久化；同一次读取内三组一致 |
| `ArtifactDetailView` | `Q-AR-03` | 查询结果 | `inscriptionId` 与查询上下文 | 不拥有新事实，缺失字段如实缺省 |
| 意图、Review、Journal、门禁、查询代次 | `D-AR-01`、`D-AR-02`、`D-AR-03`、`D-AR-15`、`D-AR-16` | 操作结构 | `operationId`、`sessionEpoch`、`accountRef` | 键见 §5.4；跨会话不重用 |
| 草稿与图片 | `D-AR-04`、`D-AR-05` | 编辑态 | `bapId` 与保存代数；图片引用 | 编辑态不升级为资产事实 |
| 库存、详情、编号观测、关联索引投影 | `D-AR-06`~`D-AR-09` | 读模型 | `bapId`、`inscriptionId`、`bapId + origin` | 键不随重建变化，可丢弃重建 |
| 资格、查找阶段、预览 | `D-AR-10`、`D-AR-11`、`D-AR-12` | 派生判定 | 输入引用与判定时点 | 不持久化为权威结论，可重算 |
| 证据引用 | `D-AR-13`、`D-AR-14`、`D-AR-17` | 只读证据/账本 | `inscriptionId`/`origin`；`txid`、toBapId | 只登记引用，不复制原交易正文 |

`origin`、`inscriptionNumber`、`owner` 最容易与主键混淆，识别规则分别是：

- **Origin 是定位键，不是资产主键。** Origin 指单聪输出链的起点，关联与查询用它定位资产，但它不等同资产身份：进入大于 1 satoshi 的输出后 Origin 失效，再次进入单聪输出会产生新 Origin（`AR-02`）。详情、路由与 Proof 以 `inscriptionId` 定位，`origin` 无法反推 `inscriptionId` 或编号。
- **编号是外部索引事实，不是主键。** Inscription Number 由链上收录顺序回填，只有确认后才分配并受重组影响（`AR-06`、`AR-18`）；同一资产的编号可能变化，因此不能作资产主键、唯一索引键或详情入口，查找必须先定位资产、再核验 Binding。
- **owner 是地址观测，不是 BAP ID。** owner 只回答“当前输出由谁控制”（`AR-A14`）；它与 creator、signer、关联身份是四个独立概念，任何一方都不能补齐另一方（`AR-11`、`AR-17`）。

### 5.2 术语唯一性

统一术语以[核心认知 §2.1](../核心认知-共有.md#21-领域术语)与[§2.3 用词禁区](../核心认知-共有.md#23-用词禁区)为准；跨上下文同名异义允许存在，但要显式写出。本文与核心认知冲突时以核心认知为准。

| 概念 | 统一术语 | 禁用同义词与错误替代 | 同名异义与说明 |
| --- | --- | --- | --- |
| 产品实体 | `BapNFT`（界面 Artifact） | NFT、资产实体、Inscription 混用；用 `Inscription` 指代资产 | Inscription 指铭文本身，本域实体统一用 `BapNFT` |
| 关联记录 | `IdentityNFTBinding` | Binding 表、绑定关系、关联实体 | Identity 侧的 binding 只是只读摘要；记录实体是本域 `E-AR-02` |
| 编号 | `Inscription Number`（界面“数字 ID”） | 序号、编号 ID、Token ID、`seq`、区块内序号 | OrdFS `seq` 是转移链位置，不是编号（`AR-06`） |
| 数字 ID 与身份 | 数字 ID 与 `bapId` 分别命名 | 用数字 ID 当 BAP ID、用户 ID 或登录标识；用 BAP ID 当查找键 | 数字 ID 定位资产，BAP ID 定位身份；先定位资产再核验 Binding（`AR-18`） |
| 定位键 | `Origin` | 资产地址、NFT 地址、永久 ID | Origin 失效后不延续，不能当永久标识（`AR-02`） |
| 持有输出 | `Outpoint` | UTXO、output id、地址 | 是 `txid_vout`，不是地址，也不是编号 |
| 当前关联 | `Current` | 默认、主、已绑定、已拥有 | Current 是 Binding 用户状态，与钱包持仓无关 |
| 历史关联 | `Historical` | 已删除、失效、旧记录 | 只表示关联已结束并保留原因与时点，不表示资产失效 |
| 派生资格 | `BindingEligibility` | 可绑定、绑定状态、资格字段 | 不写回记录状态；4 类原因见核心 §9.4.4 |
| 证据视图 | `ArtifactProof` | Proof 实体、凭证、签名证明 | 只登记引用与验证结论，不复制原交易正文 |
| 记录状态 | `ACTIVE`、`HISTORICAL`、`INVALID` | 用 `UNBOUND` 当记录取值 | `UNBOUND` 是该 BAP ID 没有 `ACTIVE` 记录时的派生聚合状态（`AR-B04`） |
| 编号待核实 | `NUMBER_UNVERIFIED` | 与 `NUMBER_REORGED` 互换；待确认、解析中、未知 | 待核实是来源不可用；重组是已检测到重组需重解析；两者分别表达、互不覆盖 |
| 操作身份与持有 | `creator`、`signer`、`owner`、关联身份（Binding） | 互相推断或填充；用 owner 当关联身份；把签名地址当 creator；用关联身份反推 owner | 四者独立，见 `AR-11`、`AR-17`；Binding 不表达所有权或签名 |
| 操作结果 | 拒绝、取消、失败、未知、部分成功 | 把未知写成失败；把取消写成系统错误；把部分成功写成整体成功 | 未知只查询原操作（`AR-14`、`AR-15`、`AR-16`） |
| 本地对象 | `D-AR-01`~`D-AR-16` | 用 `D-FE`、`D-BE` 或页面组件名指代本域对象 | 对象名是逻辑名，不要求与类、record 或存储结构同名 |

### 5.3 业务唯一约束

约束本体来自核心认知（`AR-*` 与 `REL-*`）；下表只写写保护位置与违反结果。写保护集中在三处：资格与唯一性策略、投影写入、Journal 追加。

| 约束 | 写保护位置 | 违反时结果 |
| --- | --- | --- |
| 同一 `origin` 只对应一个资产身份 | 投影写入与证据回读 | 不覆盖现有记录，保留各来源证据并标待核实，不按最后写入取值（`AR-02`） |
| 同一 `bapId` 最多一个 `ACTIVE` Binding | `BindingUniquenessPolicy` 与关联索引写入 | 拒绝新关联或要求先替换、移除，返回 `DUPLICATE_ACTIVE`，不并存两个当前关联（`AR-04`、`REL-07`） |
| 同一 `origin` 最多一个当前 `bapId` | 同上，反方向校验 | 同上；历史记录不参与当前解析（`REL-08`） |
| 同一 `operationId` 只对应一次执行 | `ArtifactIntent` 与 Journal | 重复点击不产生第二次钱包调用；不同交易复用同一编号则拒绝 |
| Journal 单写者、只追加 | `OperationJournal` 与本地写锁 | 并发写按 `operationId` 串行；已追加条目不改写、不删除 |
| 编号观测只追加，当前结论取最近成功观测 | `NumberObservationProjection` | 重复观测追加记录而不改写条目；写入失败保留上次结论并标待核实 |
| 投影键唯一：`bapId`、`inscriptionId`、`bapId + origin` 的当前视图 | 投影仓储 | 当前视图幂等覆盖；Binding 历史按证据引用保留多行，不以当前视图覆盖历史 |
| 账户、`network` 与 `scope` 隔离 | 投影仓储、读取与 Journal | 主网与模拟、不同账户的数据互不混用，旧账户记录不进入新账户视图 |
| 同一资产或同一 `bapId` 的未知操作阻止冲突写 | `ArtifactGateDecision` 与 Journal 查询 | 拒绝新的关联、移除、转移与设置 Current，直到原操作结论确定（`AR-15`） |
| 当前资格结论不得由缓存升级 | `ArtifactGateDecision` 与读取 | 快照过期必须重读；读取失败按 fail-closed 拒绝写操作（`AR-20`） |

### 5.4 本地对象字段约束

以下只是本地逻辑字段，DTO、TypeScript 类型、Java 模型与持久化结构归 Frontend / Backend 实现设计；共享字段 `inscriptionId`、`origin`、`bapId`、`state`、`status`、`observedAt` 的取值与格式以核心认知为准（`AR-A*`、`AR-B*`），本文不另立第二套。

操作结构与查询代次（客户端；Journal 的受理引用由服务端保存）：

| 对象 | 关键字段 | 必须保持的约束 |
| --- | --- | --- |
| `D-AR-01` `ArtifactIntent` | `operationId`、`kind`、`sessionEpoch`、`accountRef`、`network`、`scope`、`reviewRef`、`journalRef`、`gateRef`、`phase` | `operationId` 唯一且一次操作一个主意图；创建、BIND、REMOVE、TRANSFER 各自独立；跨会话不重用；账户切换递增代次使旧意图失效；不保存私钥或待签交易 |
| `D-AR-02` `ReviewSnapshot` | `operationBapId`、`scope`、`accountRef`、资产或内容引用、名称、目标与接收 BAP、旧/新 Current、执行路径、冻结时点 | 确认后冻结；内容、目标资产、outpoint、关联或资格在冻结后变化必须重新 Review；只证明检查时点，不证明授权 |
| `D-AR-03` `OperationJournal` | `operationId`、`flowId`、`network`、`scope`、`accountRef`、`walletReference`、`txid?`、`rawMaterial?`、`submissionOutcome?`、`recoveryPhase`、`lastObservedAt` | 以 `operationId` 与 `network/scope` 定位；只追加且单写者；只保存实际取得的材料，缺失表达未知，不制造 TxID 或引用；写入失败不进入提交 |
| `D-AR-15` `ArtifactGateDecision` | 结论、原因码、检查时点、身份可用性与销毁结论引用、冲突操作引用 | 两端各自判定，结论可回读；读取失败按 fail-closed 拒绝；快照过期必须重读，不用缓存放行 |
| `D-AR-16` `LookupSequence` | `sequence`、`inputRaw`、`normalizedNumber?`、`issuedAt`、`sessionEpoch` | 每次查询一代；旧代次响应不得覆盖新代次；输入全程按字符串保存 |

编辑态、读模型与证据引用（客户端与服务端）：

| 对象 | 关键字段 | 必须保持的约束 |
| --- | --- | --- |
| `D-AR-04` `ArtifactDraft` | `contentSource`、`name`、`nameCheck`、`bapId`、`imageRef?`、`savedGeneration`、`storageState` | 按 `bapId` 隔离，切换身份即隔离；保存代数校验，旧代写入被拒绝；未保存或保存失败不进入 Review；没落盘不宣称已保存 |
| `D-AR-05` `ArtifactImage` | `blobRef`、`mime`、`byteLength`、`headerCheck`、`decodeCheck`、`selectedAt` | 单张 PNG/JPEG；不压缩、不裁剪、不替换；无效新文件不覆盖先前选择；只存本地，不作为公开事实 |
| `D-AR-06` `ArtifactInventoryProjection` | `bapId`、`currentRef?`、`heldRefs[]`、`associationHistoryRefs[]`、`coverage`、`sources`、`observedAt` | 按 `bapId` 唯一键；三组分别计数不合并；读取失败不写空库存；可丢弃重建 |
| `D-AR-07` `ArtifactDetailProjection` | `artifactRef`、`numberObservationRef`、`association?`、`content`、`ownership`、`proofRefs`、`history[]` | 按 `inscriptionId` 唯一键；四层分别表达；无有效关联留空并说明，不用 creator 或 owner 填充 |
| `D-AR-08` `BindingProjection` | `bapId`、`origin`、`inscriptionId`、`state`、`startedAt?`、`endedAt?`、`endReason?`、`replacedBy?`、`authorizationRef?`、`observation` | 键为 `bapId + origin`；`ACTIVE` 双向唯一；非权威索引，可全量重建；重建不改变结束原因与时点 |
| `D-AR-09` `NumberObservationProjection` | `inscriptionId`、`current`、`previous?`、`history[]`、`coverage`、`observedAt` | 按 `inscriptionId` 唯一键；只追加观测；当前结论取最近成功观测；失败保留上次结果与时点 |
| `D-AR-10` `ArtifactEligibility` | `assetRef`、`bapId`、`result`、`reason?`、`observationRef` | 派生判定，不写回 Binding；未知按当前不可关联且可重试；两端复用同一原因集合 |
| `D-AR-11` `NumberLookupState` | `stage`、`conclusion`、`lookupSequenceRef`、`resultRef?` | 派生查询阶段；阶段与结论分开表达；旧代次不覆盖新结果 |
| `D-AR-12` `ContentPreviewView` | `contentType`、`mode`、`reason?`、`checks` | 派生值，只影响预览；不改变 Origin、编号、ownership 或关联资格 |
| `D-AR-13` `ArtifactProof` | `inscriptionId`、编号与 Ordinal 引用、`origin`、`currentOutpoint?`、各层交易引用、`observation` | 只登记引用，不复制原交易正文；每层独立可追溯；材料缺失显示未验证 |
| `D-AR-14` `TransferEvidence` | `txid`、`fromOutpoint`、`toOutpoint`、`toBapId`、`toAddress`、`bapSignatureVerified`、`network`、`scope`、`state`、`confirmations?`、`observedAt` | 只保存实际材料；归属只看 toBapId，不把 toAddress 写为 ownerBapId；逐笔独立 |

对象名称是逻辑名，不要求与类、record 或持久化结构同名；`D-AR` 字段约束只约束本域行为，不新增核心属性编号，也不改写 `AR-A`/`AR-B`。

## 六、状态

本节只写每层状态由谁持有、由哪个业务动作迁移、保护哪条规则、在哪拒绝；状态集合、取值条件与状态图以核心认知为准（[§9.4](核心认知-Artifact.md#94-artifact-与-binding)、[§7.12](核心认知-Artifact.md#712-值对象证据与查询模型)），本文不重画核心状态图，也不新增业务枚举。

### 6.1 状态分层

| 层 | 状态集合 | 权威 | 本节写什么 |
| --- | --- | --- | --- |
| 产品生命周期 | `DRAFT / CREATING / CREATED / CANCELLED / FAILED / UNKNOWN` | [§9.4.1](核心认知-Artifact.md#941-artifact-产品生命周期)（状态图同章，不重画） | 只由创建子操作驱动进入与退出；转移、编号变化或重组都不使它回退 |
| 编号状态 | `NUMBER_PENDING / NUMBER_RESOLVING / NUMBER_ASSIGNED / NUMBER_STABLE / NUMBER_REORGED / NUMBER_UNVERIFIED` | [§9.4.2](核心认知-Artifact.md#942-编号状态) | 6 值由观测与策略派生；只在观测投影内迁移 |
| Binding 系统状态 | `ACTIVE / HISTORICAL / INVALID`；`UNBOUND` 为派生聚合状态 | [§9.4.3](核心认知-Artifact.md#943-binding-系统状态) | 由关联建立、替换、移除与转移后重验驱动 |
| Binding 用户状态与资格原因 | Not Used / Current / Historical / Unavailable；4 类资格原因 | [§9.4.4](核心认知-Artifact.md#944-binding-用户状态与关联资格) | 只读派生，不迁移记录状态 |
| ownership / 归属 | `ownerBapId` + 账本状态 `BROADCAST / CONFIRMED / REORGED / INVALID` | [§9.4.5](核心认知-Artifact.md#945-bap-归属) | CREATE 初始化创建者 BAP；TRANSFER 更新 ownerBapId；BIND/REMOVE 更新 outpoint |
| 查找结果 | `FOUND / UNASSOCIATED / UNVERIFIED / NOT_FOUND / INVALID_INPUT / SERVICE_ERROR` | [`Q-AR-01`](核心认知-Artifact.md#712-值对象证据与查询模型) | 一次查询的结论，不落库、不迁移 |
| 操作状态 | `EDITING / REVIEWED / REJECTED / IN_EXECUTION / COMPLETED / FAILED / OUTCOME_UNKNOWN / CANCELLED` | 本文 §6.3 | 本域持有的意图相位 |
| 证据与投影技术状态 | 见 §6.2 | 本文 §6.2 | 投影与证据自身状态，不替代业务状态 |

同一资产可以同时是 `CREATED`、`NUMBER_ASSIGNED`、`ACTIVE` 与 `IN_EXECUTION`；归属由 `ownerBapId` 单独表达；这些层分别保存、分别表达，不得合并成一个 `status`，也不得用“是否可用”的布尔值代替。跨层优先级：`ORIGIN_INVALID` 与 `CONFLICT` 优先于资格放行；`OUTCOME_UNKNOWN` 优先于任何冲突写入；结果未知不落到任何业务状态上。

### 6.2 证据与投影技术状态

证据状态与投影状态是本域技术状态，不替代产品、编号、Binding 或 ownership 业务状态。

```plantuml
@startuml
[*] --> NOT_OBSERVED
NOT_OBSERVED --> EVIDENCE_RECEIVED : Transaction 或 Chain Query 提供证据引用
EVIDENCE_RECEIVED --> EVIDENCE_INCOMPLETE : 材料缺失或引用不一致
EVIDENCE_INCOMPLETE --> EVIDENCE_RECEIVED : 补齐材料
EVIDENCE_RECEIVED --> SIGNATURE_VERIFIED : 身份签名覆盖有效
EVIDENCE_RECEIVED --> REJECTED : 签名无效或覆盖不符
SIGNATURE_VERIFIED --> OBSERVED : 主链归属、确认数与编号观测完成
SIGNATURE_VERIFIED --> UNKNOWN : 来源超时或历史不足
OBSERVED --> PROJECTED : 投影幂等写入
OBSERVED --> CONFLICT : 多来源互斥
PROJECTED --> STALE : reorg 或来源失效
STALE --> REBUILDING : 重放证据
REBUILDING --> PROJECTED : 重建与证据一致
REBUILDING --> CONFLICT : 重建与既有投影不一致
UNKNOWN --> SIGNATURE_VERIFIED : 重新观测
CONFLICT --> REBUILDING : 冲突消解后重放
@enduml
```

| 技术状态 | 含义 | 不能推断 |
| --- | --- | --- |
| `NOT_OBSERVED` | 尚无证据引用 | 资产不存在、关联无效 |
| `EVIDENCE_RECEIVED` | 已登记可用引用 | 签名有效、已上链 |
| `EVIDENCE_INCOMPLETE` | 引用缺失或不一致 | 签名无效、操作失败 |
| `SIGNATURE_VERIFIED` | 身份签名覆盖与归属可核实 | 已确认、编号已分配 |
| `REJECTED` | 已核实无效 | 材料缺失或来源不可用 |
| `OBSERVED` | 主链归属、确认与编号观测完成 | 已投影、可对外查询 |
| `UNKNOWN` | 来源超时或历史不足 | 无效、被删除、零确认 |
| `PROJECTED`、`STALE`、`REBUILDING`、`CONFLICT` | 投影可读、已过期、重建中、来源互斥 | 业务状态变化 |

`EVIDENCE_INCOMPLETE` 与 `UNKNOWN` 不能折叠为 `REJECTED`：前者是材料没到齐，后者是来源不可用或历史不足，`REJECTED` 只表示已核实无效。投影状态以 `bapId`、`inscriptionId`、`bapId + origin` 定位；`STALE` 表示当前结论已过期但仍可读取，`CONFLICT` 保留各来源证据且不选最后写入。编号业务状态的 `NUMBER_UNVERIFIED` 与 `NUMBER_REORGED` 不映射为本节的 `UNKNOWN` 与 `REJECTED`：它们表达编号观测的业务结论，来源恢复并重放后可回到 `PROJECTED`。

### 6.3 操作状态

操作状态只表达用户意图与执行的生命周期，由本域在客户端持有；钱包的执行与提交状态由 Wallet 拥有，本域只引用并映射，不复制其状态机。

```plantuml
@startuml
[*] --> EDITING
EDITING --> REVIEWED : 用户确认，Review 冻结
EDITING --> REJECTED : 门禁或规则不允许
REVIEWED --> REJECTED : 资格、身份可用性或冲突操作变化
REJECTED --> EDITING : 修正后重新 Review
REVIEWED --> IN_EXECUTION : 请求 Wallet 授权与执行
REVIEWED --> CANCELLED : 用户取消且确认未提交
IN_EXECUTION --> COMPLETED : 业务结果已知且回读完成
IN_EXECUTION --> FAILED : 核实明确失败
IN_EXECUTION --> OUTCOME_UNKNOWN : 超时、丢回执或无法确认
OUTCOME_UNKNOWN --> COMPLETED : 按原 operationId 或 TxID 恢复
OUTCOME_UNKNOWN --> FAILED : 核实明确失败
@enduml
```

| 本域操作状态 | Wallet 执行与提交状态（[支撑域 §6.1](../supporting/领域设计-支撑域-20261118-141904.md#61-操作与提交分别跟踪)） | 说明 |
| --- | --- | --- |
| `EDITING` | `DRAFT` | 本地编辑，未冻结 |
| `REVIEWED` | `REVIEWED` | 已冻结，未调用钱包 |
| `REJECTED` | — | 门禁、资格或冲突操作拒绝，未调用钱包；保留编辑态与原 Current |
| `IN_EXECUTION` | `WALLET_PENDING`、`PREPARED`、`SUBMITTED`、`READING_BACK` | 已调用钱包，具体阶段以支撑域为准 |
| `COMPLETED` | `COMPLETED` | 业务结果已知且回读完成 |
| `FAILED` | `FAILED` | 已核实失败 |
| `OUTCOME_UNKNOWN` | `OUTCOME_UNKNOWN` | 保留原引用或 TxID，恢复中 |
| `CANCELLED` | `CANCELLED` | 确认未提交后取消 |

账户切换或断开钱包只作废 `EDITING` 与 `REVIEWED`（尚未调用钱包）；`IN_EXECUTION` 与 `OUTCOME_UNKNOWN` 保留原账户的 Journal，不改写成新账户的材料，也不丢弃恢复依据。`OUTCOME_UNKNOWN` 不能直接转 `FAILED`，也不能触发第二笔交易。创建、BIND、REMOVE、TRANSFER 是独立操作，父操作可先完成而后续操作仍 `FAILED` 或 `OUTCOME_UNKNOWN`。

### 6.4 三层状态映射

同一操作在三个层上各有自己的状态，三者由不同角色定义，不能互相替代。

| 本地意图状态（本域） | 钱包执行与提交状态（支撑域） | 核心业务状态（核心 §9.4） | 说明 |
| --- | --- | --- | --- |
| `EDITING` | — | 仅草稿，产品 `DRAFT` | 纯本地，未产生链上交易 |
| `REVIEWED` | `REVIEWED`（或 `DRAFT`） | 业务状态不变 | 冻结只证明检查时点 |
| `REJECTED` | — | 业务状态不变，保留原 Current | 拒绝不是失败，也不产生业务迁移 |
| `IN_EXECUTION`（创建） | `WALLET_PENDING`~`SUBMITTED` | 产品 `CREATING` | 进入执行不等于已提交 |
| `IN_EXECUTION`（关联、移除） | 同上 | Binding 保持原状态 | 只有生效后才迁移 |
| `IN_EXECUTION`（转移） | 同上 | 归属暂不变 | 事件校验通过后立即更新 ownerBapId |
| `COMPLETED`（创建） | `COMPLETED` | 产品 `CREATED`；编号状态独立 | 编号与关联结果不由创建推出 |
| `COMPLETED`（关联） | `COMPLETED` | 新 `ACTIVE`、旧 `HISTORICAL` | 成功才替换 |
| `COMPLETED`（转移） | `COMPLETED` | ownerBapId=toBapId；outpoint 更新；旧 Binding 转历史 | 接收方需重新 BIND 才能设为 Current |
| `FAILED` | `FAILED` | 创建为 `FAILED`；其他层保持原状 | 明确失败才可重试 |
| `OUTCOME_UNKNOWN` | `OUTCOME_UNKNOWN` | 创建为 `UNKNOWN`；其他层保持原状并阻止冲突写 | 只查询原操作 |
| `CANCELLED` | `CANCELLED` | 创建为 `CANCELLED`；其他层保持原状 | 确认未提交才可取消 |

前端不复制钱包状态机：页面只持有意图相位与 `operationId`，钱包阶段通过 `WalletExecutionPort` 的返回材料映射，不自行推断 `PREPARED`、`SUBMITTED` 或确认。业务状态只由证据与观测迁移，不由意图相位直接写入；三层状态名不得互相替换，也不得把钱包原文枚举直接显示为用户状态。

### 6.5 迁移责任

规则编号见[§10.4.2](核心认知-Artifact.md#1042-artifact-规则索引)；拒绝位置写在持有该状态的模型或策略内，应用入口只做前置校验。

| 层 | 迁移（从 → 到） | 驱动动作 | 保护的不变量与规则 | 发布事件 | 拒绝位置 |
| --- | --- | --- | --- | --- | --- |
| 编号 | `NUMBER_PENDING` → `NUMBER_RESOLVING` | 观测到铭文已确认但索引未回填 | `AR-06`、`AR-07` | 无：观测未成功不发事件 | `NumberStatePolicy` |
| 编号 | 待确认或解析中 → `NUMBER_ASSIGNED` | 编号回填且确认数 1–5 | `AR-06`、`AR-16` | `EV-AR-02` | `NumberStatePolicy` |
| 编号 | 待确认、解析中 → `NUMBER_STABLE` | 首次观测即已解析且确认数达到阈值 | `AR-07` | `EV-AR-02` | `NumberStatePolicy` |
| 编号 | `NUMBER_ASSIGNED` → `NUMBER_STABLE` | 铭文交易确认数达到阈值（默认 6） | `AR-07` | `EV-AR-02` | `NumberStatePolicy` |
| 编号 | 已分配或已稳定 → `NUMBER_REORGED` | 观测到重组 | `AR-08` | 无：降级不发新事实 | `NumberStatePolicy` |
| 编号 | 任一层 → `NUMBER_UNVERIFIED` | 来源不可用或查询失败 | `AR-20` | 无 | 观测读取 |
| 编号 | `NUMBER_REORGED` 或 `NUMBER_UNVERIFIED` → 较低状态或 `NUMBER_STABLE` | 重新核实完成 | `AR-06`、`AR-08` | `EV-AR-02`（按新观测幂等） | `NumberStatePolicy` |
| Binding | `UNBOUND` → `ACTIVE` | `SetCurrentArtifact` 通过资格、授权与双向唯一 | `AR-04`、`AR-05` | `EV-AR-03`（`OQ-AR-08` 未决前只作内部投影事实） | `BindingUniquenessPolicy`、`BindingProjection` |
| Binding | `ACTIVE` → `HISTORICAL` | 被新 `ACTIVE` 替换、用户移除、转移核实后不再满足归属 | `AR-04`、`REL-06` | `EV-AR-03` | `BindingProjection` |
| Binding | `ACTIVE` → `INVALID` | 资格或证据失效且结束未确认 | `AR-04`、`AR-20` | 无：待核实不发变更事实 | `BindingProjection` |
| Binding | `INVALID` → `ACTIVE` | 重新核实后同一关联再次成立 | `AR-04` | `EV-AR-03` | `BindingProjection` |
| Binding（派生） | `ACTIVE` 缺失 → `UNBOUND` | 移除后没有其他 `ACTIVE` 记录；`UNBOUND` 是派生聚合状态，不写记录行 | `AR-04` | `EV-AR-03` | `BindingProjection`（派生视图） |
| 归属 | 创建 → `ownerBapId=createdBapId` | CREATE 投影写入 | `AR-A18` | `EV-AR-01` | 创建子操作结果映射 |
| 归属 | `ownerBapId` A → B | TRANSFER 事件校验通过；广播即生效 | `AR-A18`、`AR-A19` | `EV-AR-05` | `ArtifactTransferVerifier` |
| 当前 outpoint | 旧 → 新 | TRANSFER/BIND/REMOVE 写账本 | `AR-A08`、`AR-A18` | `EV-AR-05` | `ArtifactTransferLedger` |
| 链上控制 | owner 地址/观测变化 | 链上查询或实时确认 | `AR-A14` | `EV-AR-04` | Chain Query |
| 重组 | 任意 → `REORGED` | 本轮不做；仅预留 | `AR-A18` | 无 | 待办 `OQ-AR-13` |
| 产品 | `DRAFT` → `CREATING` → `CREATED` | Review 冻结、授权通过、创建交易核实且资产可读 | `AR-16`、`AR-19` | `EV-AR-01` | 创建子操作结果映射 |
| 产品 | `CREATING` → `CANCELLED`、`FAILED` 或 `UNKNOWN` | 明确拒绝未提交、明确失败、结果不可确定 | `AR-14`、`AR-15` | 无 | `OperationOutcomePolicy` |
| 产品 | `UNKNOWN` → `CREATED` 或 `FAILED` | 按原操作查询确认 | `AR-15` | `EV-AR-01`（成功时按 `txid` 幂等） | `ResumeArtifactOperation` |
| 产品 | `CREATED` → `CREATED` | 编号变化、转移、关联变化或重组 | `AR-08` | `EV-AR-02`~`EV-AR-05`（按各自事实） | 产品状态不迁移 |
| 操作 | `EDITING` → `REVIEWED` | 用户确认冻结 | `AR-15`、[§6.3](../核心认知-共有.md#63-统一高影响操作流) | `DEV-AR-01` | `ArtifactIntent` |
| 操作 | `EDITING` 或 `REVIEWED` → `REJECTED` | 门禁拒绝、资格不足、冲突操作 | `AR-05`、`AR-15` | `DEV-AR-06` | `ArtifactGateDecision` |
| 操作 | `REVIEWED` → `IN_EXECUTION` | 请求钱包授权与执行 | `AR-03`、`AR-19` | `DEV-AR-02` | `WalletExecutionPort` |
| 操作 | `REVIEWED` → `CANCELLED` | 用户取消且确认未提交 | `AR-14` | 无 | 钱包结果映射 |
| 操作 | `IN_EXECUTION` → `COMPLETED` | 业务结果已知且回读完成 | `AR-16` | `DEV-AR-05`；业务事实由 `EV-AR-*` 证实 | 回读 |
| 操作 | `IN_EXECUTION` → `FAILED` 或 `OUTCOME_UNKNOWN` | 核实失败；超时、丢回执 | `AR-14`、`AR-15` | `DEV-AR-05`（仅未知转已知时） | 执行结果映射 |
| 操作 | `OUTCOME_UNKNOWN` → `COMPLETED` 或 `FAILED` | 按原 `operationId` 或 `TxID` 恢复 | `AR-15` | `DEV-AR-05` | `ResumeArtifactOperation` |
| 操作 | 任意未提交状态 → 作废 | 账户切换或断开钱包提升代次 | `AR-09` | 无 | `ArtifactIntent` 与会话 |
| 投影 | `OBSERVED` → `PROJECTED` | 幂等写入投影 | `AR-20` | `DEV-AR-04` | 投影仓储 |
| 投影 | `PROJECTED` → `STALE` → `REBUILDING` → `PROJECTED` | reorg、来源失效、重放 | `AR-08`、`AR-20` | 无：修复不是对外事实 | `ArtifactProjectionRepository` |
| 投影 | `OBSERVED` 或 `REBUILDING` → `CONFLICT` | 多来源互斥或重建与既有投影不一致 | `AR-20` | 无 | 投影写入 |
| Journal | 登记意图 → 执行引用 → 结论 | 逐笔追加 | `AR-15`、[§10.4.1](核心认知-Artifact.md#1041-安全与权限) | `DEV-AR-02`、`DEV-AR-05` | `OperationJournalPort` |
| Journal | 写入失败 → 不进入提交 | 存储失败 | `AR-15`、`AR-16` | 无 | `OperationJournalPort` |

迁移只改变该层状态，不越层写业务事实；核心认知未定义的迁移（事件编号、操作相位细分）由 `OQ-AR-08`、`OQ-AR-11` 跟踪，不留空。

### 6.6 事件分类

`EV-AR-01`~`EV-AR-05` 是核心认知定义的跨上下文集成事件（[§7.13](核心认知-Artifact.md#713-artifact-相关集成事件)），编号与载荷最小集以该章为准；`DEV-AR-01`~`DEV-AR-06` 是本文登记的领域事件，只在本域内消费。

| 编号 | 事件 | 类型 | 方向 | 触发与可信度 | 幂等键与消费方 |
| --- | --- | --- | --- | --- | --- |
| `EV-AR-01` | `ArtifactCreated` | 集成事件 | 发布 | 创建交易已核实且资产可读取；不证明编号已分配或已设为 Current | `txid`；Identity、Explorer |
| `EV-AR-02` | `InscriptionNumberObserved` | 集成事件 | 发布 | 编号观测成功且来源、覆盖与时点齐备；不证明 ownership 或 Binding | `inscriptionId` + `observedAt`；Explorer、Identity |
| `EV-AR-03` | `ArtifactBindingChanged` | 集成事件 | 发布 | `ACTIVE` 关联建立或结束；由 OwnWord Binding 协议产生，其他客户端不保证理解 | `origin` + `evidenceTxid`；Identity、Explorer |
| `EV-AR-04` | `ArtifactOwnershipObserved` | 集成事件 | 发布 | 当前 outpoint/owner 地址的链上观测变化；只表达链上控制，不改变 ownerBapId | `inscriptionId` + `outpoint`；Identity、Explorer |
| `EV-AR-05` | `ArtifactTransferred` | 集成事件 | 发布 | 转移事件校验通过或实时查询确认；附旧/新 outpoint、fromBapId/toBapId、BAP Artifact 地址；广播即发布 | `txid`；Identity、Explorer |
| `EV-ID-08` | `ArtifactBindingVerified` | 集成事件 | 待 `OQ-AR-08` 裁决；Identity 侧仅消费 | Identity 分册登记的对同一关联事实的引用；裁决前不对外发布 | `origin`/`evidenceTxid`；Identity 与 Explorer |
| `DEV-AR-01` | `ArtifactIntentFrozen` | 领域事件 | 本域内 | Review 冻结，附 `operationId`、账户与对象；不证明钱包授权 | `operationId`；本域意图与 Journal |
| `DEV-AR-02` | `ArtifactExecutionRecorded` | 领域事件 | 本域内 | 记录钱包引用、`txid` 或原材料与相位；不证明网络接收 | `operationId`；本域 Journal 与恢复 |
| `DEV-AR-03` | `ArtifactEvidenceRegistered` | 领域事件 | 本域内 | 登记 Transaction、Chain Query 或 Identity 的证据引用；不改变业务状态 | `inscriptionId` + `txid`；本域投影与 Proof |
| `DEV-AR-04` | `ArtifactProjectionRevised` | 领域事件 | 本域内 | 编号观测、详情、库存或关联索引幂等修订；附投影键与来源 | 投影键 + `observedAt`；本域读取 |
| `DEV-AR-05` | `ArtifactOperationResolved` | 领域事件 | 本域内 | 操作相位从进行中或未知变为已知结论；不替代链上事实 | `operationId`；本域意图与页面 |
| `DEV-AR-06` | `ArtifactGateDecided` | 领域事件 | 本域内 | 门禁给出允许或带原因的拒绝；不证明执行 | `operationId` 或意图代次；本域意图 |

事件必须携带 network 与 scope、来源、观测时点及实际交易或 Proof；交易尚未产生时不制造 TxID。`EV-ID-08` 与 `EV-AR-03` 指向同一关联事实，裁决前对外只发布 `EV-AR-03`，Identity 侧按同一 `origin` 与证据引用幂等消费，不并行发布两份（`OQ-AR-08`）。发布失败重试不改业务结论；schema 与版本策略由 Contracts 定义（`OQ-AR-11`），本文只给语义与幂等键。

### 6.7 未知与结果边界

| 情况 | 业务状态 | 操作状态 | 用户可见表达 | 保留的证据 |
| --- | --- | --- | --- | --- |
| 规则拒绝（资格或输入不合法） | 不改；原 Current 保留 | `REJECTED` | 原因与可修正动作 | 资格输入、判定时点、原 Review |
| 取消 | 不改 | `CANCELLED` | 已取消（仅确认未提交） | Review 快照、钱包引用、草稿 |
| 结果未知 | 不改；创建时产品为 `UNKNOWN` | `OUTCOME_UNKNOWN` | 结果待核实，只能查询 | `operationId`、钱包引用、`txid` 或原材料、同步状态 |
| 创建后未关联 | 资产 `CREATED`，尚未 BIND | 不适用 | 已创建，尚未设为 Current | 资产 `inscriptionId`、子操作引用、原 Review |
| 部分成功（转移 + 旧 Current 失效） | ownerBapId 已更新；旧 Binding 转历史 | 转移事件成功；接收方尚未 BIND | 已转移给新 BAP，但未设为 Current | 转移 `txid`、旧新 outpoint、旧关联引用 |
| 读取失败或未命中 | 不改 | 查询可重试 | 稍后重试，保留上次已核实结果 | 来源、覆盖、`observedAt` |
| 来源冲突 | 不改；投影 `CONFLICT` | 冲突 | 待核实，不选来源 | 各来源证据与差异 |
| 账户切换或断开钱包 | 不改 | 未提交作废，已提交保留 | 新账户视图，附原操作恢复入口 | 原账户 Journal 与 `sessionEpoch` |
| 存储失败 | 不改 | 不进入提交；投影写失败保留原投影 | 保存失败，提示重试 | 恢复信息、上次成功记录 |
| 输入无效（查找、名称、图片、地址） | 不改 | 不产生操作 | 就地提示修正 | 原输入、原草稿、原 Current |

未知不落业务状态，拒绝、取消、失败与未知分别表达；部分成功逐笔保留结论，不合并为整体成功或失败（`AR-14`、`AR-15`、`AR-16`）。未知与冲突都保留来源与时点，恢复后按新观测重放，不改写历史记录。

## 七、边界

### 7.1 上下文边界

| 项 | 内容 |
| --- | --- |
| 上下文名称 | Artifact，本域唯一模型（[核心 §5.1.2](../核心认知-共有.md#512-限界上下文) Artifact 行） |
| 承载方 | Bitcoin 与 Indexer（资产、编号、Origin 与 owner 事实）；Wallet（会话、授权、签名与执行）；OwnWord（意图、Review、Journal、证据引用、投影、资格判定与门禁） |
| 权威来源 | Bitcoin 与 Indexer；Wallet 只提供授权与执行引用，Identity 提供归属结论（[§5.1.2](../核心认知-共有.md#512-限界上下文)） |
| 承载的子域编号 | `SD-03`（[§5.1.1](../核心认知-共有.md#511-子域类型)、[子域清单](../子域清单.md)） |
| 对应业务模块 | Artifact：我的 Artifact 工作区、详情、选择、转移与数字 ID 查找 |
| 负责 | 库存与详情读取、CREATE/BIND/TRANSFER 编排、编号观测与状态判定、关联资格与双向唯一、移除与替换、转移的结果编排与关联重验、Proof 与关联历史展示、操作恢复与结果查询 |
| 不负责（承担方） | 私钥、交易构造、签名与广播（Wallet）；原交易接收、形状与 TxID 校验、幂等与验签复核（Transaction）；主链归属、确认数、reorg 与 Ordinal 观测（Chain Query）；BAP 归属、身份可用性与销毁（Identity）；内容与关系规则（Content、Relationship）；接口形状、错误码与事件 schema（Contracts） |
| 绝不放在这里 | 私钥、Seed Phrase、WIF、待签交易正文、钱包状态机副本、第二份 BAP 身份或 Profile、链上协议编码、本地发号与编号分配算法、市场/价格/稀有度模型、第二份公开事实源 |
| 划分依据 | 语言与模型：同一套资产、编号、Origin、关联与转移语言下的证据引用、判定与投影；运行位置由承载方表达，不构成模型边界 |

一个领域一个上下文，不按执行端拆模型：前端与服务端共用同一份 Artifact 模型，实现设计只决定端职责。Binding 的只读对外端口统一命名为 `ArtifactBindingReadPort`（§4.3）；Identity 领域设计把消费方向登记为 `BindingQueryPort`，二者是同一出口的提供/消费两侧，不是第二个模型或第二份定义。该端口的传输形状归 Contracts，语义仍以本文与核心认知为准。

### 7.2 聚合边界与事务

本域没有可写业务聚合（§2.1），下表写的是四类结构各自必须同时正确的内容与事务落点。

| 结构 | 什么必须同时正确 | 事务画在哪 | 跨结构一致性手段 |
| --- | --- | --- | --- |
| 操作结构（`D-AR-01`~`D-AR-03`、`D-AR-15`） | `operationId`、意图相位、Review 冻结内容与 Journal 追加一致 | 意图写入与 Journal 首条追加在同一本地事务；Review 冻结在同一事务内提交 | 无跨域事务；账户切换按 `sessionEpoch` 作废旧未提交意图 |
| Journal | 只追加、单写者、材料与实际取得一致 | 单条追加以 `operationId` 为键，失败即中止提交 | 结论回写不改历史条目；恢复只读最新相位 |
| 投影：库存、详情、编号观测 | 投影键唯一、幂等写入、当前结论与最近成功观测一致 | 单投影幂等写入；同一资产的编号观测按 `inscriptionId` 串行 | 只依赖已存证据引用与观测；重建期间保留旧投影并标待核实 |
| 关联索引（`D-AR-08`） | `ACTIVE` 双向唯一、结束原因与时点、可全量重建 | 按 `bindingId`/证据引用幂等写入；同一 `bapId + origin` 可保留多条历史，`ACTIVE` 最多一条；替换时在同一事务内结束旧记录并写入新记录 | 与投影同源重放；冲突保留各证据，不按最后写入取值 |
| 证据引用（`D-AR-13`、`D-AR-14`） | 引用与实际交易、签名结论、来源一致 | 证据引用写入为单条事务 | 与 Transaction、Chain Query、Identity 的端口结论比对 |
| 草稿与图片（`D-AR-04`、`D-AR-05`） | 草稿按 `bapId` 隔离、保存代数、图片不被替换 | 草稿与图片引用在同一本地事务；图片二进制单独写入 | 保存代数校验；本地写锁保证单写者 |

本域不开跨域事务：链上事实由 Wallet 与 Transaction 完成，本域按证据幂等重放；跨结构一致性靠同一组证据引用与投影键，不靠分布式事务。投影重建只重放已存证据，不清除 Journal，也不改变资产身份。

### 7.3 模块归属与术语解释权

| 归属 | 拥有内容 | 术语解释权 |
| --- | --- | --- |
| Artifact（本文） | 编号观测与状态判定、ownerBapId/转移账本、Binding 资格与双向唯一、库存/详情/Proof 投影、操作编排与恢复、数字 ID 查找 | `BapNFT`、`IdentityNFTBinding`、`Inscription Number`、`Origin`、`Outpoint`、`Current`、`Historical`、`BindingEligibility`、`ArtifactProof`、编号状态与资格原因 |
| Wallet | 会话、账户、权限、密钥派生、签名与执行 | 授权、钱包执行与提交状态、密钥路径 |
| Transaction | 原交易接收、形状与 TxID 校验、幂等、独立验签复核 | `rawTx`、`txid`、提交结果 |
| Chain Query | 主链归属、确认数、reorg、Ordinal 输出/花费/Origin/历史 | 主链归属、观测覆盖 |
| Identity | BAP 身份生命周期、归属判定、可用性与销毁 | `bapId`、归属结果、身份可用性 |
| Content | 草稿、发布、Revision 与内容 Proof | 内容状态、Revision 状态 |
| Explorer | 公开主页与查找的只读组合 | 组合视图与来源覆盖 |
| Contracts | API 形状、错误码、事件 schema、BDD 场景 | 契约字段、错误码与场景编号 |

单人项目，团队边界按上下文划分，不按人员划分；运行与仓库安排见[职责结构](../../职责结构.md)。

### 7.4 数据一致性约束

同一资产或同一 `operationId` 在会话、意图、Journal、投影与回读之间不能互相矛盾或覆盖。数据来源分层见[§5.3](../核心认知-共有.md#53-事实来源)，状态维度见[§9.4](核心认知-Artifact.md#94-artifact-与-binding)。设计系统负责组件、Token、交互与无障碍的一致性，本文不重复。

| 数据层 | 权威或来源 | 一致性约束 |
| --- | --- | --- |
| 会话与账户 | Wallet | 按 `sessionEpoch`、`accountRef`、`network` 与 `scope` 隔离；切换账户递增代次，作废未提交意图，保留已提交 Journal |
| 意图 | 本域 | 一次操作一个主意图，子操作各自 `operationId`；意图不得改成新账户或新资产的意图 |
| Review | 本域 | 确认后冻结；内容、目标、outpoint、关联与资格变化必须重新 Review；旧快照不复用 |
| Journal | 本域 | 只保存实际取得的材料；缺失表达未知，不制造 TxID；意图、Journal 与页面相位指向同一条记录 |
| Draft 与图片 | 本域 | 按 `bapId` 隔离；保存代数防止旧写覆盖；图片不压缩替换；切换身份即隔离 |
| 库存与详情缓存 | 投影 | 带来源、覆盖与 `observedAt`；旧缓存不覆盖已核实的新事实；读取失败不写空结果 |
| 编号观测 | 投影与观测 | 只追加；当前结论取最近成功观测；`NUMBER_UNVERIFIED` 与 `NUMBER_REORGED` 分别表达、互不覆盖 |
| 关联索引 | 投影 | `ACTIVE` 双向唯一；当前与历史分开；非权威、可重建；写入成功不得宣称公开可验证 |
| 回读 | 投影与观测 | 结论必须附来源与时点；回读失败只降低可信度，不改写资产身份与历史 |
| 账户切换 | 会话 | 旧账户数据留在其作用域；已提交交易不撤回；旧回调不进入新身份页面 |
| 多标签页 | 本地写锁与 Journal | 同一操作只允许一个写者；接手前重新读取最新记录，不并发重复写入 |
| 部分成功 | 逐笔 `operationId` | 创建、BIND、TRANSFER 分别保存与表达，不合并为整体结论 |
| 未知与冲突 | 全层 | 保留来源与时点；不把未知当空值、不存在或失败 |

### 7.5 安全与权限

- 平台禁止获取 Private Key、保存 Seed Phrase 或要求输入 WIF；本域不持有任何签名材料（[§10.1](../核心认知-共有.md#101-安全与权限)、[ADR-002](../../decisions/ADR-002-交易执行归属钱包-20261119-140000.md#决策)）。
- 钱包是唯一执行入口：创建、关联、移除与转移的交易由 Wallet 构造、签名与广播；本域只编排意图、登记证据与判定结果（`AR-19`）。
- Review 必须显示当前操作身份（完整可复制 BAP ID）、对象、公开影响、旧/新 Current 与预计产生的链上交易笔数；身份、内容或目标变化必须重新 Review（[§6.3](../核心认知-共有.md#63-统一高影响操作流)）。
- 账户切换或断开钱包必须终止尚未提交的 Review 与旧授权；已提交交易保留原身份，不宣称撤回，也不在新账户下续办（`AR-09`）。
- 关联、移除与转移只对当前 owner BAP 可控制的输出开放；转移输入是接收方 BAP ID，BAP Artifact 地址 由 OwnWord 解析；BAP ID、数字 ID 与任意地址不能互相替代（`AR-12`）。
- 公开响应不回传授权材料原文、内部原因原文、账户标识与存储细节；Proof 只给引用与验证结论。
- 本地存储不得伪造资格、编号、Binding 或 Proof：页面按服务端结论与已保存证据渲染，编号、确认数与关联状态不得由本地样例、路由参数或缓存补齐（`AR-20`）。
- 读取失败按 fail-closed 处理写操作门禁；公开读取按未知表达，不返回空结果冒充不存在（`AR-14`、`AR-20`）。

### 7.6 边界如何随其他六维变化

| 如果… | 边界怎么变 |
| --- | --- |
| 目的依据变化（`SD-03` 类型或 §5.1.2 划分变化） | 按新承载子域调整职责；投影键、编号状态与资格原因不变 |
| 结构出现真实可写聚合（OwnWord Binding 协议版本稳定后） | 只把关联索引升级为可写结构，写权仍须可全量重建、不作对外事实源；重新裁决时以 §2.1 为起点 |
| 功能变复杂（批量创建、Burn、重铭刻编辑进入范围） | 先由核心认知登记协议与状态，再在操作结构内增加子操作类型；不新建第二个可写聚合 |
| 关系变化（Explorer 组合口径或 Identity 摘要读取变化） | 只改只读端口与组合视图，不改判定规则与投影键 |
| 属性变化（核心新增 `AR-A*`/`AR-B*` 或字段语义变更） | 以核心认知为准同步投影与 Review 字段；本文不另立属性表 |
| 状态变化（编号阈值、Binding 状态集合或操作相位调整） | 先改核心认知，再改本文迁移责任表与事件；不新增私有枚举 |
| 钱包能力变化（`inscribe`、`listOrdinals`、SIGMA 接入或补齐） | 只影响适配层与执行路径，不改资格、编号与结果边界（`OQ-AR-10`） |
| 存储与索引扩容（`OQ-AR-09` 关闭） | 只影响投影持久化与重建策略，不改变资产身份与唯一约束 |
| 需要跨上下文强一致 | 不改写模型，用端口实时查询或事件幂等重放 |

## 验收映射

需求权威沿用核心认知的 `§a.b` 编号与 [Artifact 历史 PRD（原 v0.3.0）](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md) 的场景编号；本文只写领域规则到用例、场景的映射与当前状态。状态列区分设计级与未执行，不表示已通过、已实现或已验证。

### PRD A01–A09 与 X01–X05

需求来源为 [PRD §2.1](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md#21-本版功能) 的 A01–A09，场景编号见 [PRD §6](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md#6-bdd-验收)。

| 需求来源 | 领域规则 | 用例（§3.1） | 场景 | 状态 |
| --- | --- | --- | --- | --- |
| A01 工作台 | `F-AR-01`、`AR-16`、`AR-20` | `ListArtifactInventory` | A01-A、A01-B、A01-C | 设计级（未执行） |
| A02 创建内容与预览 | `F-AR-02`（草稿段）、`AR-10`、`V-AR-04` | `CreateArtifact` | A02-A、A02-B、X03 | 设计级（未执行） |
| A03 Review、签名与创建 | `F-AR-02`、`AR-11`、`AR-15`、`AR-16`、`AR-19` | `CreateArtifact`、`GateArtifactOperation`、`ResumeArtifactOperation` | A03-A、A03-B、A03-C、A03-D、A03-E、X04、X05 | 设计级（未执行） |
| A04 详情与 Proof | `F-AR-04`、`AR-11`、`AR-18`、`AR-20` | `GetArtifactDetail` | A04-A、A04-B、A04-C、X04 | 设计级（未执行） |
| A05 编号追踪 | `F-AR-05`、`AR-06`、`AR-07`、`AR-08` | `ObserveInscriptionNumber` | A05-A、A05-B、A05-C、A05-D | 设计级（未执行） |
| A06 多 Artifact 与 Current | `F-AR-03`、`AR-04`、`AR-05` | `SetCurrentArtifact` | A06-A、A06-B、X05 | 设计级（未执行） |
| A07 转移 | `F-AR-06`、`AR-03`、`AR-12`、`AR-15`、`AR-A18` | `TransferArtifact` | A07-A、A07-B、A07-C、X05 | 设计级（未执行） |
| A08 无效关联 | `F-AR-07`、`AR-04`、`AR-14` | `RemoveOrReplaceBinding` | A08-A、A08-B、X05 | 设计级（未执行） |
| A09 查找 | `F-AR-08`、`AR-13`、`AR-14`、`AR-18` | `FindArtifactByNumber` | A09-A、A09-B、A09-C、A09-D | 设计级（未执行） |
| X01 语言与主题 | `AR-15`、`D-AR-02` 冻结规则 | 各命令的 Review | X01 | 设计级（未执行） |
| X02 320px 与键盘操作 | [§10.5](../核心认知-共有.md#105-ui-与无障碍) 表达约束、状态不只靠颜色 | 各页面与组件 | X02 | 设计级（未执行） |
| X03 多标签页与存储失败 | `AR-15`、Journal 单写者 | `ResumeArtifactOperation` | X03 | 设计级（未执行） |
| X04 多笔交易与历史签名 | `AR-11`、`AR-17` | `ReconcileArtifactEvidence` | X04 | 设计级（未执行） |
| X05 未保存与结果未知 | `AR-15`、`AR-16` | `GateArtifactOperation`、`ResumeArtifactOperation` | X05 | 设计级（未执行） |

### 核心 §11 验收条目

编号 `2`、`4`、`5`、`12`–`15` 沿用[核心认知 §11](核心认知-Artifact.md#11-可验证验收)原编号与语义，`28`–`44` 为本域新增条目；条目正文不在此重述，按编号引用。

| §11 编号 | 领域规则 | 用例 | 场景 | 状态 |
| --- | --- | --- | --- | --- |
| 2 | `AR-13`、`AR-18` | `FindArtifactByNumber` | A09-A、A09-D | 设计级（未执行） |
| 4 | `AR-06`、`AR-16` | `ObserveInscriptionNumber` | A05-B | 设计级（未执行） |
| 5 | `AR-08` | `ObserveInscriptionNumber` | A05-C | 设计级（未执行） |
| 12 | `AR-11`、`AR-17` | `GetArtifactDetail`、`FindArtifactByNumber` | A04-A、A09-B | 设计级（未执行） |
| 13 | `AR-06`、`AR-07` | `ObserveInscriptionNumber` | A05-A | 设计级（未执行） |
| 14 | `AR-07`、`AR-20` | `ObserveInscriptionNumber` | A05-D | 设计级（未执行） |
| 15 | `AR-04`、`REL-07`、`REL-08` | `SetCurrentArtifact` | A06-A | 设计级（未执行） |
| 28 | `Q-AR-02`、`AR-20` | `ListArtifactInventory` | A01-A、A01-B | 设计级（未执行） |
| 29 | `F-AR-02`（草稿段）、`AR-15` | `CreateArtifact` | A02-A、A02-B | 设计级（未执行） |
| 30 | `AR-15`、`AR-16` | `CreateArtifact` | A03-A、A03-C | 设计级（未执行） |
| 31 | `AR-11`、`AR-17` | `CreateArtifact`、`SetCurrentArtifact`、`TransferArtifact` | A03-A、X04 | 设计级（未执行） |
| 32 | `AR-09`、`AR-15` | `GateArtifactOperation` | A03-E、A06-B | 设计级（未执行） |
| 33 | `AR-11`、`Q-AR-03` | `GetArtifactDetail` | A04-A | 设计级（未执行） |
| 34 | `AR-10`、`V-AR-04` | `GetArtifactDetail` | A04-C | 设计级（未执行） |
| 35 | `AR-04`、`AR-05` | `SetCurrentArtifact` | A06-A、A06-B | 设计级（未执行） |
| 36 | `AR-03`、`AR-12`、`AR-A18` | `TransferArtifact` | A07-A、A07-B | 设计级（未执行） |
| 37 | `AR-04`、`F-AR-07` | `RemoveOrReplaceBinding` | A08-A、A08-B | 设计级（未执行） |
| 38 | `AR-13`、`D-AR-16` | `FindArtifactByNumber` | A09-A、A09-D | 设计级（未执行） |
| 39 | `AR-14`、`Q-AR-01` | `FindArtifactByNumber` | A09-B、A09-C | 设计级（未执行） |
| 40 | `AR-15` | `ResumeArtifactOperation` | A03-D、X05 | 设计级（未执行） |
| 41 | `AR-15`、`D-AR-02` | 各命令 | X01 | 设计级（未执行） |
| 42 | `AR-06`、`AR-08`、`AR-20` | `ObserveInscriptionNumber` | A05-B、A05-C、A05-D | 设计级（未执行） |
| 43 | `AR-21`、`AR-22` | `SetCurrentArtifact`、`RemoveOrReplaceBinding` | A06-A、A08-A、X04 | 设计级（未执行） |
| 44 | `AR-05`、`AR-21` | `SetCurrentArtifact` | A06-A、A05-A | 设计级（未执行） |
| 48 | `AR-A18`、`AR-A19`、`D-AR-17` | `TransferArtifact` | A07-A、A07-B | 设计级（未执行） |

### artifact.feature 现状

| 场景（[artifact.feature](../../contracts/acceptance/artifact.feature)） | 覆盖的领域规则 | 缺口 | 状态 |
| --- | --- | --- | --- |
| `Inscription number has not been assigned` | 2026-12-05 决策后该场景语义变更：编号不阻塞 Current；待更新为“编号待分配仍可绑定”与“编号稳定不证 Binding” | 场景仍写“不得创建 binding”，与新核心冲突；Contracts 需更新 | 设计级；待更新 |
| `Current binding cannot be inferred from asset ownership alone` | `AR-11`、`AR-17`、`AR-18`、`REL-08`、`Q-AR-01`/`Q-AR-03` | 未覆盖转移后失效、来源冲突与读取失败 | 设计级；未执行 |

两个场景只覆盖资格拒绝与“归属不互推”的最小断言；补充场景、错误码与事件 schema 属 Contracts 后续工作，本文不虚构通过，也不以场景存在代替实现与验证。

## 待确认（OQ-AR）

`OQ-AR-01`~`OQ-AR-15` 覆盖[核心认知 §12](核心认知-Artifact.md#12-待确认)第 1、4–12 条与本域执行依赖；§一–§四 已引用的 `OQ-AR-01`、`OQ-AR-02`、`OQ-AR-05`、`OQ-AR-06`、`OQ-AR-07` 在本表给出完整定义。关闭前相关能力只按降级表达处理，不写成可用、已实现或已验证。

| 编号 | 事项 | 拥有方 | 关闭证据 | 未关闭的影响 | 核心 §12 |
| --- | --- | --- | --- | --- | --- |
| `OQ-AR-01` | 编号查询能力（SUP-10）：编号解析、按编号精确查找、Origin 与当前输出追踪、确认数与重组修正均无生产接口 | metanet4j（Indexer 能力）与 Chain Query 适配 | 实际接口输出（编号与 Inscription ID、Origin 的对应关系）、主链归属与确认数、重组样例、未找到与服务错误样例 | `F-AR-05`、`F-AR-08` 与编号 6 值恒为 `NUMBER_UNVERIFIED`；“5/6 确认”与重组只到设计级；不得用 `seq`、区块内序号或高度差推算 | 第 1 条 |
| `OQ-AR-02` | OwnWord Binding 协议编码/版本/验证器：协议方向已由 2026-12-05 用户裁决（独立 OP_RETURN、花费重锁、BAP + owner 双签、最新胜出、转移失效）；字节编码、canonical 载荷、版本与验证器仍待冻结 | Artifact 实现设计与 Contracts | 协议编码、版本、验证器、真实交易向量与正反样例 | `F-AR-03`、`F-AR-07` 可按语义设计，但不得把未冻结编码写成可实施契约；`EV-AR-03` 只作 OwnWord 协议事实 | 第 4 条 |
| `OQ-AR-03` | 转移必须带 BAP 身份签名：当前 SDK 没有普通转移的 `signWithBAP` 封装；接收方 BAP Artifact 地址由 Identity 地址接口解析（默认 signing address，不使用 root） | Identity、Wallet Adapter 与 Artifact 实施 | BAP 签名转移封装、地址接口、可花费性与正反样例 | 签名或地址能力缺失时转移不得上线；不得只靠 owner 花费签名 | 第 5 条 |
| `OQ-AR-04` | Ord 交易同步端点形态：现有同步分类器无 Ord 分支（设计取证时点），需要新增 artifact 同步端点或扩展 SDK 分类 | 后端（`metanet4j-ownword`）与 SDK 维护方 | 端点选型结论、契约冻结更新、幂等与未归属、冲突语义样例 | 创建、关联与转移的交易证据无法经统一入口登记，`ReconcileArtifactEvidence` 只到设计级 | 无直接对应（契约与实现约束） |
| `OQ-AR-05` | 库存来源与覆盖：钱包持有只表示当前钱包管理的资产，不等于全网；公共索引覆盖有限，分页与异常不等于完整持仓 | Chain Query 与 Artifact 实施 | 本人创建、他人转入、已转出、索引缺口等 fixtures 的覆盖判定 | `F-AR-01` 的三组只能按来源表达覆盖；读取失败不显示空库存；钱包持仓不证明公开可发现 | 第 6 条 |
| `OQ-AR-06` | 内容读取与预览安全：2026-12-05 已决定 v0.1.0 增加受限内容读取、仅静态 PNG/JPEG 内联；端点、字节上限、格式/解码检查、缓存/超时与恶意内容 fixtures 仍待定 | 前端（`OwnWord` Web）与 Artifact 实施 | 内容端点契约、安全测试、恶意内容 fixtures 与浏览器验证 | 未关闭前按 §10.4.3 只显示类型与占位，不内联 HTML/SVG/脚本 | 第 7 条 |
| `OQ-AR-07` | 恢复材料与 Wallet Action 返回：Action 是否返回可跨会话恢复的引用、原始交易或 TxID 未定，与 Identity `OQ-ID-01` 同一问题 | Wallet Adapter 与 Artifact 实施 | 固定版本 Action 的实际返回材料、刷新与换账户后的恢复样例 | `ResumeArtifactOperation` 只能按已得材料降级；未知相位可能长期保持；不得重建交易 | 第 9 条（旁及 Identity `OQ-ID-01`） |
| `OQ-AR-08` | 事件归属：`EV-ID-08 ArtifactBindingVerified` 与 `EV-AR-03 ArtifactBindingChanged` 指向同一关联事实，编号归属与发布方未统一 | 核心认知维护人与 Contracts | 事件归属裁决记录与 schema 版本；消费方按单一编号幂等 | 对外只发布 `EV-AR-03`；Identity 侧按同一 `origin` 与证据引用消费，不并行发布两份 | 无直接对应（跨分册编号统一） |
| `OQ-AR-09` | 存储与索引覆盖：编号观测、确认数、主链归属、Origin 流转与关联历史的保存位置、保留期、重建与覆盖范围未定；是否新增表与 DDL 由平台存储负责人裁决并手工执行 | metanet4j 与平台存储负责人 | 覆盖说明、重建演练、重组样例、DDL 评审记录 | 只保存可重建投影，不宣称覆盖全网；后端实现设计可给出提议草案，但不得写成已裁决或可直接执行，且必须挂 OQ 并可随裁决作废 | 第 8 条 |
| `OQ-AR-10` | 钱包能力：`listOutputs` 可用但尚未封装 `1sat` Ordinal 持仓；高层 `inscribe`、SIGMA/BAP 签名与 owner 花费签名未接入；创建与 Binding 的执行路径待核 | 前端（`OwnWord` Web）与 Wallet Adapter | 实际运行版本能力核对、最小调用样例与 fixtures | 创建/Binding 入口按能力门禁；不得据参考库推断运行时可用；不得从前端自行构造 ord 脚本绕过钱包 | 第 5 条（并与第 6 条交叉） |
| `OQ-AR-11` | 事件 schema 与版本策略：`EV-AR-*` 与 `DEV-AR-*` 的载荷最小集、版本与兼容策略未定义 | Contracts | 事件 schema、版本与消费方兼容样例 | 消费方按 `txid`、`origin`、`operationId` 与 `observedAt` 幂等重放；事件不得作唯一事实源 | 无直接对应（契约层） |
| `OQ-AR-12` | 操作归属证据与 creator 判定：OwnWord Binding 已定义 BAP 签名覆盖 canonical 载荷；创建交易的 identityKey 封装、creator 如何由 `V-ID-06` 判定仍待真实交易向量 | Wallet Adapter、Identity 验证器与 Artifact 实施 | 真实交易向量经 [Identity §6.6](../identity/核心认知-Identity.md#66-全部链上业务数据的身份归属)归属判定 | creator 只按已有证据显示，缺失标未归属；不得自造其他私有字段 | 第 9 条 |
| `OQ-AR-13` | 转移重组处理：广播即生效，重组、未确认与替换交易暂不处理；`REORGED` 只预留 | Artifact 实施与 Chain Query | 重组回退、恢复上一条有效 transfer、重算 ownerBapId/outpoint/Current 的样例 | 本轮会短暂显示错误归属；不得把 `REORGED` 当当前状态 | 第 10 条 |
| `OQ-AR-14` | 转移发现范围：本轮只处理 `POST /artifact-transfers/sync` 上报，不做定时任务 | Artifact 实施与 Chain Query | 定时任务或外部转移对账样例 | 钱包直接转走不会自动发现 | 第 11 条 |
| `OQ-AR-15` | BAP Artifact 地址解析与可花费性：默认 signing address，Identity 可提供专用派生地址；不使用 rootAddress | Wallet Adapter、Identity 与 Artifact 实施 | 地址接口、签名/花费样例与轮换样例 | 无法花费则转移无法完成、接收方无法 BIND | 第 5 条 |

第 5 条由 `OQ-AR-03` 与 `OQ-AR-10` 共同承担，第 9 条由 `OQ-AR-07` 与 `OQ-AR-12` 共同承担。本文不新增核心编号；关闭后只更新本文、支撑域与 Contracts，不改写核心认知。

## 依据

### 核心认知与设计依据

- [核心认知 · Artifact](核心认知-Artifact.md) §6.1、§6.7、§7.6、§7.7、§7.12、§7.13、§8、§9.4、§10.4、§11、§12；[核心认知 · 共有](../核心认知-共有.md) §3、§4、§5.1、§5.1.1、§5.1.2、§5.3、§5.4、§5.5、§6.3、§9、§10.1、§10.5。
- [Identity 核心认知](../identity/核心认知-Identity.md) §6.4、§6.6、§9.2；[Identity 领域设计](../identity/领域设计-Identity-v0.1.0-20261126-150643.md) §五–§七、验收映射与待确认（状态、属性与 OQ 写法参照）；[Content 核心认知](../content/核心认知-Content.md)（实体与状态写法参照）。
- [支撑域领域设计](../supporting/领域设计-支撑域-20261118-141904.md) §4、§6.1、§6.2、§7、§8、§10：执行与提交状态、链状态归一化、Ordinal 查询与能力缺口。
- [Artifact 历史 PRD（原 v0.3.0 命名）](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md) §2、§4、§5、§6、§8：A01–A09、BDD 场景、生产依赖与模拟边界。
- [ADR-002 交易执行归属钱包](../../decisions/ADR-002-交易执行归属钱包-20261119-140000.md#决策)：执行、签名与私钥边界。
- [artifact.feature](../../contracts/acceptance/artifact.feature)、[Contracts 入口](../../contracts/README.md)：BDD 现状、API 形状与事件 schema 归属。
- [子域清单](../子域清单.md) §2–§5、[上下文映射](../上下文映射-20261117-175100.md)、[职责结构](../../职责结构.md)：`SD-03` 定位、上下文边界、协作方向与运行安排。

### 原型与实现基线

- 原型产品事实：`designs/own-word-prototype-pick`（`7e093a09`）的 [artifact-model.js](../../../../../designs/own-word-prototype-pick/artifact-model.js)、`artifact.jsx`、`artifact-components.jsx`、`artifact-compose.jsx`、`artifact-detail.jsx`、`artifact-find.jsx`、`artifact-operations.jsx`、`artifact-transfer.jsx`、`copy.js`，以及 `app.jsx` 的路由、导航与身份页摘要；原型为确定性模拟，不证明钱包、索引或主网能力。
- 四仓基线：设计取证时点为 2026-12-05，根 `5dd7ce60`、原型 `7e093a09`、前端 `58923283`、后端 `280ecfe5`，四仓均在 `dev`；当日最新 dev 仍无 Artifact 业务代码、无编号查询接口、无 Binding 公开协议、无普通转移身份签名封装。该基线只用于说明实现边界，不表示任何能力已可调用。

### 协议与来源

- [1Sat Ordinals 说明](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/README.md)与[术语](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/readme/terms.md)：单聪输出、Origin、Inscription ID 与 Inscription Number 的分配与 reorg 敏感性。
- [OrdFS](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/ordfs.md)：Origin、转移链 `seq`、MAP 合并与内容读取；[ord schema type](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/adding-metadata/ord-schema-type.md)：`ord` MAP 字段。
- [BAP 协议规范](../../../../../reference/bap-master/bap-master/PROTOCOL.md)：身份签名、密钥轮换与归属依据；[Yours Provider 文档](../../../../../reference/yours-wallet-main/yours-wallet-main/docs/provider-api.md)：钱包 Ordinal 能力边界。
- [1sat-sdk Ordinal Actions](../../../../../reference/1sat-sdk/packages/actions/src/ordinals/index.ts)、[Inscription Actions](../../../../../reference/1sat-sdk/packages/actions/src/inscriptions/index.ts)、[Sigma 签名实现](../../../../../reference/1sat-sdk/packages/actions/src/signing/sigma.ts)：`inscribe`、`listOrdinals`、`sendOrdinals`、`signWithBAP` 的实际能力与限制。
- [reference 说明](../../../../../reference/README.md)与[来源锁定清单](../../../../../reference/sources.lock.json)：参考版本、已知差异与核对范围；参考版本不等于生产已接入版本。
