# 实现设计：Content 读取与投影（v0.1.0）

> 写侧增量（2026-12-17）：内容写入口、成功状态、未归属与幂等已按[改造方案-Content统一幂等](../../backend/content/改造方案-Content统一幂等-20261217-132934.md)与 [Contracts-Content v0.2.0](../../contracts/content/Contracts-Content-v0.2.0-20261217.md) 收敛为 `POST /contents/sync` + 200/4xx；本文 §5.1、§6.1 同步行、§6.2 同步错误、§7.1–§7.3 的旧写侧表述以增量文档为准。读侧与投影字段不变。

> 状态：needs-review（2026-12-04）。P0–P4 代码结构重构与单线修订校验、正文无变化拒绝、两个契约扩展错误码、读侧去链、本地快照 Proof、同一 TxID 幂等均已实现（component `b9aa262`），并通过 E2E 验收：`20261204-2005-content-revision-final` 11 批 81/81 通过、0 失败、0 跳过（测试工程 `iteration-tests-java` `cd756e9`、`iteration-tests-python` `34583e4`；jar sha256 `6f0a956d…`）。本轮测试证据另含 `metanet4j-ownword` 202 执行／0 失败／0 错误／1 跳过、Checkstyle 0、`component-bsocial` 78/78 与 reactor 14 模块全绿。仍未执行：真实链上 proof／确认与主网验证、OpenAPI 持久化重生成、不同作者并发同 TxID 的固定 201+409（E2E 已覆盖同作者并发 `[200,201]` 与单行；更大并发／不同作者未稳定构造）。当前实现行为见 §1.3、§7.1、§10.2。
> 范围：`metanet4j-component` 单模块 `metanet4j-ownword` 的 Content 同步写侧内容投影，以及单条、作者列表、修订版本三条读侧路径。
> 定位：Content 不属于当前 v0.1.0 Identity-only 产品交付范围。本文只写当前行为与已确认设计；实体、属性与产品状态以[核心认知 · Content](核心认知-Content.md) §7.4、§7.5、§9.3、§10.3、§11 为准，本文不新增产品字段、状态或协议；契约扩展只限 409 `REVISION_CONFLICT` 与 422 `REVISION_UNCHANGED` 两个错误码。读取路径不依赖 Chain Query：Proof/确认来自本地快照，缺失为 `null` 或省略；停用、销毁、空根等读侧边界不变。
> 依据：[核心认知 · Content](核心认知-Content.md)、[共有核心认知](../核心认知-共有.md)、[Content 领域设计](领域设计-Content-v0.1.0-20261203-1315.md)、[Content 代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)、[平台 PostgreSQL 存储实现](../../backend/存储-PostgreSQL平台-v0.6.0-20261202-0055.md)、[Content 修订单线与签名前检查验收清单](../../contracts/acceptance/验收清单-Content修订单线与签名前检查-20261203-1813.md)、[content.feature](../../contracts/acceptance/content.feature)、[Content 重构计划](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md)。
> 冲突处理：核心认知优先；其次本文与[Content 代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)。文档只保留当前设计，变更原因写入 git commit。

## 1. 总体设计

### 1.1 目标

- **唯一事实源**：内容只读 PostgreSQL 库 `bap_user` 的 `bsocial_tx_record`；`data` 保存完整 `BsocialDto` JSON，生成列只作查询投影，没有该表记录就没有可读内容。
- **写侧可执行**：同步入口只接受 `bapId`／`txid`／`rawTx` 三键，依次完成 TxID 复算、协议解析与 AIP 验签、Identity 归属、修订校验与单表投影；被拒绝的请求不产生内容行。
- **单线修订**：同一篇文章只允许一条版本线，一个前版最多一个后继；前版已有后继或存在历史并行版本时拒绝新修订（409 `REVISION_CONFLICT`）；正文与前版相同不产生新版本（422 `REVISION_UNCHANGED`）。
- **读侧固定**：单条以 `txid` 固定版本；列表按作者 keyset 分页；versions 按 `rootTxid` 聚合版本并返回关系结论；三者都不回退旧集合、不访问旧存储，也不实时查询链上交易。
- **不阻塞**：内容读取只读 `bsocial_tx_record` 与本地快照；Proof/确认字段来自本地快照，缺失为 `null` 或省略；Chain Query 不可用不返回 502、不阻塞发布与读取。链上查询属支撑域，后续异步补写本地快照。
- **TxID 全局幂等**：重复、并发与恢复同步同一 TxID 只产生一份内容记录；并发同 TxID 收敛为 200 或 409，不把 503 当作正常结果。
- **可度量**：状态码、错误码、落库行数、读侧字段与顺序、DDL 与索引变化均为可断言事实；实现验证引用验收清单 `BE-*` 与 `content.feature` 场景编号。

### 1.2 范围

| 项 | 内容 |
| --- | --- |
| 在范围内 | 同步写侧的请求校验、协议解析、验签、归属、修订校验、投影写入；`GET /api/v1/contents/{txid}`、`GET /api/v1/contents`、`GET /api/v1/contents/{txid}/versions` 三条读侧路径；本地快照 Proof/确认字段；两个错误码；`bsocial_tx_record` 内容列与索引使用说明 |
| 不在范围内 | 前端草稿、编辑、发布与版本展示；Wallet 签名与广播；Transaction 的原交易接收与幂等语义（本文只描述内容路由经过的入口校验与状态映射）；Chain Query 的观测实现、实时链上证据读取与异步补写任务；公开媒体读取；Revision 公开协议迁移；`GET /api/v1/transactions/{txid}/proof`；多输出内容交易；跨设备草稿同步 |

### 1.3 当前实现状态

| 阶段 | 产出 | 状态 | 证据 |
| --- | --- | --- | --- |
| P0 契约基线 | `ContentContractSnapshotTest` 与 10 份 golden（`src/test/resources/content-contract/`） | 已实现 | component `04e4a0a`；录制 10/10、回放 10/10；当时全量 143（0 失败、1 skipped），`PostProtocolTest` 6/6 |
| P1 领域与端口 | `ContentPost`、`ContentNode`、`ContentRevision`、`RevisionState`；`PostProtocol`、`ContentRelations` 返回 record；`ContentReader`、`ContentProjectionRepository`、`ContentRecord`、`ContentProjectionWrite`；`SqlContentReader`；`AuthorProfileReader`、`SqlAuthorProfileReader` | 已实现（写端口只有接口与 model） | component `11b5ed4`、`e04f5d3`；全量 150/0/1，快照 10/10 未变，Checkstyle 0 |
| P2 读侧用例与控制器 | `ContentController`、`ReadContentUseCase`、`ContentDtos`、`ContentCursor`；同步侧 `SyncContentUseCase`、`VerifiedContent` | 已实现 | component `2c60ead`、`99c56c2`；全量 170/0/1，快照 11/11，旧 10 份 golden 未变，Checkstyle 0 |
| P3 写侧投影收敛 | `SqlContentProjectionRepository`、`SyncContentUseCase`、`AvatarStorageSink` | 已实现 | component `614c78c`、`05669a5`；全量 179/0/1，快照 11/11；`Documents` 已删除，sink 只做头像 |
| P4 收口 | content 架构规则、`content/CONTEXT.md`、契约基线与 E2E 更新 | 已实现 | component `ee7c690`；`ArchitectureRulesTest` 18/18、`clean test` 183/0/1、Checkstyle 0；E2E Java HTTP 24/24、Python 18/18、Java DB 22/22（0 失败、0 跳过；证据 `.tmp/test-evidence/20261203-1437-content-p4b/`） |
| 单线修订校验与两个错误码 | `SyncContentUseCaseImpl` 的同内容、前版后继与根关系冲突检查；`ContentRelations` 的根多叶子冲突拒绝；409 `REVISION_CONFLICT`、422 `REVISION_UNCHANGED` 映射 | 已实现（b9aa262） | 提交 `b9aa262`；`SyncContentUseCaseImplTest` 17/17（同内容、前版后继、同根并行、缺失前版、`invalid`／不可判定行、并发重放），`ContentRelationsTest` 5/5，`TransactionSyncApiTest` 18/18（409／422 错误信封、`retryable=false`、`field=null`）；E2E `E2E-IDR-CT-09`（旧版后继 409）、`CT-10`（正文未变化 422）、`CT-11`（历史并行冻结 409）通过，被拒 txid 0 行 |
| 读取不查链与本地快照 Proof | 读侧移除 `TransactionEvidenceReader` 与实时链上证据依赖；Proof/确认字段改读本地快照，`networkAccepted`、`confirmations`、`blockTime`、`observation` 当前恒为 `null`，链上证据异步补写 | 已实现（b9aa262） | `ReadContentUseCaseImplTest` 10/10（本地 proof、422 data 信封、列表与 versions）；`ContentContractSnapshotTest` 11/11，`read-ok` 因 proof 网络/确认字段改为 `null` 重录、其余 10 份未变；`ContentController` 移除 502 注解；E2E `E2E-IDR-RD-11` 验证 200、`networkAccepted`／`confirmations`／`blockTime`／`observation` 为 `null`、无 502 |
| TxID 全局幂等（并发 200/409） | 同一 TxID 的重复、并发与恢复同步只产生一份记录；并发同 TxID 收敛为 200／409，不把 503 当正常结果 | 已实现（b9aa262） | `SyncContentUseCaseImplTest` 覆盖并发重放同作者 200、不同作者 409；`PostgresBsocialServiceContractTest` 7/7 以 mock 重复键验证 `saveOrUpdateBsocialTx`；`TransactionSyncApiTest` 覆盖并发重放 200 且不重新解码。E2E `ConcurrentSyncRunner` 实测并发响应 `[200,201]`、无 503、`CT-13-DB01` 恰 1 行；不同作者并发固定 201+409 未稳定构造。E2E 按 txid 核对行数，未采用受共享库外部写入影响的全局表计数 |
| E2E 验收（2026-12-04） | 11 批 81 条验收用例：基线 Java HTTP 24、Python P0/P1 8+8、Python local RD-11/RD-12 2、Java DB 16+6、修订 Java HTTP 5、Python 修订 5、同 TxID 并发 1、修订 Java DB 6；另有历史并行播种 4 条（数据准备） | 已执行并全部通过 | 证据 `.tmp/test-evidence/20261204-2005-content-revision-final/`：81/81 通过、0 失败、0 跳过；测试工程 `iteration-tests-java` `cd756e9`、`iteration-tests-python` `34583e4`；被测 jar sha256 `6f0a956d…`；app.log `503` 0 次，3 条 ERROR 为并发重复键被捕获的预期日志；逐 txid 行数 6 行、被拒 3 个 txid 0 行 |

> 本文 §5、§10.3 的校验与断言已由 `b9aa262` 的单元／合同测试与 E2E 批次覆盖；真实链上确认、OpenAPI 持久化重生成与不同作者并发固定 201+409 仍未验证，不能当作已验收。
> 证据位置：`metanet4j-ownword/target/surefire-reports/`；`.tmp/impl-backend/final2-clean-test.log`（202/0/0/1）、`final2-verify.log`（Checkstyle 0）、`reactor-am-test.log`（14 模块全绿、`component-bsocial` 78/78）；E2E `.tmp/test-evidence/20261204-2005-content-revision-final/`。

### 1.4 核心决策摘要

- **D-01** 同一篇文章只允许一条版本线，一个前版最多一个后继，不允许 `v2a`／`v2b`。
- **D-02** 顺序场景下，后到设备基于旧版的发布被拒绝；草稿保留由前端负责，不自动合并。
- **D-03** 不考虑两个设备几乎同时发布；不加数据库唯一约束，只在应用层检查；极端并发可能产生并行版本，是已知边界。同一 `txid` 的并发请求不是「几乎同时发布不同交易」，必须按全局幂等目标收敛为后到者 200／409，不以 503 作为正常结果（D-16、D-19）。
- **D-04** 继续接受 `ownword.revision`、`ownword.rootTxid`、`ownword.previousTxid` 三个 legacy 字段作为新修订输入；这是对[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性)的显式、临时例外，不新增、不扩展，迁移关闭后失效。
- **D-05** 历史并行版本保留可读，冻结新修订；不做选主、合并或删除。
- **D-06** 历史覆盖不完整不阻止发布；按“当前已知最新版”判断；发现前版已有后继时拒绝。
- **D-07** 正文与上一版完全相同不产生新版本（422 `REVISION_UNCHANGED`）；过期修订拒绝（409 `REVISION_CONFLICT`）。
- **D-08** `txid` 是唯一版本身份；`revisionNo` 是派生展示与判定序号，不是协议字段。
- **D-09** 版本展示归前端；后端只提供 `revision`／`versions` 读模型数据，不新增展示接口或字段。
- **D-10** 实现状态：P0–P4 与单线校验、两个错误码、本地快照 Proof、TxID 幂等均已实现（component `b9aa262`）并通过 E2E（11 批 81/81）；真实链上确认、OpenAPI 持久化重生成与不同作者并发固定 201+409 未验证。
- **D-18** 读取路径不依赖 Chain Query：Proof/确认只读本地快照，缺失为 `null` 或省略，链上证据由支撑域异步补写；读取不实时查链、不因链服务不可用返回 502。
- **D-19** 所有链上交易按 TxID 全局幂等：同一 TxID 至多一份记录，重复、并发与恢复同步不产生第二份；并发同 TxID 收敛为 200 或 409，不把 503 当作正常结果。
- **D-20** 发布验收口径：钱包广播成功 + OwnWord 验签/写入成功 + 本地可读；钱包广播成功后 OwnWord 同步失败仍显示已发布并重试，不以同步失败回退发布状态（前端与验收文档消费）。

完整依据、影响与结构决策见 §8。

### 1.5 可验证不变量

- 同一 `txid` 在 `bsocial_tx_record` 至多一行；顺序重放同一 `bapId` 返回 200，其他 `bapId` 返回 409 `OPERATION_CONFLICT`；并发同 `txid` 按幂等目标收敛为 200 或 409，不产生第二行，不把 503 当作正常结果（§7.1）。`b9aa262` 已实现重复键收敛；E2E 实测同作者并发响应 `[200,201]`、无 503、DB 恰 1 行；不同作者并发固定 201+409 未稳定构造。
- 未归属内容不写入 `bsocial_tx_record`；未归属同步 202，之后按 `txid` 读取为 404。
- 内容路由每次请求最多提交一条 `bsocial_tx_record` 写语句：一条 INSERT，或行已存在时一条只更新 `block` 的 UPDATE；没有多语句业务事务，不允许多写。
- 当前可达路径下，被 400／409／422／503 拒绝的同步请求不新增内容行、不修改旧行；该限定与写入后复核顺序见 §5.1.6。
- 顺序场景下，同一前版最多一个后继；被拒绝的修订不改变前版、后继与草稿。
- 读侧 `rootTxid` 为空的内容行不可读：单条与 versions 返回 404，作者列表不返回该行（§5.3.9）。
- 读侧的正文、作者、修订与 proof 只来自 `bsocial_tx_record` 与本地快照，不实时查链、不回退同步回执、旧集合或请求参数。
- 读侧不依赖 Chain Query 可达性：链上证据缺失时 Proof/确认字段为 `null` 或省略，不返回 502、不阻塞读取。
- 不新增表、列、生成列、索引、唯一约束或触发器。

## 2. 模块拆分

### 2.1 分层与依赖方向

```text
web (ContentController)
  -> app (ReadContentUseCase / SyncContentUseCase / ContentDtos / ContentCursor)
     -> domain (ContentPost / ContentNode / ContentRevision / ContentRelations / PostProtocol)
     -> port (ContentReader / ContentProjectionRepository / model)
  persist (SqlContentReader / SqlContentProjectionRepository) 实现 port
  transaction (TransactionSyncApi) -> content.app / content.port
  identity.port (AuthorProfileReader / IdentityAttributionPort)
```

分层规则、包清单与架构规则以[Content 代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md) §1、§2、§12 为准，本文不重复包列表。本文补充的约束只有一条：单线校验属于写侧用例编排，规则判定放在 `content.domain`，不新建端口、表或第二套写路径。

### 2.2 职责与依赖

| 层／类 | 职责 | 依赖方向 | 状态 |
| --- | --- | --- | --- |
| `content/web/ContentController` | 三条 GET 的路径与查询参数校验、调用 `ReadContentUseCase`、按 `Outcome` 组装 `{data, meta}`；错误信封由 `ApiExceptionHandler` 与本地 `ProtocolException`（→400 `INVALID_IDENTIFIER`）、`NullPointerException`（→400 `INVALID_REQUEST`）处理 | web → app、common | 已实现 |
| `content/app/ReadContentUseCaseImpl` | 单条、列表、versions 的读取编排；修订关系计算、本地快照 proof 与作者展示组装、游标编解码、覆盖信息；不实时查链 | app → domain、port、identity.port | 已实现（b9aa262 改为本地快照，不调用链上证据读取器） |
| `content/app/SyncContentUseCaseImpl` | 内容路由的协议解析、作者归属、四步修订校验与投影写入；返回 `VerifiedContent` 供同步入口判定 201／202 | app → domain、port、identity.port | 已实现（b9aa262，含单线校验与并发重放） |
| `content/app/ContentCursor`、`content/app/dto/ContentDtos` | 不透明游标编解码；唯一 Web DTO 容器，record 组件顺序即 JSON 顺序 | app 内部 | 已实现 |
| `content/domain/PostProtocol` | 按字段位置解析 B+MAP+AIP、AIP 验签、正文校验、标题与摘要、legacy 修订引用 | domain → JDK、BSV SDK、common.api、commonmark、AipHelper | 已实现 |
| `content/domain/ContentRelations`、`ContentNode`、`ContentRevision`、`RevisionState` | 修订图算法：同作者、根一致、无环、深度、叶子与缺口；写侧拒绝入口；读侧关系结论 | domain 内部 | 已实现（b9aa262，含根多叶子冲突拒绝） |
| `content/port/ContentReader`、`ContentProjectionRepository`、`port/model` | 读端口四个方法与写端口一个方法；不依赖 Spring、BSON、identity.domain | port 只放接口与不可变 record | 已实现 |
| `content/persist/SqlContentReader`、`SqlContentProjectionRepository` | 行到 `ContentRecord` 映射；`ContentProjectionWrite` 到 `BsocialDto` 映射与单表写入 | persist 实现 port；读经 `BsocialQueryRepository`，写经 `BsocialService.saveOrUpdateBsocialTx`（其内部使用 `BsocialTxRecordStore`） | 已实现 |
| `identity/port/AuthorProfileReader`、`IdentityAttributionPort` | 作者展示资料、签名地址归属；不提供实时链上证据读取给内容读侧 | identity.port 由 Content 消费 | 已实现 |
| `transaction/TransactionSyncApi` | 同步请求三键与幂等键校验、TxID 复算、路由分类、幂等预检、状态码映射 | transaction → content.app、content.port、identity.app | 已实现 |

### 2.3 边界与已知张力

- `ContentController` 为校验 `authorBapId` 直接调用 SDK `ProtocolCodec.identifier`，与“web 只依赖 app 与 common”存在已知张力；作为重构基线登记，本文不扩大该例外（见[代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md) §3）。
- 内容投影写入在 `SyncContentUseCaseImpl` 内完成，由 `TransactionSyncApi` 调用；`AvatarStorageSink` 只处理头像，不再承载内容，避免第二套内容写路径。
- 同步入口复用 `alreadyApplied` 做幂等：内容与头像路由查 `ContentReader.findProjectionOwner`，BAP 路由查 `BapQueryRepository`；内容侧不在入口新增端口。
- 端口与实现的对应：`ContentReader`→`SqlContentReader`，`ContentProjectionRepository`→`SqlContentProjectionRepository`，`AuthorProfileReader`→`SqlAuthorProfileReader`，`IdentityAttributionPort`→`SqlIdentityAttributionReader`。内容读侧不消费 `TransactionEvidenceReader`；Proof/确认来自本地快照，链上证据由支撑域异步补写。
- 归属结论只消费 `IdentityAttributionPort`，Content 不重算签名地址到 BAP ID 的映射；`identityTxids`、`projectionStatus`、`operationId`、同步回执字段均不返回。读侧不依赖 Chain Query，也不以链上查询结果决定内容状态。
- 读写分层：读侧只经 `BsocialQueryRepository` 窄接口；写侧经 `BsocialService.saveOrUpdateBsocialTx`，由后者在内部使用 `BsocialTxRecordStore` 的 `findById`／`insert`／`updateBlock`。ownword 不持有 SQL，也不提供事务边界。

## 3. 功能清单

### 3.1 清单

| 功能简介 | 功能概要 | 实现状态 |
| --- | --- | --- |
| 同步请求三键校验 | 请求体键集必须恰为 `bapId`／`txid`／`rawTx`；`bapId` 为 Base58 20 字节；`txid` 为 64 位小写十六进制且等于 `Idempotency-Key`；`rawTx` 小写十六进制且不超过 12 MiB | 已实现 |
| TxID 复算与路由 | `Transaction.fromHex` 失败 422 `INVALID_TRANSACTION`；复算 TxID 与请求不符 422 `TXID_MISMATCH`；`ProtocolClassifier` 分出 `CONTENT`／`UNSUPPORTED_MIME` 进入内容解析 | 已实现 |
| 内容协议解析 | 首输出 `006a` 起头、16 或 22 字段；B、MAP 固定字段与 AIP 固定字段逐项匹配；正文上限 102400 字节、严格 UTF-8、禁 NUL、非空；标题取首个顶层 H1，摘要取非标题顶层块并截断 180 码点 | 已实现 |
| AIP 验签 | 签名消息为 `0x6a` 加 AIP 之前全部字段（含末尾分隔符）；签名按 Base64 交给 `AipHelper.verifySign`；失败 422 `SIGNATURE_INVALID` | 已实现 |
| 作者归属 | 用解析出的 `signer` 查 Identity 归属；命中且等于请求 `bapId` 记为作者；命中他人 422 `IDENTITY_MISMATCH`；未命中按未归属处理 | 已实现 |
| txid 全局幂等 | 解析与归属前按 `txid` 查投影：无行继续，顺序重放同一 `bapId` 返回 200，不同 `bapId` 返回 409 `OPERATION_CONFLICT`；并发同 `txid` 收敛为后到者 200／409，不产生第二行、不把 503 当正常结果（§7.1） | 已实现（b9aa262）；并发由 mock 合同测试覆盖，真实 PostgreSQL 未验证 |
| 修订关系读模型 | 同根节点计算 `valid`／`invalid`／`incomplete`／`unverified`／`conflict`、`revisionNo`、`latestKnownTxid`、`branches` | 已实现 |
| 写侧基础修订校验 | `ContentRelations.requireValid` 在当前节点关系为 `invalid` 时返回 422 `INVALID_REVISION` | 已实现 |
| 单线修订校验 | 同内容检查、前版后继检查、根关系多叶子检查，按固定顺序拒绝并返回 409／422 | 已实现（b9aa262） |
| 内容投影写入 | 已归属内容映射为 `BsocialDto` 并写入 `bsocial_tx_record`；单表单行写入（先查后 INSERT 或只更新 `block`），`data` 不可变；无业务事务 | 已实现 |
| 单条内容读取 | `GET /api/v1/contents/{txid}`：行缺失或 `rootTxid` 为空 404，关系 `invalid` 422，作者为空或关系 `incomplete` 202，`valid`／`conflict` 200；返回本地快照 proof、revision、authorDisplay；不实时查链、不返回 502 | 已实现（b9aa262 完成去链） |
| 作者内容列表 | `GET /api/v1/contents?authorBapId=&limit=&cursor=`：keyset 分页、过滤 `invalid`、列表项不含 `markdown` | 已实现 |
| 修订版本列表 | `GET /api/v1/contents/{txid}/versions`：`rootTxid` 为空 404；按 `rootTxid` 聚合、过滤 `invalid`、顶层返回请求 `txid` 的关系结论；排序约束见 §5.3.4 | 已实现 |
| 作者展示 | 按页批量读取当前 ALIAS 资料；键序为 `profile`／`source`／`observedAt`；无资料整体 `null` | 已实现 |
| 覆盖与游标 | `coverage` 固定 `incomplete`；游标为 base64url 无填充 JSON，绑定 `author:`／`root:`，可解码旧游标 | 已实现 |
| 本地快照 Proof/确认 | `proof.signatureStatus` 等签名证据来自本地行；`networkAccepted`、`confirmations`、`blockTime`、`observation` 取本地快照，当前未包含时恒为 `null`；读取不发起链上查询；异步补写不阻塞读取 | 已实现（b9aa262；网络/确认字段恒 `null`，不返回 502） |
| 两个错误码映射 | 409 `REVISION_CONFLICT`、422 `REVISION_UNCHANGED` 只在同步入口返回 `{error, meta}`，`retryable=false`、`field=null`；读侧 422 仍是 `{data, meta}` | 已实现（b9aa262） |

### 3.2 实现阶段与证据

阶段划分、文件归属与退出条件见[Content 重构计划](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md) §6；已实现阶段与证据见 §1.3。功能清单当前均为已实现；E2E 11 批 81/81 已通过，真实链上确认、OpenAPI 重生成与不同作者并发固定 201+409 仍未验证，不能据此声称已全部验收。

## 4. 数据库设计

### 4.1 表与行

内容只使用 PostgreSQL 18.7 库 `bap_user` 的 `bsocial_tx_record` 一张表；头像行与内容行同表，由生成列 `is_asset` 区分。表结构、生成列表达式与索引定义以[平台 PostgreSQL 存储实现](../../backend/存储-PostgreSQL平台-v0.6.0-20261202-0055.md) §3 与 [DDL](../../../../backend-worktree/ownword-identity-refactor/doc/DDL-平台PostgreSQL-v0.6.0-20261201-2100.sql) 为准，本文只列内容使用的列。

- `data` 是完整 `BsocialDto` JSON，唯一事实源；应用只写 `data`，生成列由 `data::jsonb` 计算，不双写。
- 内容行只在作者归属命中后写入，因此读侧不存在“未归属但已落库”的正常数据；没有该表记录就没有可读内容。
- `type`、`block`、`create_time`、`update_time` 为平台既有列；内容读侧不依赖其语义，`block` 只由 store-sql 在带值时更新。
- 非法 JSON 不允许写入：`data::jsonb` 生成列会拒绝无法解析的 `data`，写路径由转换器保证合法 JSON。

### 4.2 内容使用列

| 列 | 规则 | 内容用途 |
| --- | --- | --- |
| `tx_id` | `text` 主键，`^[0-9a-f]{64}$` 检查 | 单条读取、同步幂等、分页游标 |
| `identity_key` | 作者 BAP ID；只写已归属内容 | 作者过滤、作者列表、幂等归属比较 |
| `data` | 完整 `BsocialDto` JSON；写入不拆列 | 正文、编码、AIP 签名地址、修订引用等 |
| `timestamp` | 同步观测时间（epoch ms，`bigint`） | 列表排序与游标位置、`firstObservedAt` |

### 4.3 内容使用生成列

| 生成列 | 取值 | 内容用途 |
| --- | --- | --- |
| `root_txid` | `data.rootTxid` | 修订图与 versions 聚合 |
| `previous_txid` | `data.previousTxid` | 修订图前版关系 |
| `content_digest` | `data.contentDigest` | 单条与列表字段、同内容判定输入 |
| `byte_length` | `data.byteLength`（bigint） | 单条与列表字段 |
| `title` | `data.title` | 单条与列表字段 |
| `summary` | `data.summary` | 单条与列表字段 |
| `network`、`scope` | `data.network`、`data.scope` | 响应 `network`、`scope` |
| `is_asset` | `data.asset` 是否存在 | 作者列表排除头像行（`not is_asset`） |
| `signer`、`content_type` | `data.signatureAddress`、`data.bList[0].contentType` | 查询投影；当前读侧取 `data.aipList[0]`／`bList[0]`，两处同源 |

`asset_owner_bap_id` 只服务头像读取，内容不使用。读侧的数字列（`byte_length`）按 `Long` 承接，`null` 显式保留。

### 4.4 索引与查询路径

内容依赖的索引均为既有 DDL，不新增：

| 查询 | 索引 | 说明 |
| --- | --- | --- |
| `findByTxId`／`findIdentityKeyByTxId` | 主键 `tx_id` | 单条读取与同步幂等 |
| `pageByAuthor` | `idx_author_time (identity_key, timestamp DESC, tx_id DESC) WHERE NOT is_asset` | 作者 keyset 分页，用 `(timestamp, tx_id)` 严格小于，不用 offset |
| `findByRootTxids` | `idx_root_txid` | 修订图与 versions 聚合，按 `root_txid in (...)` 取回同根行；SQL 无 `ORDER BY`，行序不保证（§5.3.4） |

SQL 只在 `metanet4j-store-sql`。读侧 ownword 只经 `BsocialQueryRepository`；写侧经 `BsocialService.saveOrUpdateBsocialTx`（`component-bsocial`），该服务内部使用 `BsocialTxRecordStore` 的 `findById`／`insert`／`updateBlock`，ownword 不直接依赖写仓储，也不持有 SQL。`idx_previous_txid` 等其他索引存在但内容路径不依赖；索引与 DDL 由运维手工执行，persist 不创建索引。

### 4.5 DDL 与变更约束

- 本文不引入任何 DDL：不新增表、列、生成列、索引、触发器或迁移脚本。
- 不加“同一前版唯一后继”的数据库唯一约束：该规则只在应用层检查（D-03），数据库唯一性仍由 `tx_id` 主键保证。
- 唯一性来自主键与既有唯一索引；应用不做去重表或锁表。
- 表结构变更必须另行评审 DDL 与回滚；本文的实现验证以 `git diff` 无 SQL／DDL 为门禁之一（`BE-09`）。

### 4.6 事件时间语义

| 时间 | 来源 | 当前语义 | 备注 |
| --- | --- | --- | --- |
| `timestamp` | 同步请求处理时 `Instant.now()` → epoch ms → `BsocialDto.eventTime` | 服务端同步观测时间；读侧 `firstObservedAt`；版本历史与正文展示以该时间为服务端同步时间（展示规则见前端实现设计） | 不是签署时间、不是区块时间 |
| `block` | 平台列，store-sql 带值时更新 | 内容读侧不使用 | 不影响读侧字段 |
| `blockTime` | `proof.blockTime` | 本地快照未含，本轮恒为 `null`；由支撑域异步补写，缺失时省略 | 语义分工未定义（`OQ-06`） |
| `create_time`／`update_time` | 平台列（`timestamp` 类型） | 内容读侧不使用 | 与观测时间无映射 |

发布时间、首次观测时间与区块时间的分工尚未在核心认知细分，登记为待确认（§11）；实现不以本地时间或交易 ID 推导“最新”。

## 5. 核心流程设计

### 5.1 同步写侧

#### 5.1.1 请求与前置校验

`POST /api/v1/transactions/sync` 只接受 `bapId`、`txid`、`rawTx` 三个键，`Idempotency-Key` 必须等于 `txid`；三键之外的多余或缺失键直接 400 `INVALID_REQUEST`。

| 校验 | 规则 | 失败 |
| --- | --- | --- |
| `bapId` | Base58 且解码为 20 字节（`ProtocolCodec.identifier`） | 400 `INVALID_IDENTIFIER` |
| `txid` | 64 位小写十六进制，且等于 `Idempotency-Key` | 400 `INVALID_REQUEST` |
| `rawTx` | 小写十六进制，长度不超过 12 MiB | 400 `INVALID_TRANSACTION` |
| 交易与 TxID | `Transaction.fromHex` 成功，且复算 TxID 等于请求 `txid` | 422 `INVALID_TRANSACTION`／`TXID_MISMATCH` |
| 路由分类 | SDK `ProtocolClassifier`；`CONTENT` 与 `UNSUPPORTED_MIME` 进入内容解析 | 分类异常按 422 `INVALID_PROTOCOL` |

#### 5.1.2 实现步骤与数据流

```text
POST /api/v1/transactions/sync
  → TransactionSyncApi.sync：三键、幂等键、TxID 复算、路由分类、幂等预检
  → SyncContentUseCaseImpl.sync：PostProtocol.decode → 归属 → 修订校验 → 投影写入
  → ContentProjectionRepository.apply → BsocialService.saveOrUpdateBsocialTx → bsocial_tx_record
  → 响应 201／200／202／409／422／503
```

1. **入口校验**：`TransactionSyncApi` 校验三键键集、`bapId` 形态、`txid` 形态与幂等键一致、`rawTx` 形态与长度。
2. **TxID 复算与路由**：`Transaction.fromHex` 后复算 TxID；`ProtocolClassifier.classify` 得到路由，内容路由为 `CONTENT` 与 `UNSUPPORTED_MIME`。
3. **幂等预检**：内容与头像路由调用 `ContentReader.findProjectionOwner(txid)`：无行继续；同一 `bapId` 返回 200；不同 `bapId` 返回 409 `OPERATION_CONFLICT`。预检在协议解析与修订校验之前，重放不重新执行后续步骤。预检不是并发保证，并发同 `txid` 的最终结果由写入侧按幂等目标收敛（§5.1.6、§7.1）。
4. **协议解析与验签**：`PostProtocol.decode` 解析首输出，固定字段、字段数、MIME、正文、签名与输出布局全部校验通过后返回 `ContentPost`。
5. **作者归属**：用 `post.signer()` 调 `IdentityAttributionPort.resolve`；命中且等于请求 `bapId` 记为作者；命中他人 422 `IDENTITY_MISMATCH`；未命中按未归属处理。
6. **修订校验**：`SyncContentUseCaseImpl` 组装同根节点集合，按 §5.1.3 固定顺序执行四步校验（`b9aa262` 已实现）。
7. **未归属返回**：未归属内容返回 `VerifiedContent`（`attributed=false`），不写投影，同步入口返回 202 `unattributed`。
8. **投影写入**：已归属内容构造 `ContentProjectionWrite` 调用 `ContentProjectionRepository.apply`，写入成功才是 201 的前提。
9. **输出校验与响应**：`TransactionSyncApi` 校验 OP_RETURN 数量与首输出零额（`validateProtocolOutputs`），返回 201 `applied`。内容路由的投影写入已在步骤 8 完成，校验位于写入之后；校验条件已由步骤 4 的 `PostProtocol.decode` 先行校验，当前可达路径不会触发失败（§5.1.6）。响应 `meta.source=storage`，不保存回执、待完成状态或重试记录。

协议布局与解析约束（`PostProtocol`，首输出）：

```text
006a | B | 正文字节 | text/markdown | utf-8 | 分隔符 | MAP | SET | app | ownword | type | post
     | 16 字段：分隔符 | AIP | BITCOIN_ECDSA | signer | 65 字节签名
     | 22 字段：分隔符 | ownword.revision | 1 | ownword.rootTxid | root | ownword.previousTxid | previous | 分隔符 | AIP | BITCOIN_ECDSA | signer | 65 字节签名
```

- 只有 `text/markdown` + `utf-8` 被接受，其他 MIME 返回 422 `CONTENT_UNSUPPORTED`。
- 正文超过 102400 字节 422 `CONTENT_TOO_LARGE`；非法 UTF-8 或含 NUL 422 `CONTENT_ENCODING_INVALID`；空白正文 422 `CONTENT_EMPTY`。
- 验签失败 422 `SIGNATURE_INVALID`；固定字段、字段数或输出布局不符 422 `INVALID_PROTOCOL`；legacy 字段名、位置或取值不符 422 `INVALID_REVISION`。
- 交易必须恰有一个含 OP_RETURN 的输出，且首输出金额为 0；标题取首个顶层 H1，摘要取非标题顶层块文本、压缩空白后截断 180 个码点。
- 首版 `rootTxid` 取自身 `txid`、`previousTxid` 为空；签名值与 AIP 地址按交易内字段解析，不依赖数据库展示字段。

#### 5.1.3 修订校验顺序

写侧在协议解析与作者归属之后、写入之前校验修订关系，顺序固定；这是 2026-12-03 产品裁决与领域设计 §6.5、§7.5 的实现落位。

| 步骤 | 检查 | 判定 | 失败结果 | 实现位置 |
| --- | --- | --- | --- | --- |
| 1 | 同内容 | `previousTxid` 非空时读前版；前版存在、作者与当前作者相同、双方 `contentDigest` 均非空且相同 | 422 `REVISION_UNCHANGED` | `SyncContentUseCaseImpl`（复用前版读取） |
| 2 | 前版后继 | 同根已知行中，作者与当前作者相同、`previousTxid` 等于当前 `previousTxid`、且该行自身关系结论可判定为 `valid` 的其他行 | 409 `REVISION_CONFLICT` | `SyncContentUseCaseImpl`（复用同根读取与 `ContentRelations.resolve`） |
| 3 | 根关系冲突 | 把同根已知行与当前节点一起交给 `ContentRelations.resolve`；当前节点结论为 `conflict`（同根有效节点多叶子） | 409 `REVISION_CONFLICT` | `ContentRelations` 的写侧判定（与 `requireValid` 并列） |
| 4 | 原关系校验 | `ContentRelations.requireValid`：当前节点关系为 `invalid` | 422 `INVALID_REVISION` | `ContentRelations.requireValid`（已实现） |

- **首版**：没有 `previousTxid`，跳过第 1~3 步，只执行第 4 步。
- **未归属**：`authorBapId` 为空，单线检查没有可比较的作者，不执行第 1~3 步；实现仍会计算关系，但无作者节点被判定为 `unverified`，`requireValid` 不会拒绝，最终 202 且不写投影。
- **根集合**：沿用既有实现，取当前 `post.rootTxid` 与父版行的 `rootTxid`；第 1 步读取的前版行与第 4 步的节点集合共享同一次读取，不新增端口或查询类型。
- **第 2 步的有效性口径**：只把“作者相同、`previousTxid` 相同、且该行在本节节点集合上的关系结论为 `valid`”的行计为后继。历史 `invalid` 行是协议或关系不合法数据，不计后继，不单独冻结新修订；结论为 `incomplete`／`unverified` 的行无法判定是否为有效后继，不按 409 处理，回落到第 4 步。
- **覆盖不完整**：前版行、根行或摘要缺失时无法判断第 1~3 步，回落到第 4 步；不因覆盖缺口拒绝发布，也不把缺口写成冲突（D-06）。
- **第 2 步与第 3 步的分工**：第 2 步按“已有可判定有效的行引用同一前版”发现后继；第 3 步在“前版可读且当前节点可判为 `valid`”时覆盖同根多叶子冲突。当前版行缺失、当前节点为 `incomplete`、或候选后继行无法判定时，第 3 步不会判冲突，第 2 步也不把无法判定的行当后继；覆盖缺口因此放行，但可判定的后继仍会被拒绝。
- **与领域结论的对应**：领域设计要求的“基线必须是当前已知最新”由第 2、3 步覆盖——前版有可判定有效的后继即不是叶子，存在其他有效叶子即多叶子冲突；覆盖不足时按当前已知最新放行。
- **同内容优先于后继**：同一请求同时命中第 1 步与第 2、3 步时按表中顺序返回 422 `REVISION_UNCHANGED`，不返回 409。此时前版可能已有后继，只提示“正文未变化”不足以发现版本线已前进；前端文案必须同时提示刷新到当前已知最新版后重新应用（由前端实现设计负责）。
- **优先级**：同一请求同时命中多步时按表中顺序返回；第 1 步优先于第 2、3 步，第 2、3 步优先于第 4 步。
- **失败不落库**：第 1~4 步全部在 `projections.apply` 之前完成，任一失败直接返回，不产生内容行、不修改旧行。

#### 5.1.4 状态、错误与落库

| 状态 | 条件 | HTTP | 错误码 | 落库效果 |
| --- | --- | --- | --- | --- |
| 新内容已写入 | 解析、验签、归属、修订校验通过 | 201 `applied` | — | 新增 1 行 |
| 幂等重放 | `txid` 已有行且作者等于请求 `bapId`（顺序重放） | 200 `applied` | — | 0 行 |
| 归属冲突 | `txid` 已有行且作者是其他 `bapId` | 409 | `OPERATION_CONFLICT` | 0 行，不覆盖 |
| 并发同 txid 后到者 | 两个请求都通过幂等预检，写入时遇到 `tx_id` 主键冲突 | 200（同作者）／409 `OPERATION_CONFLICT`（不同作者） | —／`OPERATION_CONFLICT` | 0 行（先到者已写入）；后到者按既有行作者收敛，不把 503 作为正常结果（`b9aa262`；真实 PG 并发未验证，见 §7.1） |
| 未归属 | 签名地址没有唯一 BAP 归属 | 202 `unattributed` | — | 0 行 |
| 过期修订 | 前版已有可判定有效的后继或同根多叶子 | 409 | `REVISION_CONFLICT` | 0 行 |
| 正文未变化 | 当前摘要与前版相同 | 422 | `REVISION_UNCHANGED` | 0 行 |
| 修订关系非法 | 当前节点关系为 `invalid` | 422 | `INVALID_REVISION` | 0 行 |
| 协议、签名、归属不符 | 解析、验签、`bapId` 与归属不一致 | 422 | 见 §6.2 | 0 行 |
| 请求形态错误 | 三键、幂等键、字段形态不符 | 400 | 见 §6.2 | 0 行 |
| 存储不可用 | 数据面读写异常 | 503 | `STORAGE_UNAVAILABLE` | 0 行或保持旧行 |

写侧 202 只表示作者未归属；读侧 202 表示作者为空或关系不完整（两种来源的区分见 §5.3.9）；两侧的 202 都不表示“链上确认中”。表中“并发同 txid 后到者 200／409”已由 `b9aa262` 实现：写入侧捕获重复键并按既有行作者收敛（§5.1.6、§7.1）；E2E 同作者并发实测 `[200,201]`、无 503、DB 恰 1 行；不同作者并发固定 201+409 未稳定构造。同步侧 200／201／202 使用 `{data, meta}`，400／409／422／503 使用 `{error, meta}`（§6.2）。内容路由不返回 429，`ASSET_QUOTA_EXCEEDED` 只属于头像路由。

#### 5.1.5 参与实体与状态

| 实体／值对象 | 参与方式 | 状态变化 |
| --- | --- | --- |
| `Transaction` | 入口校验、TxID 复算与路由分类的输入 | 不持久化 |
| `ContentPost` | 协议事实：`txid`、`vout`、`markdown`、`contentDigest`、`byteLength`、`mediaType`、`encoding`、`signer`、`title`、`summary`、`rootTxid`、`previousTxid`、`parserVersion`、AIP 算法与签名 | 不持久化 |
| `ContentRecord`（前版与同根行） | 修订校验输入：`txid`、`authorBapId`、`rootTxid`、`previousTxid`、`contentDigest` | 只读 |
| `ContentNode` 集合 | `ContentRelations` 的输入，含当前待写入节点 | 只读计算 |
| `ContentRevision` | 关系结论：`state`、`revisionNo`、`latestKnownTxid`、`branches` | 只读计算 |
| `VerifiedContent` | 写侧结果：`ContentPost` 加可空 `BapId` | 不持久化 |
| `ContentProjectionWrite` | 已归属、待写入的投影字段 | 转为一行 `bsocial_tx_record` |

#### 5.1.6 异常与补偿

- **解析与验签失败**：`PostProtocol` 抛 `ApiError`（或 SDK `ProtocolException`），分别由 `ApiError`／`ProtocolException` 处理器返回 4xx 信封；不写库，无补偿。
- **存储失败**：`SyncContentUseCaseImpl` 与数据面抛出的运行时异常在同步入口统一映射 503 `STORAGE_UNAVAILABLE`，不重试、不写待完成状态；客户端按同一 `txid` 重试时重新走完整流程。写入路径没有业务事务，已提交的单条语句不回滚；内容路由每次请求最多一条写语句，因此没有“多写部分成功”的补偿问题。
- **并发重放**：同一 `txid` 的并发请求按全局幂等目标收敛。两个请求可同时通过预检，后到者写入时遇到 `tx_id` 主键冲突：`component-bsocial` 的 `PostgresBsocialService.saveOrUpdateBsocialTx` 捕获 `DuplicateKeyException`，按既有行返回“已存在”；内容路径据此重新读取既有行归属，同作者返回 200、不同作者返回 409 `OPERATION_CONFLICT`，不把重复键异常直接映射为 503，也不产生第二行。该收敛由 mock 合同测试（`PostgresBsocialServiceContractTest` 7/7、`SyncContentUseCaseImplTest` 并发用例）与 E2E `ConcurrentSyncRunner` 覆盖：实测同作者并发 `[200,201]`、DB 恰 1 行；不同作者并发固定 201+409 未稳定构造，也没有新增请求去重表。
- **202 之后**：未归属内容不落库，重放会重新解析与归属；若归属后来可用，同一 `txid` 可能从 202 变为 201，这是“无同步回执”设计的直接结果，不视为状态回退。
- **写入后的输出校验失败**：`validateProtocolOutputs` 位于 `SyncContentUseCaseImpl` 投影写入之后，其条件（单一 OP_RETURN、首输出零额、`vout=0`）已由 `PostProtocol.decode` 先行校验，因此当前可达路径不会失败；§1.5 的“被拒绝请求不新增内容行”只在当前可达路径成立。写入路径没有补偿或回滚，若调整解析规则或放宽 `PostProtocol` 校验，必须先把该校验移到 `apply` 之前，不能依赖事后校验。
- **日志**：沿用既有 `sync applied`、`sync rejected ... code/status`、`bsocial content projection txid/author/revision` 三类日志；不新增敏感字段。

#### 5.1.7 场景映射

详细 Given/When/Then 与标签见[content.feature](../../contracts/acceptance/content.feature)与[验收清单](../../contracts/acceptance/验收清单-Content修订单线与签名前检查-20261203-1813.md) §6，本文只给实现落点：

- `@ACC-10` 旧版后继拒绝 → §5.1.3 第 2 步；409 `REVISION_CONFLICT`，0 行新增。
- `@ACC-11` 正文未变化 → §5.1.3 第 1 步；422 `REVISION_UNCHANGED`，0 行新增。
- `@REL-04` 历史并行版本冻结 → §5.1.3 第 3 步；409 `REVISION_CONFLICT`，旧版本保持可读。
- `@REL-04` legacy 三字段继续可用 → §5.2.3；22 字段仍按新修订处理并投影。
- `@REL-04` 缺失前版、竞争后继 → 分别对应第 4 步放行与第 3 步冲突；读侧结论见 §5.3.9。
- `@ACC-07`（钱包拒绝保留草稿）不在后端范围；`@ACC-08`、`@ACC-09` 的后端部分见 §5.3。

### 5.2 投影写入

#### 5.2.1 实现步骤

1. `SyncContentUseCaseImpl` 在归属与修订校验通过后，把 `ContentPost`、作者存储键与本次观测时间拼成 `ContentProjectionWrite`。
2. `ContentProjectionRepository.apply`（实现 `SqlContentProjectionRepository`）把写入模型映射为 `BsocialDto`，补齐 `network=main`、`scope=mainnet`、`mapList`、`aipList` 与 `signatureAddress`。
3. 调用 `BsocialService.saveOrUpdateBsocialTx`：该服务经 `BsocialTxRecordStore.findById` 按 `tx_id` 查询；未命中用 `insert` 插入整行，命中且 `block` 非空时用 `updateBlock` 只更新 `block`（`data` 不可变）。查询与写入是两次独立调用，没有事务或锁，不是原子 upsert。
4. 写入成功后返回 `VerifiedContent`；映射或其他写入失败按 §5.1.6 映射 503；并发插入的 `tx_id` 主键冲突按幂等目标收敛为 200／409，不归入 503。

#### 5.2.2 字段映射

| `ContentProjectionWrite` 字段 | `BsocialDto`／表落位 | 说明 |
| --- | --- | --- |
| `identityKey` | `identityKey` → `identity_key` | 归属命中的 BAP ID 存储键 |
| `txid` | `txId` → `tx_id` | 主键，也是幂等键 |
| `markdown`、`mediaType`、`encoding`、`byteLength` | `bList[0].content`／`contentType`／`encoding`／`length` | 正文与编码；`byteLength` 同时写 `byteLength` |
| `contentDigest` | `contentDigest` → `content_digest` | 正文原始字节的 SHA-256 小写十六进制（64 位）；正文非空，内容行必有值 |
| `rootTxid`、`previousTxid` | 同名字段 → `root_txid`、`previous_txid` | 首版前版为空 |
| `title`、`summary` | 同名字段 → `title`、`summary` | 由解析器生成 |
| `signer`、`aipAlgorithm`、`aipSignature` | `aipList[0].signatureAddress`／`algorithm`／`signature`，并写顶层 `signatureAddress` | AIP 签名按 Base64 写入 |
| `eventTime` | `eventTime` → `timestamp` | 本次同步观测时间（epoch ms） |
| — | `network`=`main`、`scope`=`mainnet`、`mapList[0]`：`cmd=SET`、`app=ownword`、`type=post`、`POST` 枚举 | 固定值，由投影仓库补齐 |

写入不包含头像字段，不新增表、索引或第二套写路径。`contentDigest` 由 `ProtocolCodec.hash(bytes)` 计算，算法为 SHA-256、编码为小写十六进制；正文为空在解析阶段已 422 `CONTENT_EMPTY`，因此正常写入不为空。历史行摘要为空时读侧原样返回 `null`，不补算；同内容判定要求双方摘要均非空。

#### 5.2.3 legacy 修订字段的接受范围

22 字段版本中的 `ownword.revision=1`、`ownword.rootTxid`、`ownword.previousTxid` 是 v0.2.0 历史私有 MAP 扩展，已在[核心认知 · Content](核心认知-Content.md#75-contentrevision) §7.5、§10.3 标记 legacy。

- 当前实现只在遇到 22 字段版本时解析这三个字段，字段位置固定：`ownword.revision` 的值固定为 `"1"`（不是 64 位十六进制）；`ownword.rootTxid`、`ownword.previousTxid` 的值各为 64 位小写十六进制（`[0-9a-f]{64}`）。任一字段名、位置或取值不符返回 422 `INVALID_REVISION`；两个交易 ID 映射为 `rootTxid`、`previousTxid`，其余字段仍按标准 Post 解析与验签。
- 迁移关闭前，新交易继续允许携带这三个字段并按它们建立修订关系；这是 2026-12-03 产品裁决登记的**显式、临时例外**，仅覆盖这三个字段的既有字段名、位置与语义，不新增、不扩展，公开协议迁移关闭后失效。
- 例外只在 Content 分册登记，[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性) 的全局规则不变；两处措辞同步状态见 §11。
- 迁移关闭后，写侧不再接受这些字段作为新修订输入，读侧历史行仍按已存 `root_txid`／`previous_txid` 可读。

#### 5.2.4 写入语义、事件时间与失败

- **单表单行写入**：写入以 `tx_id` 为主键；先按主键查询，未命中插入整行；命中且 `block` 非空时只更新 `block`，不重写 `data`，因此内容字段不可变。该实现不是原子 upsert，查询与写入是两次独立调用。
- **事务与原子性**：内容写路径没有 `@Transactional`：ownword 内容用例不开启事务，`BsocialService.saveOrUpdateBsocialTx` 也不声明事务，因此没有回滚边界；原子性只来自单条 INSERT／UPDATE 语句和 `tx_id` 主键。平台存储设计的 `@Transactional` 描述属于 BAP 写仓储，不覆盖 `bsocial_tx_record` 写入口（措辞差异见 §11 Q-14）。
- **事件时间**：`eventTime` 取 `TransactionSyncApi` 请求处理时的 `Instant.now()`，与读侧 `firstObservedAt` 同源；写入后不随读请求变化。
- **失败**：映射或写入过程中的其他运行时异常由同步入口统一映射 503；并发插入的 `tx_id` 主键冲突按幂等目标收敛（同作者 200、不同作者 409），不映射为 503。单条语句失败不产生内容行，也没有需要回滚的多写。幂等预检只能降低并发冲突概率，不构成原子保证，最终收敛由写入侧承担。
- **AIP 签名**：`aipList[0].signature` 按 Base64 写入；含 NUL 的原始签名不得按 UTF-8 解码进 JSON，正文含 NUL 直接 422 `CONTENT_ENCODING_INVALID`。

#### 5.2.5 参与实体与场景映射

- **参与实体**：`ContentProjectionWrite`（写入模型）、`BsocialDto`（平台传输模型）、`bsocial_tx_record` 行（唯一持久化结果）。
- `@REL-04` legacy 例外场景依赖本节：22 字段交易通过解析后按新修订投影，`root`／`previous` 同标准字段。
- `@ACC-09` 新修订产生新行、旧行保持只读，由“新 `tx_id` 一行 + 旧行 `data` 不可变”满足；联合断言（旧 txid 单条 200、versions 两版）需新增 E2E，见 §10.2、§10.3。

### 5.3 读侧

#### 5.3.1 数据路径与参与实体

三条读侧路径（由 `ContentController` 调用 `ReadContentUseCase`）以 `bsocial_tx_record` 为唯一内容来源：`ContentReader` 负责单行、同根行、作者分页与投影归属；`AuthorProfileReader` 批量读 `bap_id` 的当前 ALIAS 资料；Proof/确认字段来自本地快照，不调用链上证据读取器、不实时查链。不读同步回执、不读已删除的内容／头像／关系集合、不访问旧存储；没有表记录时返回 404，不做兜底查询。

参与实体：`ContentRecord`（行映射）、`ContentNode`／`ContentRevision`（关系结论）、`LocalProofSnapshot`（本地快照中的签名与确认字段）、`AuthorDisplayRecord`（作者展示）、`ContentDtos`（响应 DTO）、`ContentCursor`（分页位置）。响应 `data` 形状为单条 `View`、列表 `{items, nextCursor}`、versions `{items, nextCursor, revision}`；字段与顺序由 `ContentDtos` record 顺序与 11 份 golden 锁定，本文不复制字段表。读侧无写入、无补偿：本地快照缺字段不构成失败；存储失败按 §5.3.9 返回 503，不改动任何行。链上查询不可用不进入本路径，也不返回 502。

#### 5.3.2 单条内容

`GET /api/v1/contents/{txid}`：

1. 控制器校验 `txid` 为 64 位小写十六进制，否则 400 `INVALID_IDENTIFIER`。
2. `findById` 未命中返回 404，`data` 为 `{txid, status: "not-found"}`。
3. 以该行 `rootTxid` 取同根节点，`ContentRelations.resolve` 计算关系。`rootTxid` 为空时不可读并返回 404：该行 `root_txid` 为空，按同根查询不会返回自身，目标行找不到即按不存在处理（§5.3.9）；数据面不把空根回填为自身 `txid`。
4. 组装 `proof`（本地快照字段）、`revision` 与 `authorDisplay`，按 §5.3.9 映射状态码；不实时查链。
5. `data` 为单条 `View`；`vout` 恒为 0，`parserVersion` 恒为 2，`firstObservedAt` 为 epoch 毫秒转 `Instant.toString()`。

异常：存储失败映射 503 `STORAGE_UNAVAILABLE`；本地快照缺失确认字段不失败，按 §5.3.6 返回 `null` 或省略。读侧 200／202／404／422 都返回 `{data, meta}`；400／503 返回 `{error, meta}`（§6.2）。202 的具体来源见 §5.3.9。

#### 5.3.3 作者列表

`GET /api/v1/contents?authorBapId=&limit=&cursor=`：

1. 控制器校验 `authorBapId`（Base58 20 字节）、`limit` 取 1~50；越界 400 `INVALID_IDENTIFIER`／`INVALID_LIMIT`。
2. 游标绑定 `author:<bapId>`；`pageByAuthor` 先按 keyset 取 `limit+1` 行。
3. 以页内 `rootTxid` 取同根修订图，只保留本页 `txid`、作者等于请求作者、修订状态不等于 `invalid` 的项。
4. 每项字段与单条相同但去掉 `markdown`；按 `(firstObservedAt, txid)` 倒序，有下一页时 `nextCursor` 才非空。
5. `data` 为 `{items, nextCursor}`；空页是合法结果，查询失败不表达为空列表。

#### 5.3.4 修订版本

`GET /api/v1/contents/{txid}/versions`：

1. `txid` 校验同上；`findById` 未命中或该行 `rootTxid` 为空时返回 404。
2. 以 `rootTxid` 取同根修订图，过滤同根、作者非空且与目标行作者相同、修订状态不等于 `invalid` 的项。
3. `data` 为 `{items, nextCursor, revision}`；`revision` 是请求 `txid` 的关系结论，无法计算时为 `null`，不伪造。
4. 关系为 `conflict` 时仍返回 200、`revision.status=conflict`、`latestKnownTxid=null`，历史版本按各自 `txid` 可读；冻结只发生在写侧。

`revision.revisionNo` 是后端按已知链计算的序号，只用于记录与判定，不是对外唯一版本标识；单条读取与版本项都以 `txid` 定位，客户端不得用 `revisionNo` 拼接版本入口或去重（D-08）。版本号展示、排序与“正文页最新版”归前端，后端只提供上述 `revision`／`versions` 数据（D-09）。

- **排序**：`selectByRootTxids` 不带 `ORDER BY`，数据库不保证行序。`ReadContentUseCaseImpl.page` 在返回前按 `(firstObservedAt, txid)` 倒序排序并分页，因此同一实现版本的响应顺序可重复；但该顺序尚未登记为对外契约，**后端不承诺跨版本稳定的顺序**，前端不得依赖后端返回顺序完成版本展示，跨分页合并后需自行按需要的键排序。若要把顺序升级为契约，需在 §6.3 登记并补契约断言，作为实现任务，不写成已具备的对外承诺。

#### 5.3.5 修订关系判定

`ContentRelations.resolve` 对同根节点集合逐节点计算，结果直接进入响应的 `revision`：

| 条件 | 结论 |
| --- | --- |
| 节点无作者（`authorBapId=null`） | `unverified` |
| 无 `previousTxid` | `valid`，`revisionNo=1` |
| 自引用：`previousTxid` 非空且 `txid` 等于 `previousTxid` 或 `rootTxid` | `invalid` |
| 父版或根缺失、父/根作者为空、路径深度超过 512 | `incomplete` |
| 作者不一致、根不一致、根自身有前版、路径成环 | `invalid` |
| 父版关系不是 `valid` | 继承父版状态 |
| 同根有效节点出现多个叶子 | 整组 `conflict`，`latestKnownTxid=null`，`branches` 为按字典序的叶子 |

只有一个叶子时 `latestKnownTxid` 为该叶子；分支不以时间或交易 ID 决定胜者，读侧保留各版本。`incomplete` 只表示当前覆盖不足，不阻止写入；写侧按 §5.1.3 只把可判定有效的行计为后继，再用 `requireValid` 拦 `invalid`。

- **自引用边界**：自引用只在 `previousTxid` 非空时判定；首版 `rootTxid` 等于自身 `txid` 是正常值，不判 `invalid`。
- **读侧 `unverified` 不可达**：已落库内容行都带 `identity_key`（写侧归属命中后才写入），正常读数据不会产生 `unverified`；该分支只可能来自历史/异常行或读侧防御映射（golden `read-unattributed`），结果映射为 202，不是 200。
- **取值映射**：`valid`／`incomplete`／`conflict`／`unverified` 分别对应[领域设计 §6.5](领域设计-Content-v0.1.0-20261203-1315.md#65-修订关系结论)的完整、缺失、历史并行、未验证四种对外结论；`invalid` 是协议或关系不合法（读侧 422、写侧 422 `INVALID_REVISION`），不属于四种关系结论。上述取值为读模型字符串，不是产品状态；`OQ-07`（§11 Q-06）已于 2026-12-04 关闭，五个字符串只作内部枚举，页面不显示内部关系枚举。

#### 5.3.6 proof 与链上观测

| 字段 | 来源与缺失表达 |
| --- | --- |
| `signatureStatus` | 已归属为 `valid`，未归属为 `unverified`；读侧不重新验签，行存在表示写入时验签通过 |
| `aipSignatureStatus` | 固定 `valid`；只有验签通过的内容才写入 |
| `signer` | `data.aipList[0].signatureAddress` |
| `identityEvidenceStatus` | 存储行有作者为 `verified`，无作者为 `missing`；读侧不重新归属 |
| `networkAccepted` | 本地快照字段；当前未包含，恒为 `null`，前端显示 `-` 或省略 |
| `confirmations` | 本地快照字段；当前未包含，恒为 `null`，不单独声称确认数 |
| `blockTime` | 本地快照字段；当前未包含，恒为 `null`；异步补写后才可能出现 |
| `observation` | 本地快照中的观测映射；当前恒为 `null`。补写后的键序维持 `txid`、`rawTx`、`visibility`、`networkAccepted`、`confirmations`、`identitySignature`、`outputs`、`observedAt`；缺失时省略 |

`proof` 与 `observation` 由本地快照组装，读取不发起链上请求、不返回 502、不依赖第三方 API；链上证据由支撑域异步补写到快照后才可能出现在响应中。缺失字段保持 `null`，前端显示 `-` 或省略；不得用请求参数、钱包回执或即时链上查询补齐。`b9aa262` 已移除对 `TransactionEvidenceReader` 的依赖，`read-ok` golden 按 `networkAccepted`／`confirmations`／`observation` 为 `null` 重录。持久化 OpenAPI 快照的 `x-side-effect` 仍描述“回读链上观测并缓存来源”，与实现的只读本地快照不一致，重新生成时必须修正。

#### 5.3.7 authorDisplay

`authorDisplay` 键序为 `profile`、`source`、`observedAt`；`profile` 键序为 `name`、`type`、`bio`、`imageUrl`，无资料时整体为 `null`。

- 按页内作者去重后调用 `AuthorProfileReader.read`，读 `bap_id.identity` 的 ALIAS 原始 schema：`@type` → `type`、`description` → `bio`、`image` → `imageUrl`。
- 资料行缺失、`identity` 为空或 JSON 不可解析时三项均为 `null`；有资料时 `source=current-profile`，`observedAt` 取 `identityEventTime`，缺失回退 `timestamp`。

#### 5.3.8 coverage、meta 与 nextCursor

- `coverage` 表示读取覆盖不完整，不声称全量历史；字段顺序为 `status`、`scope`、`provider`、`observedAt`、`historyComplete`、`recentWindowComplete`、`checkpoint`，当前固定为 `incomplete`、`mainnet`、`verified-transactions`、本次读取时间、`false`、`false`、`null`。
- `coverage` 固定 `incomplete` 意味着该提示对任何响应都为真，不是本次读取的缺口判定；前端只能当提示，不能当发布门禁（由前端实现设计负责），后端不据此改变状态码。
- `meta` 键序为 `requestId`、`network`、`respondedAt`、`source`、`observedAt`、`scope`、`coverage`；`source` 为 `verified-transactions`，`network` 为 `main`。
- `nextCursor` 是 base64url（无填充）JSON，载荷为 `binding`、`scope`、`firstObservedAt`、`txid`；`binding` 为 `author:<bapId>` 或 `root:<rootTxid>`。解码时校验绑定、`scope=mainnet`、时间可解析、`txid` 为 64 位十六进制，任一不满足返回 400 `INVALID_CURSOR`。`ContentCursor` 必须能解码旧版游标，编码字节不要求与旧版逐字节相同。

#### 5.3.9 状态映射与边界

| 条件 | HTTP | 说明 |
| --- | --- | --- |
| 行不存在或 `rootTxid` 为空 | 404 | `{txid, status: not-found}`；无回退查询；空根不可读见 §5.3.2 |
| 关系 `invalid` | 422 | 协议或修订关系非法；返回完整 `View` 与 `{data, meta}`，不是错误信封 |
| 作者为空（`authorBapId=null`） | 202 | 对应 `revision.status=unverified`；正常写路径不产生此类行，只来自历史/异常数据或读侧防御映射 |
| 关系 `incomplete` 且作者非空 | 202 | 已归属但关系不完整；`latestKnownTxid` 可能因同根存在唯一有效叶子而非空（§5.3.5）。不得因 202 隐藏作者或 `authorDisplay`，也不得单凭状态码禁止修订 |
| 关系 `conflict` 或 `valid` | 200 | `conflict` 时 `latestKnownTxid=null`，版本各自可读 |
| `txid`、`authorBapId`、`limit`、游标非法 | 400 | `INVALID_IDENTIFIER`／`INVALID_LIMIT`／`INVALID_CURSOR` |
| 存储读取失败 | 503 | `STORAGE_UNAVAILABLE` |

- **202 的两种来源**：读侧 202 可能来自未归属（`data.authorBapId=null`，`data.revision.status=unverified`）或关系不完整（`data.authorBapId` 非空，`data.revision.status=incomplete`）。前端用 `authorBapId` 与 `revision.status` 区分，**不得把 202 一律当未归属**，也不得据此一律隐藏作者资料或一律禁止修订；`incomplete` 且 `revision.latestKnownTxid` 非空表示当前已知唯一最新版，放行判断以领域设计 §6.5 的关系结论与作者归属为准。202 不等于链上确认中，也不表示发布失败。
- **信封**：读侧 200／202／404／422 使用 `{data, meta}`，400／503 使用 `{error, meta}`；422 是关系结论，不因状态码改用错误信封，golden `read-invalid-revision` 固定该行为（§6.2）。
- **空根**：`rootTxid` 为空的行在单条、versions 与作者列表中都不返回；写入路径首版已保证 `rootTxid` 非空，该情况只来自历史或异常数据。

与旧模型的边界：内容行不存在时 404，不回退同步记录、旧集合或请求参数；`identityTxids`、`projectionStatus`、`operationId`、同步回执字段均不返回；`networkAccepted`／`confirmations` 是本地快照中的确认展示字段，不替代钱包广播回执，也不作为发布/读取门禁。

#### 5.3.10 场景映射

- `@REL-03` 未归属内容不作为身份作品 → 同步 202 不落库，按 `txid` 读 404，作者列表不返回。
- `@ACC-08` 广播成功即 Published、同步失败仍显示已发布并重试 → 单条读取可返回 200，Proof/确认字段缺失为 `null`；202 不用于“确认中”，读取不依赖 indexer 或实时链上证据。
- `@ACC-12` 同一 TxID 重复/并发同步幂等 → 顺序重放 200、不同作者 409、并发目标 200/409；最终至多一行，不把 503 当正常结果。
- `@ACC-09` 修改产生新版本、旧版可读 → 新 `txid` 独立行；旧 `txid` 仍可单条读取；versions 按 `rootTxid` 返回同根版本。
- `@REL-04` 缺失前版不能成为唯一最新 → 关系 `incomplete`，不声称唯一最新，发布继续按已知最新放行。
- `@REL-04` 竞争后继保留为并行 → 两版本都保留，不选主，关系为 `conflict`。
- 读侧 202 的两类来源 → 未归属行（`authorBapId=null`）与已归属但关系 `incomplete`；后端不改状态码，前端按 §5.3.9 区分展示。

## 6. 接口设计

### 6.1 API 全景清单

| 调用端/tag | 所属模块 | 功能点 | Method | Path | 请求 VO | 响应 VO | 副作用 | 幂等 | 兼容说明 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Content | content 内容读侧 | 单条内容读取 | GET | `/api/v1/contents/{txid}` | 路径参数 `txid` | `{data: View, meta}`；404 为 `NotFound` | 无；只读本地快照，不实时查链 | 是；安全方法 | 路径、状态码、字段与顺序冻结；`operationId=readContent`、`x-fid=F-API-06` |
| Content | content 内容读侧 | 作者内容列表 | GET | `/api/v1/contents` | 查询参数 `authorBapId`、`limit`、`cursor` | `{data: {items, nextCursor}, meta}` | 无 | 是；安全方法 | 冻结；`operationId=listContents`、`x-fid=F-API-07` |
| Content | content 内容读侧 | 修订版本列表 | GET | `/api/v1/contents/{txid}/versions` | 路径参数 `txid`；查询参数 `limit`、`cursor` | `{data: {items, nextCursor, revision}, meta}` | 无 | 是；安全方法 | 冻结；`operationId=readContentVersions`、`x-fid=F-API-08` |
| Transaction | transaction 交易写侧 | 同步钱包已广播的签名交易（内容路由） | POST | `/api/v1/transactions/sync` | JSON 三键 `bapId`／`txid`／`rawTx`；请求头 `Idempotency-Key` | `{data: {bapId, txid, status}, meta}` | 写 `bsocial_tx_record`；内容路由每次请求至多一条写语句 | `txid` 单键；顺序重放 200／归属冲突 409；并发同 `txid` 按全局幂等目标收敛为 200／409，不以 503 作为正常结果 | 路径、三键、既有状态码不变；新增 409 `REVISION_CONFLICT`、422 `REVISION_UNCHANGED`；`operationId=syncSignedTransaction`、`x-fid=F-ID-02` |
| — | 支撑域（不在内容读侧路径） | 交易证据读取 | GET | `/api/v1/transactions/{txid}/proof` | — | — | — | — | 内容读侧不调用；`/contents/{txid}` 的 Proof 只读本地快照；该端点属支撑域，代码未落地，另立任务 |

完整请求／响应字段、nullable、示例与字段约束以代码注解生成的 OpenAPI 为准（见 §6.3），本文只保留全景清单。内容读侧 200 响应 `data` 的字段顺序由 `ContentDtos` record 顺序与 11 份 golden 锁定，本文不重复字段表。

### 6.2 错误码

| 状态 | 错误码 | 触发 | 来源 |
| --- | --- | --- | --- |
| 400 | `INVALID_IDENTIFIER` | `txid`／`bapId` 形态非法 | 既有 |
| 400 | `INVALID_REQUEST` | 请求三键不符、`txid` 与幂等键不一致、空值或类型错误 | 既有 |
| 400 | `INVALID_LIMIT`、`INVALID_CURSOR` | `limit` 不在 1~50；游标解码或绑定校验失败 | 既有 |
| 400 | `INVALID_TRANSACTION` | `rawTx` 形态不符 | 既有 |
| 404 | — | 内容行不存在（`{data: not-found}`，不是错误信封） | 既有 |
| 409 | `OPERATION_CONFLICT` | `txid` 已属于其他 `bapId` | 既有 |
| 409 | `REVISION_CONFLICT` | 前版已有可判定有效的后继；同根已知有效节点为多叶子（历史并行版本），冻结新修订 | **扩展** |
| 422 | `INVALID_PROTOCOL` | 协议字段、字段数或输出布局不符 | 既有 |
| 422 | `SIGNATURE_INVALID` | AIP 验签失败 | 既有 |
| 422 | `INVALID_REVISION` | 修订关系为 `invalid` 或 legacy 字段不符 | 既有 |
| 422 | `CONTENT_UNSUPPORTED`、`CONTENT_TOO_LARGE`、`CONTENT_ENCODING_INVALID`、`CONTENT_EMPTY` | MIME 非 `text/markdown`；正文超 102400 字节；非 UTF-8 或含 NUL；正文为空 | 既有 |
| 422 | `IDENTITY_MISMATCH` | 签名地址归属的 BAP ID 与请求 `bapId` 不同 | 既有 |
| 422 | `REVISION_UNCHANGED` | 正文摘要与前版相同，不产生新版本 | **扩展** |
| 422 | `INVALID_TRANSACTION`、`TXID_MISMATCH` | `rawTx` 不是合法交易；同步复算 TxID 与请求不符 | 既有 |
| 503 | `STORAGE_UNAVAILABLE` | 数据库读取或写入失败；内容读侧不因链上查询失败返回 503 | 既有 |

**信封按端点拆分**：

| 入口 | 状态码 | 信封 |
| --- | --- | --- |
| 内容读侧三条 GET | 200／202／404／422 | `{data, meta}` |
| 内容读侧三条 GET | 400／503 | `{error, meta}` |
| 同步入口内容路由 | 200／201／202 | `{data, meta}` |
| 同步入口内容路由 | 400／409／422／503 | `{error, meta}` |

- 读侧 422 是关系 `invalid` 的读取结论，仍返回完整 `View` 与 `meta`；golden `read-invalid-revision`（422，`data` 信封）与前端 API-C2 的页面分支按此对齐，不因状态码 422 改用错误信封。
- 同步入口 409／422 是请求被拒，返回 `{error, meta}`；`error` 键序为 `code`、`retryable`、`field`。两个扩展错误码只由同步入口返回，均 `retryable=false`、`field=null`，不改变读侧状态码。`ApiResponses.error` 以状态码计算 `retryable`（≥500 为 true），409／422 自动为 `false`，无需新增映射代码。
- 读侧 404 为 `{data: not-found}`，202 为 `{data: ...}`，都不是错误信封。`BE-08` 的验收期望按本表拆分（读侧 422 走 data、同步 409／422 走 error），由验收清单另行同步，不在本设计复制执行项。读侧移除 502 上游依赖后，链上查询不可用不再改变内容读取状态码；本地快照缺失字段按 §5.3.6 表达。
- 不新增其他错误码，不返回 PENDING、`operationId` 或 storage receipt；429 `ASSET_QUOTA_EXCEEDED` 只属于头像路由。
- 非法 `authorBapId` 返回 400 `INVALID_IDENTIFIER`，不返回 500；由 `list-invalid-author` golden 与 `ContentControllerTest` 固化。

### 6.3 契约登记与兼容

- 契约事实源是 `metanet4j-ownword` 的 `@Operation`／`@Parameter`／`@ApiResponses`／`@Tag` 与 `@OwnWordApi` 注解，运行期由 springdoc 生成，不手写 OpenAPI。生成说明与已知缺口见[OpenAPI 生成说明](../../contracts/openapi/ownword-generated-v0.4.0-README.md)。
- `b9aa262` 已更新代码注解：同步入口登记既有 409 `OPERATION_CONFLICT`、新增 409 `REVISION_CONFLICT` 与 422 `REVISION_UNCHANGED`，读侧移除 502。持久化生成快照[ownword-generated-v0.4.0-20261126-1800.yaml](../../contracts/openapi/ownword-generated-v0.4.0-20261126-1800.yaml)尚未重新生成，仍缺上述错误码且 `x-side-effect` 仍是旧描述；本轮未执行 OpenAPI 生成。重新生成时按注解产出即可，不得手改 YAML；契约注册与断言由验收清单另行补。
- `contentDigest` 的算法与编码不在响应 schema 中自描述：当前为正文原始字节的 SHA-256 小写十六进制（64 位），空值仅可能来自历史行并原样返回 `null`。前端与第三方按此约定校验，不在后端重复产品事实。
- 接口冻结由 11 份 golden 逐字段锁定：`read-ok`、`read-unattributed`、`read-incomplete`、`read-invalid-revision`、`read-not-found`、`read-invalid-identifier`、`list-page`、`list-invalid-cursor`、`versions-ok`、`versions-not-found`、`list-invalid-author`；`b9aa262` 因读侧去链把 `read-ok` 的 proof 网络/确认/observation 改为 `null` 并重录，其余 10 份未变。除该预期读侧变更外，内容契约变化必须保持 golden 逐字节不变。
- 同步入口的 200／201／202／409 `OPERATION_CONFLICT` 与三键请求保持不变；顺序重放语义不变，并发同 `txid` 按幂等目标收敛为后到者 200／409；只扩展两个错误分支与前端的错误识别，不改变成功响应形状。

## 7. 数据一致性、幂等与事务

### 7.1 txid 幂等

- 所有链上交易按全局不变量 23 以 `txid` 全局幂等；幂等键只有 `txid`，由 `bsocial_tx_record.tx_id` 主键承载；不保存同步记录、`operationId` 映射或待完成状态。
- 幂等检查先于协议解析与修订校验：顺序重放同一 `bapId` 返回 200，不同 `bapId` 返回 409 `OPERATION_CONFLICT`，均不重新执行解析、归属与单线检查。重放只比 `txid` 与 `identity_key`，不比对 `rawTx`：同一 `txid` 携带不同 `rawTx` 且作者相同时仍 200、不写库；作者不同时 409。
- 202 不落库，因此重放会重新解析与归属；归属后可用时可能由 202 变为 201，不视为状态回退。
- **并发同 txid（已实现）**：两个请求可能都通过预检，写入侧处理 `tx_id` 主键冲突：`PostgresBsocialService.saveOrUpdateBsocialTx` 捕获重复键并按既有行返回“已存在”；内容路径重读既有行归属，同作者返回 200，不同作者返回 409 `OPERATION_CONFLICT`，不把重复键异常映射为 503，也不产生第二行。不新增请求去重表。
- **验证边界**：并发收敛由 `PostgresBsocialServiceContractTest` 7/7、`SyncContentUseCaseImplTest` 并发重放/他人占用用例与 `TransactionSyncApiTest` 并发重放用例覆盖；E2E `ConcurrentSyncRunner` 实测同作者并发 `[200,201]`、无 503、`CT-13-DB01` 恰 1 行。不同作者并发在窗口内可能先命中归属校验返回 422 `IDENTITY_MISMATCH`，固定 201+409 无法稳定构造，由顺序路径 409 覆盖（D-16、D-19）。

### 7.2 单线检查的非原子边界

- 第 1~4 步修订校验与投影写入之间没有锁、没有数据库唯一约束；两个并发请求可能同时通过检查并各自写入，形成并行版本。
- 该边界是产品裁决的已知边界（D-03）：不考虑两个设备几乎同时发布，不承诺并发单线；正常顺序场景由第 2、3 步拒绝后到设备。
- 并行版本产生后：读侧按 `conflict` 保留各版本、不选主；写侧后续修订按第 2、3 步冻结；不做选主、合并或删除（D-05）。
- 不加 advisory lock、不提升隔离级别、不加部分唯一索引；如需并发保证，必须先改产品结论并单独评审。

### 7.3 单表单行写入与事务边界

- 投影写入是单表单行写入，主键 `tx_id`；未命中插入整行，命中且 `block` 非空时只更新 `block`，`data` 不可变。实现为“查询后插入/更新”的两步调用，不是原子 upsert。
- 内容写路径没有 `@Transactional`，也没有多语句业务事务或回滚边界；原子性来自单条 INSERT／UPDATE 与 `tx_id` 主键。ownword 不持有 SQL，经 `BsocialService.saveOrUpdateBsocialTx` 提交 store 调用；其他数据库失败在同步入口映射 503，并发重复键按 §7.1 的幂等目标收敛为 200／409。
- 内容行与修订关系没有第二份副本：修订关系由同根行实时计算，可重建；不维护修订指针表或缓存表。

### 7.4 锁与唯一约束

| 机制 | 当前选择 | 说明 |
| --- | --- | --- |
| 应用锁 | 不使用 | 无本地锁、无分布式锁、无 advisory lock |
| 数据库唯一约束 | 仅主键 `tx_id` 与既有唯一索引 | 不为“一个前版最多一个后继”加唯一约束 |
| 事务隔离 | 数据库默认 | 不提升隔离级别；内容写路径没有业务事务，单条语句自动提交 |
| 幂等 | `tx_id` 主键 + 入口预检 + 写入侧并发收敛 | 不保存幂等键表；并发同 `txid` 目标为 200／409，不以 503 作为正常结果 |
| 一致性 | 最终一致 | 投影由原交易重建，读侧不信任旧缓存 |

### 7.5 历史并行版本与读模型一致性

- 历史并行版本（旧数据或极端并发产生）保留可读，冻结新修订；读侧结论为 `conflict`、`latestKnownTxid=null`，各版本按自身 `txid` 固定可读。
- 修订关系是读模型，可丢弃重建；不写回版本，不维护“当前最新”持久字段。
- `coverage` 固定 `incomplete`，表示覆盖不完整、不声称全量历史；覆盖缺口不阻断发布，也不用于选主。
- 读侧不回退旧集合、同步回执或请求参数；同一 `txid` 的正文与作者只来自 `bsocial_tx_record`，Proof/确认只来自本地快照，不实时查链。
- 同一 TxID 的重复、并发与恢复同步只产生一份记录；这是全局不变量 23 的落实，不依赖调用方状态或本地生成 ID。

## 8. 决策记录

| 编号 | 决策 | 选择 | 依据 | 影响 |
| --- | --- | --- | --- | --- |
| D-01 | 版本线 | 同一篇文章只允许一条版本线，一个前版最多一个后继，不允许 `v2a`／`v2b` | [核心认知 · Content](核心认知-Content.md#75-contentrevision) §6.1、§7.5；[领域设计](领域设计-Content-v0.1.0-20261203-1315.md#22-可写聚合与不可写投影) §2.2、§7.5；2026-12-03 产品裁决 | 写侧新增第 2、3 步与 409；历史并行冻结新修订；不涉及表结构 |
| D-02 | 后到设备 | 顺序场景下基于旧版的发布被拒绝；草稿保留、刷新到最新版后由用户重新应用，不自动合并 | 核心认知 §7.5；[验收清单](../../contracts/acceptance/验收清单-Content修订单线与签名前检查-20261203-1813.md) §3；[前端实现设计](../../frontend/content/实现设计-Content-v0.1.0-20261203-1315.md) | 后端只返回 409；前端须在签名前拦截，否则作者可能已广播并付费 |
| D-03 | 并发边界 | 不考虑两个设备几乎同时发布不同交易；不加数据库唯一约束，只在应用层检查；极端并发可能产生并行版本。同一 `txid` 的并发不是并发单线问题，必须按幂等目标收敛为后到者 200／409，不以 503 作为正常结果（D-16、D-19） | [领域设计](领域设计-Content-v0.1.0-20261203-1315.md#75-并发与多设备修订) §7.5；关键认知共有 §4 不变量 23；§7.1 | 检查与写入非原子；不同 TxID 的并发单线仍不承诺；同一 TxID 不产生第二行 |
| D-04 | legacy 三字段 | 继续接受 `ownword.revision`／`ownword.rootTxid`／`ownword.previousTxid` 作为新修订输入；显式、临时例外，不新增、不扩展，迁移关闭后失效 | 核心认知 §7.5、§10.3、§12；[共有核心认知](../核心认知-共有.md#55-链上协议与互通性) §5.5 已正式登记；`content.feature` legacy 场景 | 例外只在 Content 分册登记，共有 §5.5 全局规则不变；实现只解析、不扩展；第三方互通未验证 |
| D-05 | 历史并行版本 | 保留可读、冻结新修订；不选主、不合并、不删除 | 核心认知 §7.5；领域设计 §6.5；`content.feature` 竞争后继场景 | 读侧返回 `conflict`、`latestKnownTxid=null`；写侧第 3 步拒绝 |
| D-06 | 覆盖不完整 | 不阻止发布；按“当前已知最新版”判断；第 2 步只把可判定有效的行计为后继，发现后继时拒绝 | 核心认知 §7.5；领域设计 §6.5；验收清单 `BE-07` | 无法判定的后继行不按 409，回落到 `requireValid`；不把 `incomplete` 写成冲突 |
| D-07 | 无变化与过期 | 正文相同 422 `REVISION_UNCHANGED`；前版已有可判定有效的后继 409 `REVISION_CONFLICT`；两者同时命中时按第 1 步返回 422 | 核心认知 §11 第 10、11 项；`content.feature` `@ACC-10`、`@ACC-11` | 两个契约扩展错误码；只在同步入口返回；读侧 422 仍为 data 信封；过期且正文未变时前端文案须同时提示刷新 |
| D-08 | 版本身份 | `txid` 是唯一版本身份；`revisionNo` 是派生展示与判定序号，不是协议字段 | 核心认知 §7.5；领域设计 §5.1 | 读侧以 `txid` 定位；客户端不得用 `revisionNo` 拼接入口或去重 |
| D-09 | 展示归属 | 版本展示归前端；后端只提供 `revision`／`versions` 数据 | 核心认知 §7.5、§11；前端实现设计 §5.3.1、§5.3.2 | 不新增展示接口、字段或“最新版”路由 |
| D-10 | 交付口径 | P0–P4 与单线校验、两个错误码、本地快照 Proof、TxID 幂等均已实现（component `b9aa262`）；E2E、真实 PostgreSQL 并发与 BAP 表落库未验证 | §1.3 证据 | 文档不得把设计写成已验收；剩余验证项见 §10.2、§11 |
| D-11 | 运行模式 | 只有 `live` 一种，作用域固定 `mainnet`；不存在模拟分支 | [实现设计-Identity-单一模式与简化存储](../identity/实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md) §4；[存储设计](../../backend/存储-PostgreSQL平台-v0.6.0-20261202-0055.md) | 不保存同步记录、操作记录或 `operationId` |
| D-12 | 唯一事实源 | 内容与头像共用 `bsocial_tx_record`；`data` 保存完整 `BsocialDto`，生成列只作查询投影 | 存储设计 §3.3、§4；核心认知 §7.4 | 只写 `data`，不双写生成列；无表记录即无内容 |
| D-13 | 代码结构 | 内容按 `web`／`app`／`domain`／`port`／`persist` 分层，SQL 只在 `metanet4j-store-sql` | [代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md) §1、§2、§7；`ArchitectureRulesTest` 18/18 | 写侧校验落在 app／domain，不新增端口或第二套写路径 |
| D-14 | 投影写入 | 单表单行写入（先查后 INSERT 或只更新 `block`），无业务事务；不新增锁、索引或唯一约束 | 代码事实：`PostgresBsocialService.saveOrUpdateBsocialTx`、`BsocialTxRecordStore`；存储设计 §6（`@Transactional` 描述仅覆盖 BAP 写仓储，差异见 §11 Q-14） | 每次请求至多一条写语句；`data` 不可变；并发重复键按既有行收敛 200／409，不再映射 503（`b9aa262`；真实 PG 并发未验证） |
| D-15 | 契约扩展 | 只新增 409 `REVISION_CONFLICT`、422 `REVISION_UNCHANGED`，其他路径、字段与错误码不变；信封按端点拆分（D-17） | 核心认知 §11；`content.feature`；验收清单 §3；§6.2 | OpenAPI 需重新生成并补登既有 409 与新增 409／422；前端需识别新码；回滚后新码消失 |
| D-16 | 并发同 txid | 顺序重放同作者 200、不同作者 409；并发同 `txid` 按幂等目标收敛为后到者 200／409，不产生第二行，不把 503 当作正常结果 | 全局不变量 23；[领域设计](领域设计-Content-v0.1.0-20261203-1315.md#75-并发与多设备修订) §7.5；§7.1；验收清单 `BE-15` | 已实现：`PostgresBsocialService` 捕获重复键并按既有行作者收敛 200／409（`b9aa262`）；E2E 同作者并发 `[200,201]`、DB 1 行，不同作者固定 201+409 未稳定构造 |
| D-17 | 错误信封 | 读侧 200／202／404／422 为 `{data,meta}`、400／503 为 `{error,meta}`；同步侧 200／201／202 为 `{data,meta}`、400／409／422／503 为 `{error,meta}` | 代码事实：`ContentController.respond` 与 `ApiResponses`；golden `read-invalid-revision`；§6.2 | 读侧 422 不改为 error 信封；读侧去除 502；`BE-08` 验收期望由验收清单按入口拆分；不新增错误码 |
| D-18 | 本地快照 Proof | 内容读侧不调用 Chain Query/`TransactionEvidenceReader`，不实时查链；Proof/确认取本地快照，缺失为 `null` 或省略；支撑域异步补写 | 2026-12-04 产品裁决；[核心认知 · Content](核心认知-Content.md) §11 第 8 项；共有 §5.4 支撑边界 | 读取不再返回 502；确认展示可能缺失；不改变内容业务状态 |
| D-19 | TxID 全局幂等 | 同一 TxID 的重复、并发与恢复同步只产生一份记录；并发收敛为 200／409，不以 503 作为正常结果 | 共有 §4 不变量 23；核心认知 §11 第 12 项；§7.1 | 写入侧需处理重复键并按作者判定；与不同 TxID 的并发单线边界分开 |
| D-20 | 发布验收口径 | 钱包广播成功 + OwnWord 验签/写入成功 + 本地可读；广播成功后同步失败仍显示已发布并重试 | 2026-12-04 产品裁决；[核心认知 · Content](核心认知-Content.md) §6.1、§9.3、§11 第 8 项 | 后端只承担验签/写入与本地可读；不因同步失败回退内容状态，不要求链上确认或第三方证据 |

## 9. 影响面

### 9.1 调用方与契约

| 对象 | 影响 | 阻塞级别 |
| --- | --- | --- |
| 前端发布／修订流程 | 需识别 409 `REVISION_CONFLICT`、422 `REVISION_UNCHANGED`；需在打开编辑与签名前检查；发布成功以钱包广播 + 本设计同步写入为准，不做回读比较；同步失败仍显示已发布并按同一 TxID 重试 | P0 |
| 前端阅读／版本历史 | 读侧字段、顺序、状态码不变；`revision`／`versions` 已提供展示所需数据 | 无 |
| 同步入口调用方 | 成功响应与 200／201／202／409 `OPERATION_CONFLICT` 不变；顺序重放 200；并发同 `txid` 已收敛为 200／409（`b9aa262`）；E2E 同作者并发 `[200,201]`、DB 1 行，不同作者固定 201+409 未稳定构造；新增两个拒绝分支 | 契约已实现并通过 E2E 81/81 |
| 其他公开读取方 | 三条 GET 路径、字段与状态码不变 | 无 |
| OpenAPI 生成快照 | 当前快照未含两个新错误码，也未登记既有 409 `OPERATION_CONFLICT`，且与当前注解不一致；读侧 502 在目标实现中不再可达；实现后必须重新生成（见 §6.3） | 需同步 |
| E2E 与测试工程 | 已补 stale／no-op／parallel／ACC-09／同 TxID 并发／去链 proof 用例并执行 81/81 | 已关闭（证据 `20261204-2005-content-revision-final`） |

### 9.2 数据、配置与回滚

| 项 | 影响 | 回滚 |
| --- | --- | --- |
| 数据 | 不新增表／列／索引；被拒绝的修订不写 `bsocial_tx_record`；已写入的新修订与旧版同列同形状 | 无 schema 回滚；已写入行保持可读；未写入行无需清理 |
| 配置 | 无新增运行模式或配置项；测试环境沿用 JDK 25、隔离 Maven 仓库与 PostgreSQL `bap_user` | 移除测试环境变量即可，不影响生产路径 |
| 代码 | 回滚到 P4 提交 `ee7c690` 后旧代码可继续读同表同列数据；单线校验与两个错误码消失 | 前端需同时回退错误识别；已发布内容不受影响 |
| 契约 | 新增两个错误码；信封按端点拆分；路径、字段与旧错误码不变 | 回滚后前端不再识别新码；已拒绝请求无数据需清理 |
| 已发布内容 | 旧版本按 `txid` 固定可读；历史并行版本继续可读 | 不迁移、不删除 |

### 9.3 P0 级阻塞与当前状态

- **P0-1 前端签名前检查**：后到设备仍可能在广播后收到 409／422；交易已广播，矿工费不可退，后端只能保证不落库。前端检查（打开编辑、签名前各一次）是让“拒绝”发生在付费之前的唯一手段。前端已实现（`532b43a`、`7fb08e5`），技术验证见[前端实现设计](../../frontend/content/实现设计-Content-v0.1.0-20261203-1315.md) §1.6；E2E 与并行/检查失败浏览器场景未执行。
- **P0-2 前端同步契约未对齐**：前端已改为三键同步并移除旧恢复路由依赖（`532b43a`、`7fb08e5`）；真实 API 测试 61/61（`0506ad2`/`b9aa262` 受控后端）与 E2E 81/81。不再作为实现阻塞。
- **P0-3 单线校验**：已实现（`b9aa262`）；`SyncContentUseCaseImplTest`、`ContentRelationsTest` 与 `TransactionSyncApiTest` 覆盖四步校验、409／422 映射与失败不写投影；E2E `CT-09/10/11` 验证 409／422、被拒 txid 0 行与旧版可读。
- **协议合规口径**：legacy 三字段的接受是[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性) 已正式登记的临时例外；仅覆盖三个既有字段，不新增、不扩展，迁移关闭后失效。本轮未验证第三方公开协议互通；迁移关闭后单独验收，不作为本轮阻塞。
- **P0-4 读侧实时查链**：已消除。`ReadContentUseCaseImpl` 不再调用 `TransactionEvidenceReader`，`networkAccepted`／`confirmations`／`blockTime`／`observation` 恒为 `null`，读侧无 502（`b9aa262`，§5.3.6、D-18）。
- **P0-5 并发同 TxID 503**：已实现重复键收敛（`b9aa262`），同作者 200、不同作者 409，不映射 503；E2E 同作者并发实测 `[200,201]`、无 503、DB 恰 1 行；不同作者并发固定 201+409 未稳定构造（§7.1、D-19）。

## 10. 验收标准

### 10.1 引用

- 后端执行清单与通过判据：[验收清单](../../contracts/acceptance/验收清单-Content修订单线与签名前检查-20261203-1813.md) §4（`BE-*`）、§7（命令与判据）、§8（不验收与已知边界）、§9（放行条件）。
- 产品与关系场景：[content.feature](../../contracts/acceptance/content.feature) 15 个设计级场景；`@requires-revision-protocol` 只表示 `ACC-09` 第三方互通迁移后单独验收，不作为当前发布阻塞；legacy 场景按已登记例外可执行；不再使用 `@requires-indexer`。
- 实现验证命令与证据格式统一按验收清单 §7 执行，本文不复制命令与 Given/When/Then。

### 10.2 覆盖矩阵

| 需求编号 | 验收项 | 后端实现点 | 当前状态 |
| --- | --- | --- | --- |
| `@ACC-07` | 钱包拒绝保留草稿并取消发布 | 不在后端范围；后端不参与草稿与取消 | 不可由本设计验证（清单补 §11 第 7 项执行位） |
| `@ACC-08` | 广播成功即 Published；OwnWord 写入成功且本地可读为发布验收；同步失败显示已发布并重试 | 单条读取 200；`proof.networkAccepted`/`confirmations` 取本地快照，当前恒为 `null`；读侧不查链、不返回 502 | 已实现（读侧单测/合同测试 + E2E `RD-11`、`CT-12`）；不要求 indexer/pending，不声称 MINED/确认数 |
| `@ACC-09` | 修改产生新版本、旧版可读 | 写侧新 `tx_id` 一行、旧行不可变；读侧旧 `txid` 单条 200、versions 同根返回两版 | 已实现并通过 E2E `CT-12`（201、旧 TxID 200、versions 两版、`latestKnownTxid` 正确）；第三方互通迁移关闭后单独验收 |
| `@ACC-10` | 旧版后继发布被拒绝 | §5.1.3 第 2 步 → 409 `REVISION_CONFLICT`，0 行新增；前版与后继保持可读，草稿由前端保留 | 已实现（后端单测 + E2E `CT-09`：409、0 行、旧版/后继可读） |
| `@ACC-11` | 正文未变化不产生版本 | §5.1.3 第 1 步 → 422 `REVISION_UNCHANGED`，0 行新增；原版本保持可读 | 已实现（后端单测 + E2E `CT-10`/`CT-11`：409/422、被拒 0 行、旧版可读） |
| `@ACC-12` | 同一 TxID 重复/并发同步幂等 | §7.1；顺序重放同作者 200、不同作者 409；并发按幂等目标 200/409，最终至多一行 | 顺序语义已实现并有单测及 E2E 重放；同作者并发 E2E 实测 `[200,201]`、DB 1 行；不同作者并发固定 201+409 未稳定构造 |
| `@REL-03` | 未归属内容不作为身份作品 | 同步 202 不落库；按 `txid` 读 404；作者列表不返回 | 已实现（既有单测） |
| `@REL-04` | 缺失前版不能成为唯一最新 | 读侧关系 `incomplete`，不声称唯一最新；写侧不因缺口拒绝 | 已实现（读侧）；写侧缺口放行有单测 |
| `@REL-04` | 竞争后继保留为并行 | 读侧 `conflict`、`latestKnownTxid=null`、不选主 | 已实现（读侧，既有测试） |
| `@REL-04` | 历史并行冻结新修订 | §5.1.3 第 3 步 → 409 `REVISION_CONFLICT`，0 行新增 | 已实现（后端单测 + E2E `CT-10`/`CT-11`：409/422、被拒 0 行、旧版可读） |
| `@REL-04` | legacy 三字段作为登记例外继续可用 | 22 字段解析 → 按新修订投影 | 已实现（`PostProtocolTest` 6/6 + E2E 基线 `FIX-CT-REVISION` 201） |
| `BE-01` | 同步三键与既有响应不回归 | 三键、201／200／202／409 `OPERATION_CONFLICT` 不变 | 已实现（`TransactionSyncApiTest` 18/18 + E2E 基线 Java HTTP 24/24、修订批次 5/5） |
| `BE-02` | 旧版后继拒绝 | §5.1.3 第 2 步 | 已实现（单测 + E2E） |
| `BE-03` | 历史并行冻结 | §5.1.3 第 3 步 | 已实现（单测 + E2E） |
| `BE-04` | 正文无变化 | §5.1.3 第 1 步 | 已实现（单测 + E2E） |
| `BE-05` | legacy 兼容例外 | §5.2.3；不新增、不扩展字段 | 已实现（`PostProtocolTest` 6/6 + E2E 基线 `FIX-CT-REVISION` 201） |
| `BE-06` | 幂等与冲突 | §7.1；顺序重放同 `txid` 200、换 BAP 409；并发同 `txid` 目标 200/409，不以 503 作为正常结果 | 已实现（单测 + E2E 顺序重放与并发重放） |
| `BE-07` | 覆盖不完整 | §5.1.3；`incomplete` 不拒绝；无法判断时回落 `requireValid`；第 2 步只统计可判定有效的行 | 已实现（单测：缺口放行、`invalid` 行不计、不可判定行不按冲突；E2E 未单列该场景） |
| `BE-08` | 错误信封 | §6.2；按入口拆分：读侧 422 为 `{data, meta}`，同步 400／409／422／503 为 `{error, meta}`；读侧不再有 502；新码 `retryable=false`、`field=null` | 已实现（单测 + E2E `CT-09/10` 的 `{error,meta}`、`retryable=false`、`field=null`；读侧 422 data 由 golden/单测覆盖） |
| `BE-09` | 无 DDL 变更 | §4.5；无 SQL／DDL 改动 | 已实现（`b9aa262` 提交 diff 无 SQL／DDL；E2E 未新增表/列） |
| `BE-10` | 读侧不回归 | 11 份 golden 状态、字段顺序与信封 | 已实现（`ContentContractSnapshotTest` 11/11；E2E 基线读侧 CT-03/07/08、RD-05/06/09 全绿） |
| `BE-11` | 架构与静态 | 分层规则、`ArchitectureRulesTest`、Checkstyle | 已通过（ownword 202/0/0/1、`ArchitectureRulesTest` 18/18、Checkstyle 0、reactor 14 模块全绿；E2E 11 批 81/81） |
| `BE-12` | 文档／契约同步 | 本文、领域设计、评审报告、`content.feature` 与错误码表 | 本轮已同步文档；OpenAPI 重新生成仍待执行 |
| `BE-13` | §11 第 8、9 项联合断言 | 单条读取 200 且本地快照 Proof 字段可空；新 `txid` 201、旧 `txid` 200、versions 两版 | 已实现并通过 E2E `CT-12`（新 TxID 201、旧 TxID 200、versions 两版）与 `RD-11`（200、proof 网络字段 null） |
| `BE-14` | OpenAPI 重新生成 | 同步入口登记既有 409 与新增 409/422；读侧不再有 502；读侧 `x-side-effect` 为只读本地快照 | 未执行（注解已更新，持久化 YAML 未重新生成） |
| `BE-15` | 并发 TxID 幂等 | §7.1；并发同 `txid` 最终一行；同作者 200、不同作者 409；重复键不映射 503 | 已实现：E2E 同作者并发实测 `[200,201]`、无 503、`CT-13-DB01` 恰 1 行；不同作者并发固定 201+409 未稳定构造；更大并发未验证 |
| `BE-16` | 读侧 422 信封 | golden `read-invalid-revision` 返回 `{data, meta}`，读侧 400/503 才用 `{error, meta}` | 已实现（单测与 golden；E2E 409/422 信封同批次验证） |
| `BE-17` | 本地快照 Proof | §5.3.6；读侧不调用链上证据读取器；`networkAccepted`/`confirmations`/`blockTime` 缺失为 `null`；不返回 502 | 已实现（单测 + E2E `RD-11`：200、网络字段 `null`、无 502） |

§11 第 7／8／9／12 项的后端可执行断言：第 7 项（钱包拒绝保留草稿）不在后端范围，后端不产生可断言结果；第 8 项可断言同步后单条读取 200，且本地快照 Proof/确认缺失为 `null`，产品 `Published` 以钱包广播成功为准，不由后端响应判定；第 9 项可断言新 `txid` 201 且 `bsocial_tx_record` 新增一行、旧 `txid` 单条 200、versions 返回同根两版；第 12 项可断言重复/并发同步同一 TxID 最终至多一行，顺序重放 200、不同作者 409、并发目标 200/409。执行位与通过状态由验收清单登记，本文只固定断言。

### 10.3 验证用例与断言

以下用例已随 `b9aa262` 落地：app／读用例／控制器／PostProtocol／契约快照行由单元或合同测试覆盖；E2E 行已由 `20261204-2005-content-revision-final` 执行通过（11 批 81/81），执行结果归 E2E 报告与验收清单。

| 层 | 用例 | 断言 |
| --- | --- | --- |
| app 单测 | 前版已有同作者、可判定有效的后继 | 409 `REVISION_CONFLICT`；`projections.apply` 0 次 |
| app 单测 | 正文摘要与前版相同 | 422 `REVISION_UNCHANGED`；不写投影 |
| app 单测 | 前版有后继且正文未变（同内容与后继同时命中） | 422 `REVISION_UNCHANGED`，不是 409；不写投影 |
| app 单测 | 同根历史两叶子后再修订 | 409 `REVISION_CONFLICT`；不写投影 |
| app 单测 | 前版行或根行缺失 | 放行并写入（201）；读侧关系为 `incomplete`，不伪造冲突 |
| app 单测 | 首版、无 `previousTxid` | 不受新增检查影响；仍按原路径写入 |
| app 单测 | 既有 `invalid` 关系 | 422 `INVALID_REVISION` 保持 |
| app 单测 | 历史 `invalid` 行引用同一前版 | 该行不计后继，当前修订仍 201 写入；不因脏行冻结 |
| app 单测 | 候选后继行关系为 `incomplete`／`unverified` | 不返回 409；回落 `requireValid`（仅 `invalid` 才 422） |
| 读用例 | `rootTxid` 为空 | 单条与 versions 均 404；作者列表不返回该行 |
| 读用例 | 自引用与首版根 | `previousTxid` 非空且 `txid` 等于 `rootTxid` 或 `previousTxid` → `invalid`／422；首版 `rootTxid=txid` → 200 |
| 读用例 | 202 两种来源 | `authorBapId=null` → `revision.status=unverified`；`authorBapId` 非空且关系 `incomplete` → 202，作者资料不隐藏 |
| 读用例 | 本地快照 Proof | 读用例不调用链上证据读取器；`networkAccepted`/`confirmations`/`blockTime` 缺失为 `null`；不产生 502 |
| 同步入口 | 已应用 `txid` 顺序重放 | 仍返回 200／409，不重新执行单线检查 |
| 同步入口 | 并发同 `txid` | 最终至多一行；同作者后到者 200、不同作者 409；重复键不映射 503（已由 mock 合同测试覆盖；真实 PostgreSQL 并发未验证） |
| 控制器 | 两个新错误码映射 | 状态 409／422，`{error, meta}`，`retryable=false`、`field=null` |
| 控制器 | 信封按入口拆分 | 读侧 422 返回 `{data, meta}`；同步 409／422 返回 `{error, meta}`；与 golden `read-invalid-revision` 一致 |
| PostProtocol 单测 | legacy 字段取值 | `ownword.revision` 不是 `"1"`、root／previous 不是 64 位小写十六进制 → 422 `INVALID_REVISION` |
| 契约单测 | `contentDigest` | 等于正文原始字节的 SHA-256 小写十六进制；正文非空；历史空值读侧原样为 `null` |
| 契约快照 | 内容读侧 11 份 golden | 不因写侧变化重录；读侧状态、字段顺序与信封不变 |
| E2E 现有 fixture | `FIX-CT-REVISION`（22 字段，前版为根，正文与前版不同，前版无其他后继） | 保持 201 `applied`，证明 legacy 字段继续被接受 |
| E2E | 基于已有后继的旧版发布 | 409 `REVISION_CONFLICT`；`bsocial_tx_record` 0 行新增；旧版本仍可读 |
| E2E | 与前版正文相同的交易 | 422 `REVISION_UNCHANGED`；0 行新增；不产生新版本 |
| E2E | 历史两并行版本后的第三个修订 | 409 `REVISION_CONFLICT`；0 行新增；三个旧版本读 200 |
| E2E | `@ACC-09` 联合断言（新增） | `FIX-CT-POST` + `FIX-CT-REVISION` 后：新 `txid` 201、旧 `txid` 单条 200、versions 含两版、`bsocial_tx_record` 两行 |
| E2E | `@ACC-12` 并发同 `txid`（新增） | 两个并发请求最终至多一行；同作者返回 201 + 200、不同作者返回 201 + 409；不出现 503 作为正常结果 |

### 10.4 不验收边界

- 真实链上确认与 `blockTime`：本轮 Proof/确认只读本地快照，缺失为 `null`；不验证实时链上查询、异步补写任务或第三方 API。
- Revision 公开协议的第三方互通：本轮不验证；迁移关闭后单独验收，不作为发布/读取阻塞。
- 公开媒体读取、Revision 公开协议迁移、历史并行版本的选主／合并／删除、跨设备草稿同步。
- 两个设备几乎同时发布的原子保证、同一 `txid` 并发后到者的固定状态集合（只验证最终一行与 201＋200/503，不做重放顺序穷举）、多内容输出与输出乱序。
- 主网发布确认与钱包广播回执；前端门禁与浏览器检查按验收清单 §5、§7.2 单独执行。

## 11. 待确认与负责人

| 编号 | 事项 | 负责人 | 状态 | 对实现的影响 |
| --- | --- | --- | --- | --- |
| Q-01 | Revision 公开协议迁移：目标协议、字段映射、第三方解析与测试向量 | Content 与 Contracts | 未关闭 | 关闭后 legacy 例外失效，写侧移除 22 字段输入；见[核心认知 §12](核心认知-Content.md#12-待确认) |
| Q-02 | 公开媒体读取：受支持 MIME、编码、载荷获取与不可用状态 | Content 与 Indexer | 未关闭 | 读侧只处理 `text/markdown`；其他 MIME 内容不进入可读投影 |
| Q-03 | 历史覆盖定义：checkpoint、覆盖范围与故障注入样例 | Content 与 Chain Query | 未关闭 | `coverage` 固定 `incomplete`，不能声称全链最新；该提示对任何响应恒真，只作提示（§5.3.8） |
| Q-04 | `PUBLISHED` 是否允许因 reorg 或证据失效回退 | 核心认知维护人 | 已关闭（2026-12-04） | 不回退；观测降级只影响确认展示，缺失显示 `-` 或省略 |
| Q-05 | 发布时间、首次观测时间与区块时间的语义分工 | 核心认知维护人 | 未关闭 | `firstObservedAt` 是同步时间，`blockTime` 恒 `null` |
| Q-06 | 修订关系结论的产品命名与编号（`OQ-07`） | 核心认知维护人 | 已关闭（2026-12-04） | 关系结论只作内部枚举；读侧可返回实现字符串，页面不显示内部枚举名，只显示「第 N 版」「并行」「历史不完整」「历史版本」 |
| Q-07 | Content 事件编号与事件 schema | 核心认知维护人与 Contracts | 未关闭 | 跨上下文只按 `txid` 幂等，无稳定订阅事件 |
| Q-08 | 历史并行版本的解决流程：选主、合并、删除或长期冻结 | 产品与设计 | 未排期 | 只冻结新修订并保留可读 |
| Q-09 | 跨设备草稿同步与协作编辑是否进入后续范围 | 设计方 | 未关闭 | 本期单 origin 单写者；后到设备拒绝依赖前端检查 |
| Q-10 | 共有 §5.5 与 Content §7.5 legacy 例外的措辞同步 | 核心认知维护人 | 已关闭（2026-12-04）：共有 §5.5 已正式登记 Content 三字段临时例外 | 实现按已登记例外继续；例外仅三个既有字段，不新增、不扩展，迁移关闭后失效；仍不得声称第三方互通已验证 |
| Q-11 | 两个设备几乎同时发布的原子保证，以及同一 `txid` 并发后到者语义 | 产品与设计 | 已关闭（2026-12-03；同一 TxID 并发目标于 2026-12-04 确认） | 不同 TxID 的并发单线仍不纳入原子保证；同一 TxID 必须按全局幂等目标收敛为 200／409，不以 503 作为正常结果（D-16、D-19） |
| Q-12 | 内容是否纳入 v0.1.0 产品验收与交付范围 | 版本清单维护人 | 已定：不在 v0.1.0 Identity-only 交付范围 | 本文不为产品验收提供通过证据 |
| Q-13 | 多输出内容交易是否需要专门验收 | 产品与测试 | 未排期 | 当前每条交易只支持一个内容输出 |
| Q-14 | 平台存储设计 §5.4 把 `bsocial_tx_record` 写语义描述为“主键 upsert”，并笼统写“事务边界在 store-sql” | 存储设计维护人与后端实现 | 未关闭 | `PostgresBsocialService.saveOrUpdateBsocialTx` 是查询 + INSERT／只更新 `block`，无事务注解；本文按代码事实描述（§5.2.4、§7.3），该文档修正前不得把 §5.4 当作内容写事务依据 |
| Q-15 | Proof/确认字段的本地快照结构与异步补写任务 | Chain Query 与 Content | 读侧已落地（b9aa262）；异步补写未开始 | 读取只返回本地已有值，网络/确认字段当前恒为 `null`；补写不得阻塞读取，也不得让内容核心域反向依赖 Chain Query |
| Q-16 | Revision 公开协议第三方互通验收 | Content 与 Contracts | 迁移关闭后单独验收，本轮不阻塞 | 本轮未验证第三方互通；迁移关闭后补独立解析或上游 test vector 证据；legacy 例外到期失效 |
| Q-17 | 不同作者并发同 TxID 的固定 201+409，以及更大并发下的重复键收敛 | 后端实现与测试任务 | 部分关闭：同作者并发与单行已由 E2E 验证；不同作者并发未稳定构造 | E2E `ConcurrentSyncRunner` 实测 `[200,201]`、DB 1 行；不同作者并发窗口内可能返回 422 `IDENTITY_MISMATCH`，顺序路径 409 已覆盖；更大并发未验证 |
| Q-18 | OpenAPI 持久化快照重新生成 | 后端实现与 Contracts | 未执行（注解已更新） | 重新生成并复制 YAML、记录 sha256 后 `BE-14` 才可关闭 |

## 12. 依据

- 产品事实：[核心认知 · Content](核心认知-Content.md) §6.1、§7.4、§7.5、§8、§9.3、§10.3、§11、§12；[共有核心认知](../核心认知-共有.md) §2、§3、§4（含不变量 23）、§5.1、§5.1.2、§5.3、§5.4、§5.5、§6.3、§10.8。
- 领域与关系：[Content 领域设计](领域设计-Content-v0.1.0-20261203-1315.md) §2.2、§3.5、§4.2、§5.1、§6.5、§7.2、§7.5、§7.6；[Identity 核心认知](../identity/核心认知-Identity.md#66-全部链上业务数据的身份归属) §6.6；[支持域领域设计](../supporting/领域设计-支撑域-20261118-141904.md#62-归一化链状态) §6.2。
- 代码结构：[Content 代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md) §1、§2、§3、§5、§7、§8、§12；[Content 重构计划](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md) §6、§7。
- 存储：[平台 PostgreSQL 存储实现](../../backend/存储-PostgreSQL平台-v0.6.0-20261202-0055.md) §3.3、§3.4、§4、§5.4、§6；[DDL](../../../../backend-worktree/ownword-identity-refactor/doc/DDL-平台PostgreSQL-v0.6.0-20261201-2100.sql)。
- 验收与评审：[验收清单](../../contracts/acceptance/验收清单-Content修订单线与签名前检查-20261203-1813.md)、[content.feature](../../contracts/acceptance/content.feature)、[Content 设计评审报告](评审报告-Content-v0.1.0-20261203-1328.md)、[Content 设计审查报告](评审报告-Content设计审查-20261204-0759.md)、[OpenAPI 生成说明](../../contracts/openapi/ownword-generated-v0.4.0-README.md)。
- 支撑域与链上查询：[支撑域领域设计](../supporting/领域设计-支撑域-20261118-141904.md) §6、[链与 Ordinal 查询实现设计](../../backend/supporting/实现设计-链与Ordinal查询-v0.1.0-20261118-164032.md)：链上查询为支撑域，异步补写本地快照，不进入内容读侧。
- 上下文与版本：[上下文映射](../上下文映射-20261117-175100.md)、[子域清单](../子域清单.md)、[v0.1.0 版本清单](../../versions/v0.1.0.yaml)。
- E2E 证据：`.tmp/test-evidence/20261204-2005-content-revision-final/`（11 批 81/81、0 失败、0 跳过；测试工程 `iteration-tests-java` `cd756e9`、`iteration-tests-python` `34583e4`；被测 jar sha256 `6f0a956d…`）。
- 代码证据：`content/web/ContentController.java`、`content/app/ReadContentUseCaseImpl.java`、`content/app/SyncContentUseCaseImpl.java`、`content/app/ContentCursor.java`、`content/domain/PostProtocol.java`、`content/domain/ContentRelations.java`、`content/persist/SqlContentReader.java`、`content/persist/SqlContentProjectionRepository.java`、`identity/persist/SqlAuthorProfileReader.java`、`transaction/TransactionSyncApi.java`；写侧平台实现 `metanet4j-component-bsocial` 的 `PostgresBsocialService.saveOrUpdateBsocialTx`，存储层 `metanet4j-store-sql` 的 `BsocialTxRecordStore`、`BsocialQueryMapper.xml`、`BsocialTxRecordMapper.xml`。
