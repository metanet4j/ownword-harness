# 实现设计：Artifact 读写与投影（v0.1.0）

> 状态：needs-review。本文是 Artifact 的**后端实现设计**，描述读写行为、接口、持久化、投影、幂等与验收；代码落包/落类见[代码结构设计](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md)，产品事实见[核心认知](核心认知-Artifact.md)，领域编排见[领域设计](领域设计-Artifact-v0.1.0-20261205-145354.md)。
> 产品目标：`v0.1.0`，属于当前 v0.1.0 设计范围；[决策记录](决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)确定 OwnWord Binding 上链、编号不阻塞、v0.1.0 不含 Transfer、图片可预览；A01–A09 行为依据为[Artifact 历史 PRD（原 v0.3.0 命名）](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md)，不另立产品版本。
> 基线（取证时点 2026-12-05）：根 `5dd7ce6`、原型 `7e093a0`、前端 `5892328`、后端 `280ecfe`；四仓均在 `dev`，最新 dev **无 Artifact 业务代码、路由、表、测试**。
> 契约状态：7 条 API、错误码与 `fid` 均为 proposed；Contracts 冻结前只做无 HTTP 的内部模型/端口/测试桩，不写注解或修改 `OpenApiContractTest`。
> 边界：不构造、签名或广播交易；不访问钱包；OwnWord Binding 协议按用户 2026-12-05 裁决实现（[决策记录](决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)），不宣称公开标准；内容读取只服务静态 PNG/JPEG 预览；不把接收、编号稳定或本地投影当成业务成功。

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
| `D-AR-BE-01` | 新增 `POST /api/v1/artifact-operations/sync`，不复用 `/transactions/sync` | SDK 分类器无 Ord 分支；Ord 交易经现有同步会 422/未归属 | 新端点、新幂等键、Contracts 待冻结 |
| `D-AR-BE-02` | 本域没有可写业务聚合，只写证据引用、可重建投影与操作受理 | 链上事实写侧归 Wallet/Transaction/Chain Query；OwnWord Binding 协议由本域验证并索引 | 投影可重建；数据库记录不替代链上协议 |
| `D-AR-BE-03` | `CREATE` 证据充分 201；`BIND/REMOVE` 经 OwnWord Binding 验证后 200/201；`TRANSFER` 在 v0.1.0 不接受 | Binding 协议已裁决；Transfer 下放 v0.1.1 | Current 可用；Transfer 入口关闭 |
| `D-AR-BE-04` | 编号观测按“最近成功观测”取当前结论，失败观测只作诊断 | 查询失败不能覆盖上次成功结果 | 观测表需 `observation_success` |
| `D-AR-BE-05` | `artifact_binding` active：由 OwnWord Binding 交易验证后写入 `ACTIVE`，最新有效记录胜出 | 协议已裁决，必须实现 | 4 张 active 表；Current 可写 |
| `D-AR-BE-06` | Binding 双签由 `OwnWordBindingVerifier` 验证；创建交易的 SIGMA/身份签名仍需 `ArtifactSignatureVerifier`（pending）；禁止用 AIP-only `identitySignature` 替代 | Binding 协议已定义；创建签名封装仍未闭环 | Binding 可写；创建在 verifier 关闭前按门禁/202 |
| `D-AR-BE-07` | 读侧只读投影，不实时查链；观测/查找才触达上游 | 读可用性与上游故障解耦；未知可表达 | 详情/库存 200 + coverage；查找 502 独立 |
| `D-AR-BE-08` | 4 张 active 表；SQL/DDL 只在 store-sql，手工执行 | 平台存储约定；避免第二套 SQL 与自动迁移 | 需存储负责人裁决 `OQ-BE-AR-01` |
| `D-AR-BE-09` | 错误详情 `error.details` 仅对 Artifact proposed | 409/422 需带冲突对象/资格原因 | Contracts 冻结前前端只显示 code/field |
| `D-AR-BE-10` | Contracts 冻结是 P2/P3 进入条件 | 7 条 API、错误码、fid 未冻结 | 冻结前只做内部模型/端口/测试桩 |
| `D-AR-BE-11` | OwnWord Binding 协议按“花费重锁、BAP 签名内容、owner 花费签名整笔交易、最新胜出、转移失效”实现 | 用户 2026-12-05 裁决 | 新增协议验证器与 4 张表之一 |
| `D-AR-BE-12` | v0.1.0 不交付 Transfer，`kind=TRANSFER` 不接受 | 普通转移身份签名未闭环 | 转移入口关闭，v0.1.1 再开 |
| `D-AR-BE-13` | 新增受限内容读取，仅静态 PNG/JPEG | 用户裁决满足 A04 图片预览 | 新增内容端点与代理放行 |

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

## 2. 模块与职责

代码结构、包名、类名与端口签名以[代码结构设计](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md) §1–§5 为准；本节只写行为归属，不重复类清单。

| 行为 | Web | App UseCase | Domain 策略 | 端口/持久化 |
| --- | --- | --- | --- | --- |
| 详情读取 | `ArtifactController.detail` | `ReadArtifactUseCase.read` | `BapNFT`/`ArtifactProof` 组合校验 | `ArtifactProjectionReader`、`ArtifactBindingReader` |
| 库存读取 | `ArtifactController.inventory` | `ListArtifactInventoryUseCase.list` | 关联状态派生 | `ArtifactBindingReader` |
| 数字 ID 查找 | `ArtifactController.byNumber` | `ResolveArtifactByNumberUseCase.resolve` | `NumberLookupResult`、输入解析 | `InscriptionNumberQuery`(pending)、投影/关联读 |
| 操作同步 | `ArtifactOperationController.sync` | `SyncArtifactOperationUseCase.sync` | `ArtifactProtocolVerifier`、`ArtifactSignatureVerifier`、归属/资格策略 | `OrdinalQueryPort`、`IdentityAttributionPort`、`TransactionEvidenceReader`、3 个 Repository |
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
rawTx        string   已签原交易 hex
inscriptionId string? 非 CREATE 必填；CREATE 可由 rawTx 派生
origin       string?  可选，后端交叉校验
outpoint     string?  可选，后端交叉校验
# v0.1.0 不接受 target/TRANSFER
```

### 4.2 校验顺序

1. **请求形状**：键集、类型、`Idempotency-Key`、标识格式；非 CREATE 缺 `inscriptionId` → 400。
2. **原交易**：解析 rawTx、重算 txid、校验 `txid` 一致；失败 422。
3. **资产定位**：`OrdinalQueryPort` 解析 outpoint/Origin/Inscription ID；声明与 rawTx 的输出/花费交叉校验；不一致 422。
4. **协议**：`ArtifactProtocolVerifier` 扫描 `OP_0 OP_IF "ord"` envelope、单聪输出、内容类型；失败 422。
5. **归属/签名**：`IdentityAttributionPort` + `ArtifactSignatureVerifier`（创建，pending）；BIND/REMOVE 走 `OwnWordBindingVerifier` 校验 BAP 签名、owner 花费/重锁、最新顺序；材料不足返回 `UNKNOWN`，不判失败。
6. **资格**：Creation 的资产可读；BIND/REMOVE 的 Origin/ownership/唯一性；编号状态不参与；失败 422（资格可用且确定不成立时）。
7. **幂等/冲突**：同 `operationId` 同 txid → 200；同键换 txid/内容 → 409；txid 已被其他 operation → 允许（多子操作）或按 kind 冲突规则处理。
8. **登记/写入**：先写 `artifact_operation`，再按 kind 写可写的投影；任何后续失败保留操作记录并返回 202/503，不显示成功。

### 4.3 按 kind 的结果

| kind | 201 条件 | 202 条件 | 不写 |
| --- | --- | --- | --- |
| `CREATE` | 创建交易/资产证据可核实，`artifact_projection` 写入成功 | 归属未知、签名 verifier 未关闭、证据未齐 | 编号、Binding、owner 更新 |
| `BIND` | 双签、重锁、Origin/outpoint、最新顺序验证通过，`artifact_binding` 写入成功 | 签名/顺序/证据未决 | 未验证的 `ACTIVE`、旧关联结束 |
| `REMOVE` | `UNBIND` 双签/重锁/顺序验证通过，当前关联转历史 | 签名/顺序/证据未决 | 未验证的关联结束 |
| `TRANSFER` | v0.1.0 不接受；返回 422 `ARTIFACT_OPERATION_UNSUPPORTED` | — | 接收地址写 owner、原关联失效 |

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
| rawTx/txid/声明不一致 | 422 | 不写业务投影 | 失败与原因 |
| ord 协议/单聪不成立 | 422 | 只保留可写操作记录（可选） | 协议失败 |
| 归属/签名未决 | 202 | 写 operation，证据状态未知 | 待核实，只查询 |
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
| `outpoint` | 本次交易创建的 `O'`；必须等于交易对应 1-sat 输出 |
| `signature` | BAP 身份签名覆盖 canonical 载荷；owner 花费签名覆盖整笔交易 |

**验证顺序**

1. 解析 rawTx，校验 txid/输入输出、OP_RETURN 载荷与版本。
2. 找到输入 `O` 对应的 Artifact 投影/Ordinal 观测；校验 `O` 是当前 outpoint、1-sat 输出、Origin 一致。
3. 校验输出 `O'` 是同 owner 的 1-sat 输出、`outpoint` 字段等于 `O'`；不允许改变 owner。
4. 校验 owner 花费签名（交易输入）与 BAP 签名（canonical 载荷）；任一缺失/无效 → 422 或 202 待核实（材料不足时）。
5. 校验最新顺序：同一 BAP ID 的既有有效 `BIND` 早于本交易；同 Origin 的旧当前 BAP ID 早于本交易。
6. 写入 `artifact_operation`、`artifact_binding`、投影；旧 `ACTIVE` 转 `HISTORICAL`；`UNBIND` 结束当前。
7. 发布 `EV-AR-03`；返回 200（幂等/重放或替换）或 201（新绑定）。

**规则**

- 编号状态不参与验证；`NUMBER_PENDING`/`RESOLVING`/`REORGED`/`UNVERIFIED` 均不阻止 `BIND`/`UNBIND`。
- 最新有效记录胜出；不要求载荷引用旧 Binding。
- 转移给其他 owner、Origin 失效、输出被其他交易花费 → 旧 Binding 转历史；新 owner 必须重新 `BIND`。
- 协议版本、字节编码、签名封装与测试向量由 Contracts 冻结；未冻结前只能写设计级实现，不得伪造样本。
- `kind=TRANSFER` 不在 v0.1.0 接受范围；其余 kind 的同步按 §4.2/§4.3。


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
3. `owner` 只在 `VERIFIED` 时更新投影；`PENDING` 保留上次观测与时点，不当作不持有。
4. 转移输出进入大于 1 satoshi 输出 → `ORIGIN_INVALID`；不删除资产。

### 5.3 投影写入

- 按 `inscription_id` 幂等覆盖；`origin` 只在当前范围唯一。
- `status` 只写 `CREATED`；DRAFT/CREATING/CANCELLED/FAILED/UNKNOWN 是前端操作态，不写服务端投影。
- `creator_bap_id` 只由 Identity 归属结果写入；缺失为 `null`，不用 owner/signer 补。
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
- `201`：新可写证据已登记（CREATE 资产投影；BIND/REMOVE 首次绑定/解绑）。`200` 用于幂等重放或替换已有有效记录。
- `202`：已受理但业务结论未成立（未归属、证据未齐、Binding/ownership 未完成）；观测端点允许追加失败诊断，不覆盖最近成功。
- `400`：请求形状/标识/数值非法。
- `404`：本平台投影或操作未登记，不表示链上不存在。
- `409`：`operationId`/唯一性冲突；保留已有对象，不覆盖。
- `413`：POST 请求体超 6 MiB（过滤器直写，无 `field`）或内容读取超预览上限（`CONTENT_TOO_LARGE`）。
- `415`：内容读取类型不是静态 PNG/JPEG，或解码失败（`UNSUPPORTED_CONTENT_TYPE`）。
- `422`：协议、资格、签名（仅 verifier 可用且确定 invalid）、地址、声明资产不一致，或 `TRANSFER` 不在 v0.1.0 范围（`ARTIFACT_OPERATION_UNSUPPORTED`）；可修正后重试。
- `502`：上游不可用（未知）。
- `503`：本仓存储不可用，`retryable=true`。

### 7.3 错误码（proposed）

| 状态 | 错误码 | 触发 |
| --- | --- | --- |
| 400 | `INVALID_REQUEST`/`INVALID_IDENTIFIER`/`INVALID_NUMBER` | 键集、标识、数字 ID |
| 404 | `ARTIFACT_NOT_FOUND`/`ARTIFACT_OPERATION_NOT_FOUND` | 本平台未登记 |
| 409 | `ARTIFACT_OPERATION_CONFLICT`/`ARTIFACT_BINDING_CONFLICT` | 幂等键/唯一性冲突 |
| 422 | `ARTIFACT_PROTOCOL_INVALID`/`ARTIFACT_ELIGIBILITY_FAILED`/`ARTIFACT_SIGNATURE_INVALID`/`INVALID_ADDRESS`/`ARTIFACT_OPERATION_UNSUPPORTED` | 协议/资格/签名/地址/声明不一致，或 v0.1.0 不支持的 Transfer |
| 202 | `ARTIFACT_ATTRIBUTION_UNKNOWN`/`ARTIFACT_EVIDENCE_PENDING` | 归属未知、证据未齐、Binding/ownership 未完成 |
| 502 | `UPSTREAM_UNAVAILABLE` | 上游失败 |
| 503 | `STORAGE_UNAVAILABLE` | 存储失败 |
| 415 | `UNSUPPORTED_CONTENT_TYPE` | 内容不是静态 PNG/JPEG，或解码失败 |
| 413 | `CONTENT_TOO_LARGE` | 内容超过预览上限（建议 2 MiB） |

- 除既有通用码外均为 proposed，需 Contracts 冻结；冻结前不得写进注解/测试。
- `error.details`（proposed）只对 409/422 提供 `reason`/`conflict`；Contracts 冻结前前端只显示 `code`/`field`。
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

- 后端不接收私钥，不构造/签名/广播交易；`rawTx` 只解析与校验 TxID/结构。
- 不访问钱包、不持有 BAP 密钥、不自行判定归属；归属只消费 Identity。
- 公开响应不回传 rawTx、授权原文、内部原因原文、账户标识或存储细节。
- POST 沿用 `RequestBoundary`：Origin 白名单 + 6 MiB；错误信封无 `field` 的过滤器分支保持既有差异。
- 未验证证据不写 `ACTIVE`、不写 owner、不伪造编号/稳定/TxID；未知一律降级。
- 日志只记录 `operationId`、`txid`、`bapId`、`inscriptionId`、状态码与来源，不记录 rawTx 原文/密钥/授权原文。

## 10. 决策记录

| 编号 | 决策 | 替代方案 | 不选原因 |
| --- | --- | --- | --- |
| `D-AR-BE-01` | 新 artifact sync 端点 | 扩 SDK classifier 复用 `/transactions/sync` | 改变已冻结同步语义、需 SDK 发版 |
| `D-AR-BE-02` | 无可写业务聚合 | 建 Artifact/Binding 聚合 | 链上事实写侧不在本域；OwnWord Binding 协议已裁决 |
| `D-AR-BE-03` | CREATE 可 201，其余 202 | 所有 kind 都 201 | 会宣称未完成的关联/转移成功 |
| `D-AR-BE-04` | 观测成功/失败分列 | 当前结论取最新观测 | 失败观测会覆盖上次成功 |
| `D-AR-BE-05` | Binding active，协议验证后写 ACTIVE | 本地库直接写 ACTIVE | 数据库记录不能替代链上协议与双签 |
| `D-AR-BE-06` | 新增 pending 签名 verifier | 复用 AIP-only `identitySignature` | SIGMA/普通转移不适用，且 reader 可能误报 valid |
| `D-AR-BE-07` | 读侧不实时查链 | 读时回源 | 读可用性与上游耦合；未知无法稳定表达 |
| `D-AR-BE-08` | 4 张 active 表 | 复用 `bsocial_tx_record` | 语义不同，污染内容表；SQL 归属混乱 |
| `D-AR-BE-09` | error.details proposed | 只返回 code/field | 409/422 无法携带冲突/资格原因，前端无法修正 |
| `D-AR-BE-10` | Contracts 冻结为 P2/P3 门禁 | 先写代码后改契约 | 错误码/fid 冻结前无法回退，违反 Contracts 规则 |

## 11. 影响面与回滚

| 类别 | 新增/改动 | 影响 |
| --- | --- | --- |
| 代码 | `artifact` 包、4 张 active 表、store-sql 窄接口、7 条 proposed 路由 | 现有 identity/content/transaction 类与 7 条路由不变 |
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
| A03 创建/Review | `F-API-AR-04`（CREATE）、`F-API-AR-05` | `SyncArtifactOperationUseCaseImplTest` | 设计级 |
| A04 详情/Proof | `F-API-AR-01`、`F-API-AR-07`（静态图片） | `ReadArtifactUseCaseImplTest`、内容读取测试 | 设计级 |
| A05 编号 | `F-API-AR-06`（NUMBER）、`F-API-AR-03` | `ObserveArtifactUseCaseImplTest`、`NumberStatePolicyTest` | 设计级 |
| A06 Current | `F-API-AR-04`（BIND，OwnWord 协议验证） | `BindingEligibilityPolicyTest`、`OwnWordBindingVerifierTest` | 设计级 |
| A07 转移 | 无（v0.1.0 不交付） | v0.1.1 | 设计级；v0.1.1 |
| A08 无效关联 | `F-API-AR-04`（REMOVE/UNBIND，OwnWord 协议验证） | `BindingUniquenessPolicyTest`、`OwnWordBindingVerifierTest` | 设计级 |
| A09 查找 | `F-API-AR-03` | `ResolveArtifactByNumberUseCaseImplTest` | 设计级 |
| X03 存储失败 | 503 不显示完成 | `SqlArtifactOperationRepositoryTest` | 设计级 |
| X04 多笔/历史签名 | 子操作独立、证据引用 | `ArtifactOperationTest` | 设计级 |
| X05 未知 | 202 只查询 | `SyncArtifactOperationUseCaseImplTest` | 设计级 |
| 核心 §11 2/4/5/12/13/14/15/28–42 | 读/写/观测/资格策略 | 对应单测/契约快照；UI-only 前端承接 | 设计级 |
| `artifact.feature` 2 场景 | 编号未分配阻止关联、owner 不推导 Binding | `BindingEligibilityPolicyTest`、`ReadArtifactUseCaseImplTest` | 设计级 |

验证方法：domain 单测、app mock 端口、web MockMvc、OpenAPI 契约测试、persist 行映射/部分唯一索引、架构规则；固定基线后以“0 新增失败”判定。本文不预填已执行结果。

**已知降级/未覆盖**：Binding 写入（Current/BIND/REMOVE）在公开契约关闭前不可用；`TRANSFER` 在 ownership 观测前只 202；编号 6 值在源关闭前恒 `UNVERIFIED`；签名 verifier 未关闭前不产生 `SIGNATURE_VERIFIED`。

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
| `OQ-BE-AR-11` | 创建交易的 SIGMA/身份签名 verifier、creator 归属与 reader 误报修复；Binding 双签由 OwnWordBindingVerifier 单独覆盖 | Wallet Adapter + Identity + 本仓 | SIGMA/AIP 向量、归属与修复记录 |
| `OQ-BE-AR-12` | Ordinal 上游可用性/配额/404 vs 故障 | Chain Query/运维 | 固定响应与 fixture |
| `OQ-BE-AR-13` | Transfer v0.1.1：普通转移身份签名、新鲜输出和关联重验 | Wallet Adapter + 本仓 | v0.1.1 真实转移样例与验收 |

## 14. 依据

- 产品与领域：[核心认知-Artifact](核心认知-Artifact.md)、[领域设计-Artifact-v0.1.0](领域设计-Artifact-v0.1.0-20261205-145354.md)、[共有核心认知](../核心认知-共有.md)、[Identity 核心认知](../identity/核心认知-Identity.md)、[支撑域设计](../supporting/领域设计-支撑域-20261118-141904.md) §7/§10。
- 代码结构：[后端代码结构设计](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md)；[Identity 代码结构设计](../../backend/identity/代码结构设计-Identity-v0.1.0-20261126-163000.md)；[Content 代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)；[平台 PostgreSQL 存储设计](../../backend/存储-PostgreSQL平台-v0.6.0-20261202-0055.md)。
- 契约与验收：[Contracts](../../contracts/README.md)、[artifact.feature](../../contracts/acceptance/artifact.feature)、[OpenAPI 入口](../../contracts/openapi/README.md)。
- 决策与基线：[决策记录：OwnWord Binding 协议与 v0.1.0 Artifact 范围](决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)、[ADR-002](../../decisions/ADR-002-交易执行归属钱包-20261119-140000.md)、[v0.1.0 清单](../../versions/v0.1.0.yaml)；四仓 `dev`：根 `5dd7ce6`、原型 `7e093a0`、前端 `5892328`、后端 `280ecfe`。
- 协议：[1Sat Ordinals 术语](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/readme/terms.md)、[OrdFS](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/ordfs.md)、[ord schema type](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/adding-metadata/ord-schema-type.md)、[BAP 协议](../../../../../reference/bap-master/bap-master/PROTOCOL.md)、[1sat-sdk Ordinal Actions](../../../../../reference/1sat-sdk/packages/actions/src/ordinals/index.ts)、[Sigma 签名](../../../../../reference/1sat-sdk/packages/actions/src/signing/sigma.ts)、[Yours Provider 文档](../../../../../reference/yours-wallet-main/yours-wallet-main/docs/provider-api.md)。
