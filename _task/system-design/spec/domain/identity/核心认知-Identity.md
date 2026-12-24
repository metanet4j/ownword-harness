# Ownword 核心认知 · Identity

> 拆分说明：本文件由原统一核心认知（已归档只读）按领域拆出，只保留 Identity 子域章节（原 §6.1、§6.4、§6.6、§7、§8、§9.2、§10.2、§11、§12）；章节编号沿用原文，后续在本文维护。跨领域通用部分见[共有核心认知](../核心认知-共有.md)。

## 6. 功能

### 6.1 MVP

#### Identity

| 编号 | 功能/用例 | 输入与可验证结果 |
| --- | --- | --- |
| F-ID-01 | ResolveMyIdentity | 连接后读取钱包 BapId/身份/资料与独立公共查询，分别得到钱包观测、公共结果和资料完整度；分流见第 9.2 节 |
| F-ID-02 | PublishIdentity | 经 Review 与钱包授权提交当前资料，提交后由后端跟踪并独立回读公共声明；不新增 OwnWord 初始化许可协议 |
| F-ID-03 | UpdateBapProfile | 校验并更新资料，新声明生效后更新公开投影；Setup 可组合首次身份与资料，实际交易逐笔跟踪 |
| F-ID-04 | RotateIdentityKey | 钱包执行轮换，验证稳定 BAP ID 与有效历史；OwnWord 不自行管理钱包密钥序号 |
| F-ID-05 | GetPublicIdentity | 按完整 BAP ID 查询公开 Identity/Profile/Proof 与来源覆盖；失败或缺证据明确为未知 |
| F-ID-06 | ManageIdentityAvailability | 平台按完整 BAP ID 停用或启用身份；不需要钱包签名，记录操作方、原因与时点；停用后拒绝该身份的新身份写操作并对外表达不可用，启用后恢复；不改变链上事实。本期只保留状态与记录入口，通过受控数据维护追加记录，不实现后台管理功能 |

`computeBapId` 只表示本地派生；钱包 basket 的 `resolveBapId` 不自动成为公共解析。Public Identity 展示、BAP ID 精确查找与复制消费 F-ID-05。F-ID-06 属平台维护能力，本期不提供用户端或后台管理界面；门禁与展示规则见第 9.2.5 节。身份销毁不是 F-ID 功能，只能由钱包用 root 密钥发起链上交易并经第 9.2.6 节验证。

后续 Identity 实现以 Yours Wallet 的 identity 实现为对齐基线（当前参考版本 5.1.1 / `@1sat/actions 0.0.235`）：钱包根密钥为助记词按 `m/0'/236'/0'/0/0` 派生的 `identityWif`；`identity-0`、`identity-1`、`identity-N` 是钱包根密钥的 BRC-100 兄弟派生密钥，不是链式派生；BAP ID 由 `identity-0` 地址计算，当前签名地址为 `identity-N`，首次发布声明 `identity-1`，轮换由钱包声明下一签名地址并保持 BAP ID 不变；BAP basket 的 `type:id`、`seq:` 标签和轮换语义按 Yours Wallet 实现核对。BAP 0.3.7 库本身不实现签名地址轮换，其 `currentPath`、`incrementPath()` 文档不作为实现依据。OwnWord 当前实现与 Yours Wallet 的差异见 [Identity 时序图](时序图-Identity-完整流程/README.md)，后续实现按 Yours Wallet 对齐。

### 6.4 全部链上交易的身份归属

- 所有 Ownword 发起或委托构造的链上交易均须经用户授权，由 Wallet 使用 `identityKey` 签名。范围包括 Identity 首次发布、Profile 更新、Key Rotation、Content 发布和 Revision、Follow/Unfollow、Friend 申请与接受、Artifact 创建和 Transfer，以及实际产生链上交易的 Binding 变更、支付及后续能力。一次操作拆成多笔交易时，每笔均适用，不得仅签第一笔或主业务交易。
- 身份签名与 UTXO 花费签名职责不同：前者证明操作归属 BAP ID，后者满足被花费输出的锁定条件。两者均须满足，不要求所有输入改用同一身份密钥花费，也不把付款账户推断为操作 Identity。
- 身份签名必须绑定本笔交易的业务内容和关键目标。Review 后改变内容、关联目标或转移目标，必须重新授权和签名；签名失败、缺失、归属不匹配或账户变化时，禁止继续广播，不得静默退回仅有花费签名的交易。链上记录还必须具备可验证的 identityKey 身份属性，并与签名归属一致，见第 6.6 节。
- 首次发布按 BAP 初始身份声明规则建立并验证签名归属；Key Rotation 使用当时有效的身份签名路径授权。历史交易依据签名发生时有效的 BAP 密钥历史验证，不能因当前密钥已轮换而判为无效。
- Proof 必须能追溯交易、操作 BAP ID、身份签名者、签名证据与验证结果；密码学签名有效只证明签名归属，不证明现实人物身份。外部历史交易可以只读展示，但未验证的归属不得显示为有效，也不能据此推导 Current Binding。
- AIP、Sigma 等封装应复用现有协议并经实际交易和验证器确认。SDK 选项名、钱包本地标签或 `signWithBAP: true` 不能单独作为满足本节的证据；封装能力不足由后续钱包适配与 metanet4j 实现补齐，本期原型明确使用签名样例。协议前缀、字段、签名封装与测试向量必须符合[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性)的互通性要求。

### 6.6 全部链上业务数据的身份归属

OwnWord 采纳、索引或展示的每一条链上业务记录——Identity 声明、Profile、Content 与 Revision、Relationship、Artifact 操作与 Binding，以及后续能力——都必须归属到唯一 BAP ID。归属不由谁付款、谁持有 UTXO、Artifact owner、creator 字段、数据库 owner 或自报 `bapId` 推断，而由该记录业务载荷上可验证的身份签名（AIP/BAP，遵循第 6.4 节）和签名发生时有效的身份密钥路径确定。

每条链上业务记录还必须具备可验证的 **identityKey 身份属性**，并与签名归属一致。合法形式只有两种：

1. **协议显式字段**：协议载荷按既有规范携带 BAP ID/identityKey 字段，例如 BitcoinSchema social 记录的 `bapID`、BAP 记录的 ID key；
2. **身份签名**：对该业务载荷的 identityKey 签名，以及由签名者按签名时有效路径唯一解析出的 BAP ID。

两种形式同时存在时必须指向同一个 BAP ID；不一致即为 `CONFLICT`，不得选择其中一个作为作者。协议未定义显式字段时，不得自造私有字段，只能使用身份签名形式；需要新增字段时，先按第 12.2、12.11 节验证协议编码与兼容性，并按[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性)走公开协议扩展，不得先落地私有字段。

- Identity 域提供唯一的归属判定能力与证据模型（V-ID-03、V-ID-06）；Content、Relationship、Artifact、Explorer、Reading 等上下文只能消费该结果，不得各自实现第二套验签、地址映射或“作者字段”推断。
- 每条归属结果必须可追溯到原交易、输出/签名位置、被签名载荷与关键目标、签名地址、签名时有效路径、验证器版本、网络/scope、来源与观测时点；投影可重建，证据不可由投影反推。
- 缺少 identityKey 身份属性、无法验证签名、签名覆盖不符、显式字段与签名归属不一致、历史不足或来源冲突时，结果为未归属/UNKNOWN/CONFLICT；该数据不得展示为任何身份的内容、关系或资产归属，也不得用请求或记录中的 `bapId` 字段替代。
- BAP ID 以身份记录中的 `identityKey`（与 `bapId` 同值）为唯一键确定；profile 的 `name`、显示名和请求自报的 `bapId` 都不能替代身份记录。
- 一个签名地址全局只映射到一个 BAP ID；同一地址对应多个 BAP ID 不属于合法数据，不设地址歧义分支。出现重复时按数据错误处理，不进入业务归属。
- 归属按签名发生时有效的密钥历史判定；Key Rotation 后的旧交易仍归属原 BAP ID。销毁或停用不改变历史数据已经成立的归属。
- 外部或第三方交易只有在完成归属验证后才能进入 OwnWord 业务投影；仅作原始链上事实展示时必须标注未归属，不能进入个人主页、身份时间线、关系人数或资产归属。
- 一次操作拆成多笔交易时，每笔独立归属；不能只验主业务交易，也不能用一笔的归属覆盖其他子交易。

## 7. 实体与属性

以下 Identity 相关实体和派生模型使用稳定编号。编号用于跨文档引用，不代表必须新建同名 Java/TypeScript 类、数据表或 HTTP DTO。

| 编号 | 模型/类别 | 归属、存储与事实源 | 定义 |
| --- | --- | --- | --- |
| E-WAL-01 | WalletConnection / 会话 | Wallet 管理，应用只保留会话引用与能力 | §7.1 |
| E-ID-01 | BapIdentity / 产品实体 | 钱包管理本人身份；链上声明提供公开证据；OwnWord 保存可重建视图 | §7.2 |
| E-ID-02 | BapProfile / 当前资料投影 | 由有效 ALIAS/图片等声明派生，原交易保存版本依据 | §7.3 |
| V-ID-01 | BapId / 不可变值对象 | 引用 E-ID-01 的公开主标识，不产生另一份身份 | §2.1、§7.2 |
| V-ID-02 | IdentityKeyHistory / 证据视图 | 钱包持有密钥；公开核验端保存可验证历史引用 | §7.10 |
| V-ID-03 | IdentitySignatureProof / 证据值对象 | 原交易及独立验证器；由 BlockchainTransaction 引用 | §7.9、§7.10 |
| Q-ID-01 | IdentityResolution / 公共查询结果 | 公共来源与核验结果；应用缓存保留来源和时点 | §7.10、§9.2 |
| Q-ID-02 | WalletIdentityState / 钱包查询结果 | 当前 Wallet 提供；应用不复制其权限或身份写模型 | §7.10、§9.2 |
| V-ID-04 | ProfileCompleteness / 派生值 | 从已读取 Profile 与必填规则计算，不单独存为身份生命周期 | §9.2 |
| V-ID-06 | IdentityAttribution / 归属证据 | 由原交易、签名与签名时密钥历史派生；Identity 提供，其他上下文只消费 | §6.6、§7.10 |

属性中的“必填”针对资料充分的完整模型；公开或钱包读取不完整时使用查询结果表达缺失，不能补造路径、TxID 或时点。未在现有依据中规定的协议长度/编码不自行发明，适配器按实际协议校验完整原值。

### 7.2 `BapIdentity`

E-ID-01 是身份稳定标识、已验证声明与历史约束的产品实体。钱包管理签名路径；OwnWord 只使用其允许返回的公开引用或可验证路径，公共 API 不要求暴露钱包派生秘密。完整钱包身份与公开读模型不必具有相同字段集合。

| 编号 | 属性/类型 | 必填与默认 | 唯一性、可变性与格式/来源 |
| --- | --- | --- | --- |
| ID-A01 | `bapId: string`（V-ID-01） | 必填，无默认 | 唯一、稳定、不可编辑；保留完整协议原值，不截断或补齐 |
| ID-A05 | `type: PERSON \| ORGANIZATION` | 必填，无默认 | 身份声明类型；与 Profile.type 的变更一致性待 §12.7 确认，不默认同步或声明永久不可变 |
| ID-A06 | `status: IdentityStatus` | 完整业务视图必填，不默认 ACTIVE | 只读派生，取值与转换见 §9.2；不是公共查询或钱包原始枚举 |
| ID-A07 | `publishTxid?: string` | 发布证据建立前可缺，建立后必填 | 对应初始声明的实际完整 TxID，记录不可变；重组/冲突改变当前证明有效性，不覆盖原字节 |
| ID-A08 | `createdAt: datetime` | 完整模型必填，无默认 | 身份记录来源中的创建时点，不可变且保留来源；不能把 HTTP 到达时间伪装成链上时间 |
| ID-A09 | `availability: ENABLED \| DISABLED` | 无停用记录时为 `ENABLED`；读取失败时表达未知，不默认启用 | 只由平台停用/启用记录派生，不代表链上状态，不进入 `IdentityStatus` 或 `IdentityResolution`；取值与门禁见第 9.2.5 节 |
| ID-A10 | `destroyedTxid?: string` | 仅在已验证销毁事实后存在 | 销毁 ID 交易的完整 TxID，不可变；无验证证据时不得填写、猜测或以本地停用记录替代 |

钱包签名路径（`rootPath/currentPath/previousPath`）属于 Identity 的签名归属证据，字段结构由 Identity 领域设计维护；Wallet 返回值作为输入。本文只保留 Rotation 不改变 BapId、历史签名按签名时有效路径验证的约束（§6.4、§10.2 ID-04）。原 ID-A02~A04 已迁出，编号保留不复用。

E-ID-01 不持有可变的 Current Binding；Identity 只读 E-ID-02 和 Artifact 的有效关联摘要。

### 7.3 `BapProfile`

E-ID-02 是同一 BAP ID 的当前有效展示资料，可由链上声明重建；每次有效更新保留新交易和历史，不能用本地编辑直接覆盖公开事实。

| 编号 | 属性/类型 | 必填与默认 | 唯一性、可变性及长度/来源 |
| --- | --- | --- | --- |
| PR-A01 | `bapId: string` | 必填，无默认 | 当前投影按 BAP ID 唯一定位，不可修改 |
| PR-A02 | `name: string` | 必填，无默认 | 可修改，最多 100 字符 |
| PR-A03 | `image?: URI` | 可缺，无默认 | 可修改，最多 2048 字符；保留 URI/链上内容引用及对应证据 |
| PR-A04 | `description?: string` | 可缺，无默认 | 可修改，最多 1000 字符 |
| PR-A05 | `type: Person \| Organization` | 必填，无默认 | 可修改的展示声明；与 ID-A05 的变更映射待 §12.7 明确 |
| PR-A06 | `updatedAt: datetime` | 完整已核实投影必填，无默认 | 随有效资料记录派生可信时点，不能用浏览器或 HTTP 到达时间补造；缺证据返回部分资料/未知时点 |

资料完整度按 PR-A02/PR-A05 等必填输入及类型/长度校验派生；updatedAt 是证据元数据，不要求用户输入。首次资料、发布身份、上传图片可以由钱包按其 Action 组合或拆成多笔，不能因单步取消删除已提交子交易。

### 7.10 Identity 证明与查询模型

本节是逻辑属性与证据要求，不是新增 API Schema；属性编号标识语义，不要求当前接口采用同名字段。`?` 表示可缺，缺失不默认空数组、false 或已验证；时间保留来源与原始精度，历史顺序按有效链序核验。所有证明保留原交易或可靠来源引用，派生结果可重放，不用空串/零值伪造已核实事实。

| 模型 | 属性编号与逻辑内容 | 约束与来源 |
| --- | --- | --- |
| V-ID-02 IdentityKeyHistory | KH-A01 `bapId: string`；KH-A02 `records?: 证据引用[]`（有效路径及声明/轮换/销毁）；KH-A03 `context: object`（网络、链序与覆盖）；KH-A04 `observation: object`（来源、`observedAt?: datetime`） | BapId 必填稳定，用于定位同一身份历史；已知上下文必填，路径证据随读取提供，不默认历史完整。保留旧/新授权链，重组后重放，不由 OwnWord 管理钱包密钥 |
| V-ID-03 IdentitySignatureProof | SP-A01 `txid/operationBapId: string`；SP-A02 `signature?: object`（签名者、材料及链上位置）；SP-A03 `signedCoverage?: object`（载荷/关键目标）；SP-A04 `verification: object`（历史归属、验证结果及来源） | 已知交易和操作身份按完整原值记录；待验证材料可缺，验证结果不默认有效。建立有效归属时所有证据必须充分，按 TxID/签名位置定位；具体封装待 §12.2/§12.8 |
| Q-ID-01 IdentityResolution | IR-A01 `bapId: string`；IR-A02 `result: enum`（§9.2）、`reason?: string`；IR-A03 `observation: object`（网络/scope、来源、覆盖、时点）；IR-A04 `identity/profile/proof?: 引用` | 查询键和上下文必填，结果初始 UNKNOWN；不等同于身份实体。冲突以原因和证据表达，不能静默选择来源；缓存保留上次已核实观测 |
| Q-ID-02 WalletIdentityState | WI-A01 `context: object`（钱包/账户/scope 引用）；WI-A02 `bapId?: string / publication?: object`；WI-A03 `profile?: object`；WI-A04 `capabilityObservation?: object`（Action 能力、权限结果及来源） | 当前上下文必填，其余只保存钱包实际返回的字段与引用，未知时不制造默认状态/权限；不作为公共不存在证明，不单独维护身份写模型 |
| V-ID-05 IdentityDestructionProof | DP-A01 `bapId: string`；DP-A02 `destroyTxid: string`；DP-A03 `rootAddress: string`；DP-A04 `signedCoverage?: object`；DP-A05 `verification: object`（root 签名结果、销毁与轮换/重组的链序裁决、来源与 `observedAt`） | 销毁交易必须是 `ID <bapId> 0` 且由首次 ID 交易的 root 地址签名；证据可重放，不能只凭索引器字段、`REVOKE` 交易或本地记录 |
| V-ID-06 IdentityAttribution | AT-A01 `dataRef: object`（network/scope/txid/vout/protocol）；AT-A02 `result: ATTRIBUTED \| UNATTRIBUTED \| UNKNOWN \| CONFLICT`；AT-A03 `bapId?: string`；AT-A04 `signer?: string`；AT-A05 `signedCoverage?: object`；AT-A06 `verification: object`（签名结果、签名时有效路径、链序、验证器版本、来源与 `observedAt`）；AT-A07 `identityAttribute: object`（形式 `EXPLICIT_FIELD \| SIGNATURE`、字段引用或签名引用、解析出的 BapId） | 每条链上业务数据最多一个归属结论；`ATTRIBUTED` 必须有 identityKey 身份属性、V-ID-03 证明与签名时路径；显式字段与签名不一致时为 CONFLICT；不能归属时留空并给原因 |

V-ID-02 依赖实际交易的有效链序。首次声明按初始身份规则核验；旧交易按当时有效路径验证，不能仅查询当前地址。历史缺口、同块顺序不明、冲突或 reorg 时保留未决归属，不能将格式正确或密码学验签成功升级为有效 BAP 归属。

公共身份查询同时返回第 9.2.5 节的 `IdentityAvailability`；停用时不得用本表的 `NOT_PUBLISHED` 或 `UNKNOWN` 代替“不可用”，也不得删除已核实证据。销毁证明按 V-ID-05 单独保留；未通过验证时保持 `ACTIVE` 或 `UNKNOWN`，不得因索引器缺少销毁支持、字段缺失或 `REVOKE` 交易而断言已销毁。

### 7.11 Identity 相关集成事件

事件分领域事件与集成事件。本文只定义跨上下文集成事件 EV-ID-04~10；EV-ID-01~03 由 Identity 领域设计定义并在 Identity 领域入口登记，不在本文展开。

事件携带网络/scope、来源、观测时点及实际交易/Proof；交易尚未产生时不制造 TxID。消费方按原事件和交易引用幂等重放。

| 编号 | 集成事件 | 触发与可信度 |
| --- | --- | --- |
| EV-ID-04 | BroadcastResultObserved | 获得可追溯提交回执；仍需按链证据核实 |
| EV-ID-05 | IdentityPublicationVerified | 初始声明、身份签名归属及公共 BAP 事实充分，附网络和 Proof |
| EV-ID-06 | ProfileUpdateVerified | 有效资料更新已核实，附交易与版本，不改变 BAP ID |
| EV-ID-07 | IdentityKeyRotatedVerified | 轮换授权、稳定 BAP ID 和历史路径已核实，保留旧/新路径引用 |
| EV-ID-08 | ArtifactBindingVerified | Artifact 上下文发出的有效关联事实；须先关闭 §12.4 的公开验证契约，Identity 仅消费 |
| EV-ID-09 | IdentityAvailabilityChanged | 平台停用或启用生效，附 BAP ID、network/scope、变更后状态、记录引用与生效时点；不证明链上状态变化，消费方按记录幂等应用 |
| EV-ID-10 | IdentityDestructionVerified | root 签名的销毁交易、链序与观测均已核实，附 V-ID-05；不证明内容被删除或停用生效，消费方按交易引用幂等应用 |

## 8. 关系

| 编号 | 主体 | 关系 | 客体 | 基数及唯一定位 |
| --- | --- | --- | --- | --- |
| REL-02 | BAP Identity | has current profile | BAP Profile | 1 : 0..1；当前投影按 BAP ID 定位，历史保留原声明 |
| REL-ID-01 | BAP Identity | has verifiable history | IdentityKeyHistory | 1 : 0..1 当前历史视图，含 0..N 原始声明/轮换记录；按 BAP ID 与有效链序核验 |
| REL-ID-02 | BlockchainTransaction | carries | IdentitySignatureProof | 外部交易可缺；OwnWord 交易的有效归属必须满足 §6.4，按实际 TxID 与签名链上位置定位 |
| REL-ID-03 | IdentityResolution | observes | BAP Identity / BAP Profile | 同一身份可有多次来源观测；查询结果不拥有或修改钱包身份，网络/scope 不混用 |

## 9. 状态

### 9.2 Identity

生命周期、钱包观测、公共查询、资料完整度和操作结果分别表达，禁止合并为一个 published 布尔值。钱包内部发布/权限/轮换状态由 Wallet 管理；OwnWord 的阶段只用于业务表达，不重建钱包状态机。

#### 9.2.1 业务生命周期

IdentityStatus 保留 `NOT_PUBLISHED / PUBLISHING / ACTIVE / ROTATING / DESTROYED`。`DESTROYED` 只由已验证 BAP 销毁交易派生，是终态；BAP `REVOKE` 关键字只撤销 attestation，不属于身份生命周期。初始化阶段须有钱包明确记录；不知道钱包状态时不能默认 NOT_PUBLISHED。PUBLISHING/ROTATING 由持有当前操作的一方派生并展示；公共投影只依据已核实公共事实判定 ACTIVE 与投影，不凭未同步操作推断。进入 ACTIVE 需要相应已核实事实。平台停用或启用属于第 9.2.5 节的本地可用性，不进入本生命周期。

```plantuml
@startuml
[*] --> NOT_PUBLISHED : 钱包明确初始状态
[*] --> ACTIVE : 已有有效公开身份事实
NOT_PUBLISHED --> PUBLISHING : Review与钱包授权通过
PUBLISHING --> ACTIVE : 初始声明与公开身份核实
PUBLISHING --> NOT_PUBLISHED : 明确拒绝且未提交
PUBLISHING --> PUBLISHING : 后端未完成，继续处理中
ACTIVE --> ROTATING : 钱包授权轮换
ROTATING --> ACTIVE : 轮换事实核实，BAP ID不变
ROTATING --> ACTIVE : 明确取消且未提交，保留原有效身份
ROTATING --> ROTATING : 后端未完成，继续处理中
ACTIVE --> DESTROYED : 已验证 root 签名销毁交易
ROTATING --> DESTROYED : 已验证销毁覆盖未决轮换
@enduml
```

查询失败或冲突不创建新身份，也不擦除此前证据。当前可信度由公共查询结果表达；重组/覆盖变化后必须重查，不能仅用缓存 ACTIVE 宣称当前公开证明有效。资料更新不改变 BAP ID 或创建第二个生命周期。

#### 9.2.2 公共身份查询

| 结果 | 成立条件 | 不能推断 |
| --- | --- | --- |
| PUBLISHED | 有效初始声明、身份归属及公共来源充分 | Profile 完整、当前 Wallet 有权操作、所有子交易均完成 |
| DESTROYED | 已验证 root 签名的销毁交易、链序与覆盖充分 | 内容被删除、平台已停用、身份可再用或可重新启用 |
| NOT_PUBLISHED | 已核实网络/scope 且历史覆盖足以排除有效身份声明 | 钱包无记录、404、超时或空缓存本身不能满足此条件 |
| UNKNOWN | 初始值，或来源失败、缺覆盖/Proof、scope 不符、链序或来源冲突 | 身份不存在、未广播、未发布或已销毁 |

```plantuml
@startuml
[*] --> UNKNOWN
UNKNOWN --> PUBLISHED : 有效公共身份证据
UNKNOWN --> NOT_PUBLISHED : 历史覆盖充分且无有效声明
NOT_PUBLISHED --> PUBLISHED : 新有效声明被核实
NOT_PUBLISHED --> UNKNOWN : 覆盖过期、新提交或来源失败
PUBLISHED --> UNKNOWN : 证明待重验、reorg或来源冲突
PUBLISHED --> DESTROYED : 已验证root签名销毁交易
DESTROYED --> PUBLISHED : reorg 撤销销毁证明且原身份仍有效
DESTROYED --> UNKNOWN : 销毁证明冲突或待重验
UNKNOWN --> UNKNOWN : 保留缺口、错误或CONFLICT原因
@enduml
```

UNKNOWN 是 Q-ID-01 的结果，不加入身份业务生命周期。CONFLICT 保存在公共查询的原因及各来源证据中；历史路径验证接口可以返回 UNKNOWN/CONFLICT，但不能据此发明第四个公共发布生命周期。钱包计算 BapId 或读取 basket 不能替代公共证据；公共结果也不反写钱包发布开关。`DESTROYED` 是公共查询结果，与本地停用分别表达；两者同时存在时以 `DESTROYED` 为展示结论，停用记录仍保留为历史，但不再恢复功能。链重组或证据修订可使投影退出 `DESTROYED`，此时回到 `PUBLISHED`/`UNKNOWN` 并保留原证据与修订原因；这不等于提供本地“恢复”入口。

#### 9.2.3 资料完整度

ProfileCompleteness 为 `COMPLETE / INCOMPLETE / UNKNOWN`。用户可填写字段按 §7.3 校验：已读且必填/格式满足为 COMPLETE，已确认缺必填或不合约束为 INCOMPLETE，读取失败或不足以判定为 UNKNOWN。Proof 时点等缺失另行保留，不要求用户填写链上元数据；公共身份可以 PUBLISHED 而资料 INCOMPLETE。

```plantuml
@startuml
[*] --> UNKNOWN
UNKNOWN --> COMPLETE : 资料已读且输入约束满足
UNKNOWN --> INCOMPLETE : 已确认缺字段或格式不符
INCOMPLETE --> COMPLETE : 有效更新资料满足约束
COMPLETE --> INCOMPLETE : 新有效资料不满足约束
COMPLETE --> UNKNOWN : 当前资料读取无法核实
INCOMPLETE --> UNKNOWN : 当前资料读取无法核实
@enduml
```

#### 9.2.4 本人操作与结果边界

操作分流、提交与账户切换的用例编排由 Identity 上下文设计维护，本文保留产品约束：

- Review 只展示当前输入，确认后直接提交当前值；前端不保存 Review 快照、操作日志或恢复材料，不比较 profile txid，也不显示 Review 失效。
- 钱包拒绝且确认未提交时才可表达已取消；错误文本、网络超时或丢回执不能证明未提交。
- 提交失败展示钱包或后端返回的真实错误，由用户重新发起；系统不自动创建另一笔交易，也不做本地恢复。
- 状态由后端统一维护，前端只保留当前表单与当前解析结果，不复制业务状态机。
- 会话/网络/scope 切换清空未提交的当前输入和旧授权；重新进入时先解析钱包是否已有身份，有则更新、无则创建，避免重复创建。已提交子交易保留原身份归属，不因后续取消回滚。

#### 9.2.5 身份可用性

`IdentityAvailability` 回答“这个身份还能不能在 OwnWord 内使用身份相关功能”，与链上是否发布、公共查询证据是否充分、是否已销毁分别是独立维度。它由平台维护停用或启用产生，不需要钱包签名，不写链上交易，不改变 BAP ID、`IdentityStatus` 或 `IdentityResolution`；其他客户端与协议层不受影响。本期只保留状态与记录入口，通过受控数据维护追加记录生效，不实现后台管理功能、运营登录或 HTTP 管理接口。

| 取值 | 成立条件 | 不能推断 |
| --- | --- | --- |
| `ENABLED` | 不存在生效中的停用记录 | 链上已发布、钱包仍有权限、资料完整 |
| `DISABLED` | 最新可用性记录为停用且已生效 | 链上声明被撤销、身份不存在、密钥失效 |
| 未知 | 可用性记录读取失败或来源冲突 | 未停用；也不能证明已停用 |

无记录视为 `ENABLED`，但读取失败不得按无记录处理。平台每次停用或启用都必须留下不可变记录，至少含 BAP ID、network/scope、变更后状态、操作方、原因、生效时点与记录引用；记录只追加、不覆盖，公开响应不回传原因原文与操作方标识。停用与启用只改变可用性：不得创建身份事实、公开投影或数字 ID 关联；本系统尚无身份证据的 BAP ID 也可记录停用，但不因此产生任何身份结论。数据维护也必须经同一领域校验（只追加、必填原因与操作方、已销毁拒绝），不得直接改写投影或覆盖历史记录。

停用不是销毁：销毁是协议事实（第 9.2.6 节），不能由可用性记录产生；已 `DESTROYED` 的身份不再受可用性约束，也不得据停用记录恢复功能。

```plantuml
@startuml
[*] --> ENABLED : 无生效停用记录
ENABLED --> DISABLED : 平台维护停用，记录原因与时点
DISABLED --> ENABLED : 平台维护启用并记录
DISABLED --> DISABLED : 重复停用，追加记录且幂等
ENABLED --> ENABLED : 重复启用，幂等
@enduml
```

停用生效后，仅限 OwnWord：

| 范围 | 表现 | 不能推断 |
| --- | --- | --- |
| 本人身份写操作（F-ID-02/03/04，及以该身份发起的 Content、Relationship、Binding 写操作） | 拒绝，不进入 Review、钱包授权或新同步 | 身份未发布、钱包无权、密钥失效 |
| 新原交易同步 | 拒绝新的 TxID；已存在业务数据按 TxID 幂等，不产生新投影 | 已广播交易不存在 |
| 公开身份查询、主页、内容流、关系列表 | 表达“不可用”与生效时点，不返回可展示的 Profile、内容或关系结论 | 内容、关系或身份被删除 |
| Explorer 按 BAP ID 查找 | 返回“不可用”，不是未找到 | 该 BAP ID 不存在 |
| 按 Inscription Number 查找 | Artifact 事实照常解析，其当前关联身份表达“不可用” | 资产失效或身份转移 |
| 已销毁身份 | 以销毁结论展示；停用/启用记录只作历史，不恢复功能 | 销毁可被启用撤销或停用等同销毁 |
| 已存交易、Proof 与审计 | 保留可查询的证据，不删除、不改写 | 停用是链上撤销 |

跨维度规则：

- 停用优先于展示和功能准入；销毁优先于停用；不能用缓存中的 `PUBLISHED`、`ENABLED` 或 `ACTIVE` 绕过任一状态。
- 停用期间不产生新的公开可见结论；启用后同一 BAP ID 的链上事实按原证据恢复，停用前已广播但未同步的交易可由后端按原 TxID 补同步；这不是前端恢复入口。
- 可用性读取失败时，写操作拒绝并提示可重试，公开读取表达“可用性未知”，不显示为已启用或已停用。
- 停用与启用是平台维护权限，本期通过受控数据维护生效；维护权限与凭据由部署方管理，不得进入用户端或浏览器，用户端也不得用本地存储伪造状态。
- 已 `DESTROYED` 的身份不再接受停用或启用变更；已有记录保留但不改变终态，也不得把停用记录当作销毁证据。
- 停用不是安全控制或密钥保护手段：身份控制权仍在钱包，停用不能阻止该身份在其他客户端、其他服务或协议层继续使用链上身份。
- 网络与 scope 严格隔离；同一 BAP ID 在另一网络或 scope 的事实不因本处停用而改变。

#### 9.2.6 身份销毁

BAP 协议允许用 root 密钥销毁身份：在 `ID` 记录中把地址设为 `0`，并由首次 ID 交易的 root 地址签名（见 [BAP PROTOCOL 的身份创建与销毁示例](../../../../../reference/bap-master/bap-master/PROTOCOL.md)）。它是链上事实，不是 OwnWord 本地状态，也不等同于 BAP 的 `REVOKE` 交易——后者只撤销 attestation，不销毁身份。

| 维度 | `DESTROYED`（销毁） | `DISABLED`（停用） |
| --- | --- | --- |
| 事实来源 | 链上 root 签名销毁交易 | 平台本地记录 |
| 生效范围 | 所有客户端与协议读取者 | 仅 OwnWord |
| 可逆性 | 业务终态；链上投影可因 reorg 修订 | 可启用恢复 |
| 需要私钥 | 是，首次 ID 交易的 root 密钥 | 否 |
| 证据 | V-ID-05、链序与覆盖 | IdentityAvailabilityRecord 与操作方审计 |

判定门槛：必须同时具备完整销毁交易、root 地址与首次 ID 交易的归属一致、签名有效、销毁与轮换/重组的链序可裁决，以及网络/scope 覆盖充分。任一不足时保持 `ACTIVE` 或 `UNKNOWN`，不得据索引器缺少该字段、地址 `0` 解析失败、`REVOKE` 交易或本地停用记录断言销毁。

销毁生效后的边界：

| 范围 | 表现 | 不能推断 |
| --- | --- | --- |
| 本人操作与同步 | 拒绝发布、资料更新、轮换及以该身份发起的新操作；不删除已存证据 | 交易未广播或原始证据无效 |
| 公开身份查询 | 返回 `DESTROYED` 与 V-ID-05、链序和观测；不显示为未找到、未发布或停用 | 内容被删除 |
| 公开主页、内容、关系 | 保留历史内容与关系事实可追溯，作者/端点标记已销毁；不新增内容或关系 | 历史内容失效或被撤销 |
| Explorer 按 BAP ID | 返回已销毁及证据，不返回普通主页 | 身份不存在 |
| 按 Inscription Number | Artifact 仍可解析；当前关联身份显示已销毁 | 资产失效 |
| Artifact Binding | 关联身份已销毁时由 Artifact 按 §12.4 的公开验证契约复核，不得继续作为有效当前归属 | Identity 已删除或资产已转移 |
| Proof、交易与审计 | 保留全部历史证据，不删除、不改写 | 链上历史被清除 |
| 平台停用/启用 | 记录可保留为历史，但不改变销毁结论 | 可用性可覆盖销毁 |

销毁在业务上是终态：身份不再接受发布、资料、轮换或新关系写入，也不提供本地启用或“恢复身份”入口；这不同于链上投影不可修订——reorg 或证据修订仍可使投影退出 `DESTROYED`。OwnWord 不发起销毁（需要 root 密钥，且平台不持有私钥），平台数据维护也不能伪造；销毁不删除已发布内容或其他上下文的历史事实。销毁后是否可能被后续有效协议事实覆盖属第 12.10 节待确认；关闭前按终态处理。

## 10. 界限

### 10.2 Identity

以下标识用于责任与验收映射，规则本体由所引章节定义；不在下游重新维护同名规则表。

| 规则标识 | 权威定义 |
| --- | --- |
| ID-01 | BAP ID 稳定及 Rotation 不变性：§7.2 ID-A01、§2.1 Key Rotation |
| ID-02 | 本地派生与公共发布证据：§6.1 F-ID-01、§9.2.2 |
| ID-03 | Profile 的有效更新与版本：§7.3 |
| ID-04 | 签名发生时的有效密钥历史：§6.4、§7.10 V-ID-02 |
| ID-05 | 每笔交易的身份签名与覆盖：§6.4、§7.10 V-ID-03 |
| ID-06 | Creator/Signer/Owner/Binding 不互推：§4、§7.7 |
| ID-07 | Current Binding 双向唯一与归属：§7.7、§8 REL-07/08 |
| ID-08 | 编号的分配及重组：§7.6、§9.4 |
| ID-09 | 查询未知与不存在的区别：§9.2.2 |
| ID-10 | 账户切换、旧授权和原交易归属：§9.2.4、§10.1 |
| ID-11 | 钱包执行资格、提交结果与公共观测：§5.4、§9.2.4 |
| ID-12 | Identity/Profile 类型声明与待确认变更策略：§7.2/§7.3、§12.7 |
| ID-13 | OwnWord 本地身份可用性、停用门禁与审计：§7.2 ID-A09、§9.2.5、§10.6 |
| ID-14 | 身份销毁证明、终态与停用区分：§7.2 ID-A10、§7.10 V-ID-05、§9.2.6 |
| ID-15 | 全部链上业务数据的 identityKey 身份属性、归属与唯一性：§4 不变量 20/21、§6.6、§7.10 V-ID-06 |

可修改 Profile、Rotate Key；后续可 Attest。身份销毁由 BAP 协议交易证明（§9.2.6），BAP `REVOKE` 仅撤销 attestation；平台停用/启用属于第 9.2.5 节的本地可用性，既不是销毁也不是协议级撤销。Artifact 不成为 Identity 可发现性的必要条件（§4）。

## 11. 可验证验收

| 编号 | 验收项 |
| --- | --- |
| 16 | 每类链上操作及其拆分交易均有可归属到操作 BAP ID 的 identityKey 签名；仅有花费签名、归属不匹配或修改签名覆盖内容时均不能通过发布前校验。 |
| 17 | 首次 Identity 发布可以按初始声明验证，Key Rotation 后旧交易仍按原签名时的密钥历史验证；切换账户不会以新身份继续旧授权。 |
| 21 | 身份被停用后，其身份写操作与新增同步被拒绝，公开主页、内容、关系与 BAP ID 查找显示“不可用”及生效时点，不显示为未找到、未发布或空列表；启用后同一 BAP ID 与已发布事实恢复，原有交易证据未丢失。 |
| 22 | 停用不改变 BAP ID、`IdentityStatus`、链上内容和其他客户端可见性；停用与启用均留下含操作方、原因与时点的不可变记录，后续记录不得覆盖历史。 |
| 23 | 已验证销毁交易后，身份状态为 `DESTROYED`：公开读取显示已销毁及其证据，不显示为未找到、未发布或停用；不再接受发布、资料更新、轮换或新关系写入，历史内容、交易与 Proof 仍可追溯。 |
| 24 | 只有平台停用记录、索引缺少销毁支持、404 或钱包拒绝时，不得显示或断言身份已销毁；停用与销毁在数据、文案和门禁上分别表达，启用不能撤销销毁。 |
| 25 | 每条进入业务投影的链上数据都具备 identityKey 身份属性（显式字段或身份签名），且能追溯到原交易、签名位置、签名时有效路径和唯一 BAP ID；缺失、字段与签名不一致或覆盖不符时显示未归属/冲突，不显示作者或关系归属。 |
| 26 | 付款地址、UTXO 花费者、Artifact owner、creator、Binding 或投影中的 `currentAddress` 都不能单独产生身份归属；历史数据在 Rotation 后仍按签名时密钥归属，销毁或停用不改写已成立的归属。 |

## 12. 待确认

> 编号与原文一致；引言见[共有核心认知 §12](../核心认知-共有.md#12-待确认)。

| 编号 | 待确认事项 |
| --- | --- |
| 7 | **Identity/Profile 类型一致性**：由 Identity 产品、Protocol 与 Wallet Adapter 负责人确认 ID-A05 与 PR-A05 的映射、变更授权及组织身份支持，以真实声明、Java/TS Mapper 样例关闭。当前钱包资料写入固定 Person，BAP ID 声明构造未见独立 PERSON/ORGANIZATION 字段；不能把 Profile 修改当作 Identity 声明已变更，也不能推断类型永久不可改。 |
| 8 | **公共 Identity 与历史验签覆盖**：由 Identity/Indexer/验证器实施任务确定 NOT_PUBLISHED 所需历史覆盖及可信来源、Rotation 生效链序、同块顺序、未确认交易和 reorg 的核验规则，以原始交易向量及不同到达顺序验证。未关闭时沿 §9.2 保持 UNKNOWN/冲突原因，不新增 OwnWord 初始化许可协议。 |
| 9 | **平台维护入口与审计**：本期不实现后台管理功能，停用/启用通过受控数据维护追加记录生效。维护操作方标识、数据访问权限、变更审批、记录校验、审计访问以及未来管理端的鉴权方案均未确定；由平台工程负责人与安全负责人确认，以数据维护操作规程、权限矩阵与审计样例关闭。维护凭据不得进入用户端或浏览器，也不得用停用替代协议层销毁。 |
| 10 | **身份销毁证明与终态**：BAP 协议规定了 root 签名的 `ID ... 0` 销毁交易，但本地参考实现未提供对应能力——`bsv-bap` 0.3.4 源码无销毁实现，1sat-stack 的 BAP lookup 按地址解析 `0` 失败并忽略该记录，Yours Wallet 与 `@1sat/actions` 也没有销毁 Action。销毁交易解析、root 归属与签名校验、与轮换/重组的链序及同块顺序、reorg、销毁是否可被后续事实覆盖，以及公共索引支持均未核实。由 BAP 验证器与 Indexer 实施任务以真实交易向量和重组样例关闭；关闭前保持 `ACTIVE`/`UNKNOWN`，不显示已销毁，不新增 OwnWord 销毁协议或伪造记录。 |
| 11 | **全链业务数据归属的协议覆盖与历史证明**：现有服务实现已有 AIP 验签、BAP ID 派生、ID/ALIAS 与 Post/Avatar 的部分归属实现，以及按 ID 输出回溯 root/轮换地址的作者解析；但尚未形成统一的归属能力。协议覆盖（BAP `ATTEST`/`REVOKE`/`DATA`、Follow/Friend、Artifact/Binding 等）、各协议是否携带 identityKey 显式字段、字段与签名不一致的判定、主网历史与 checkpoint 覆盖、第三方数据和非 AIP 协议的归属规则均未核实。由 Identity/验证器/Indexer 实施任务以各协议真实交易向量、轮换/重组和跨协议 fixtures 关闭；关闭前保持未归属或 UNKNOWN，不以 owner/creator/付款地址推断，也不得自造私有 identityKey 字段。 |
