# 实现设计：Artifact 读写与投影（v0.1.0）

> 历史基线：本文的 Transfer 关闭、v0.1.1 与旧写侧状态表述已失效，不再作为当前实现依据；v1.0.0 以后端 [Artifact v1.0.0 实现设计](../../backend/artifact/实现设计-Artifact-v1.0.0-20261219-112000.md)与 [Contracts v0.3.0](../../contracts/artifact/Contracts-Artifact-v0.3.0-20261217.md) 为准。

> 状态：needs-review。本文是 Artifact 的**后端实现设计**，描述读写行为、接口、持久化、投影、幂等与验收；代码落包/落类见[代码结构设计](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md)，产品事实见[核心认知](核心认知-Artifact.md)，领域编排见[领域设计](领域设计-Artifact-v0.1.0-20261205-145354.md)。
> 产品目标：`v0.1.0`，属于当前 v0.1.0 设计范围；[决策记录：OwnWord Binding 协议](决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)确定 OwnWord Binding 上链、编号不阻塞、v0.1.0 不含 Transfer、图片可预览；[决策记录：交易格式与 SIGMA](决策记录-Artifact交易格式与SIGMA-v0.1.0-20261205.md)确定 raw/EF/BEEF、CREATE SIGMA 与 BIND/REMOVE prevout 成功路径；A01–A09 行为依据为[Artifact 历史 PRD（原 v0.3.0 命名）](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md)，不另立产品版本。
> 基线（取证时点 2026-12-05）：根 `5dd7ce6`、原型 `7e093a0`、前端 `5892328`、后端 `280ecfe`；四仓均在 `dev`。基线**无 Artifact 业务代码、路由、表、测试**；本文按当前设计目标写行为，不把目标写成已实现。
> 契约状态：Contracts 已冻结 v1（2026-12-05）；接口形状、错误码与链上编码以[Contracts](../../contracts/artifact/Contracts-Artifact-v0.1.0-20261205.md)为准，本文只写后端行为与投影口径。契约变化必须同步本文，冲突按契约缺陷处理。
> 边界：不构造、签名或广播交易；不访问钱包；OwnWord Binding 协议按用户 2026-12-05 裁决实现（[决策记录](决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)），不宣称公开标准；SIGMA 创建签名只验证，不代签；内容读取只服务静态 PNG/JPEG 预览；不把接收、编号稳定或本地投影当成业务成功。

## 1. 总体设计

### 1.1 目标

为 v0.1.0 提供 Artifact 的后端读取与证据登记能力：

```text
Artifact 详情 / 库存 / 数字 ID 查找
  读投影 + 编号观测 + 关联索引
Artifact 操作同步（已签原交易）
  校验 —— 资产定位 —— 协议/归属 —— 幂等 —— 证据登记/投影
编号与 ownership 观测
  外部查询 —— 成功/失败观测 —— 当前结论
```

成功判据：读侧能区分已核实、未知与不存在；写侧只登记可追溯证据，不把接收当确认；所有失败保持可重试或待核实，不制造 TxID、编号、owner 或 Binding 事实。

### 1.2 范围

| 在范围内 | 不在范围内 |
| --- | --- |
| `GET /api/v1/artifacts/{inscriptionId}` 详情 | 交易构造、签名、广播（Wallet） |
| `GET /api/v1/artifact-inventory?bapId=` 库存 | 钱包持仓查询（前端 `WalletArtifactPort`） |
| `GET /api/v1/artifacts/by-number/{number}` 查找 | 公开标准 Binding 协议（不存在） |
| `POST /api/v1/artifact-operations/sync` 同步已签原交易（CREATE/BIND/REMOVE） | Transfer（v0.1.0 不交付） |
| `GET /api/v1/artifacts/{inscriptionId}/content` 静态内容 | HTML/SVG/脚本/动画内联 |
| `GET /api/v1/artifact-operations/{operationId}` 操作查询 | Artifact 编号算法（SUP-10 / metanet4j） |
| `POST /api/v1/artifacts/{inscriptionId}/observations` 编号/ownership 观测 | 市场、选号、Burn、重铭刻编辑 |
| 4 张 active 表、OwnWord Binding 协议、投影重建、幂等/错误映射 | 公开标准 Binding、Transfer、内容转码 |

### 1.3 当前实现状态

- 后端 `metanet4j-ownword` 只有 `common/content/identity/transaction` 包，无 `artifact` 包。
- 运行时 7 条路由，无 Artifact 路由；`OpenApiContractTest.EXPECTED_PATHS` 仍 7 条。
- 平台 PostgreSQL 8 张表，无 `artifact_*` 表。
- 无 Artifact 测试、golden、迁移或 DDL。
- 本文所有行为、状态码、表与索引均为设计目标，不得表述为已实现或已验证。

### 1.4 核心决策

| 编号 | 决策 | 理由 | 影响 |
| --- | --- | --- | --- |
| `D-AR-BE-01` | 新增 `POST /api/v1/artifact-operations/sync`，不复用 `/transactions/sync` | SDK 分类器无 Ord 分支；Ord 交易经现有同步会 422/未归属 | 新端点、新幂等键；Contracts 已冻结 |
| `D-AR-BE-02` | 本域没有可写业务聚合，只写证据引用、可重建投影与操作受理 | 链上事实写侧归 Wallet/Transaction/Chain Query；OwnWord Binding 协议由本域验证并索引 | 投影可重建；数据库记录不替代链上协议 |
| `D-AR-BE-03` | `CREATE` SIGMA 验证通过且投影写入 201；`BIND/REMOVE` 经 OwnWord Binding 验证且 prevout 可得后 200/201；`TRANSFER` 在 v0.1.0 不接受 | SIGMA 与 Binding 协议已裁决；Transfer 下放 v0.1.1 | Current 可用；Transfer 入口关闭 |
| `D-AR-BE-04` | 编号观测按“最近成功观测”取当前结论，失败观测只作诊断 | 查询失败不能覆盖上次成功结果 | 观测表需 `observation_success` |
| `D-AR-BE-05` | `artifact_binding` active：由 OwnWord Binding 交易验证后写入 `ACTIVE`，最新有效记录胜出 | 协议已裁决，必须实现 | 4 张 active 表；Current 可写 |
| `D-AR-BE-06` | Binding 双签由 `OwnWordBindingVerifier` 验证；CREATE 的 SIGMA tape 由 `SigmaArtifactSignatureVerifier` 验证；禁止用 AIP-only `identitySignature` 替代 | SIGMA 编码、哈希与 201/202/422 边界已由 2026-12-05 决策关闭 | Binding 与 CREATE 都可写；材料不齐仍 202 |
| `D-AR-BE-07` | 读侧只读投影，不实时查链；观测/查找才触达上游 | 读可用性与上游故障解耦；未知可表达 | 详情/库存 200 + coverage；查找 502 独立 |
| `D-AR-BE-08` | 4 张 active 表；SQL/DDL 只在 store-sql，手工执行 | 平台存储约定；避免第二套 SQL 与自动迁移 | 需存储负责人裁决 `OQ-BE-AR-01` |
| `D-AR-BE-09` | 错误详情 `error.details` 只对 Artifact 的 409/422 输出 | 409/422 需带冲突对象/资格原因 | 前端按冻结形状消费 `reason`/`conflict` |
| `D-AR-BE-10` | Contracts 冻结已完成，后续语义变更按新版本处理 | 7 条 API、错误码、fid 已冻结 | 实现与契约不一致按缺陷处理，不先改测试迁就 |
| `D-AR-BE-11` | OwnWord Binding 协议按“花费重锁、BAP 签名内容、owner 花费签名整笔交易、最新胜出、转移失效”实现 | 用户 2026-12-05 裁决 | 新增协议验证器与 4 张表之一 |
| `D-AR-BE-12` | v0.1.0 不交付 Transfer，`kind=TRANSFER` 不接受 | 普通转移身份签名未闭环 | 转移入口关闭，v0.1.1 再开 |
| `D-AR-BE-13` | 新增受限内容读取，仅静态 PNG/JPEG | 用户裁决满足 A04 图片预览 | 新增内容端点与代理放行 |
| `D-AR-BE-14` | `rawTx` 同时接受 raw、EF、BEEF，服务端按前缀识别，不加 `format` 字段；EF/BEEF 解析结果提供 prevout | Yours 钱包以三种格式传递已签交易；EF/BEEF 自描述输入 | 请求键集不变；新增解析 seam；BIND/REMOVE 的 raw 仍 202 |

### 1.5 可验证不变量

| 编号 | 不变量 | 保护位置 |
| --- | --- | --- |
| `INV-AR-BE-01` | 一个 `operationId` 只对应一次已签原执行；同键同 txid 幂等重放 | `artifact_operation` 主键与用例 |
| `INV-AR-BE-02` | 一笔交易可承载多个子操作；不强制 txid 全局唯一 | `idx_artifact_operation_txid` 普通索引 |
| `INV-AR-BE-03` | 编号当前结论只取最近成功观测；失败观测不覆盖 | `artifact_number_observation.observation_success` |
| `INV-AR-BE-04` | 投影 `status` 只写服务端可观测的 `CREATED`；本地操作态不入投影 | `ck_artifact_projection_status` |
| `INV-AR-BE-05` | 未通过 OwnWord Binding 验证不得写 `ACTIVE`；最新有效记录唯一 | `OwnWordBindingVerifier` + `artifact_binding` 索引 |
| `INV-AR-BE-06` | 接收、签名、编号分配、编号稳定、Current 是不同结论 | 用例分支/响应字段/`meta` |
| `INV-AR-BE-07` | 读失败不返回空库存/未登记 404；未知与不存在分开 | 503/404/`coverage` |
| `INV-AR-BE-08` | 声明资产与 rawTx 不一致时 422，不写投影 | 同步校验顺序 |
| `INV-AR-BE-09` | 公开响应不回传 rawTx、授权原文、账户标识或内部原因原文 | DTO/错误映射 |
| `INV-AR-BE-10` | SQL/Mapper/DDL 只在 `metanet4j-store-sql` | ArchitectureRulesTest 追加规则 |
| `INV-AR-BE-11` | CREATE 201 必须同时满足 SIGMA 验证通过与投影写入成功；素材缺失只 202，不写投影 | `SigmaArtifactSignatureVerifier` + 同步分支 + 投影仓储 |
| `INV-AR-BE-12` | raw/EF/BEEF 只决定解析路径，不改变验签结论；EF/BEEF prevout 只作 owner 花费验签材料 | `ArtifactTransactionDecoder` + `OwnWordBindingVerifier` |

## 2. 模块与职责

代码结构、包名、类名与端口签名以[代码结构设计](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md) §1–§5 为准；本节只写行为归属，不重复类清单。

| 行为 | Web | App UseCase | Domain 策略 | 端口/持久化 |
| --- | --- | --- | --- | --- |
| 详情读取 | `ArtifactController.detail` | `ReadArtifactUseCase.read` | `BapNFT`/`ArtifactProof` 组合校验 | `ArtifactProjectionReader`、`ArtifactBindingReader` |
| 库存读取 | `ArtifactController.inventory` | `ListArtifactInventoryUseCase.list` | 关联状态派生 | `ArtifactBindingReader` |
| 数字 ID 查找 | `ArtifactController.byNumber` | `ResolveArtifactByNumberUseCase.resolve` | `NumberLookupResult`、输入解析 | `InscriptionNumberQuery`(pending)、投影/关联读 |
| 操作同步 | `ArtifactOperationController.sync` | `SyncArtifactOperationUseCase.sync` | `ArtifactProtocolVerifier`、`SigmaArtifactSignatureVerifier`、`OwnWordBindingVerifier`、归属/资格策略 | `ArtifactTransactionDecoder`、`OrdinalQueryPort`、`TransactionEvidenceReader`、3 个 Repository |
| 操作查询 | `ArtifactOperationController.operation` | `QueryArtifactOperationUseCase.query` | 操作结果/证据状态 | `ArtifactOperationReader` |
| 观测刷新 | `ArtifactController.observations` | `ObserveArtifactUseCase.observe` | `NumberStatePolicy`、`OwnershipVerificationPolicy` | `OrdinalQueryPort`、`InscriptionNumberQuery`(pending)、投影/观测仓储 |
| 投影重建 | 无公开面（运维/重放） | 内部用例或任务 | 证据引用重放 | `ArtifactProjectionRepository`、`ArtifactOperationReader` |

- 本域不访问钱包；钱包持仓由前端合并。
- Web 只依赖 app/common；app 依赖 domain/port；persist/adapter 实现端口；不出现反向依赖。
- 不在 controller 内做协议解析、归属判定或幂等分支。

## 3. 数据设计

### 3.1 表总览

| 表 | 本轮状态 | 用途 | 主键 | 时间语义 |
| --- | --- | --- | --- | --- |
| `artifact_projection` | active，提议待 DDL 裁决 | 资产详情/库存投影 | `inscription_id` | `created_at`/`observed_at` epoch ms；`create_time`/`update_time` |
| `artifact_number_observation` | active，只追加 | 编号观测历史 | `observation_id` | `observed_at` epoch ms；无 `update_time` |
| `artifact_operation` | active | 操作受理与证据状态 | `operation_id` | `observed_at`、`create_time`/`update_time` |
| `artifact_binding` | active | 当前/历史关联索引 | `binding_id` | `started_at`/`ended_at`/`observed_at` epoch ms |

### 3.2 `artifact_projection`

关键列：`inscription_id`、`origin`、`ordinal_number`、`current_outpoint`、`current_sequence`、`content_type`、`content_uri`、`inscription_name`、`map_name`、`owner`、`creator_bap_id`、`status`、`ownership_status`、`transfer_txid`、`network`、`scope`、`created_at`、`observed_at`、`source`、`coverage`、`create_time`、`update_time`。

| 约束 | 说明 |
| --- | --- |
| 主键 | `inscription_id`，不可变资产身份 |
| 唯一 | `origin`（仅当前禁止重铭刻/Burn 的范围假设） |
| CHECK | `inscription_id ~ '^[0-9a-f]{64}_[0-9]+$'`；`status IN ('CREATED')`；`ownership_status IN ('VERIFIED','PENDING','TRANSFER_PENDING','ORIGIN_INVALID')` |
| 不存编号 | 编号只在观测表，避免投影与观测双写漂移 |
| network/scope | 主网与模拟/不同 scope 严格隔离；投影键包含来源域 |
| 写入 | 按 `inscription_id` 幂等覆盖；`owner` 只在 ownership 观测核实后更新 |

### 3.3 `artifact_number_observation`

关键列：`observation_id`、`inscription_id`、`number_status`、`inscription_number`、`confirmations`、`source`、`coverage`、`network`、`scope`、`observed_at`、`observation_success`、`reorg_detected`、`previous_number`、`failure_reason`、`create_time`。

| 约束 | 说明 |
| --- | --- |
| 主键 | `observation_id` |
| 唯一 | `(inscription_id, observed_at, source)` |
| CHECK | `number_status IN (6 值)` |
| 只追加 | 无 `update_time`；失败观测 `observation_success=0`，只作诊断 |
| 当前结论 | `WHERE observation_success=1 ORDER BY observed_at DESC LIMIT 1`；无成功观测时回读上次成功或明确未知 |

### 3.4 `artifact_operation`

关键列：`operation_id`、`kind`、`bap_id`、`inscription_id`、`origin`、`txid`、`evidence_state`、`signature_verified`、`conclusion`、`rejection_code`、`network`、`scope`、`observed_at`、`create_time`、`update_time`。

| 约束 | 说明 |
| --- | --- |
| 主键 | `operation_id`（UUID v4，幂等键） |
| 索引 | `idx_artifact_operation_txid (txid)` 普通索引，允许一笔交易多个子操作 |
| CHECK | `txid ~ '^[0-9a-f]{64}$' OR txid IS NULL`；`kind IN ('CREATE','BIND','REMOVE','TRANSFER')`；`evidence_state IN (7 值)` |
| 不存 rawTx | 只存 TxID 与证据引用；原文归 Transaction/钱包材料 |
| 幂等 | 同键同 txid 200；同键换 txid/内容 409；未知相位保留原值 |

### 3.5 `artifact_binding`

- 表、部分唯一索引与 `CHECK` 在 DDL 裁决后创建；只有通过 `OwnWordBindingVerifier` 的 `BIND` 才写 `ACTIVE`。
- 主键 `binding_id`；`(bap_id)` 与 `(origin)` 两个部分唯一索引，谓词 `state='ACTIVE' AND evidence_verified=1`；历史行保留。
- 不得以本地库写入、创建者、签名者、owner 或钱包持仓替代 OwnWord Binding 验证。

### 3.6 数据库规则

- 所有 SQL/Mapper/DDL 只在 `metanet4j-store-sql`；ownword 只调窄接口。
- DDL 手工执行，应用不建表、不改表、不用 Flyway；新增表需平台存储负责人裁决（`OQ-BE-AR-01`）。
- 不修改既有 8 表；不建跨表外键；跨上下文只存原值 `bap_id`。
- 单表单次幂等写入；投影重建不清 `artifact_operation`。

## 4. 写侧：操作同步

### 4.1 请求

`POST /api/v1/artifact-operations/sync`，`Idempotency-Key = operationId`。

```text
operationId  string   UUID v4，幂等键
kind         enum     CREATE | BIND | REMOVE（TRANSFER 在 v0.1.0 拒绝）
bapId        string   操作 BAP ID
txid         string   64 hex
rawTx        string   已签原交易 hex；raw / EF(BRC-30) / BEEF(BRC-62)
inscriptionId string? 非 CREATE 必填；CREATE 可由 rawTx 派生
origin       string?  可选，后端交叉校验
outpoint     string?  可选，后端交叉校验
# v0.1.0 不接受 target/TRANSFER
```

- 请求键集不增加 `format`。服务端按字节前缀识别：BEEF 以 `01 00 BE EF` 或 `02 00 BE EF` 开头；EF 在 4 字节版本后为 `00 00 00 00 00 EF`；其余按 raw。识别后交给 `ArtifactTransactionDecoder`。
- EF/BEEF 解析结果必须保留每个输入的 `sourceTransaction`/prevout（金额 + scriptPubKey）；raw 没有 prevout。prevout 只用于 BIND/REMOVE 的 owner 花费验签，不替代投影、Origin 或 ownership。
- 解析失败统一 422 `ARTIFACT_PROTOCOL_INVALID`；`reason=RAW_TX_INVALID` 表示格式已识别但交易坏，`reason=RAW_TX_FORMAT_UNSUPPORTED` 表示无法归入三种格式。`txid` 按解出的交易本体重算，不含 EF/BEEF 容器。

### 4.2 校验顺序

1. **请求形状**：键集、类型、`Idempotency-Key`、标识格式；非 CREATE 缺 `inscriptionId` → 400。
2. **格式识别与解析**：识别 raw/EF/BEEF；解析交易、提取 prevout、重算 txid、校验 `txid` 一致；失败 422。
3. **资产定位**：`OrdinalQueryPort` 解析 outpoint/Origin/Inscription ID；声明与 rawTx 的输出/花费交叉校验；不一致 422。
4. **协议**：`ArtifactProtocolVerifier` 扫描 `OP_0 OP_IF "ord"` envelope、单聪输出、内容类型；失败 422。
5. **签名/归属**：CREATE 由 `SigmaArtifactSignatureVerifier` 解析 SIGMA tape、计算三个哈希、验 BSM 签名并派生 `bapId`；BIND/REMOVE 由 `OwnWordBindingVerifier` 使用步骤 2 的 prevout 校验 BAP 签名、owner 花费/重锁与最新顺序。材料不足返回 `UNKNOWN` → 202；材料齐全但确定不成立 → 422。
6. **资格**：Creation 的资产可读；BIND/REMOVE 的 Origin/ownership/唯一性；编号状态不参与；失败 422（资格可用且确定不成立时）。
7. **幂等/冲突**：同 `operationId` 同 txid → 200；同键换 txid/内容 → 409；txid 已被其他 operation → 允许（多子操作）或按 kind 冲突规则处理。
8. **登记/写入**：先写 `artifact_operation`，再按 kind 写可写的投影；CREATE 201 还需 SIGMA 已验证并写 `artifact_projection`；任何后续失败保留操作记录并返回 202/503，不显示成功。

### 4.3 按 kind 的结果

| kind | 201 条件 | 202 条件 | 不写 |
| --- | --- | --- | --- |
| `CREATE` | SIGMA tape 完整且验签通过、签名地址派生 `bapId` 等于请求值、vin 有效、ord 信封/1-sat 输出成立，`artifact_projection` 写入成功 | SIGMA tape/字段缺失或不完整、owner 地址不可得、证据未齐 | 编号、Binding；201 也不写 `VERIFIED` ownership |
| `BIND` | EF/BEEF prevout 可得；owner 花费签名、BAP Binding 签名、重锁、Origin/outpoint、最新顺序验证通过；`artifact_binding` 写入成功 | raw 无 prevout、EF/BEEF prevout 不齐、签名/顺序证据未决 | 未验证的 `ACTIVE`、旧关联结束 |
| `REMOVE` | EF/BEEF prevout 可得；`UNBIND` 双签/重锁/顺序验证通过；当前关联转历史 | raw 无 prevout、EF/BEEF prevout 不齐、签名/顺序证据未决 | 未验证的关联结束 |
| `TRANSFER` | v0.1.0 不接受；返回 422 `ARTIFACT_OPERATION_UNSUPPORTED` | — | 接收地址写 owner、原关联失效 |

- CREATE 422：tape 完整但签名无效、地址派生不匹配、vin 越界、多段 tape、算法不是 BSM，或 ord/单聪/声明不一致；材料缺失只 202。
- BIND/REMOVE 422：prevout 齐备但 owner 花费签名、Binding 签名、重锁或声明确定不成立；prevout 缺失只 202。
- `201` 只表示“该操作可写的投影已写”，不表示编号分配、编号稳定、Current 或转账确认。
- `202` 只登记操作/证据，不写资产/关联/ownership 业务结论；前端只查询。
- `409` 保留已有关联/操作，不覆盖、不换键逃逸。
- `422` 是“可修正后重试”的拒绝，不是系统失败。

### 4.4 幂等与冲突

- 同一 `operationId` 同 txid：200 `replayed`，不重复写投影、不重复广播。
- 同一 `operationId` 换 txid/内容：409 `ARTIFACT_OPERATION_CONFLICT`。
- 同一 txid 不同 operationId：允许（一笔交易可承载多个子操作），不以 txid 做全局唯一。
- 同一资产或同一 BAP ID 存在未终结操作时，新的冲突写操作返回 409 / 或按 kind 拒绝；不乐观覆盖。
- 结果未知只查询原操作；不创建第二笔、不更换 operationId。

### 4.5 失败与未知

| 情况 | HTTP | 数据 | 用户可见 |
| --- | --- | --- | --- |
| 请求/格式非法 | 400 | 不写 | 就地修正 |
| raw/EF/BEEF 解析失败、txid/声明不一致 | 422 | 不写业务投影 | 失败与原因 |
| ord 协议/单聪不成立 | 422 | 只保留可写操作记录（可选） | 协议失败 |
| SIGMA/prevout 材料未齐 | 202 | 写 operation，证据状态待核实 | 待核实，只查询 |
| SIGMA/owner 花费签名等完整证据确定不成立 | 422 | 不写业务投影 | 失败与原因 |
| 编号/资格不成立 | 422 | 不写关联 | 资格原因 |
| 存储失败 | 503 | 不显示完成，保留恢复材料 | 重试 |
| 上游失败 | 502 | 保留引用，未知 | 重试/待核实 |
| 冲突 | 409 | 保留已有对象 | 冲突对象/先移除 |

### 4.6 OwnWord Binding 协议实现

Binding 交易由钱包构造和签名，后端只验证、索引和投影；协议语义见[核心认知 §7.14](核心认知-Artifact.md#714-ownword-binding-协议)、[决策记录](决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)。

**交易形态**

- 输入：Artifact 当前 1-sat 输出（outpoint `O`）+ 必要的手续费输入。
- 输出：新的 1-sat 输出 `O'` 锁给同一 owner；OP_RETURN Binding 载荷；找零。
- 不重铭刻、不改内容、不改 Origin；只改变当前 outpoint/sequence。

**载荷（逻辑字段）**

| 字段 | 校验 |
| --- | --- |
| `protocol`/`version` | 必须匹配 OwnWord Binding 版本；未知版本不得写 `ACTIVE` |
| `action` | `BIND`/`UNBIND` |
| `bapId` | 完整 BAP ID；与 BAP 签名、归属结果一致 |
| `origin` | Artifact 当前 Origin；与投影/链上观测一致 |
| `inscriptionId` | Artifact 身份；与 Origin 不互推 |
| `outpoint` | 本次交易花费的 Artifact 当前输出 `O`；必须等于投影 `current_outpoint`，新输出 `O'` 由交易派生 |
| `signature` | BAP 身份签名覆盖 canonical 载荷；owner 花费签名覆盖整笔交易 |

**prevout 来源**

- EF/BEEF 解析后，输入 `i` 的 prevout 取 `inputs[i].sourceTransaction.outputs[sourceOutputIndex]`，得到金额与 scriptPubKey。
- raw 没有 prevout，BIND/REMOVE 只登记 202；EF/BEEF 的 prevout 不齐同样 202。
- prevout 只用于 owner 花费签名与 `O` 的 1 sat/P2PKH 校验，不替代投影 `current_outpoint`、Origin 或 ownership 观测。

**验证顺序**

1. 解析 raw/EF/BEEF，校验 txid/输入输出、OP_RETURN 载荷与版本；从 EF/BEEF 取 prevout。
2. 找到输入 `O` 对应的 Artifact 投影/Ordinal 观测；校验 `O` 是当前 outpoint、1-sat 输出、Origin 一致。
3. 校验输出 `O'` 是同 owner 的 1-sat 输出；载荷 `outpoint` 等于 `O`；不允许改变 owner。
4. 校验 owner 花费签名（使用 `O` 的 prevout）与 BAP 签名（canonical 载荷）；材料缺失 → 202，确定无效 → 422。
5. 校验最新顺序：同一 BAP ID 的既有有效 `BIND` 早于本交易；同 Origin 的旧当前 BAP ID 早于本交易。
6. 写入 `artifact_operation`、`artifact_binding`、投影；旧 `ACTIVE` 转 `HISTORICAL`；`UNBIND` 结束当前；投影 `current_outpoint` 更新为 `O'`。
7. 发布 `EV-AR-03`；返回 200（幂等/重放）或 201（新绑定/结束）。

**规则**

- 编号状态不参与验证；`NUMBER_PENDING`/`RESOLVING`/`REORGED`/`UNVERIFIED` 均不阻止 `BIND`/`UNBIND`。
- 最新有效记录胜出；不要求载荷引用旧 Binding。
- 转移给其他 owner、Origin 失效、输出被其他交易花费 → 旧 Binding 转历史；新 owner 必须重新 `BIND`。
- 协议版本、字节编码、签名封装与测试向量以 Contracts §6.1–§6.10 为准；实现只用已冻结的 v1，不伪造样本。
- BIND 成功不自动把 `ownership_status` 写成 `VERIFIED`；owner 控制权仍由 OWNERSHIP 观测独立核实。
- `kind=TRANSFER` 不在 v0.1.0 接受范围；其余 kind 的同步按 §4.2/§4.3。

### 4.7 SIGMA 创建签名验证

CREATE 的身份签名验证由 `SigmaArtifactSignatureVerifier`（adapter）承担，编码与哈希规则以 [Contracts §6.11](../../contracts/artifact/Contracts-Artifact-v0.1.0-20261205.md) 为准。本小节只写后端验证与写入口径。

**验证步骤**

1. 用 `ArtifactProtocolVerifier` 定位 ord 信封所在输出，确认 1 sat；取得该输出完整 scriptPubKey。
2. 在 scriptPubKey 尾部定位 SIGMA tape：分隔符（输出含 `OP_RETURN` 时为 push `0x7c`，否则 `OP_RETURN`）+ push `SIGMA`/`BSM`/地址/65 字节签名/vin。tape 缺失或 push 不完整 → 202 `evidence-pending`，不写投影。
3. 校验算法为 `BSM`、签名为 65 字节、地址为主网 Base58Check、vin 为合法输入下标；tape 完整但任一字段确定不成立 → 422。
4. 计算 `scriptPrefix`（去掉分隔符与 tape）、`inputHash=SHA256(outpointBytes(vin))`、`dataHash=SHA256(scriptPrefix)`、`messageHash=SHA256(inputHash || dataHash)`。
5. 将 65 字节签名转 Base64 后调用 `AipHelper.verifySign(address, sigBase64, messageHash)`；同时要求 `BapId.derive(address)` 等于请求 `bapId`。签名失败或地址不匹配 → 422 `ARTIFACT_SIGNATURE_INVALID`。
6. 验证通过后写 `artifact_projection`；写入成功才返回 201。写入失败按 §4.5 返回 503，不部分覆盖。

**201 投影口径**

| 字段 | 值 |
| --- | --- |
| `inscriptionId` / `origin` / `currentOutpoint` | 同一个 `txid_vout`（ord 信封所在输出） |
| `contentType` | ord 信封声明的 MIME |
| `contentUri` | Inscription ID 原值，由受控内容源解析 |
| `owner` | 铭文 1-sat 输出的 P2PKH 地址；非 P2PKH 按 202，不写占位 |
| `creatorBapId` | SIGMA 签名地址经 `BapId.derive` 得到的 BAP ID |
| `createdAt` / `observedAt` | 创建交易的证据观测时点；不用草稿或响应时间补造 |
| `status` | `CREATED` |
| `ownershipStatus` | `PENDING` |
| `coverage` | `PARTIAL` |
| `ordinalNumber` / `currentSequence` / `inscriptionName` / `mapName` | 只有证据确定时才写，否则 `null` |

- 201 不写编号、不写 Binding、不把 `ownershipStatus` 写成 `VERIFIED`。
- SIGMA 验证通过但投影写入失败：保留原投影，返回 503；操作记录可保留。
- BIND/REMOVE 不走本小节；它们的 owner 花费验签见 §4.6。


## 5. 观测、投影与重建

### 5.1 编号观测

`POST /api/v1/artifacts/{inscriptionId}/observations`，`{kind: "NUMBER"}`。

1. 读取投影与上次成功观测。
2. `InscriptionNumberQuery`（pending）或 Chain Query 读取编号/确认数/主链归属/reorg。
3. 成功：写 `observation_success=1` 观测，按六值状态返回 200；失败/来源不可用：写 `observation_success=0` 诊断，当前结论保持最近成功，返回 202。
4. 当前结论查询只取最近成功观测；`NUMBER_REORGED`/`NUMBER_UNVERIFIED` 不覆盖历史成功值作为当前事实。

### 5.2 ownership 观测

`POST /api/v1/artifacts/{inscriptionId}/observations`，`{kind: "OWNERSHIP"}`。

1. `OrdinalQueryPort` 读取当前 outpoint、owner、Origin、历史/花费与覆盖。
2. 成功写 ownership 四值之一并返回 200；来源不可用写诊断观测并返回 202。
3. `owner` 与 `ownershipStatus` 只在 `VERIFIED` 时转为已核实；`PENDING` 保留上次观测与时点，不当作不持有。CREATE 201 写入的 owner 只是创建证据，不能把 `PENDING` 覆盖成 `VERIFIED`。
4. 转移输出进入大于 1 satoshi 输出 → `ORIGIN_INVALID`；不删除资产。

### 5.3 投影写入

- 按 `inscription_id` 幂等覆盖；`origin` 只在当前范围唯一。
- `status` 只写 `CREATED`；DRAFT/CREATING/CANCELLED/FAILED/UNKNOWN 是前端操作态，不写服务端投影。
- `creator_bap_id` 由已验证 SIGMA 签名地址经 `BapId.derive` 写入；缺失为 `null`，不用 owner、AIP-only 签名或自报字段补。
- CREATE 201 的 `owner` 取铭文 1-sat 输出 P2PKH 地址，`ownership_status=PENDING`、`coverage=PARTIAL`；BIND/REMOVE 成功不自动改 `VERIFIED`。
- `content_uri` 存 Inscription ID 原值，作为受控内容源引用；不存外部 URL。
- `number` 不入投影；读取时 join 最近成功观测。
- `network`/`scope` 必填；主网与模拟/不同 scope 不混用。
- 写入失败保留原投影并返回 503；不部分覆盖。

### 5.4 重建

- 重建输入：`artifact_operation` 证据引用、编号观测、ownership 观测、Identity 归属结果。
- 按 `inscription_id`/`bap_id` 幂等重放；重建期间保留旧投影并标待核实；不清 `artifact_operation`。
- 重建与既有投影冲突：保留各来源证据，标 `CONFLICT`，不选最后写入。
- 重建按 OwnWord Binding 证据重放 `artifact_binding`；不修改链上协议记录。

### 5.5 并发

- 同一 `operationId` 单写者；同一资产编号观测按 `inscription_id` 串行追加。
- 投影写入用主键/唯一索引兜底；不开多表事务。
- 多标签页/多请求由 `operationId` 与唯一约束收敛；未知相位不重写。

## 6. 读侧

### 6.1 详情

`GET /api/v1/artifacts/{inscriptionId}`

1. 校验 `inscriptionId`（`txid_vout`）；非法 400。
2. 读 `artifact_projection`；未登记 404（**不表示链上不存在**）；存储失败 503。
3. join 最近成功编号观测、`artifact_binding` 当前/历史、证据引用与历史。
4. 组装 `ArtifactDetailView`：`artifactRef`、`number`、`association`、`content`（类型+引用，不内联）、`ownership`、`proofRefs`、`history[]`、`observation`。
5. `meta.source`/`observedAt`/`coverage` 取投影与观测来源；未知字段显式 `null`，不省略。

读侧不触发上游查询；详情读取本身不证明 ownership、编号稳定或 Binding 有效。

### 6.2 库存

`GET /api/v1/artifact-inventory?bapId={bapId}`

1. 校验完整 BAP ID；非法 400。
2. 读 `artifact_binding` 当前/历史，按 `bapId` 派生 current/history。
3. **不返回钱包持有字段**；`held` 由前端钱包 `listOutputs` 合并。
4. 空数组表示“已核实无关联历史”；读取失败 503，不返回空库存。
5. `meta` 带来源、覆盖、时点。

### 6.3 数字 ID 查找

`GET /api/v1/artifacts/by-number/{number}`

1. 路径只接受十进制数字串（`#` 由前端剥离；前导零/负数/小数/科学计数法/分隔符等由前端或后端判 400 `INVALID_NUMBER`）。
2. `InscriptionNumberQuery`（pending）定位编号 → Inscription ID/Origin；源不可用 202 `UNVERIFIED`。
3. 读投影；无资产 404 `ARTIFACT_NOT_FOUND`（不表示编号不存在）。
4. 核验 Origin 与当前 `ACTIVE`；无关联返回 `UNASSOCIATED`，有关联返回 `FOUND` + BAP ID。
5. 来源错误 502 `UPSTREAM_UNAVAILABLE`，与未找到分开；`data.result` 为主分流字段。
6. 不提供未经核实的身份跳转。

### 6.4 `meta`、覆盖与未知

- 成功 `{data, meta}`；错误 `{error{code,retryable,field}, meta}`；`meta` 键序固定 `requestId, network, respondedAt, source, observedAt`，Artifact 追加 `scope`、`coverage`。
- `coverage` 固定 `COMPLETE / PARTIAL / UNKNOWN / CONFLICT`；`UNKNOWN` 不等于空结果。
- `source` 取投影/观测来源（`storage`、`ordfs`、`indexer` 等）；来源不可用时 `source`/`observedAt` 显式 `null`，不用响应时间冒充观测时间。
- `retryable = status >= 500`；前端不重算。

### 6.5 读侧失败矩阵

| 场景 | HTTP | 数据 | 禁止 |
| --- | --- | --- | --- |
| 投影/索引读取失败 | 503 | 不返回空对象 | 显示为空库存/不存在 |
| 未登记 | 404 | 错误码 | 声称链上不存在 |
| 编号源不可用 | 202 | `UNVERIFIED` + 上次成功观测 | 伪造编号/稳定 |
| ownership 未知 | 200 字段或 202（观测） | 保留上次观测 | 当作不持有 |
| 来源冲突 | 200 + `coverage=CONFLICT` 或 502（上游） | 各来源差异 | 静默择一 |
| 详情内容不可预览 | 200 | 类型+占位 | 内联执行 HTML/SVG/脚本 |

### 6.6 内容读取

`GET /api/v1/artifacts/{inscriptionId}/content`

1. 校验 `inscriptionId`；未登记 404。
2. 读投影 `contentType`；只允许 `image/png`、`image/jpeg`；其他类型 415 `UNSUPPORTED_CONTENT_TYPE`；`contentUri` 缺失 404。
3. 通过 `ArtifactContentReader` 从受控内容源读取字节；超时/上游失败 502；读取失败 503。
4. 校验字节上限（v0.1.0 建议 2 MiB，超出 413）与文件头/解码；失败 415 或 422，不返回原字节。
5. 响应 `Content-Type`、`Content-Length`、`Cache-Control`、`X-Content-Type-Options: nosniff`；不返回 HTML/SVG/脚本，不跟随外部重定向，不内联执行。
6. 前端只用 `<img>` 展示静态 PNG/JPEG；失败显示类型与占位，不替换用户内容。

内容读取不改变 Origin、编号、ownership 或 Binding；不可预览不等于资产无效。


## 7. 接口与错误

### 7.1 API 全景

| 编号 | Method | Path | 成功 | 幂等 | 触达上游 |
| --- | --- | --- | --- | --- | --- |
| `F-API-AR-01` | GET | `/api/v1/artifacts/{inscriptionId}` | 200 | 安全方法 | 否 |
| `F-API-AR-02` | GET | `/api/v1/artifact-inventory` | 200 | 安全方法 | 否 |
| `F-API-AR-03` | GET | `/api/v1/artifacts/by-number/{number}` | 200/202 | 安全方法 | 是（编号源） |
| `F-API-AR-04` | POST | `/api/v1/artifact-operations/sync` | 200/201/202 | `operationId` | 是（证据/Ordinal） |
| `F-API-AR-05` | GET | `/api/v1/artifact-operations/{operationId}` | 200 | 安全方法 | 否 |
| `F-API-AR-06` | POST | `/api/v1/artifacts/{inscriptionId}/observations` | 200/202 | `(inscription_id, observed_at, source)` 收敛 | 是（编号/Ordinal） |
| `F-API-AR-07` | GET | `/api/v1/artifacts/{inscriptionId}/content` | 200/404/413/415/502/503 | 安全方法 | 是（内容源） |

### 7.2 状态码语义

- `200`：已核实读取、幂等重放或观测成功写入。
- `201`：新可写证据已登记（CREATE 的 SIGMA 验证与资产投影；BIND/REMOVE 的 prevout、双签与重锁通过后的首次绑定/解绑）。`200` 用于幂等重放。
- `202`：已受理但业务结论未成立（SIGMA/prevout 材料未齐、证据未齐、Binding/ownership 未完成）；观测端点允许追加失败诊断，不覆盖最近成功。
- `400`：请求形状/标识/数值非法。
- `404`：本平台投影或操作未登记，不表示链上不存在。
- `409`：`operationId`/唯一性冲突；保留已有对象，不覆盖。
- `413`：POST 请求体超 6 MiB（过滤器直写，无 `field`）或内容读取超预览上限（`CONTENT_TOO_LARGE`）。
- `415`：内容读取类型不是静态 PNG/JPEG，或解码失败（`UNSUPPORTED_CONTENT_TYPE`）。
- `422`：raw/EF/BEEF 解析、协议、资格、SIGMA/owner 花费签名（材料齐全且确定 invalid）、地址、声明资产不一致，或 `TRANSFER` 不在 v0.1.0 范围（`ARTIFACT_OPERATION_UNSUPPORTED`）；可修正后重试。
- `502`：上游不可用（未知）。
- `503`：本仓存储不可用，`retryable=true`。

### 7.3 错误码（frozen v1）

| 状态 | 错误码 | 触发 |
| --- | --- | --- |
| 400 | `INVALID_REQUEST`/`INVALID_IDENTIFIER`/`INVALID_NUMBER` | 键集、标识、数字 ID |
| 404 | `ARTIFACT_NOT_FOUND`/`ARTIFACT_OPERATION_NOT_FOUND` | 本平台未登记 |
| 409 | `ARTIFACT_OPERATION_CONFLICT`/`ARTIFACT_BINDING_CONFLICT` | 幂等键/唯一性冲突 |
| 422 | `ARTIFACT_PROTOCOL_INVALID`/`ARTIFACT_ELIGIBILITY_FAILED`/`ARTIFACT_SIGNATURE_INVALID`/`INVALID_ADDRESS`/`ARTIFACT_OPERATION_UNSUPPORTED` | raw/协议/资格/SIGMA 或 owner 签名/地址/声明不一致，或 v0.1.0 不支持的 Transfer |
| 202 | `ARTIFACT_ATTRIBUTION_UNKNOWN`/`ARTIFACT_EVIDENCE_PENDING` | 材料未齐、证据未齐、Binding/ownership 未完成 |
| 502 | `UPSTREAM_UNAVAILABLE` | 上游失败 |
| 503 | `STORAGE_UNAVAILABLE` | 存储失败 |
| 415 | `UNSUPPORTED_CONTENT_TYPE` | 内容不是静态 PNG/JPEG，或解码失败 |
| 413 | `CONTENT_TOO_LARGE` | 内容超过预览上限（建议 2 MiB） |

- 错误码以 Contracts §5.1 为准；实现与冻结稿不一致按缺陷处理，不新增第二套码字。
- `error.details` 只对 409/422 提供 `reason`/`conflict`；前端按冻结形状消费。
- 错误分支不返回 `data`；前端先看 `data.result`/`data.status` 再用 `error.code`。

## 8. 一致性、幂等与事务

| 对象 | 必须同时正确 | 事务/唯一约束 | 失败处理 |
| --- | --- | --- | --- |
| 操作受理 | `operationId`、txid、kind、bapId、证据状态 | `artifact_operation` 主键；同键同 txid 200 | 写失败 503，不显示完成 |
| 投影 | `inscription_id`、origin、owner、status、network/scope | 主键 + origin 唯一；幂等覆盖 | 保留原投影，不部分覆盖 |
| 编号观测 | 成功/失败观测、观测时点、当前结论 | 主键 + `(inscription_id, observed_at, source)` 唯一 | 只追加；失败不覆盖成功 |
| 关联索引 | `ACTIVE` 双向唯一、结束原因、证据 | `binding_id` 主键 + 部分唯一 | 验证后写入；不乐观替换 |
| 重建 | 证据引用、投影键、覆盖 | 幂等重放 | 冲突保留各来源，不选最后写入 |

- 本域不开跨表/跨上下文事务；单表单次幂等写入，唯一索引兜底。
- 一笔交易多个子操作：每个子操作独立 `operationId`，txid 不唯一。
- 结果未知：保留原 operation/证据引用，不创建第二笔，不更换 operationId。
- 不把本地 Journal/受理记录当链上事实；投影可重建，操作记录不可重建。

## 9. 安全与权限

- 后端不接收私钥，不构造/签名/广播交易；`rawTx` 只解析与校验 TxID/结构，EF/BEEF 的 prevout 只作验签材料。
- 不访问钱包、不持有 BAP 密钥、不自行判定归属；创建归属由 SIGMA 签名地址经 Identity 既有 `BapId.derive` 派生，Binding 归属由 BAP 签名验证，均不新增地址映射。
- 公开响应不回传 rawTx、授权原文、内部原因原文、账户标识或存储细节。
- POST 沿用 `RequestBoundary`：Origin 白名单 + 6 MiB；错误信封无 `field` 的过滤器分支保持既有差异。
- 未验证证据不写 `ACTIVE`、不把 `ownership_status` 写成 `VERIFIED`、不伪造编号/稳定/TxID；未知一律降级。
- 日志只记录 `operationId`、`txid`、`bapId`、`inscriptionId`、交易格式、状态码与来源，不记录 rawTx 原文/密钥/授权原文。

## 10. 决策记录

| 编号 | 决策 | 替代方案 | 不选原因 |
| --- | --- | --- | --- |
| `D-AR-BE-01` | 新 artifact sync 端点 | 扩 SDK classifier 复用 `/transactions/sync` | 改变已冻结同步语义、需 SDK 发版 |
| `D-AR-BE-02` | 无可写业务聚合 | 建 Artifact/Binding 聚合 | 链上事实写侧不在本域；OwnWord Binding 协议已裁决 |
| `D-AR-BE-03` | CREATE 201、BIND/REMOVE 201 | 所有 kind 都 201 | 会宣称未完成的关联/转移成功 |
| `D-AR-BE-04` | 观测成功/失败分列 | 当前结论取最新观测 | 失败观测会覆盖上次成功 |
| `D-AR-BE-05` | Binding active，协议验证后写 ACTIVE | 本地库直接写 ACTIVE | 数据库记录不能替代链上协议与双签 |
| `D-AR-BE-06` | SIGMA 创建签名 verifier + Binding 双签 verifier | 复用 AIP-only `identitySignature` | SIGMA/普通转移不适用，且 reader 可能误报 valid |
| `D-AR-BE-07` | 读侧不实时查链 | 读时回源 | 读可用性与上游耦合；未知无法稳定表达 |
| `D-AR-BE-08` | 4 张 active 表 | 复用 `bsocial_tx_record` | 语义不同，污染内容表；SQL 归属混乱 |
| `D-AR-BE-09` | error.details 冻结 | 只返回 code/field | 409/422 无法携带冲突/资格原因，前端无法修正 |
| `D-AR-BE-10` | Contracts 冻结 v1 | 先写代码后改契约 | 错误码/fid 冻结前无法回退，违反 Contracts 规则 |
| `D-AR-BE-14` | raw/EF/BEEF 三格式由服务端识别 | 请求增加 `format` 字段 | 改变请求键集与前端契约；EF/BEEF 自描述可识别 |

## 11. 影响面与回滚

| 类别 | 新增/改动 | 影响 |
| --- | --- | --- |
| 代码 | `artifact` 包、4 张 active 表、store-sql 窄接口、7 条冻结路由、`ArtifactTransactionDecoder`、`SigmaArtifactSignatureVerifier` | 现有 identity/content/transaction 类与 7 条路由不变 |
| OpenAPI | `EXPECTED_PATHS` 7→14、`OPERATION_METHODS` 增 7、`EXPECTED_TAGS` 增 `Artifact`、`info.description`/`x-api-panorama` 同步 | 未实现前不改测试 |
| 数据 | 新增 4 张 `artifact_*` 表 | 不修改既有 8 表；DDL 手工执行 |
| 代理/前端 | 前端需放行 7 条路径与两个 POST | 后端未上线时前端契约门禁关闭 |
| 回滚 | 删除 `artifact` 包、路由、4 张 active 表、OpenAPI 测试改动 | 既有数据、投影、路由不受影响；未执行的 DDL 无需回滚 |

- 前后端需成对发布；只发布后端不宣称产品可用。
- 未执行的 DDL 不产生迁移；若已执行，按人工 DDL 回滚并保留审计。

## 12. 验收标准

状态均为设计级/未执行；不表示已通过。需求编号沿用 A01–A09、核心 §11、`artifact.feature`。

| 来源 | 后端落点 | 用例/测试 seam | 状态 |
| --- | --- | --- | --- |
| A01 工作台 | `F-API-AR-02`、`F-API-AR-01` | `ListArtifactInventoryUseCaseImplTest`、`ArtifactControllerTest` | 设计级 |
| A02 草稿 | 无后端落点（前端） | 前端承接 | 设计级 |
| A03 创建/Review | `F-API-AR-04`（CREATE，SIGMA 201）、`F-API-AR-05` | `SigmaArtifactSignatureVerifierTest`、`SyncArtifactOperationUseCaseImplTest` | 设计级 |
| A03a CREATE 交易格式 | `F-API-AR-04`（raw/EF/BEEF） | `ArtifactTransactionDecoderTest`、`ArtifactOperationControllerTest` | 设计级 |
| A03b Yours 1Sat parity | `F-API-AR-04`（CREATE 对照） | test-java `artifact_v010` 的 parity/双向验签 | 设计级（需夹具） |
| A04 详情/Proof | `F-API-AR-01`、`F-API-AR-07`（静态图片） | `ReadArtifactUseCaseImplTest`、内容读取测试 | 设计级 |
| A05 编号 | `F-API-AR-06`（NUMBER）、`F-API-AR-03` | `ObserveArtifactUseCaseImplTest`、`NumberStatePolicyTest` | 设计级 |
| A06 Current | `F-API-AR-04`（BIND，EF/BEEF prevout + OwnWord 协议验证） | `BindingEligibilityPolicyTest`、`OwnWordBindingVerifierTest`、`SigmaArtifactSignatureVerifierTest` | 设计级 |
| A06a BIND/REMOVE 201 | `F-API-AR-04`、`F-API-AR-05`；投影 outpoint 更新 | `SyncArtifactOperationUseCaseImplTest`、`OwnWordBindingVerifierTest`、DB 断言 | 设计级（需夹具） |
| A07 转移 | 无（v0.1.0 不交付） | v0.1.1 | 设计级；v0.1.1 |
| A08 无效关联 | `F-API-AR-04`（REMOVE/UNBIND，OwnWord 协议验证） | `BindingUniquenessPolicyTest`、`OwnWordBindingVerifierTest` | 设计级 |
| A09 查找 | `F-API-AR-03` | `ResolveArtifactByNumberUseCaseImplTest` | 设计级 |
| X03 存储失败 | 503 不显示完成 | `SqlArtifactOperationRepositoryTest` | 设计级 |
| X04 多笔/历史签名 | 子操作独立、证据引用 | `ArtifactOperationTest` | 设计级 |
| X05 未知 | 202 只查询 | `SyncArtifactOperationUseCaseImplTest` | 设计级 |
| 核心 §11 2/4/5/12–15/28–47 | 读/写/观测/资格策略；45–47 为 SIGMA、EF/BEEF 与 Yours parity | 对应单测/契约快照；UI-only 前端承接 | 设计级 |
| `artifact.feature` 2 场景 | 编号未分配阻止关联、owner 不推导 Binding | `BindingEligibilityPolicyTest`、`ReadArtifactUseCaseImplTest` | 设计级 |

验证方法：domain 单测、app mock 端口、web MockMvc、OpenAPI 契约测试、persist 行映射/部分唯一索引、架构规则；固定基线后以“0 新增失败”判定。本文不预填已执行结果。

**已知降级/未覆盖**：SIGMA 与 Binding 的真实交易向量、Yours parity 夹具尚未取得；`TRANSFER` 在 ownership 观测前只 202；编号 6 值在源关闭前恒 `UNVERIFIED`；钱包 inscribe/SIGMA 签名能力未接入时前端入口保持门禁。`SigmaArtifactSignatureVerifier` 设计已关闭，但实现与 201 证据未执行。

## 13. 待确认与负责人

| 编号 | 事项 | 拥有方 | 关闭证据 |
| --- | --- | --- | --- |
| `OQ-BE-AR-01` | 4 张 active 表的 DDL/索引/执行 | 平台存储负责人 + 本仓 | DDL 评审与执行记录、重建演练 |
| `OQ-BE-AR-02` | 新 sync 端点形态、6 MiB/hex 体积、多子操作 txid | 本仓 + Contracts | 端点冻结、体积核算、幂等/冲突样例 |
| `OQ-BE-AR-03` | 编号查询（SUP-10） | metanet4j | 编号/确认/reorg/错误样例 |
| `OQ-BE-AR-04` | OwnWord Binding 协议编码/版本/验证器与双唯一样例 | 本仓 + Contracts | 协议冻结、验证器、正反与转移失效样例 |
| `OQ-BE-AR-05` | 幂等键与受理回执 | Contracts + 本仓 | 双键语义样例 |
| `OQ-BE-AR-06` | Identity 可用性/销毁端口 | Identity | 端口实现与 fail-closed 样例 |
| `OQ-BE-AR-07` | 库存 held 合并口径 | Contracts + 前端 | held 字段/覆盖样例 |
| `OQ-BE-AR-08` | 受限内容读取端点、字节上限、格式/解码与恶意内容 fixtures | 前端 + 本仓 | 内容端点契约、安全测试与浏览器验证 |
| `OQ-BE-AR-09` | 事件 schema/归属 | Contracts + 核心维护人 | schema/幂等/EV-ID-08 裁决 |
| `OQ-BE-AR-10` | fid/错误码冻结 | Contracts | 冻结清单与 OpenAPI 测试 |
| `OQ-BE-AR-11` | 创建交易 SIGMA 验签的**实现与真实向量**：`SigmaArtifactSignatureVerifier`、`BapId.derive` 地址派生、Node/Java 双向验签、Yours parity，以及现有 `WhatsOnChainTransactionReader.identitySignature` 空输出误报 `valid` 的修正；设计口径已由 2026-12-05 决策关闭 | Wallet Adapter + Identity + 本仓 | SIGMA 正反向量、EF/BEEF 样例、parity 逐字节比对与 reader 误报修复记录 |
| `OQ-BE-AR-12` | Ordinal 上游可用性/配额/404 vs 故障 | Chain Query/运维 | 固定响应与 fixture |
| `OQ-BE-AR-13` | Transfer v0.1.1：普通转移身份签名、新鲜输出和关联重验 | Wallet Adapter + 本仓 | v0.1.1 真实转移样例与验收 |
| `OQ-BE-AR-14` | Yours 对照基线与 test-java `artifact_v010`：锁定 `@1sat/actions` 0.0.235、`@1sat/templates` 0.0.44、`@bsv/sdk` 2.8.11 | 测试工程 + Contracts | parity fixture、Node/Java 双向验签、CREATE/BIND/REMOVE 201 与 DB 证据 |

## 14. 依据

- 产品与领域：[核心认知-Artifact](核心认知-Artifact.md)、[领域设计-Artifact-v0.1.0](领域设计-Artifact-v0.1.0-20261205-145354.md)、[共有核心认知](../核心认知-共有.md)、[Identity 核心认知](../identity/核心认知-Identity.md)、[支撑域设计](../supporting/领域设计-支撑域-20261118-141904.md) §7/§10。
- 代码结构：[后端代码结构设计](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md)；[Identity 代码结构设计](../../backend/identity/代码结构设计-Identity-v0.1.0-20261126-163000.md)；[Content 代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)；[平台 PostgreSQL 存储设计](../../backend/存储-PostgreSQL平台-v0.6.0-20261202-0055.md)。
- 契约与验收：[Contracts](../../contracts/README.md)、[artifact.feature](../../contracts/acceptance/artifact.feature)、[OpenAPI 入口](../../contracts/openapi/README.md)。
- 决策与基线：[决策记录：OwnWord Binding 协议与 v0.1.0 Artifact 范围](决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)、[决策记录：Artifact 交易格式与 SIGMA](决策记录-Artifact交易格式与SIGMA-v0.1.0-20261205.md)、[ADR-002](../../decisions/ADR-002-交易执行归属钱包-20261119-140000.md)、[v1.0.0 清单](../../versions/v1.0.0.yaml)；当前四仓基线见清单。
- 协议：[1Sat Ordinals 术语](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/readme/terms.md)、[OrdFS](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/ordfs.md)、[ord schema type](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/adding-metadata/ord-schema-type.md)、[BAP 协议](../../../../../reference/bap-master/bap-master/PROTOCOL.md)、[1sat-sdk Ordinal Actions](../../../../../reference/1sat-sdk/packages/actions/src/ordinals/index.ts)、[Sigma 签名](../../../../../reference/1sat-sdk/packages/actions/src/signing/sigma.ts)、[1Sat Sigma 模板](../../../../../reference/1sat-sdk/packages/templates/src/bitcom/sigma.ts)、[Java Sigma](../../../../../backend/metanet4j-sdk/src/main/java/com/metanet4j/sdk/sigma/Sigma.java)、[Yours 交易格式解析](../../../../../reference/yours-wallet-main/yours-wallet-main/src/utils/tools.ts)、[Yours Provider 文档](../../../../../reference/yours-wallet-main/yours-wallet-main/docs/provider-api.md)。
