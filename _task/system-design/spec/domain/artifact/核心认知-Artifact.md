# Ownword 核心认知 · Artifact

> 本文件是 Artifact 子域产品事实的唯一事实来源，只保留 Artifact 子域章节（原统一核心认知的 §6.1、§7.6、§7.7、§8、§9.4、§10.4、§11、§12），原有章节与小节编号沿用原文，新增小节在本文接续编号。跨领域通用部分见[共有核心认知](../核心认知-共有.md)；身份、内容与链上查询规则分别见 [Identity](../identity/核心认知-Identity.md)、[Content](../content/核心认知-Content.md) 与[支撑域设计](../supporting/领域设计-支撑域-20261118-141904.md) §7。

> v1.0-refactor 范围（2026-12-17）：Artifact 写侧 sync 取消 201/202 与 operationId，成功统一 200；本文中写侧 202 条目以 [Contracts v0.2.0](../../contracts/artifact/Contracts-Artifact-v0.2.0-20261217.md) 为准。编号、观测、查找的 202 语义不变。

> 2026-12-17 归属修订：Artifact 归属按 `ownerBapId` 判断；CREATE 的创建者 BAP 为初始 owner，TRANSFER 后为最新 `toBapId`。地址只表达链上控制，不参与归属比较；BAP 地址轮换不改变归属。转移为 BAP → BAP；BIND 只做 Current 选择。接收地址使用 BAP Artifact 地址；所有在 OwnWord 中产生的链上交易必须带 BAP 身份签名。
> 2026-12-19 协议修订：Transfer 采用同一 OwnWord Artifact 私有协议族的 `OWB2|` canonical JSON，MAP 仅作非权威发现提示；第二个受限临时例外与互通边界见 [ADR-Artifact Transfer 协议族 v2](<../../decisions/ADR-Artifact Transfer协议族v2-20261219-111500.md>)。当前 `OWBAP1` 实现为待迁移代码，不作为新契约。

## 6. 功能

### 6.1 MVP

#### Identity Artifact

| 编号 | 功能/用例 | 输入与可验证结果 |
| --- | --- | --- |
| F-AR-01 | ArtifactInventory | 当前 BAP ID 与钱包会话 → 库存视图 `Q-AR-02`：区分 Current、其他钱包持有资产与关联历史，分别计数；空库存、加载中、读取失败分别表达，读取失败不显示为空库存；没有 Artifact 时 Identity、Content 与查找照常可用 |
| F-AR-02 | CreateArtifact | 内容来源（默认内容或单张 PNG/JPEG）、名称、当前 BAP ID → Review 当前值确认；经钱包逐笔授权，创建交易在铭文输出脚本尾部写入 SIGMA 身份签名（分隔符、`SIGMA`/`BSM`、签名地址、65 字节 compact 签名、vin）；SIGMA 验证通过且创建投影写入成功为 200 registered，素材缺失/不完整或签名、签名地址派生、vin 确定不成立为 422 `ARTIFACT_SIGNATURE_INVALID`；创建成功后资产可读取（Inscription ID、内容、creator），创建者 BAP 自动成为初始 ownerBapId，编号为空或待确认，不自动 BIND；取消或失败不产生 Artifact，前端展示钱包或后端错误，刷新后重新填写 |
| F-AR-03 | SetCurrentArtifact | 当前 ownerBapId 的 Artifact、当前 BAP ID → Review 展示当前值；前端只判 ownerBapId 与钱包控制权；Origin 可解析性、双向唯一等资格由后端在操作同步时判定，前端不预判；成功时新 Binding 为 `ACTIVE`、原 `ACTIVE` 转 `HISTORICAL`；BIND 只做 Current 选择，不改变 ownerBapId；失败或取消保留原 Current；重复设置当前资产不触发授权 |
| F-AR-04 | GetArtifactDetail | Inscription ID 或详情入口 → 详情视图 `Q-AR-03`：数字 ID 与编号状态、关联身份、内容、持有、Proof 与关联历史分层展示；没有有效关联时明确“当前没有关联身份”；creator、signer、owner 与关联身份分别标注 |
| F-AR-05 | ObserveInscriptionNumber | Inscription ID 或 Origin 与 network → 编号观测 `V-AR-01`：未入块为待确认，已确认未回填为解析中，达到稳定阈值前为已分配，达到阈值为稳定，检测到重组为重新核实中，来源不可用或查询失败为待核实；查询失败保留带时点的上次结果；不本地发号；状态判定见 §9.4.2 |
| F-AR-06 | TransferArtifact | 当前 owner BAP 的资产输出、接收方 BAP Identity、network → 解析接收方 BAP 的 Artifact 地址，提交前读取当前持有输出与所需 BEEF；Review 只展示当前输入；转移交易带 BAP 身份签名与 owner 花费签名，把 1-sat 输出锁到接收方 BAP Artifact 地址，并以 `OWB2|` canonical JSON 声明 `fromBapId/toBapId/origin/outpoint`；MAP 可选且不得与载荷冲突；广播后发送事件，后端实时校验并更新 ownerBapId；归属按 BAP 判断，不按地址；广播即生效，不显示“归属待确认” |
| F-AR-07 | RemoveOrReplaceBinding | 当前 BAP ID、失效关联及其原因 → Review 展示当前值并明确只改变关联；移除后 `ACTIVE` 转 `HISTORICAL` 并保留结束原因与时点；资产、Identity、关联历史与 Proof 不删除；身份页回到无 Current，或替换为其他已通过资格校验的资产 |
| F-AR-08 | FindArtifactByNumber | 数字 ID 查询输入 → 查找结果 `Q-AR-01`：去除首尾空格后接受 `0` 或非零开头的十进制数字串，并允许一个前置 `#`；负数、小数、科学计数法、分隔符与多个 `#` 判为输入无效并提示修正，前导零提示规范形式；全程按字符串处理，不转换为数值类型，以免超出安全整数范围时丢失精度；先按编号定位 Artifact，再核验 Origin 与当前 `ACTIVE` Binding，最后展示关联 BAP ID；分别返回找到且有关联、找到但无关联、编号待核实、确定未找到、输入无效与服务错误 |

F-AR-02、F-AR-03、F-AR-06、F-AR-07 及以 Artifact 为对象的 Binding 变更遵循[共有核心认知 §6.3](../核心认知-共有.md#63-统一高影响操作流)的 Review 流程；每笔实际产生链上交易的子操作都遵循 [Identity §6.4](../identity/核心认知-Identity.md#64-全部链上交易的身份归属)的身份签名要求，交易只由 Wallet 执行。F-AR-05 的读取部分与 F-AR-08 是只读能力；F-AR-05 可追加观测证据，但不改变资产、Binding 或所有权。二者依赖支撑域的编号查询缺口（SUP-10）与 Ordinal 查询（SUP-09）；编号与查找能力未补齐前不宣称可用。

创建按 1Sat `ord` metadata 约定写入 `app`、`type=ord`、`name` 等字段，身份归属由铭文输出脚本尾部的 SIGMA tape 承载；编码、哈希与 201/202/422 边界见 [Contracts §6.11](../../contracts/artifact/Contracts-Artifact-v0.1.0-20261205.md)，§12 第 9 条已据此关闭。选择钱包已持有的 Artifact 时，前端只确认 ownerBapId 与钱包控制权；Origin、双向唯一与其他资格由后端在同步时校验，前端不预判，可能先签名后收到 422。已有编号不降低控制权要求。

### 6.7 结果边界

创建成功、编号分配、编号稳定与设为 Current 是四个独立结果，各自产生反馈：创建成功不表示编号已分配或已关联；编号稳定不表示 ownership、身份签名或 Binding 有效；设为 Current 成功不表示编号已稳定。Artifact 的存在不以获得编号或关联为前提，没有 Artifact 时身份与内容能力不受影响。分步操作、取消与失败的处理边界见 §9.4.6。

### 6.8 Artifact 后续能力

```text
OpNS Name 与可记忆名称
Burn 与重铭刻编辑
市场、拍卖、价格、稀有度、合集与批量铸造
```

后续能力沿用[共有核心认知 §6.5](../核心认知-共有.md#65-后续能力)的协议与互通要求；以下项尚未纳入本版范围，采用前先按[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性)确认公开协议编码与语义，禁止自建私有 Schema、私有字段或私有 action。

## 7. 实体与属性

以下 Artifact 实体和派生模型使用稳定编号。编号用于跨文档引用，不代表必须新建同名类、数据表或 HTTP DTO。

| 编号 | 模型/类别 | 归属、存储与事实源 | 定义 |
| --- | --- | --- | --- |
| E-AR-01 | BapNFT / 产品实体 | 1Sat 输出与 Inscription 提供链上事实；OwnWord 保存可重建读投影 | §7.6 |
| E-AR-02 | IdentityNFTBinding / 关联记录 | 按 §7.14 OwnWord Binding 协议产生；OwnWord 索引可重建投影 | §7.7 |
| V-AR-01 | InscriptionNumberObservation / 观测证据 | Indexer 与公共索引；必须带来源、覆盖与时点 | §7.12 |
| V-AR-02 | BindingEligibility / 派生资格 | 从 Origin、ownership、编号状态与现有 Binding 派生 | §7.12 |
| V-AR-03 | ArtifactProof / 证据视图 | 原交易、编号、Origin 与签名证据引用；派生可重放 | §7.12 |
| V-AR-04 | ContentPreviewSafety / 派生值 | 从内容类型与格式、解码检查派生 | §7.12 |
| V-AR-05 | ArtifactOperationResult / 操作结果 | 应用保存操作记录与证据引用 | §7.12 |
| Q-AR-01 | NumberLookupResult / 查询结果 | 数字 ID 查找结果；保留查询阶段与来源 | §7.12 |
| Q-AR-02 | ArtifactInventoryView / 查询结果 | 钱包会话与索引来源；含覆盖与时点 | §7.12 |
| Q-AR-03 | ArtifactDetailView / 查询结果 | 详情聚合视图，不拥有新事实 | §7.12 |

属性中的“必填”针对事实充分的完整模型；公开读取或解析不完整时用查询结果表达缺失，不补造编号、TxID、时点或地址。

### 7.6 `BapNFT`

E-AR-01 是 Artifact 的产品实体：Inscription ID 是资产身份，Origin 是当前 1Sat 单聪输出链的定位键，Inscription Number 是外部索引事实，`owner` 地址只表达当前输出控制者，`ownerBapId` 表达归属。CREATE 的创建者 BAP 是初始 `ownerBapId`；TRANSFER 后为最新 `toBapId`；地址轮换不改变 `ownerBapId`。它不持有 Current Binding，关联由 E-AR-02 表达；不持有 BAP Identity 或 Profile。

| 编号 | 属性/类型 | 必填与默认 | 唯一性、可变性与格式/来源 |
| --- | --- | --- | --- |
| AR-A01 | `inscriptionId: string` | 必填，无默认 | 唯一、不可变；格式 `txid_vout`，来自 Inscription 输出标识；作为详情、Proof 与路由定位键；标识字符串不因转移或重新核实改变，所在交易离开主链时保留原值并标待核实 |
| AR-A02 | `inscriptionNumber?: decimal string` | 确认并解析后存在，否则缺省 | 十进制字符串，不含 `#`，不使用浮点数或本地数值类型；确认前不存在且禁止预估；reorg 后可变；不是资产主键 |
| AR-A03 | `numberStatus: enum` | 完整模型必填，无默认 | 编号解析与稳定性的派生状态，取值与判定见 §9.4.2；与产品状态、ownership 与 Binding 状态分别保存 |
| AR-A04 | `numberConfirmations?: int` | 随有效编号观测存在；来源不可用时缺省 | 生成该编号的铭文交易在主链上的确认数，所在块计第 1 个确认；未入块为 0；转移交易的确认数不替代此值；查询失败与 0 分别表达 |
| AR-A05 | `numberObservedAt?: datetime` | 随成功观测存在 | 最近一次成功核实编号、确认数、主链归属与来源的时点；只读派生；不得用请求到达时间或缓存刷新时间补造 |
| AR-A06 | `ordinalNumber?: decimal string` | 解析后存在 | 标识具体 satoshi 的十进制字符串；超出安全整数范围仍须保真；缺失表示未解析，不表示不存在 |
| AR-A07 | `origin: string` | 必填，无默认 | 当前 1Sat 单聪输出链起点，格式 `txid_vout`；作为关联与查询的领域定位键；输出被打包进大于 1 satoshi 的输出后不再延续，原 Origin 失效（可视为 burn）；再次进入单聪输出会产生新 Origin，旧 Binding 不得沿用 |
| AR-A08 | `currentOutpoint: string` | 必填，无默认 | 当前持有输出的 `txid_vout`；由 `artifact_transfer` 账本推导，投影只保存 `created_outpoint`；过期输出不得用于转移或关联资格判定 |
| AR-A09 | `currentSequence?: int` | 可缺，无默认 | 当前转移链位置（OrdFS `seq`）；由 Indexer 解析结果提供；只表达链条位置，不用于推算编号、确认数或 ownership |
| AR-A10 | `contentType: MIME string` | 完整模型必填 | 铭文原始内容类型；用于预览安全判定 `V-AR-04`；存在类型不等于可预览 |
| AR-A11 | `contentUri?: string` | 可缺，无默认 | 受控内容源读取引用；创建 201 为 Inscription ID 原值；只作读取来源，不替代内容字节、Origin 或 ownership 证据 |
| AR-A12 | `inscriptionName?: string` | 可缺，无默认 | 铭文内容中的原始名称（如 `ord` MAP 的 `name`）；创建后不随 MAP 更新改变；缺失显示未记录，不补造 |
| AR-A13 | `mapName?: string` | 可缺，无默认 | 沿转移链合并后的当前 MAP 名称，后写覆盖前写；变化不修改 AR-A12，也不修改铭文图片 |
| AR-A14 | `owner?: address` | 可缺 | 当前输出控制者的地址观测，只表达链上控制；创建时可写入铭文 1-sat 输出的 P2PKH 地址；转移后可记录接收 BAP Artifact 地址；不得解释为 BAP ID、`ownerBapId`、creator 或 Current 关联 |
| AR-A15 | `creator?: string（BAP ID）` | 有归属证据时存在 | 创建操作的操作身份；创建场景由 [Identity V-ID-06](../identity/核心认知-Identity.md#710-identity-证明与查询模型)的 SIGMA 签名形式判定：铭文输出 SIGMA tape 中已验证的签名地址经 `BapId.derive` 得到 BAP ID，且必须等于操作 BAP ID；不得由 owner、AIP-only 签名、自报字段或未验证的 signer 展示推断；无证据显示未归属 |
| AR-A16 | `status: ArtifactStatus` | 完整模型必填，不默认 `CREATED` | Artifact 产品状态，取值见 §9.4.1；不是链上交易状态，也不是编号状态 |
| AR-A17 | `createdAt: datetime` | 完整模型必填，无默认 | 创建交易证据中的时点及其来源；不可变；不得用 HTTP 到达时间或本地页面时间补造 |
| AR-A18 | `ownerBapId: string` | 完整模型必填 | 当前 owner BAP ID；CREATE 为创建者 BAP，TRANSFER 后为最新 `toBapId`；BAP 地址轮换不改变；不等于 Current Binding |
| AR-A19 | `transfer?: TransferEvidence` | 转移提交后存在 | 最近一次转移的证据引用：TxID、`toBapId`、接收 BAP Artifact 地址、BAP/owner 签名验证结果、network、提交与实时确认结果、确认数与观测时点；归属只按 `toBapId`，不把接收地址写为 ownerBapId |

Inscription body、可沿链更新的 MAP metadata 与当前 ownership 必须分别展示和判定。E-AR-01 不组建跨域事务，不持有 BAP Identity、Profile 或 Current Binding；creator、signer、owner 与 Binding 是四个独立概念（[共有核心认知 §4](../核心认知-共有.md#4-全局不变量)第 5、21 项）。SIGMA 签名地址属于创建证据，creator 是该地址经 `BapId.derive` 得到的 BAP ID；signer 地址与 creator 分别展示，不与 owner 或 Binding 互推。

### 7.7 `IdentityNFTBinding`

E-AR-02 表达某个 BAP Identity 与某个 Origin 资产的关联，按 `bapId + origin` 定位。它是 Identity 与 Artifact 关联的唯一表达：不表示资产所有权转移，不表示身份签名，也不表示编号状态；当前 Binding 双向唯一。

| 编号 | 属性/类型 | 必填与默认 | 唯一性、可变性与格式/来源 |
| --- | --- | --- | --- |
| AR-B01 | `bapId: string` | 必填，无默认 | 关联身份，取完整 BAP ID 原值，不可编辑；不得用 Profile 名称、地址或自报字段代替 |
| AR-B02 | `origin: string` | 必填，无默认 | 关联资产的 Origin 定位键；同一 Origin 表示同一条 1Sat 单聪输出链；Origin 失效时关联不得继续作为当前结果 |
| AR-B03 | `inscriptionId: string` | 必填，无默认 | 关联资产的 Inscription ID 定位键；用于展示与 Proof；与 Origin 同时保存时不得互相推导或替换 |
| AR-B04 | `state: ACTIVE / HISTORICAL / INVALID` | 完整模型必填，无默认 | 保存记录的关联状态，取值与判定见 §9.4.3；`UNBOUND` 不是记录取值，而是该 BAP ID 没有 `ACTIVE` 记录时的派生聚合状态 |
| AR-B05 | `startedAt?: datetime` | 有生效证据时存在 | 关联生效的证据时点与来源；缺失不补造，不用关联记录的写入时间替代 |
| AR-B06 | `endedAt?: datetime` | 关联结束后存在 | 结束的证据时点；旧记录缺失时明确“未记录”，不根据当前状态编造时间 |
| AR-B07 | `endReason?: enum` | 关联结束后存在 | `REPLACED / REMOVED / TRANSFERRED / ORIGIN_INVALID / IDENTITY_UNAVAILABLE`；与关联历史的用户表达一一对应 |
| AR-B08 | `replacedBy?: string` | 仅替换结束时存在 | 后任资产或后任 Binding 的引用；不得指向另一个 BAP ID，也不得用其推断身份关系 |
| AR-B09 | `authorization?: object` | 有可核实授权时存在 | 授权与公开证据引用：签名位置、被签名载荷与关键目标、验证结果与来源；缺失时不得视为有效 |
| AR-B10 | `observation: object` | 必填，无默认 | 网络与 scope、来源、观测时点与覆盖；用于重放、失效判断与缓存过期 |

同一 `bapId` 的 `ACTIVE` Binding 不超过一个；同一 `origin` 的有效当前 BAP ID 也不超过一个（双向唯一，§8 `REL-07`、`REL-08`）。切换 Current 保留旧关联历史，只有 `ACTIVE` Binding 参与当前身份解析。授权、链上记录与撤销按 §7.14 OwnWord Binding 协议；不得仅以数据库写入、创建者、签名者或钱包持仓推导有效关联。

### 7.12 值对象、证据与查询模型

本节是逻辑属性与证据要求，不是新增 API Schema；`?` 表示可缺，缺失不默认空数组、false 或已验证。时间保留来源与原始精度，派生结果可重放，不用空串或零值伪造已核实事实。

| 模型 | 属性编号与逻辑内容 | 约束与来源 |
| --- | --- | --- |
| V-AR-01 InscriptionNumberObservation | NO-A01 `inscriptionId: string`；NO-A02 `result: enum`（取值见 §9.4.2）；NO-A03 `inscriptionNumber?: decimal string`；NO-A04 `confirmations?: int`（铭文交易）；NO-A05 `observation: object`（network/scope、来源、覆盖、`observedAt`）；NO-A06 `previous?: object`（上次已核实编号、确认数与时点） | 编号只由 Indexer 或公共索引回填，不本地发号；查询失败保留上次结果并标待核实；检测到重组时原编号只作历史信息并重新核实；同一资产可有多次观测，当前结论取最近成功观测 |
| V-AR-02 BindingEligibility | BE-A01 `assetRef: object`；BE-A02 `bapId: string`；BE-A03 `result: ELIGIBLE / INELIGIBLE`；BE-A04 `reason?: enum`（`ORIGIN_INVALID`、`NOT_OWNER`、`DUPLICATE_ACTIVE`）；BE-A05 `observation: object` | 资格是从 Origin、`ownerBapId` 与现有 Binding 派生的判定，由后端计算并返回，不写回 Binding 状态；**编号状态不是关联资格原因**；原因须对应可核实条件；前端不重新推导或缓存资格结论 |
| V-AR-03 ArtifactProof | AP-A01 `inscriptionId: string`；AP-A02 `inscriptionNumber?: decimal string`；AP-A03 `ordinalNumber?: decimal string`；AP-A04 `origin: string`；AP-A05 `currentOutpoint?: string`；AP-A06 `transactions: 证据引用[]`（创建、关联、转移各自 TxID、操作 BAP ID、签名地址、签名验证结果、确认数与来源）；AP-A07 `observation: object` | 每层证据分别可追溯；签名验证结果只表达密码学归属，不证明现实身份；材料缺失显示未验证，不显示为有效 |
| V-AR-04 ContentPreviewSafety | CP-A01 `contentType: MIME string`；CP-A02 `mode: INLINE_IMAGE / TYPE_ONLY`；CP-A03 `reason?: string`；CP-A04 `checks: object`（格式与解码检查及来源） | 由内容类型与格式、解码结果派生；只影响预览，不改变 Origin、编号、ownership 或 Binding 判定 |
| V-AR-05 ArtifactOperationResult | OR-A01 `kind: CREATE / BIND / REMOVE / TRANSFER`；OR-A02 `result: enum`（`SUCCESS / CANCELLED / FAILED`，判定见 §9.4.6）；OR-A03 `operationBapId: string`；OR-A04 `signedCoverage?: object`；OR-A05 `txid?: string`；OR-A06 `relatedOperation?: string`（关联/转移等后续操作的引用；CREATE 不默认创建关联子操作）；OR-A07 `observation: object`；OR-A08 `signatureEvidence?: object`（SIGMA 算法、签名地址、派生 `bapId`、inputHash/dataHash/messageHash、验证结论与来源；编码与验证见 Contracts §6.11，不复制 rawTx） | 每笔子操作独立结果；未产生交易时不留 TxID，也不制造 tracking 引用 |
| Q-AR-01 NumberLookupResult | LR-A01 `inputRaw: string`；LR-A02 `normalizedNumber?: decimal string`；LR-A03 `result: FOUND / UNASSOCIATED / UNVERIFIED / NOT_FOUND / INVALID_INPUT / SERVICE_ERROR`；LR-A04 `artifactRef?: object`；LR-A05 `bapId?: string`；LR-A06 `observation: object` | 输入全程按字符串处理；未找到与服务错误分别表达；重组与来源不可用都返回待核实，原因分别记录；待核实时不提供未经核实的身份跳转；旧请求结果不得覆盖新查询 |
| Q-AR-02 ArtifactInventoryView | IV-A01 `bapId: string`；IV-A02 `current?: 引用`；IV-A03 `held: 引用[]`；IV-A04 `associationHistory: 引用[]`；IV-A05 `observation: object`（钱包与索引来源、时点、覆盖） | `current ⊆ held`；其他持有 = `held − current`；三组分别计数。已接收未 BIND 的资产进入 `held` 且 `current=null`；转出后不得继续作为 Current。归属无法证明或反证时保留 Current、held 的 ownerBapId 置空并标 `PARTIAL`，不得伪造转移历史。`COMPLETE` 只表示 OwnWord 已上报转移范围内候选 origin 均有投影且 from→to 链完整，不表示全网完整。读取失败不显示为空库存；同一资产的多次关联分别记录，不合并为一条 |
| Q-AR-03 ArtifactDetailView | DV-A01 `artifactRef: object`；DV-A02 `number: V-AR-01`；DV-A03 `association?: object`（当前或历史关联与原因）；DV-A04 `content/ownership/proof/history: object`；DV-A05 `observation: object` | 没有有效关联时明确“当前没有关联身份”，不以 creator 或 owner 填充；标识缺失显示未记录 |

### 7.13 Artifact 相关集成事件

本文只定义跨上下文集成事件；领域事件由领域设计定义。事件携带 network 与 scope、来源、观测时点及实际交易或 Proof；交易尚未产生时不制造 TxID。消费方按原 TxID 幂等重放。

| 编号 | 集成事件 | 触发与可信度 |
| --- | --- | --- |
| EV-AR-01 | ArtifactCreated | 创建交易已核实且资产记录可读取；附 TxID、操作 BAP ID 与签名验证结果；不证明编号已分配或已设为 Current |
| EV-AR-02 | InscriptionNumberObserved | 编号观测成功且来源、覆盖与时点齐备；附 V-AR-01；不证明 ownership、签名或 Binding |
| EV-AR-03 | ArtifactBindingChanged | `ACTIVE` 关联建立或结束（含替换、移除、转出）；附原因、时点与证据引用；由 OwnWord Binding 协议产生，其他客户端不保证理解 |
| EV-AR-04 | ArtifactOwnershipObserved | 当前 outpoint/owner 地址的链上观测变化；只表达链上控制，不改变 `ownerBapId`，不推断 BAP 归属 |
| EV-AR-05 | ArtifactTransferred | 转移事件校验通过或实时查询确认；附旧/新 outpoint、`fromBapId`/`toBapId`、BAP Artifact 地址 与确认结果；广播即发布，重组待办 |

### 7.14 OwnWord Binding 协议

OwnWord Binding 是 Identity 与 Artifact 当前关联的唯一链上记录。它是 OwnWord Artifact 私有协议族 v1，不是公开标准；按[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性)登记的 Binding v1 受限例外运行。协议只承载 `bapId` 与 Artifact 当前 outpoint 的关联，不承载内容、资料、关系或其他业务数据；字段、版本与验证器必须固定并可被读取方按版本解析。Transfer v2 是同一协议族的第二个受限动作，见 §7.15。

**交易形态**

- 输入花费 Artifact 当前 1-satoshi 输出；输出把同额 1-satoshi 重新锁定给同一 owner，另含 OP_RETURN Binding 载荷与找零。
- 不重铭刻、不修改 Inscription 内容、不改变 Origin；只改变当前 outpoint/sequence。
- 同一 BAP ID 的 `BIND` 交易按链上顺序最新有效者胜出；旧记录转 `HISTORICAL`。`UNBIND` 使当前关联结束。
- Artifact 被转移给其他 BAP、Origin 失效或出现更新的有效 Binding 时，旧 Binding 不再作为当前结果；历史保留。
- 交易必须同时满足：BAP 身份签名覆盖 canonical Binding 载荷；owner 花费签名覆盖整笔交易。缺少任一证据不得成为 `ACTIVE`。

**载荷（逻辑字段，字节编码由实现设计与 Contracts 冻结）**

| 字段 | 含义 |
| --- | --- |
| `protocol` / `version` | 协议标识与版本；版本变化不得静默兼容 |
| `action` | `BIND`（建立或替换当前关联）或 `UNBIND`（结束当前关联） |
| `bapId` | 操作 BAP ID，完整原值 |
| `origin` | Artifact 的 1Sat Origin 定位键 |
| `inscriptionId` | Artifact 的 Inscription ID；与 Origin 并存但不得互推 |
| `outpoint` | 本次交易花费的 Artifact 当前 1-sat 输出 `txid_vout`；新 1-sat 输出由交易派生，不写入载荷，避免哈希自引用 |
| `signature` | BAP 身份签名，覆盖上述 canonical 载荷；不覆盖整笔交易 |

**当前归属规则**

- 同一 BAP ID 只保留一个 `ACTIVE` Binding：最新有效 `BIND` 胜出；旧记录转 `HISTORICAL`，保留替换时点与证据。
- 同一 Origin 只对应一个当前 BAP ID：新 BAP ID 的有效 `BIND` 使旧 BAP ID 在该 Origin 上的关联转历史。
- Binding 不要求 Inscription Number：编号未分配、解析中、待核实或重组都不阻止 `BIND`/`UNBIND`；编号只影响展示、按编号查找与稳定性提示。
- BIND 的前提是 `binding.bapId == ownerBapId`；转移后的新 owner BAP 必须重新 `BIND`，不能从接收地址、owner 地址或旧 Binding 推导身份。
- Binding 记录不得作为 owner、creator、signer 或现实身份证明；其有效性只来自协议载荷、双签名与链上顺序。

**互通边界**

- 其他 Wallet、索引器或客户端不保证理解 OwnWord Binding；不得宣称它是公开标准或要求第三方适配。
- OwnWord 必须在协议版本变化时保留旧版本解析能力，或在核心认知 §12 登记迁移；不得用数据库字段、私有 API 或本地记录替代链上绑定证据。
- 协议说明与字节编码必须随实现发布并可被读取；不得扩展为通用私有 Schema，也不得用于 Content、Relationship 等其他业务。


### 7.15 Artifact 转移协议

Artifact 转移是 BAP → BAP 的归属变更，不是普通地址转账。

- 输入花费 Artifact 当前 1-satoshi 输出，并由当前 owner 花费签名；同时必须带 BAP 身份签名。
- 输出把同额 1-satoshi 锁定到接收方 BAP 当前可签名的 Artifact 地址；历史地址仅用于输入侧验签，地址只表达链上控制。
- 输出附带 `OWB2|` canonical JSON：`action=TRANSFER`、`version=2`、`origin/fromBapId/toBapId/outpoint/signer/sig`；字段顺序与签名规则由 ADR 与 Contracts 冻结。
- MAP `app=ownword/type=artifact-transfer` 仅作发现提示，不是权威或校验前提；携带时必须与载荷一致，冲突拒绝。
- BAP 身份签名覆盖去除 `sig` 后的精确 canonical JSON；`fromBapId` 由后端按当前归属推导并比对，`toBapId` 只取签名载荷；签名地址按交易所在块高（未确认时按校验时链尖）的有效 BAP 密钥历史验证，历史不足表达为未核实；所有 OwnWord 链上交易都必须带 BAP 身份签名。
- 归属只看 `toBapId`；接收地址、owner 地址与 BAP 地址轮换都不改变归属。
- 钱包广播后前端发送事件；后端实时校验 BAP 身份签名、owner 花费签名、canonical 载荷与输出地址；MAP 若存在只做一致性检查，并更新 `ownerBapId`，不显示“归属待确认”。
- 转移不需要接收方在线或签名；接收方要设为 Current 仍需重新 `BIND`。
- 本轮不处理重组与外部钱包直接转移，见 §12 第 10、11 条。

## 8. 关系

| 编号 | 主体 | 关系 | 客体 | 基数及唯一定位 |
| --- | --- | --- | --- | --- |
| REL-06 | BAP Identity | binds | BapNFT | 1 : N 历史关联，通过 E-AR-02 表达；按 BAP ID 与 Origin 定位，同一关联不重复计数 |
| REL-07 | BAP Identity | current artifact | BapNFT | 1 : 0..1；同一 BAP ID 的 `ACTIVE` Binding 唯一，切换时旧关联转 `HISTORICAL` |
| REL-08 | BapNFT | current associated identity | BAP Identity | 1 : 0..1；同一 Origin 的有效当前 BAP ID 唯一，历史关联不参与数字 ID 的当前解析 |
| REL-AR-01 | BapNFT | observed as | V-AR-01 | 1 : 0..N 观测；当前结论取最近成功观测，历史观测保留来源与时点 |
| REL-AR-02 | BapNFT | transferred by | TransferEvidence（AR-A19） | 1 : 0..N；按 TxID 定位；转移改变 outpoint 与 owner，不删除资产，不改变 Inscription ID |
| REL-AR-03 | IdentityNFTBinding | references | BAP Identity 与 BapNFT | 每条 Binding 恰好一个身份与一个资产；两侧同时可核实才可 `ACTIVE`，任一失效按 §9.4.3 转 `INVALID` 或 `HISTORICAL` |

Identity 与 Artifact 的关联必须经 Binding 表达，owner、creator、signer、钱包持仓或路由参数都不能替代。`REL-06`、`REL-07`、`REL-08` 依附于 E-AR-02 承载：BapNFT 与 BAP Identity 都不内嵌对方，约束方向是从关联记录到两侧实体的可核实性。`REL-06` 是历史总量，`REL-07` 与 `REL-08` 是同一批 `ACTIVE` 记录的两个方向，必须同时成立。关系基数描述业务约束，不自动等同数据库外键或复合唯一索引。

## 9. 状态

原则见[共有核心认知 §9](../核心认知-共有.md#9-状态)：系统状态可以详细，用户状态必须简单可解释。Artifact 产品状态、编号状态、Binding 系统状态、Binding 用户状态、ownership 核实与操作结果分别表达，禁止合并为一个“是否可用”的布尔值；产品状态不得直接复用 Indexer、SDK 或钱包的原始枚举。

### 9.4 Artifact 与 Binding

#### 9.4.1 Artifact 产品生命周期

```text
产品：CREATING → CREATED
异常：CREATING → FAILED（本次创建尝试终止，不产生 Artifact；前端展示钱包或后端错误）
取消：取消视为未发起，不产生产品状态，也不保存输入
边界：转移、关联失效、编号变化或重组都不使 CREATED 回退，也不删除资产
```

```plantuml
@startuml
[*] --> CREATING : Review 确认当前输入，钱包授权通过
CREATING --> CREATED : 创建交易已核实且资产可读取
CREATING --> FAILED : 钱包拒绝、签名失败或提交明确失败
CREATED --> CREATED : 编号变化、转移、关联变化、重组
@enduml
```

| 状态 | 判定条件 | 用户表达 | 不能推断 |
| --- | --- | --- | --- |
| `CREATING` | Review 已确认当前输入且钱包处理中 | 正在创建 | 已提交、已接收或已创建 |
| `CREATED` | 创建交易已核实且资产可读取 | Artifact 已创建 | 编号已分配、编号稳定、已设为 Current |
| `FAILED` | 钱包拒绝、签名、归属或提交已明确失败 | 创建失败与原因 | 资产已创建 |

#### 9.4.2 编号状态

编号稳定阈值默认 **6 个确认**，属于产品策略，不是链上永久不可变保证。确认数只针对生成该编号的铭文交易，所在块算第 1 个确认；交易在当前主链时，确认数为 `当前主链高度 - 交易所在块高度 + 1`；节点或索引器未能核实主链归属时不得据此计算稳定状态。编号来自链上收录顺序，创建 Artifact 不承诺获得短号或指定号码。

| 编号状态 | 判定条件 | 用户表达 | 不能推断 |
| --- | --- | --- | --- |
| `NUMBER_PENDING` | 铭文未确认，编号为空 | 编号待确认，不展示可复制编号 | 资产无效、编号不会分配 |
| `NUMBER_RESOLVING` | 铭文已确认，索引尚未回填编号 | 编号解析中，确认事实与解析进度分别呈现 | 编号不存在、资产已失效 |
| `NUMBER_ASSIGNED` | 编号已解析，铭文交易主链确认数为 1–5 | 显示实际编号与确认进度，尚未稳定 | 已稳定、ownership 或 Binding 有效 |
| `NUMBER_STABLE` | 编号已解析、主链归属核实且至少 6 个确认 | 显示实际编号与“稳定” | ownership、身份签名或 Binding 有效 |
| `NUMBER_REORGED` | 检测到重组，编号或确认依据需重新核实 | 编号重新核实中；原值仅作历史信息 | 资产被删除、编号已确定变更、原关联失效 |
| `NUMBER_UNVERIFIED` | 未检测到重组，但编号来源不可用或查询失败 | 编号待核实，保留上次结果与时点 | 资产不存在、编号为空、已稳定或已删除 |

```plantuml
@startuml
[*] --> NUMBER_PENDING
NUMBER_PENDING --> NUMBER_RESOLVING : 铭文已确认，索引未回填编号
NUMBER_PENDING --> NUMBER_ASSIGNED : 首次观测即已解析且确认数 1–5
NUMBER_PENDING --> NUMBER_STABLE : 首次观测即已解析且确认数 ≥ 6
NUMBER_RESOLVING --> NUMBER_ASSIGNED : 编号回填，确认数 1–5
NUMBER_RESOLVING --> NUMBER_STABLE : 编号回填，确认数 ≥ 6
NUMBER_ASSIGNED --> NUMBER_STABLE : 铭文交易确认数达到 6
NUMBER_ASSIGNED --> NUMBER_REORGED : 检测到重组
NUMBER_STABLE --> NUMBER_REORGED : 检测到重组
NUMBER_REORGED --> NUMBER_PENDING : 重新核实后未入主链
NUMBER_REORGED --> NUMBER_RESOLVING : 重新核实后已确认、编号待回填
NUMBER_REORGED --> NUMBER_ASSIGNED : 重新核实后确认数 1–5
NUMBER_REORGED --> NUMBER_STABLE : 重新核实后确认数 ≥ 6
NUMBER_REORGED --> NUMBER_REORGED : 重新核实仍未成功，保持待核实
NUMBER_PENDING --> NUMBER_UNVERIFIED : 来源不可用或查询失败
NUMBER_RESOLVING --> NUMBER_UNVERIFIED : 来源不可用或查询失败
NUMBER_ASSIGNED --> NUMBER_UNVERIFIED : 来源不可用或查询失败
NUMBER_STABLE --> NUMBER_UNVERIFIED : 来源不可用或查询失败
NUMBER_UNVERIFIED --> NUMBER_PENDING : 重新核实后未入主链
NUMBER_UNVERIFIED --> NUMBER_RESOLVING : 重新核实后已确认、编号待回填
NUMBER_UNVERIFIED --> NUMBER_ASSIGNED : 重新核实后确认数 1–5
NUMBER_UNVERIFIED --> NUMBER_STABLE : 重新核实后确认数 ≥ 6
NUMBER_UNVERIFIED --> NUMBER_REORGED : 重新核实发现重组
@enduml
```

未知与空值必须分开：`NUMBER_PENDING`、`NUMBER_RESOLVING` 的编号为空是已知事实；`NUMBER_REORGED` 表示已检测到重组、编号与确认依据需重新核实；`NUMBER_UNVERIFIED` 表示来源不可用或查询失败、保留带时点的上次结果并标待核实。两者都不得把未知数据当作空值、稳定结果或已删除：重组不删除资产，页面仍可展示 Inscription ID、Origin 与交易，重新核实后可以回到较低确认状态，编号也可能变化；查询失败只降低当前可信度，不改变 Inscription ID 或历史观测。1–5 个确认且编号已分配的资产可以展示、查找和关联，但必须标明尚未稳定；编号不确定（待确认、解析中、重组或待核实）不撤销既有 Binding，不阻止新的 `BIND`/`UNBIND`，也不直接禁止符合控制权要求的转移。编号稳定不证明 ownership、Binding 或身份签名有效。

#### 9.4.3 Binding 系统状态

`UNBOUND` 表达该 BAP ID 当前没有任何生效关联，是由 `ACTIVE` 记录缺失派生的聚合状态，不是一条状态为 `UNBOUND` 的 Binding 记录。保存的 Binding 记录只有 `ACTIVE / HISTORICAL / INVALID`。

```plantuml
@startuml
[*] --> UNBOUND : 该 BAP ID 没有生效关联
UNBOUND --> ACTIVE : 新关联通过资格、授权与证据核实
ACTIVE --> HISTORICAL : 被新 ACTIVE 替换、用户移除或转移核实后不再满足归属
ACTIVE --> INVALID : 资格或证据失效且结束未确认
INVALID --> ACTIVE : 重新核实后同一关联再次成立
INVALID --> HISTORICAL : 确认结束并记录原因与时点
ACTIVE --> UNBOUND : 移除后没有其他 ACTIVE
HISTORICAL --> [*] : 只保留历史
@enduml
```

| 系统状态 | 判定条件 | 用户表达 | 不能推断 |
| --- | --- | --- | --- |
| `UNBOUND` | 该 BAP ID 没有 `ACTIVE` Binding | 未设置数字 ID | 钱包没有资产、身份能力缺失 |
| `ACTIVE` | 关联通过资格与授权，Origin 可解析且证据可核实 | 当前数字 ID | 编号稳定、`ownerBapId == binding.bapId`、身份签名有效 |
| `HISTORICAL` | 关联已结束且保留结束原因与时点 | 关联历史 | 资产失效、Identity 删除 |
| `INVALID` | 资格或证据失效、结束未确认或核实失败 | 关联待核实或不可用，可重试 | 资产不存在、关联永久失效 |

#### 9.4.4 Binding 用户状态与关联资格

| 用户状态 | 判定条件 | 用户表达 | 不能推断 |
| --- | --- | --- | --- |
| Not Used | 没有 `ACTIVE`，也没有待核实的当前候选 | 未设置数字 ID，可设置 | 身份缺少该能力、钱包没有资产 |
| Current | 存在 `ACTIVE` Binding、`binding.bapId == ownerBapId` 且资格复核通过 | 当前数字 ID | 编号已稳定、链上确认已完成 |
| Historical | 只有 `HISTORICAL` 记录，没有 `ACTIVE` | 关联历史 | 资产失效、历史关联仍可作为当前结果 |
| Unavailable | 关联存在但资格核实失败或待核实（`INVALID` 或查询失败） | 关联待核实或不可用，提供重试 | 资产不存在、关联永久失效 |

关联资格是派生判定 `V-AR-02`，不写入 Binding 业务状态，也不得把资格原因显示为系统状态：

| 资格原因 | 成立条件 | 用户表达 | 不能推断 |
| --- | --- | --- | --- |
| `ORIGIN_INVALID` | Origin 无法解析或不再延续 | Origin 不再有效 | 资产被删除、编号已变更 |
| `NOT_OWNER` | 当前 `ownerBapId` 不等于操作 BAP ID | 不是该 Artifact 的 owner BAP | 资产不存在、可以伪造归属 |
| `DUPLICATE_ACTIVE` | 同一 BAP ID 已有其他 `ACTIVE`，或同一 Origin 已有其他当前 BAP ID | 存在唯一性冲突，需替换或移除 | 数据被删除、可以并存两个当前关联 |

编号状态不是关联资格原因：`NUMBER_PENDING`、`NUMBER_RESOLVING`、`NUMBER_REORGED`、`NUMBER_UNVERIFIED` 都不阻止 `BIND`/`UNBIND`，只影响数字 ID 展示、按编号查找与稳定性提示。关联资格只由 Origin、ownerBapId 与双向唯一决定，并由后端判定。

#### 9.4.5 BAP 归属

Artifact 归属只回答“属于哪个 BAP Identity”，不再按 owner 地址分层。

```text
ownerBapId =
  有已生效 TRANSFER → 最新 TRANSFER 的 toBapId
  无 TRANSFER       → projection.createdBapId（CREATE 创建者 BAP）

isOwnedByCurrentBap = ownerBapId == 当前 BAP ID
```

- CREATE 的创建者 BAP 是初始 owner BAP，不需要额外 BIND 即“属于创建者”。
- 转移是 BAP → BAP；1-sat 输出锁到接收 BAP 当前可签名的 Artifact 地址，`OWB2|` canonical JSON 写 `toBapId`；历史地址仅用于输入侧验签，MAP 仅作非权威提示。
- 归属只看 `toBapId`；接收地址、owner 地址、BAP 地址轮换都不改变归属。
- 转移广播即视为生效；前端发送事件，后端实时校验并更新。结果页不显示“归属待确认”。
- BIND 只做 Current 选择，不改变 owner BAP；Current 有效的前提是 `binding.bapId == ownerBapId`。
- 库存按账本推导 `ownerBapId` 后查询 `held`，不能只查 `artifact_binding`；已接收未 BIND 的资产必须出现在持有列表。
- BAP 地址轮换不改变归属；历史输出仍锁在旧签名地址时，Wallet 必须证明可花费，身份签名按签名时有效密钥历史验证，不得用 `BapId.derive(currentSigner)` 单独判断轮换后的签名。
- 重组暂不处理，登记为 §12 待确认；`REORGED` 只作为账本预留状态，不参与当前归属。

可观察结论：

| 场景 | ownerBapId | 用户表达 |
| --- | --- | --- |
| 刚创建，无转移 | 创建者 BAP | 属于创建者，未设为 Current |
| 已从 A 转给 B | B | 当前归 B |
| B 再转回 A | A | 当前归 A |
| BAP 轮换 BAP Artifact 地址 | 不变 | 归属不变 |
| Current Binding 的 BAP 不是 ownerBapId | 不变 | Current 无效 |

#### 9.4.6 结果边界与操作异常

```text
结果：创建成功、编号分配、编号稳定与设为 Current 按 §6.7 分别反馈，互不替代
分步：Artifact 已创建而关联失败或取消 → 保留已创建资产，只重新发起关联
状态：提交结果与操作状态由后端维护；前端展示成功回执或后端/钱包错误，不判断 Review 失效，不恢复未完成操作
```

每笔子操作的结果类别只有三类，分别对应允许的处理：

| 结果 | 成立条件 | 用户表达 |
| --- | --- | --- |
| `SUCCESS` | 该子操作的业务结果已核实且可回读 | 已完成（仅指该子操作） |
| `CANCELLED` | 钱包明确拒绝或用户中止，且确认未提交 | 已取消 |
| `FAILED` | 签名、归属或提交已核实失败 | 失败与原因 |

操作分流与账户切换的用例编排由 Artifact 领域设计维护，本文保留产品约束：

| 情况 | 允许的处理 | 不允许 |
| --- | --- | --- |
| 钱包明确拒绝且确认未提交 | 结束本次尝试，保留已创建资产或原关联 | 显示为系统失败或已提交 |
| 签名无效、缺失、归属不匹配或只有花费签名 | 停在失败，不广播，保留当前输入与资产 | 继续提交或用花费签名代替身份签名 |
| 提交被网络明确拒绝 | 修改后重新进入 Review 并再次提交 | 声称网络已接收 |
| 创建成功但关联失败或取消 | 保留已创建资产，只重新发起关联 Review | 重新创建 Artifact |
| 账户切换或断开钱包 | 清空当前输入并返回入口，已提交交易留原身份 | 用新钱包继续旧操作或声称撤回 |

取消的判断遵循[共有核心认知 §6.3](../核心认知-共有.md#63-统一高影响操作流)与 [Identity §9.2.4](../identity/核心认知-Identity.md#924-本人操作与结果边界)：只有钱包明确拒绝且确认未提交才表达为已取消；失败按后端或钱包错误展示，不引入未决或恢复状态。

## 10. 界限

### 10.4 Artifact

以下标识用于责任与验收映射，规则本体由所引章节定义；不在下游重新维护同名规则表。

#### 10.4.1 安全与权限

- 有效 1Sat Inscription 必须位于 1-satoshi Output；在大于 1 satoshi 的输出上铭刻不构成有效 1Sat Ordinal，也不产生可沿用的 Origin。
- 创建、关联、移除与转移的身份签名由 Wallet 完成，遵循 [Identity §6.4](../identity/核心认知-Identity.md#64-全部链上交易的身份归属)；平台禁止获取 Private Key、Seed Phrase 或 WIF（[共有核心认知 §10.1](../核心认知-共有.md#101-安全与权限)）。
- 关联、转移与移除只对当前 owner BAP 可控制的输出开放；转移必须同时带 BAP 身份签名与 owner 花费签名；产品输入是接收方 BAP ID，BAP Artifact 地址 由 OwnWord 解析；BAP ID、Inscription Number、数字 ID 与任意钱包地址不能互相替代，BAP ID 也不能直接作为链上脚本。
- 转移前必须取得新鲜的 WalletOutput 与所需 BEEF，并在签名前再次核查；不得只复用历史 outpoint、旧缓存或公共只读输出。
- 账户切换或断开钱包必须清空当前输入并返回 Artifact 入口；已提交交易保留原身份归属，不宣称撤回，也不在新账户下续办。
- Review 只展示当前输入，提交时读取当前值；前端不持久化 Review 快照、草稿、操作记录或恢复材料，刷新后重新填写。操作状态与冲突判定由后端维护。

#### 10.4.2 Artifact 规则索引

| 规则标识 | 权威定义 |
| --- | --- |
| AR-01 | 有效 1Sat Inscription 必须位于 1-satoshi Output：§7.6 AR-A07、§10.4.1 |
| AR-02 | Origin 定义、大于 1 satoshi 输出后失效与新 Origin 产生：§7.6 AR-A07、§10.4.1 |
| AR-03 | 转移前的输出新鲜性与 BEEF，禁止复用历史 outpoint：§6.1 F-AR-06、§10.4.1 |
| AR-04 | OwnWord Binding 授权、`ACTIVE` 双向唯一与历史保留：§7.7、§7.14、§8 `REL-07`/`REL-08` |
| AR-05 | Current 资格与派生资格原因（编号状态不参与）：§7.12 V-AR-02、§9.4.4 |
| AR-06 | 编号只由 Indexer 回填，禁止本地发号、预估或按时间推测：§6.1 F-AR-05、§9.4.2 |
| AR-07 | 确认数只统计铭文交易，转移交易确认数不替代：§7.6 AR-A04、§9.4.2 |
| AR-08 | 重组只降级与重解析，不删除资产、不改变 Inscription ID：§9.4.1、§9.4.2 |
| AR-09 | 钱包切换清空当前输入并返回入口，已提交交易不由新钱包续办：§9.4.6、§10.4.1 |
| AR-10 | 内容预览安全与元数据纯文本展示：§7.12 V-AR-04、§10.4.3 |
| AR-11 | creator、signer、owner 与 Binding 分别表达、不互推；创建 creator 由已验证的 SIGMA 签名地址经 `BapId.derive` 判定：§7.6、§7.7、§8 |
| AR-12 | 转移输入为接收方 BAP ID；BAP Artifact 地址 由 OwnWord 解析并写入 1-sat 输出；禁止用编号、任意地址或 BAP ID 字符串替代解析结果：§6.1 F-AR-06、§10.4.1 |
| AR-13 | 数字 ID 以十进制字符串解析与查找：§6.1 F-AR-08、§7.12 Q-AR-01 |
| AR-14 | 未知、未找到与服务错误分别表达：§7.12 Q-AR-01、§9.4.2、§10.4.5 |
| AR-15 | 操作状态与结果由后端统一维护，前端不保存操作记录、不做恢复：§9.4.6、§10.4.1 |
| AR-16 | 创建、编号分配、编号稳定与设为 Current 是不同结果：§6.7、§9.4.6 |
| AR-17 | BAP 归属遵循 Identity 规则；创建由 SIGMA 签名地址经 `BapId.derive` 判定，Artifact 不自建第二套验签或地址映射：§7.6 AR-A15、§12 第 9 条 |
| AR-18 | Inscription Number 不是资产主键，查找先定位资产再核验 Binding：§6.1 F-AR-08、§8 |
| AR-19 | 平台不持有私钥与资产所有权，不本地发号：§10.4.4 |
| AR-20 | 读取失败不等于不存在，不得用空值或缓存冒充已核实事实：§10.4.5 |
| AR-21 | OwnWord Binding 必须花费并重锁 Artifact 当前 1-sat 输出，BAP 签名覆盖 canonical 载荷、owner 花费签名覆盖整笔交易：§7.14、§10.4.1 |
| AR-22 | Binding 最新有效记录胜出；转移、Origin 失效或 UNBIND 使旧关联失效；编号不阻塞关联：§7.14、§9.4.3、§9.4.4 |

#### 10.4.3 内容预览安全

- 只对通过格式与解码检查的静态 PNG/JPEG 做内联预览；HTML、SVG、脚本、动画与其他不支持类型只显示内容类型与占位，不以 HTML 注入、`iframe`、`object`、`data:` 或可执行对象加载。
- 外部名称与 MAP 字段一律按纯文本显示，不解释为标记；损坏图片只显示加载失败与重试，不静默替换为用户未确认的其他内容。
- 预览安全只影响展示：内容无法预览不等于 Origin 或 Binding 无效，关联资格仍按独立证据判定。
- 编号显示在资产之外，不写入图片或内容；确认前使用待确认文案，不以样例编号假装将获得该号码。

#### 10.4.4 平台责任

平台负责：库存与详情读取、编号观测与确认数的可重建投影、关联记录的投影、Proof 展示、操作结果查询、内容预览的格式与解码检查。

平台不负责：私钥、Seed Phrase、BAP Identity、资产所有权、链上编号分配、钱包签名与交易执行。

平台不得：本地发号、预估编号或按时间推测编号与确认数；把数据库记录当作公开 Binding 事实；用 owner、creator 或签名地址推导 BAP 归属；把模拟结果、样例编号或演示 TxID 写成生产事实。

#### 10.4.5 生产集成与测试事实

- Artifact 创建、读取、幂等、结果页与 BAP 归属/转移主链路已实现；OWB2 协议族、旧 BIND 迁移、库存 held 与轮换验签待 I1。编号查询（SUP-10）、BAP Artifact 地址可花费性与普通转移的 BAP 身份签名封装仍未闭环；OwnWord Binding v1 编码/验证器已冻结，真实交易向量与第三方互通仍待验证（§12 第 4、5、13 条）；创建 SIGMA 已关闭（§12 第 9 条）。原型与 PRD 中的样例编号、演示 TxID 与固定地址只用于表达行为。
- 生产实现必须分别记录钱包授权、身份签名验证、网络接收、确认数、编号回填、ownership 核实与公开回读证据；一项成功不能替代其他项。
- 读取失败不得解释为不存在：404、超时、空列表或空缓存不能证明编号不存在、资产已删除或关联已失效；覆盖范围受限的索引结果只表达已核实部分。
- 编号稳定不得借用上游 `IMMUTABLE` 等结论，上游归一化与未知语义见[支撑域 §6.2](../supporting/领域设计-支撑域-20261118-141904.md#62-归一化链状态)。

## 11. 可验证验收

| 编号 | 验收项 |
| --- | --- |
| 2 | `165` 与 `#165` 解析为同一 Artifact；存在有效 Binding 时返回同一关联 Identity。 |
| 4 | Artifact 未确认时编号为 `null`，UI 显示 Pending，不显示猜测编号。 |
| 5 | reorg 后重新解析 Inscription Number，不改变 Inscription ID 或伪造 Artifact 删除；原来稳定的编号必须允许重新核实和降级。 |
| 12 | Artifact owner、creator、signer 与 Binding 分别表达；除创建场景由已验证 SIGMA 签名地址经 `BapId.derive` 得到 creator 外，任一存在都不推导其余，owner 与 AIP-only 签名不参与。 |
| 13 | 编号已解析且处于主链时，5 个确认显示尚未稳定，第 6 个确认变为稳定；首次查询已超过阈值时可以直接稳定。 |
| 14 | 编号未解析、主链归属未知或查询失败时，不能仅凭高度或缓存显示当前已稳定；Transfer 交易确认数不改变原铭文编号的稳定性计数。 |
| 15 | 同一 Origin 的有效当前 Binding 不会同时指向两个 BAP ID；OwnWord Binding 按链上顺序最新有效记录胜出；转移后旧关联自动转历史，不把数字 ID 转让解释为 BAP Identity 或历史言论转让。 |
| 28 | 库存视图区分 Current、其他钱包持有资产与关联历史并分别计数；读取失败显示错误与重试，不显示为空库存；没有 Artifact 时 Identity、Content 与查找仍可用。 |
| 29 | Artifact 不保存表单、创建草稿或 Review 快照，刷新后重新填写；切换钱包清空当前输入并返回入口；Content 草稿是唯一持久化例外。 |
| 30 | Review 展示当前内容与操作 BAP ID 并提交当前值，不冻结、不生成快照；CREATE 只创建资产，不自动 BIND；创建成功不表示编号已分配或已设为 Current；后续 BIND/TRANSFER 由独立操作和 Review 发起，失败或取消不重复创建。 |
| 31 | 创建、关联、移除与转移各自逐笔显示身份签名与验证结果；仅有花费签名、签名无效或归属不匹配时不广播，资产保留；操作拆成多笔交易时每笔都有明确操作 BAP ID，历史签名按签名时有效密钥验证，不因后续轮换判为无效。 |
| 32 | Review 每次展示当前输入并提交当前值；修改内容、更换目标资产或切换钱包后不需要旧 Review 失效判断；切换钱包清空输入并返回入口；已提交交易留在原身份，不由新身份续办。 |
| 33 | 详情分层展示数字 ID 与编号状态、关联身份、内容、持有与 Proof；creator、signer、owner 与关联身份分别标注，只有对应证据存在时才显示具体身份。 |
| 34 | 内容为 HTML、SVG、脚本、损坏图片或元数据含标记时，不执行内容或标记，只显示类型与占位；内容无法预览不改变 Origin 与关联资格判定。 |
| 35 | 设置 Current 时前端只判断 `ownerBapId` 与钱包控制权；Origin 可解析性、双向唯一与其他资格由后端在同步时判定，前端不预判，可能已请求钱包签名；资格失败展示后端原因，不进入 Current；编号未分配/待核实不阻塞；成功才替换，失败或取消保留原 Current；重复设置当前资产不触发授权。 |
| 36 | 转移 Review 展示当前资产、outpoint、接收 BAP 与后端解析地址；输出、签名、MAP 与地址由钱包和后端校验；失败展示后端或钱包错误，不显示过期、待核实或归属待确认；广播后即更新 ownerBapId，不预先宣布 Current。 |
| 37 | 移除关联只改变关联：资产、Identity、关联历史与 Proof 保留，身份页回到无 Current 或替换为其他有效资产；服务临时不可用显示错误并允许重试。 |
| 38 | 数字 ID 查找按字符串处理：`165` 与 `#165` 结果一致；前导零、负数、小数、科学计数法与多个 `#` 提示修正；超出安全整数范围的数字串不丢精度；快速更换查询时旧响应不覆盖新结果。 |
| 39 | 查找结果区分找到且有关联、找到但无关联、编号待核实、确定未找到、输入无效与服务错误；待核实状态下不提供未经核实的身份跳转。 |
| 40 | 操作状态与结果由后端维护；前端不保存 Journal、恢复材料或未决列表，失败展示后端或钱包错误；刷新或切换钱包后重新发起，不恢复原提交。 |
| 41 | 语言与主题切换不改变当前 Review 输入、资产内容、编号、确认数、关联身份与授权状态；状态不只靠颜色表达。 |
| 42 | 铭文已确认但索引未回填编号时显示编号解析中且不显示编号；新交易接收成功不自动分配编号，等待时间不自动增加确认数；查询失败保留带时点的上次结果并标待核实，不伪造确认数递增，也不把待核实显示为空编号或已稳定；检测到重组时显示编号重新核实中，与查询失败的待核实分别表达、互不覆盖。 |
| 43 | OwnWord Binding 交易花费并重锁 Artifact 当前 1-sat 输出；BAP 签名覆盖 Binding 载荷、owner 花费签名覆盖整笔交易；缺少任一签名不得成为 ACTIVE；转移或 UNBIND 后旧关联转历史。 |
| 44 | 编号未分配、解析中、重组或待核实时仍可建立 Current；编号只影响展示、按编号查找与稳定性提示，不作为关联资格原因。 |
| 45 | 创建交易的铭文输出带完整 SIGMA tape，签名地址、65 字节 compact 签名与 vin 齐全；验证通过且投影写入成功返回 200；投影写 `created_txid`、`created_outpoint=txid_vout`、`created_owner_address`、`created_bap_id=创建者 BAP`、`contentUri`；不写 `ownership_status/source/observed_at`，不自动 BIND；素材缺失、不完整或签名、地址派生、vin 确定不成立统一 422 `ARTIFACT_SIGNATURE_INVALID`，失败不写投影。 |
| 46 | `rawTx` 接受 raw、EF（BRC-30）、BEEF（BRC-62）三种编码，服务端按格式识别；EF/BEEF 提供每个输入 prevout 后，BIND/REMOVE 验证 owner 花费签名并写 `ACTIVE`/`HISTORICAL`、返回 200（重放 200），同时写 `artifact_transfer(kind=BIND/REMOVE)` 更新当前 outpoint；raw 不含 prevout 时返回 422；任一格式解析失败为 422。 |
| 47 | 与 Yours 参考实现的 CREATE 对照：铭文输出脚本在归一化签名字段后逐字节一致，输入 outpoint、输出顺序与金额、OP_RETURN 位置与 1-sat 输出一致；Node 与 Java 双向验签通过。Binding 是 OwnWord 独有协议，没有 Yours 对照物，只要求 P2PKH 花费、1 sat 重锁与 OP_RETURN 位置符合 1Sat 形态，不声称与 Yours 互通。 |
| 48 | Artifact 转移为 BAP → BAP：接收方由 BAP Identity 指定，BAP Artifact 地址由 OwnWord 接口解析；交易同时带 BAP 身份签名与 owner 花费签名，1-sat 输出锁到该地址，`OWB2|` canonical JSON 声明归属变更；MAP 可选且冲突拒绝；钱包广播后前端发送事件，后端实时校验 rawTx 并更新 `ownerBapId`；归属不按地址比较，BAP 地址轮换不改变归属；广播即生效，不显示“归属待确认”；重组暂不处理，登记待办。 |
| 49 | 旧 BIND/REMOVE 迁移后，当前 outpoint 必须沿创建输出与账本 `from→to` 链推导到未消费末端；不可回填的旧数据整笔迁移回滚，不静默降级。 |
| 50 | 库存区分 Current、其他持有与关联历史；已接收未 BIND 的资产出现在持有列表，转出后不再作为 Current，读取失败不显示空库存。 |
| 51 | BAP 轮换后，历史签名按签名时有效密钥路径验证；旧输出地址仍可由 Wallet 签名时允许 BIND/TRANSFER，不能因当前地址变化误判归属或签名无效。 |

本节是可观察的判定条件，不代表已在原型或生产环境验证；编号 `2`、`4`、`5`、`12`–`15` 沿用原分册编号与语义，`45`–`48` 中 `45`–`47` 为 2026-12-05 交易格式与 SIGMA 决策新增，`48` 为 2026-12-17 BAP 归属与转移决策新增。生产证据要求见 §10.4.5，BDD 场景见 [artifact.feature](../../contracts/acceptance/artifact.feature)。

## 12. 待确认

> 编号与原文一致；引言见[共有核心认知 §12](../核心认知-共有.md#12-待确认)。第 5 条起为本分册新增；已关闭项在行内保留原编号与关闭依据，不删除。

| 编号 | 待确认事项 |
| --- | --- |
| 1 | **metanet4j 编号 API**：编号解析、按编号精确查找、Origin 与当前输出追踪、确认数与重组修正仍无生产接口；现有 Ordinal 查询（SUP-09）不充分，[支撑域 §7](../supporting/领域设计-支撑域-20261118-141904.md#7-ordinal-交易查询)已登记该缺口。1Sat 明确编号在交易确认后才分配且对 reorg 敏感（[术语](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/readme/terms.md)），因此不得用 OrdFS `seq`、钱包 tracking id、区块内序号或高度差推算编号。由 metanet4j 后续实现任务负责补齐，以实际 API 输出（编号与 Inscription ID、Origin 的对应关系）、主链归属与确认数、重组样例、按编号未找到与服务错误的样例关闭；接口路径未定前不虚构端点，也不复用已属 Historical 的旧 API 作为生产契约。 |
| 4 | **OwnWord Binding 协议编码与验证器（编码已冻结，2026-12-05）**：Binding 是 OwnWord 定义、必须上链的独有协议（独立 OP_RETURN、花费并重锁、BAP 签名 + owner 花费签名、最新有效记录胜出、转移即失效），不是等待外部公开标准。字节编码、版本号、canonical 载荷与签名封装已由 [Contracts §6.1–§6.10](../../contracts/artifact/Contracts-Artifact-v0.1.0-20261205.md) 冻结；验证器、真实交易向量与双唯一样例仍待实现。关闭前可保留设计级协议，但不得把本地数据库记录当作链上绑定事实。 |
| 5 | **钱包转移的 BAP 身份签名（必须，实现开放）**：所有在 OwnWord 中产生的链上交易都必须带 BAP 身份签名，普通转移也不例外。当前 SDK 的 `signWithBAP` 仅在重铭刻时可用，未提供重铭刻时返回 `sign-with-bap-requires-inscription`（[ordinals 实现](../../../../../reference/1sat-sdk/packages/actions/src/ordinals/index.ts)）；[支撑域 §10](../supporting/领域设计-支撑域-20261118-141904.md#10-能力缺口与关闭责任)已登记该缺口。由 Wallet Adapter、SDK 与 metanet4j 负责补齐；关闭前转移不得上线，不得只靠 owner 花费签名或改用重铭刻绕过。 |
| 6 | **库存来源与覆盖（设计已关闭，实现开放）**：库存以 OwnWord 已上报的创建与转移账本推导 `held`，前端钱包持仓只作为补充显示，不冒充全网完整。`COMPLETE` 仅表示已上报范围内候选 origin 均有投影且 from→to 链完整；缺投影、链断裂或未上报消费迹象为 `PARTIAL`，读取失败不显示为空库存。由 Chain Query 与 Artifact 实施任务以本人创建、他人转入、已转出、索引缺口等 fixtures 关闭。 |
| 7 | **内容读取与预览安全**：2026-12-05 用户裁决 v0.1.0 增加受限内容读取，仅对静态 PNG/JPEG 内联预览，其他类型仍 TYPE_ONLY；仍需确定内容读取端点、字节上限、格式/解码检查、缓存与超时、恶意内容 fixtures（HTML、SVG 脚本、动图、损坏图片、含标记元数据）。由 Artifact 前后端实施任务负责，以端点契约、安全测试与浏览器验证关闭；关闭前按 §10.4.3 只显示类型与占位，不得内联 HTML/SVG/脚本。 |
| 8 | **编号、ownership 与关联历史的存储与索引覆盖**：编号观测、确认数、主链归属、Origin 流转与关联历史的保存位置、保留期、重建方式与覆盖范围未定；是否新增 Artifact 表或复用平台既有存储由平台存储负责人裁决。由 metanet4j 与平台存储负责人负责，以覆盖说明、重建演练与重组样例关闭；关闭前只保存可重建投影，不宣称已覆盖全网。 |
| 9 | **Artifact 操作的归属证据（设计已关闭，2026-12-05）**：创建交易的归属证据采用 SIGMA tape，位于铭文输出脚本尾部（分隔符 + `SIGMA`/`BSM`/签名地址/65 字节 compact 签名/vin）；`inputHash = SHA256(outpointBytes(vin))`、`dataHash = SHA256(scriptPrefix)`、`messageHash = SHA256(inputHash \|\| dataHash)`，以 BSM compact 签名验证，`creatorBapId` 由签名地址经 `BapId.derive` 取得。编码、验证顺序与 201/202/422 边界见 [Contracts §6.11](../../contracts/artifact/Contracts-Artifact-v0.1.0-20261205.md)；验证器为 `SigmaArtifactSignatureVerifier`。关闭依据：[决策记录：Artifact 交易格式与 SIGMA](决策记录-Artifact交易格式与SIGMA-v0.1.0-20261205.md)、参考 `Sigma.computeInputHash/computeDataHash/computeMessageHash` 与 Java `Sigma`/`AipHelper`。剩余实现、真实交易向量与 Yours parity 由 `OQ-BE-AR-11` 与 test-java `artifact_v010` 承接，Binding 验证器由 `OQ-BE-AR-04` 承接；关闭前不得自造其他私有字段。转移的身份签名见第 5 条。 |
| 10 | **转移重组处理**：本轮按“广播即生效”更新 ownerBapId，重组、未确认和替换交易暂不处理；`REORGED` 只预留状态。待办：重组回退、恢复上一条有效 transfer、重算当前 outpoint/ownerBapId 与 Current。 |
| 11 | **转移发现范围**：本轮只处理经过 `POST /api/v1/artifact-transfers/sync` 上报的转移；用户在其他钱包直接转走、未发送事件时，OwnWord 不会自动发现。待办：定时任务扫描与外部转移对账。 |
| 12 | **BAP Artifact 地址解析与可花费性**：不使用 rootAddress（BAP 协议注明为身份控制/销毁地址、不应使用）。Identity 必须提供 BAP 当前可签名的 Artifact 地址：默认 signing address，专用派生地址需证明可花费；轮换后新转移使用当前地址，归属不变。旧输出仍锁在历史地址时，由 Wallet 在签名前证明可花费，后端不根据地址差异推断归属或阻止已授权转移。 |
| 13 | **Transfer 私有协议族 v2（设计已关闭，实现开放）**：`OWB2|` canonical JSON 与第二个受限临时例外见 [ADR-Artifact Transfer 协议族 v2](<../../decisions/ADR-Artifact Transfer协议族v2-20261219-111500.md>)。当前 `OWBAP1` 代码须在 I1 迁移；上游注册公开类型、真实向量与独立解析验证完成前不得宣称互通或关闭例外。 |


## 依据

### 直接设计依据

- [Artifact 历史 PRD（原 v0.3.0 命名）](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md)：A01–A09、BDD 场景、生产依赖与模拟边界；编号及 Current 规则以 2026-12-05 决策记录为准。
- [决策记录：OwnWord Binding 协议与 v0.1.0 Artifact 范围](决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)：私有协议例外、独立 OP_RETURN、双签名、转移失效、编号不阻塞、v0.1.0 不含 Transfer、图片预览。
- [决策记录：Artifact 交易格式与 SIGMA](决策记录-Artifact交易格式与SIGMA-v0.1.0-20261205.md)：raw/EF/BEEF、CREATE SIGMA、BIND/REMOVE prevout 成功路径、Yours 1Sat 对照边界。
- 原型产品事实：`designs/own-word-prototype-pick` 的 [artifact-model.js](../../../../../designs/own-word-prototype-pick/artifact-model.js)、[artifact.jsx](../../../../../designs/own-word-prototype-pick/artifact.jsx)、[artifact-components.jsx](../../../../../designs/own-word-prototype-pick/artifact-components.jsx)、[artifact-compose.jsx](../../../../../designs/own-word-prototype-pick/artifact-compose.jsx)、[artifact-detail.jsx](../../../../../designs/own-word-prototype-pick/artifact-detail.jsx)、[artifact-find.jsx](../../../../../designs/own-word-prototype-pick/artifact-find.jsx)、[artifact-operations.jsx](../../../../../designs/own-word-prototype-pick/artifact-operations.jsx)、[artifact-transfer.jsx](../../../../../designs/own-word-prototype-pick/artifact-transfer.jsx)、[copy.js](../../../../../designs/own-word-prototype-pick/copy.js) 的 Artifact 文案与 [app.jsx](../../../../../designs/own-word-prototype-pick/app.jsx) 的路由、导航与身份页摘要。
- [共有核心认知](../核心认知-共有.md) §4、§5.4、§5.5、§6.3、§9、§10.1、§10.5.2：[Identity 核心认知](../identity/核心认知-Identity.md) §6.4、§6.6、§7.10、§9.2.4；[Content 核心认知](../content/核心认知-Content.md) 的实体与状态写法参照。
- [支撑域设计](../supporting/领域设计-支撑域-20261118-141904.md) §3、§6.2、§7、§10：编号查询、Ordinal 查询、未知语义与能力缺口。
- [artifact.feature](../../contracts/acceptance/artifact.feature)：3 个设计级 BDD 场景；[子域清单](../子域清单.md)、[上下文映射](../上下文映射-20261117-175100.md)、[职责结构](../../职责结构.md)：子域 SD-03、上下文边界与文档职责。

### 协议与实现依据

- [1Sat Ordinals 说明](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/README.md)、[术语](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/readme/terms.md)：单聪输出、Origin、Inscription ID 与 Inscription Number 的分配与 reorg 敏感性。
- [1Sat OrdFS](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/ordfs.md)：Origin、转移链 `seq`、MAP 合并与内容读取；[ord schema type](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/adding-metadata/ord-schema-type.md)：`ord` MAP 字段。
- [BAP 协议规范](../../../../../reference/bap-master/bap-master/PROTOCOL.md)：身份签名、密钥轮换与归属依据；[Yours Provider 文档](../../../../../reference/yours-wallet-main/yours-wallet-main/docs/provider-api.md)：钱包 Ordinal 能力边界。
- [1sat-sdk Ordinal Actions](../../../../../reference/1sat-sdk/packages/actions/src/ordinals/index.ts)、[Inscription Actions](../../../../../reference/1sat-sdk/packages/actions/src/inscriptions/index.ts)：单聪输出、BEEF、转移与 `signWithBAP` 的实际能力与限制。
- [reference 说明](../../../../../reference/README.md)与[来源锁定清单](../../../../../reference/sources.lock.json)：参考版本、已知差异与核对范围；参考版本不等于生产已接入版本。
