# Artifact 代码结构设计（OwnWord v0.1.0）

> 2026-12-19 状态：本文的 Transfer 延期、未实现与旧 API 表述已失效；当前结构以 [Artifact v1.0.0 实现设计](实现设计-Artifact-v1.0.0-20261219-112000.md) 与 [Contracts v0.3.0](../../contracts/artifact/Contracts-Artifact-v0.3.0-20261217.md) 为准。

> 状态：needs-review。本文是**目标代码结构**，不代表已实现、已接入或已验证；人工复核前不标记完成。
> 范围：`metanet4j-component` 单模块 `metanet4j-ownword` 内**新增 Artifact 上下文**（`web/app/domain/port/persist/adapter`），并在 `metanet4j-store-sql` 内新增 Artifact 表与窄接口；不修改 identity/content/transaction 现有类与 HTTP 契约。
> 定位：只写落包、落类、依赖方向、端口、契约边界与测试 seam；不写产品事实（[核心认知 · Artifact](../../domain/artifact/核心认知-Artifact.md)）、不写领域规则正文（[领域设计](../../domain/artifact/领域设计-Artifact-v0.1.0-20261205-145354.md)）、不写接口最终形状（[Contracts](../../contracts/README.md)）。
> 依据：核心认知 Artifact §6.1/§6.7/§7.6/§7.7/§7.12/§7.13/§9.4/§10.4/§12 与[共有核心认知](../../domain/核心认知-共有.md) §4/§5.1/§5.2/§5.3/§5.5/§10.1；[Artifact 领域设计](../../domain/artifact/领域设计-Artifact-v0.1.0-20261205-145354.md) §2.1–§2.6、§3、§4.3、§6.2、§7；[支撑域设计](../../domain/supporting/领域设计-支撑域-20261118-141904.md) §4–§7、§8、§10；[Identity 代码结构设计](../identity/代码结构设计-Identity-v0.1.0-20261126-163000.md)（分层/端口/DTO/seam 主参照）；[Content 代码结构设计](../content/代码结构设计-Content-v0.1.0-20261203-122935.md)（PostgreSQL 与 SQL 分层参照）；[平台 PostgreSQL 存储设计](../存储-PostgreSQL平台-v0.6.0-20261202-0055.md)（表布局、DDL 手工执行、SQL 归属）；[ADR-002](../../decisions/ADR-002-交易执行归属钱包-20261119-140000.md)；[contracts/acceptance/artifact.feature](../../contracts/acceptance/artifact.feature)、[OpenAPI 入口](../../contracts/openapi/README.md)。
> 基线（取证时点 2026-12-05 15:41–15:55，四仓均在 `dev`，`git rev-parse HEAD` 实测）：根仓库 `ownword` `5dd7ce60`、原型 `designs/own-word-prototype-pick` `7e093a09`、前端 `frontend/ownword-web` `58923283`、后端 `backend/metanet4j-component` `280ecfe5`。
> 当前实现状态：**无 Artifact 业务代码**。`metanet4j-ownword/src/main/java/com/metanet4j/ownword` 下只有 `OwnWordApplication` 与 `common`(12 文件)/`content`(25)/`identity`(52)/`transaction`(6)，源码检索 `artifact` 在排除 Maven `artifactId` 后零命中；无 Artifact 路由（`OpenApiContractTest.EXPECTED_PATHS` 仍 7 条）、无 Artifact 表（平台 8 张表无 `artifact_*`）、无 Artifact 测试类、无 `artifact` 包。本文全部为目标。

> 读写行为、表/索引与验收矩阵见[Artifact 读写与投影实现设计](../../domain/artifact/实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md)。
> 环境：`JAVA_HOME=~/.sdkman/candidates/java/25.0.4.1-tem`，Maven `3.9.16`（`-s ~/.m2/metanet4j-settings.xml`）。本文不写文档变更历史。

## 1. 分层与依赖规则

### 1.1 依赖方向

```text
artifact/web (ArtifactController / ArtifactOperationController)
  -> artifact/app (6 个 UseCase 接口 + Impl + 写侧结果 + ArtifactDtos)
     -> artifact/domain (值对象、证据引用、无状态策略、协议验证)
     -> artifact/port  (跨上下文与持久化接口 + 不可变 model)
artifact/persist (Sql*) 实现 port，只调 metanet4j-store-sql 窄接口
artifact/adapter (OrdFS / 编号源 / Binding 证据) 实现 port
```

`identity.port` 与 `common` 是唯一跨上下文与公共设施入口；`store-sql` 只被 `persist` 调用。

### 1.2 硬规则

- `web` 只依赖 `app` 与 `common`；不 import `domain`、`port`、`persist`、`adapter`，不出现 `org.bson.Document`。
- `app` 依赖 `domain`、`port`；不 import 本域 `.web.`，不 import `persist`/`adapter` 实现类，不 import `com.metanet4j.store.sql`。
- `domain` 只依赖 JDK、BSV SDK 与 `common.api` 的错误语义；禁 `org.springframework`、`org.bson`、`com.mongodb`、`java.net.http`、Jackson（与 Identity/Content 现有 domain 规则一致）。
- `port` 只放接口与不可变 model（`port/model`），可引用 `domain` 值对象；不依赖 Spring、Mongo/BSON；`domain` 不反向依赖 `port`。
- `persist`、`adapter` 实现 `port`，由 Spring 构造注入 `app`；`web` 不直接调用。
- SQL、MyBatis Mapper、表结构只在 `metanet4j-store-sql`；ownword 除 `common/health/*Adapter.java`（仅 `Connection.isValid`）外禁 `java.sql`/`javax.sql`/`com.baomidou`/`org.apache.ibatis`。
- 跨上下文只经 `identity.port`：`IdentityAttributionPort`（已实现）、`BapIdentityReader`（已实现）、`IdentityAvailabilityReader`（不存在）、`IdentityDestructionReader`（不存在）、`TransactionEvidenceReader`（已实现）、`ChainObservationReader`（已实现），以及对方公开 app 能力；Artifact 不直读 `bap_id`/`bap_signer`，不 import `identity.web/app/persist/adapter`（**注意**：`SqlBapIdentityReader`、`SqlIdentityAttributionReader` 分别位于 `identity/adapter` 与 `identity/persist`，Artifact 只可见其接口）。
- 后端不构造、签名、广播任何交易，不接收私钥/Seed/WIF/待签交易；只做解析、验签复核、观测与投影（[ADR-002](../../decisions/ADR-002-交易执行归属钱包-20261119-140000.md#决策)）。Artifact 的 `target` 字段只做格式与证据相关性校验，不据此构造交易。
- 不访问钱包、不读取钱包持仓、不复制钱包或 Wallet Action 状态机；库存的“钱包持有”由前端合并（§6、OQ-BE-AR-07）。
- 不建 `controller → service → manager → repository` 转发链：控制器只做路径/查询参数校验与信封组装；用例编排分支、幂等与冲突判定；协议与资格策略在 `domain`。
- 不复用 `POST /api/v1/transactions/sync` 登记 Ord 交易（§8.4）；不修改 `transaction` 包。
- 本仓没有 `@Profile("local")` 桩；不新增模拟数据分支，不用样例编号/TxID 冒充生产事实。

### 1.3 现有实现的已知张力（不复制到 Artifact）

| 张力 | 现状证据 | Artifact 处理 |
| --- | --- | --- |
| `transaction` 根包直接注入 `store.sql.query.BapQueryRepository` | `TransactionSyncApi.java:21,64`（该类不在 `web`/`app` 包，逃过现有 SQL 规则） | Artifact 的读侧与写侧一律经 `persist` 端口，不注入 store-sql 类型 |
| 控制器直接调用 SDK `ProtocolCodec` 校验参数 | `content/web/ContentController.java:9,109`（与“web 只依赖 app+common”有张力） | Artifact 的 `web` 只做正则与空值校验，值对象构造在 `app` 入口 |
| `ApiExceptionHandler` 基类与控制器自写处理器并存 | `TransactionSyncApi.java:411-439` 重复实现同一组映射 | Artifact 控制器继承 `common.web.ApiExceptionHandler`，只追加 `ProtocolException` |

### 1.4 `ArchitectureRulesTest` 追加规则（proposed，当前未追加）

现有 `ArchitectureRulesTest`（577 行、18 个测试方法、纯源码扫描）覆盖到 `identity`/`content`/`transaction`/`common`，**没有 Artifact 规则**。实现阶段需追加以下规则；规则未追加前不得声称受架构测试保护。

| 追加规则 | 判定方式 | 对应现有规则 |
| --- | --- | --- |
| `artifact/domain` 不引 `org.bson`/`org.springframework`/`com.mongodb`/`java.net.http`/Jackson | import 前缀扫描 | `identityDomainDependsOnlyOnJdkBsvAndCommon` |
| `artifact/domain` 不反向依赖 `artifact` 的 `app/web/port/persist/adapter` | import 前缀扫描 | `identityDomainDoesNotDependOnOuterProjectLayers` |
| `artifact/web` 只依赖 `app`+`common`，不出现 `.persist.`/`.adapter.`/`.domain.`/BSON | 控制器 import 扫描 | `controllersDependOnlyOnApplicationAndCommon` |
| `artifact/app` 不 import `.web.`，不 import `com.metanet4j.store.sql` | import 扫描 | `applicationCasesDoNotDependOnWebLayer`、`webAndApplicationDoNotUseSqlStorageTypes` |
| `artifact` 只经 `identity.port` 协作：禁 `identity.web/app/persist/adapter` | import 扫描（`files("artifact")`） | `contentAndTransactionCollaborateThroughIdentityPortsOnly` |
| `artifact` 不出现 identity 集合/表名字面量（`bap_id`、`bap_signer`、`bsocial_tx_record`） | 字符串字面量扫描 | `contentAndTransactionDoNotReadIdentityCollectionsDirectly` |
| `artifact/port` 不依赖 Spring/Mongo/BSON | import 扫描 | `portsExposeNoFrameworkTypes` |
| 每个 `artifact` `*UseCase` 接口恰好一个 `*Impl` | 类声明扫描（自动覆盖，无需新增代码） | `everyUseCaseInterfaceHasExactlyOneImplementation` |
| `artifact` 不出现 `java.sql`/MyBatis（store-sql 边界自动覆盖） | 现有规则 `files("")` 已扫全量源码 | `sqlAccessOutsideTheHealthAdapterStaysInStoreSql` |

## 2. 目标包结构

```text
com.metanet4j.ownword.artifact
├── CONTEXT.md                                   # 新增；建议内容见 §9
├── web
│   ├── ArtifactController.java                  # F-API-AR-01/02/03/06/07 读侧、观测与受限内容
│   └── ArtifactOperationController.java         # F-API-AR-04/05 同步写侧与操作视图
├── app
│   ├── ReadArtifactUseCase.java                 # read(inscriptionId)
│   ├── ReadArtifactUseCaseImpl.java
│   ├── ListArtifactInventoryUseCase.java        # list(bapId)
│   ├── ListArtifactInventoryUseCaseImpl.java
│   ├── ResolveArtifactByNumberUseCase.java      # resolve(number)
│   ├── ResolveArtifactByNumberUseCaseImpl.java
│   ├── SyncArtifactOperationUseCase.java        # sync(SyncArtifactOperation)
│   ├── SyncArtifactOperationUseCaseImpl.java
│   ├── QueryArtifactOperationUseCase.java       # query(operationId)
│   ├── QueryArtifactOperationUseCaseImpl.java
│   ├── ObserveArtifactUseCase.java              # observe(inscriptionId, kind)
│   ├── ReadArtifactContentUseCase.java          # content(inscriptionId) 仅静态 PNG/JPEG
│   ├── ObserveArtifactUseCaseImpl.java
│   ├── VerifiedArtifactOperation.java           # 写侧结果：协议+证据已核实，未投影
│   ├── ArtifactObservationResult.java           # 写侧结果：观测结论与相位
│   ├── ProjectionWriteResult.java               # 写侧结果：投影幂等写入结论
│   └── dto
│       └── ArtifactDtos.java                    # 唯一 Web DTO 容器（静态 record）
├── domain
│   ├── InscriptionId.java                       # `txid_vout` 值对象，资产身份键
│   ├── Origin.java                              # 单聪输出链起点值对象（定位键，非主键）
│   ├── BapNFT.java                              # 产品实体快照（不可写，无聚合写权）
│   ├── InscriptionNumberObservation.java        # V-AR-01 观测
│   ├── NumberStatus.java                        # 6 值编号状态枚举
│   ├── IdentityNFTBinding.java                  # E-AR-02 关联记录快照
│   ├── BindingState.java                        # ACTIVE/HISTORICAL/INVALID
│   ├── BindingEligibility.java                  # V-AR-02 派生资格（含 7 类原因）
│   ├── OwnershipStatus.java                     # 4 值 ownership 核实分层
│   ├── ArtifactProof.java                       # V-AR-03 分层证据引用
│   ├── TransferEvidence.java                    # AR-A19 最近转移证据引用
│   ├── ArtifactOperation.java                   # V-AR-05 操作结果（kind + 技术相位）
│   ├── NumberLookupResult.java                  # Q-AR-01 派生查找结论
│   ├── ArtifactProtocolVerifier.java            # ord 信封/单聪/内容类型解析与校验
│   ├── NumberStatePolicy.java                   # 6 值状态判定（无状态）
│   ├── BindingEligibilityPolicy.java            # 7 类资格原因判定（无状态）
│   ├── BindingUniquenessPolicy.java             # 双向唯一判定（无状态）
│   └── OwnershipVerificationPolicy.java         # ownership 核实分层判定（无状态）
├── port
│   ├── OrdinalQueryPort.java                    # Chain Query：输出/Origin/历史
│   ├── InscriptionNumberQuery.java              # SUP-10；pending，见 OQ-BE-AR-03
│   ├── OwnWordBindingVerifier.java              # OwnWord 协议：BAP 签名、owner 花费/重锁、最新顺序
│   ├── ArtifactSignatureVerifier.java           # CREATE SIGMA 验证端口：VERIFIED/INVALID/UNKNOWN
│   ├── ArtifactProjectionReader.java
│   ├── ArtifactProjectionRepository.java
│   ├── ArtifactBindingReader.java
│   ├── ArtifactBindingRepository.java
│   ├── ArtifactOperationReader.java
│   ├── ArtifactOperationRepository.java
│   ├── ArtifactContentReader.java               # 静态 PNG/JPEG 内容读取；v0.1.0 落地
│   ├── DomainEventPublisher.java                # deferred：本轮不建实现，见 OQ-BE-AR-09
│   └── model
│       ├── ArtifactDetailRecord.java
│       ├── ArtifactInventoryRecord.java
│       ├── NumberObservationRecord.java
│       ├── ArtifactBindingRecord.java
│       ├── ArtifactOperationRecord.java
│       ├── ArtifactProjectionWrite.java
│       ├── ArtifactBindingWrite.java
│       ├── ArtifactOperationWrite.java
│       ├── OrdinalObservation.java
│       ├── InscriptionNumberEvidence.java
│       ├── BindingEvidence.java
│       ├── SignatureEvidence.java
│       ├── SignatureVerification.java
│       ├── ArtifactContentView.java
│       └── ArtifactEvent.java
├── persist
│   ├── SqlArtifactProjectionReader.java
│   ├── SqlArtifactProjectionRepository.java
│   ├── SqlArtifactBindingReader.java
│   ├── SqlArtifactBindingRepository.java
│   ├── SqlArtifactOperationReader.java
│   ├── SqlArtifactOperationRepository.java
│   └── record
│       ├── ArtifactProjectionRow.java
│       ├── ArtifactNumberObservationRow.java
│       ├── ArtifactBindingRow.java
│       └── ArtifactOperationRow.java
└── adapter
    ├── OrdfsOrdinalAdapter.java                 # OrdinalQueryPort（OrdFS/1sat-stack）
    ├── PendingInscriptionNumberQuery.java       # 恒 UNVERIFIED 的确定性降级，不调上游
    ├── ArtifactTransactionDecoder.java          # raw/EF/BEEF 识别、解析、prevout 提取
    ├── SigmaArtifactSignatureVerifier.java      # ArtifactSignatureVerifier 的 SIGMA 实现；不把 AIP-only 结果当创建签名
    └── OrdfsArtifactContentAdapter.java         # 受限内容读取（仅静态 PNG/JPEG）
```

- `package-info.java` 按 `content` 现状补 `app`、`app/dto`、`port`、`port/model`、`persist`（`identity/domain`、`content/domain` 均无此文件，`artifact/domain` 不补）。
- 不造空类：上表每个类在 §3–§5 有职责与依赖说明；`ArtifactContentReader` v0.1.0 落地受限读取；`DomainEventPublisher` 暂不发布、只保留接口；不为凑结构新建 `ArtifactRepository`、`ArtifactService`、`Mapper` 壳。
- `artifact` 不建 `common` 子包：共享能力上移到 `com.metanet4j.ownword.common`。
- 与 `identity`/`content` 命名一致：`web/app/domain/port/persist/adapter` 小写单数，`UseCase` 一接口一 `Impl`，端口 `XxxReader`/`XxxRepository`/`XxxPort`/`XxxQuery`，端口 model `*Record`/`*Write`/`*Observation`/`*Evidence`。
- 唯一 Web DTO 容器是 `artifact/app/dto/ArtifactDtos`；不新建 `ArtifactApiModels`、不引入第二套信封。

## 3. 能力类职责

| 能力 | 公开面（Controller / UseCase） | 领域承载 | 说明 | 当前状态 |
| --- | --- | --- | --- | --- |
| 详情读取 | `ArtifactController.detail` → `ReadArtifactUseCase.read` | `BapNFT`、`InscriptionNumberObservation`、`ArtifactProof`、`TransferEvidence`、`BindingState` | 投影组合编号、关联、内容、持有与历史四层；只读投影，详情读取本身不证明 ownership（领域 §3.3 A04） | 未实现 |
| 库存读取 | `ArtifactController.inventory` → `ListArtifactInventoryUseCase.list` | `IdentityNFTBinding`、`BindingState` | current 与 associationHistory 由关联索引派生；钱包持有的合并归前端，后端不访问钱包；读取失败不返回空库存（`AR-20`） | 未实现 |
| 数字 ID 查找 | `ArtifactController.byNumber` → `ResolveArtifactByNumberUseCase.resolve` | `NumberLookupResult`、`InscriptionNumberQuery`(pending)、`BindingState` | 十进制字符串解析 → 定位资产 → Origin 与当前 `ACTIVE` 复核；`165` 与 `#165` 等价；未找到与服务错误分开（`AR-13`、`AR-14`、`AR-18`） | 未实现（编号源 pending） |
| Artifact 操作同步 | `ArtifactOperationController.sync` → `SyncArtifactOperationUseCase.sync` | `ArtifactProtocolVerifier`、`SigmaArtifactSignatureVerifier`、`OwnWordBindingVerifier`、`OrdinalQueryPort`、`ArtifactOperation`、`OwnershipVerificationPolicy`、`BindingUniquenessPolicy`、`BindingEligibility` | raw/EF/BEEF 解析、prevout 提取与 TxID 复核、`kind` 分派、资产定位与声明交叉校验、SIGMA/Binding 验签、证据登记、幂等判定、投影写入；**接收不等于确认**（`AR-15`、`AR-16`） | 未实现 |
| 操作查询与恢复 | `ArtifactOperationController.operation` → `QueryArtifactOperationUseCase.query` | `ArtifactOperation` | 只读 operation view；未知相位只查询原操作，不改判、不重签（`AR-15`） | 未实现 |
| 编号 / ownership 观测刷新 | `ArtifactController.observations` → `ObserveArtifactUseCase.observe` | `NumberStatePolicy`、`OwnershipVerificationPolicy`、`InscriptionNumberObservation` | 外部读取 + 观测投影写入（只追加）；来源不可用写 `NUMBER_UNVERIFIED` 并保留上次结果（`AR-06`、`AR-08`、`AR-20`） | 未实现 |
| 交易构造 / 签名 / 广播 | 无 | 无 | 明确不实现：归 Wallet，后端不持有密钥、不接触待签交易（ADR-002、`AR-19`） | 不实现 |
| 钱包访问与钱包持仓 | 无 | 无 | 明确不实现：`WalletArtifactPort`/`WalletOrdinalPort` 在前端 Provider 侧（领域 §1.4） | 不实现 |
| OwnWord Binding 协议验证 | `SyncArtifactOperationUseCase` | `OwnWordBindingVerifier`、`OwnWordBindingVerifierTest` | 解析 OP_RETURN 载荷、BAP 签名、owner 花费/重锁、Origin/outpoint、最新顺序与 UNBIND；协议编码已由 Contracts §6.1–§6.10 冻结 | 设计级 |
| 编号算法与本地发号 | 无 | `NumberStatePolicy` 只判定不生成 | 明确不实现：编号只由 Indexer 回填，禁止预估、按时间或高度差推算（`AR-06`） | 不实现 |
| 受限内容读取 | `ArtifactController.content` → `ReadArtifactContentUseCase` | `ArtifactContentReader`、`ContentPreviewPolicy` | 仅静态 PNG/JPEG、≤2 MiB、文件头/解码检查；HTML/SVG/脚本 TYPE_ONLY；`X-Content-Type-Options: nosniff` | 设计级（v0.1.0） |

## 4. 领域结构映射

本域**没有可写业务聚合**（[领域设计 §2.1](../../domain/artifact/领域设计-Artifact-v0.1.0-20261205-145354.md#21-明确结论本域没有可写业务聚合)）：资产事实来自链上，OwnWord Binding 协议已裁决但编码未冻结，编号只能观测。下表只做“领域结构 → 代码落点”映射，不复制定义表。

| 领域结构 | 领域设计编号 | 目标代码落点 | 关键约束 | 当前状态 |
| --- | --- | --- | --- | --- |
| `BapNFT` 资产快照 | `E-AR-01`、`AR-A01`~`AR-A19` | `domain/BapNFT` + `artifact_projection` 行 + `ArtifactDtos.DetailView` | 身份键是 `inscriptionId`；不是聚合，无写权；转移/重组不换键 | 未实现 |
| `InscriptionNumberObservation` | `V-AR-01`、`REL-AR-01` | `domain/InscriptionNumberObservation`、`NumberStatus` + `artifact_number_observation` 行 | 只追加；当前结论取最近成功观测；失败保留上次结果与时点 | 未实现 |
| `IdentityNFTBinding` / `BindingProjection` | `E-AR-02`、`AR-B01`~`AR-B10`、`D-AR-08`、`REL-06`~`REL-08` | `domain/IdentityNFTBinding`、`BindingState` + `port/ArtifactBindingReader/Repository` + `OwnWordBindingVerifier` + `artifact_binding` 行 | 键 `bapId + origin`；`ACTIVE` 双向唯一；OwnWord 协议验证后写入；最新有效记录胜出 | 设计级 |
| `ArtifactProof` / `TransferEvidence` | `V-AR-03`、`AR-A19`、`D-AR-13`、`D-AR-14` | `domain/ArtifactProof`、`TransferEvidence` + 投影/操作表的证据引用列 | 只登记引用，不复制 rawTx 正文；每层独立可追溯 | 未实现 |
| `ArtifactEligibility` | `V-AR-02`、`D-AR-10`、`AR-05` | `domain/BindingEligibility` + `BindingEligibilityPolicy` + `ArtifactDtos` 资格字段 | 7 类原因；派生判定，不写回 Binding 状态；未知不等于永久失效 | 未实现 |
| `ArtifactOperation`（含 `V-AR-05`） | `V-AR-05`、`D-AR-01`~`D-AR-03` | `domain/ArtifactOperation` + `artifact_operation` 行 + `app/VerifiedArtifactOperation` | `operationId` 幂等；`txid` 可对应多个子操作，子操作独立结论 | 未实现 |
| `ReviewSnapshot` / `OperationJournal` | `D-AR-02`、`D-AR-03` | **已废弃**：Review 只展示当前值，前端不持有快照/Journal；后端只存操作事实 | 后端不复刻客户端意图状态机；不作为业务事实 | 已废弃（2026-12-18 ADR） |
| `NumberLookupState` | `D-AR-11`、`Q-AR-01` | `domain/NumberLookupResult` + 用例阶段 + `ArtifactDtos.NumberLookupView` | 阶段与结论分开；旧代次不覆盖新查询（客户端持有代次） | 未实现 |
| `ArtifactInventoryProjection` | `Q-AR-02`、`D-AR-06` | 由 `artifact_binding` 按 `bap_id` 派生（不建库存表）+ `ArtifactDtos.InventoryView` | 三组分别计数不合并；钱包持有由前端合并 | 未实现 |
| `ContentPreviewView` | `V-AR-04`、`D-AR-12` | **不落地**：前端渲染；后端只给 `contentType` 与内容引用 | 只影响预览，不改变 Origin、编号、ownership 或资格 | 不落地 |

- Binding 投影**不是公开事实**：写入成功不得宣称“关联已公开可验证”，读取失败也不得反推关联失效（`AR-20`）。
- **未验证证据不得写 `ACTIVE`**：应用层拒绝 + 数据库 `CHECK` 双保险（§7），`evidence_verified = 0` 的行不允许 `state='ACTIVE'`。
- 接收、签名、广播、编号分配、设为 Current、编号稳定是互相独立的结论（`AR-16`）；同步端点返回成功只表示“已登记”。
- 投影可丢弃重建：重建输入是证据引用与观测，重建期间保留旧投影并标待核实，不清除 `artifact_operation`。

## 5. 端口

端口按本域视角：`出` = 本域调用对端；`入` = 本域读取对端结论；`本地` = 本域内实现。命名沿用 Identity 风格（`XxxPort`/`XxxReader`/`XxxRepository`/`XxxQuery`），不发明端口编号。

| 端口 | 领域设计对应 | 本仓接口与主方法 | 提供方 → 使用方 | 状态 | 失败语义 |
| --- | --- | --- | --- | --- | --- |
| `IdentityAttributionPort` | `IdentityAttributionReader`（§4.3） | `Optional<AuthorOwnership> resolve(String signer)` | Identity → artifact app | 已实现（`identity/persist/SqlIdentityAttributionReader`） | 无证据返回空，不返回默认身份；空 → 202 `ARTIFACT_ATTRIBUTION_UNKNOWN` |
| `BapIdentityReader` | 身份读取（§4.3 同族；实现层端口） | `Optional<BapIdentityRecord> byBapId(BapId)` | Identity → artifact app | 已实现（`identity/adapter/SqlBapIdentityReader`） | 无记录返回空；`isDestroy` 只作输入，不推断销毁；该端口不新增领域端口清单 |
| `IdentityAvailabilityReader` | `IdentityAvailabilityReader`（§4.3 入） | `AvailabilityView read(BapId)`（Identity 领域设计已定义，本仓尚未接入） | Identity → artifact app | **缺失**（Identity 侧 TODO） | 未知按 fail-closed 拒绝写操作；见 OQ-BE-AR-06 |
| `IdentityDestructionReader` | `IdentityDestructionReader`（§4.3 入） | `DestructionView read(BapId)`（Identity 领域设计已定义，本仓尚未接入） | Identity → artifact app | **缺失**；仅 `BapIdentityRecord.isDestroy` 可读，不足以判定 | 未决按未知拒绝，不由缺失推断销毁；见 OQ-BE-AR-06 |
| `TransactionEvidenceReader` | 同（§4.3 入） | `TransactionEvidence read(String txid)` | Transaction/链上 → artifact app | 已实现（`identity/adapter/WhatsOnChainTransactionReader`；Transaction 上下文尚未提供同名端口，属现有归属偏差） | 材料缺失返回未齐 → 202 `ARTIFACT_EVIDENCE_PENDING`；上游失败 502；其 `identitySignature="valid"` 只在 BAP/AIP 输出存在时有意义，**不得**作为 Artifact 签名结论（当前实现无 BAP 输出时可能仍置 `valid`，见 `OQ-BE-AR-11`） |
| `ChainObservationReader` | 同（§4.3 入） | `ChainObservation observe(String txid)` | Chain Query → artifact app | 已实现（同上适配器，`TransactionEvidenceReader` 与它由同一类实现） | 未知字段为 `null`，不按高度差推算确认数 |
| `ArtifactSignatureVerifier`（CREATE SIGMA） | 领域 `OQ-AR-12`/核心 §6.1 F-AR-02、§7.6 AR-A15；编码见 Contracts §6.11（本域不自建地址映射） | `verify(SignatureEvidence)` → `SignatureVerification`（`VERIFIED / INVALID / UNKNOWN`） | `port/ArtifactSignatureVerifier` → `adapter/SigmaArtifactSignatureVerifier` | 设计级（`OQ-BE-AR-11`）：实现落地前保持 `UNKNOWN` → 202；不再有 Pending 实现 | `INVALID` 才可 422；`UNKNOWN` 不得当 `valid`；**禁止**用 `TransactionEvidenceReader.identitySignature` 的 AIP-only 结果替代；SIGMA 地址必须 `BapId.derive` 等于请求 `bapId` |
| `ArtifactTransactionDecoder`（adapter seam） | Contracts §2.2、§4.4 | `decode(rawTx)` → 交易 + 格式 + 每输入 prevout；识别 raw/EF/BEEF | `adapter/ArtifactTransactionDecoder` → sync app | 设计级 | 识别/解析失败 422；raw 无 prevout 返回空材料，不判失败 |
| `OrdinalQueryPort` | `OrdinalQueryPort`（§4.3 出，SUP-09） | `Optional<OrdinalObservation> current(String origin)`、`List<OrdinalObservation> history(String origin)`、`Optional<OrdinalObservation> output(String outpoint)` | Chain Query adapter → artifact app | proposed（`adapter/OrdfsOrdinalAdapter`） | 不可用返回 `UNKNOWN` + coverage，不返回空结论冒充不存在 |
| `InscriptionNumberQuery` | 同（§4.3 出，SUP-10） | `Optional<InscriptionNumberEvidence> byInscriptionId(String)`、`byOrigin(String)`、`byNumber(String)` | 编号源 → artifact app（当前仅 Pending 降级实现） | **pending**（`OQ-AR-01`）：`adapter/PendingInscriptionNumberQuery` 恒返回 `UNVERIFIED`，不调上游 | 能力未提供时恒 `NUMBER_UNVERIFIED`；不本地发号、不预估 |
| `OwnWordBindingVerifier` | 同（§4.3 本地） | `verify(BindingEvidence)` → `BindingVerification` | artifact app → domain | 设计级（协议编码已由 Contracts §6.1–§6.10 冻结） | 签名/重锁/顺序不成立返回 invalid；材料不足返回 unknown，不写 ACTIVE |
| `ArtifactProjectionReader` | 同（§4.3 出） | `Optional<ArtifactDetailRecord> byInscriptionId(String)`、`Optional<NumberObservationRecord> numberByInscriptionId(String)`、`List<ArtifactInventoryRecord> inventoryByBapId(String)` | persist → artifact app | proposed（`persist/SqlArtifactProjectionReader`） | 读取失败 → 503，不返回空结果冒充不存在 |
| `ArtifactProjectionRepository` | 同（§4.3 本地） | `ProjectionWriteResult apply(ArtifactProjectionWrite)`、`boolean appendObservation(NumberObservationRecord)` | artifact app → persist | proposed | 写入失败保留原投影；观测只追加；按 `inscriptionId` 幂等 |
| `ArtifactBindingReader` | `ArtifactBindingReadPort`（§4.3 出） | `Optional<ArtifactBindingRecord> activeByBapId(String)`、`activeByOrigin(String)`、`List<ArtifactBindingRecord> historyByBapId(String)` | persist → artifact app（Explorer/Identity 后续只读） | proposed；`OQ-AR-02` 关闭前只读空/未知，不伪造 `ACTIVE` | 索引不可读 → 拒绝并保持原 Current，不做乐观替换 |
| `ArtifactBindingRepository` | 同（§4.3 本地） | `boolean activate(ArtifactBindingWrite)`、`boolean end(String bapId, String origin, String endReason, long endedAt)` | artifact app → persist | 设计级 | 双向唯一冲突返回冲突结论，不并存两条 `ACTIVE` |
| `ArtifactOperationReader` | `OperationJournalPort` 的服务端受理部分（§4.3 本地） | `Optional<ArtifactOperationRecord> byOperationId(String)`、`byTxid(String)` | persist → artifact app | proposed | 未登记返回空（404），不制造 TxID |
| `ArtifactOperationRepository` | 同（§4.3 本地） | `boolean register(ArtifactOperationWrite)`、`boolean advance(String operationId, String evidenceState, String conclusion)` | artifact app → persist | proposed | 幂等键冲突返回冲突结论；写入失败不进入后续提交 |
| `ArtifactContentReader` | 同（§4.3 出） | `Optional<ArtifactContentView> content(String contentUri)` | 内容源（OrdFS 等）→ artifact app | 设计级；v0.1.0 落地 | 不可读只给类型与占位；仅静态 PNG/JPEG 内联 |
| `DomainEventPublisher` | 同（§4.3 出） | `void publish(ArtifactEvent event)` | artifact app → 消息 | proposed；本轮只留接口，不发布（OQ-BE-AR-09） | 发布失败重试，不改业务结论 |

- 端口 model 统一放 `artifact/port/model`，用 record/不可变类；不建统一大容器，model 不依赖 Spring/BSON/Mongo。
- **pending 端口不得写成可调用事实**：`InscriptionNumberQuery` 只接确定性降级实现，返回值必须带“未核实/未提供”语义；关闭前 `F-API-AR-03` 恒 202。`OwnWordBindingVerifier` 与 `SigmaArtifactSignatureVerifier` 的字节格式以 Contracts 为准，不得用数据库写入、创建者、签名者或持仓代替协议验证。
- 装配：`PendingInscriptionNumberQuery` 仍是编号源的确定性降级；创建签名不再有 Pending 实现，`SigmaArtifactSignatureVerifier` 落地前由配置禁用写路径或返回 `UNKNOWN`。若后续出现真实编号实现，用 `@Primary` 切换并登记契约变更，不改用例签名。

## 6. 查询模型与写侧结果

读模型放 `app/dto/ArtifactDtos`（唯一 Web DTO 容器，record 组件顺序即 JSON 顺序，空值字段显式保留不省略）；写侧结果放 `app`。字段定义与取值语义引用核心编号，不在此重述。

| 类型 | 位置 | 承载内容 | 来源 | 空值 / 未知语义 |
| --- | --- | --- | --- | --- |
| `ArtifactDetailView` | `ArtifactDtos.DetailView` | `artifactRef`（`inscriptionId`/`origin`/`ordinalNumber`）、`number`（`V-AR-01` 子集）、`association`（`ACTIVE`/历史 + 结束原因）、`content`（类型 + 引用，不内联）、`ownership`、`proofRefs`、`history[]`、`observation` | 投影 + 编号观测 + 关联索引 | 无有效关联时 `association` 为 `null` 且带结论说明，不用 creator/owner 填充；字段缺失显式 `null` |
| `ArtifactInventoryView` | `ArtifactDtos.InventoryView` | `bapId`、`current?`、`associationHistory[]`、`observation{source,observedAt,coverage}` | 关联索引按 `bap_id` 派生 | **不含钱包持有字段**（前端合并，OQ-BE-AR-07）；空数组是已核实为空，读取失败返回 503 |
| `NumberLookupView` | `ArtifactDtos.NumberLookupView` | `inputRaw`、`normalizedNumber?`、`stage`（定位资产/核实关联）、`result`（6 值，`Q-AR-01`）、`artifactRef?`、`association?`、`observation` | 编号源 + 投影 + 关联索引 | `UNVERIFIED` 不提供未经核实的身份跳转；`NOT_FOUND` 不表示链上不存在；输入无效单独表达 |
| `ArtifactOperationView` | `ArtifactDtos.OperationView` | `operationId`、`kind`、`bapId`、`txid?`、`status`（同步响应四值：`registered`/`replayed`/`evidence-pending`/`unattributed`；GET 回填最近一次登记状态）、`evidenceState`（领域 §6.2 技术状态）、`conclusion?`、`rejectionCode?`、`observedAt` | `artifact_operation` | 未知相位保留原引用并返回 `evidenceState`，不改判为失败；未登记 404；`status` 只表达受理/登记，不是业务结论 |
| `ObservationView` | `ArtifactDtos.ObservationView` | `inscriptionId`、`kind`、`numberStatus` 或 `ownershipStatus`、`inscriptionNumber?`、`confirmations?`、`source`、`coverage`、`observedAt`、`previous?`、`written`（本次是否写入成功观测） | 观测写入后的回读 | 来源不可用返回 `NUMBER_UNVERIFIED`/`PENDING` 并附上次成功结果，不返回空编号冒充事实；当前结论取最近成功观测，失败观测只作诊断 |
| `VerifiedArtifactOperation` | `app` | `ArtifactOperation`（kind + `operationBapId` + `signedCoverage` + `txid`）、`inscriptionId?`、`origin?`、`creatorBapId?`、`signatureEvidence?`、`protocolVerified`、`eligibility`、`projectionWrites` | 协议验证 + SIGMA/Binding 证据 | `creatorBapId` 只由 SIGMA 签名地址派生；缺失为 `null` 并标未归属，不用 owner/AIP-only 签名补 |
| `ArtifactObservationResult` | `app` | `kind`、`numberStatus`/`ownershipStatus`、`previous`、`source`、`coverage`、`observedAt`、`written` | 策略判定 + 观测写入 | 未写入时为 `written=false` 并保留失败原因，不写稳定值 |
| `ProjectionWriteResult` | `app` | `APPLIED` / `REPLAYED` / `CONFLICT`（进程内结论，不落库、不作为独立响应字段） | 投影/关联/操作仓储 | 只驱动用例分支与 200/201/409 的选择；对外结论由 `OperationView` 表达；`CONFLICT` 保留各来源证据，不按最后写入取值 |

- `meta`：沿用 `common.web.ApiResponses`，键序固定 `requestId, network, respondedAt, source, observedAt`，Artifact 只追加 `scope`、`coverage`（与 `ContentController` 同法，`ApiResponses.meta(...)` 后 `meta.put`）。`source` 取投影/观测来源（如 `storage`、`ordfs`、`indexer`），`observedAt` 取该来源最近成功观测时点；来源不可用时两者显式 `null`，不用响应时点冒充观测时点。
- `coverage` 取值固定 `COMPLETE`/`PARTIAL`/`UNKNOWN`/`CONFLICT`（支撑域 §7 归一化）；`UNKNOWN` 与“空”是不同结论。
- 状态码业务含义：`200` 已核实读取/幂等重放；`201` 新登记；`202` 已受理但**业务结论未成立**——不写资产、关联或 ownership 业务投影；观测端点允许追加一条“失败/待核实”观测记录，但当前结论仍取最近成功观测（§7）；`404` 本平台投影或操作未登记（**不表示链上不存在**）；`409` 幂等键/唯一性冲突；`422` 协议、资格或签名不成立（可修正后重试）；`502` 上游不可用（未知）；`503` 本仓存储不可用。未知一律不用 `404` 或空数组表达（`AR-14`、`AR-20`）。
- 写侧 `data.status` 取值固定（沿用 `/transactions/sync` 的短枚举习惯）：`registered`（新登记并投影）、`replayed`（同键同 `txid` 幂等重放）、`evidence-pending`、`unattributed`；不新增第二套状态容器，业务状态仍由 `number`/`association`/`evidenceState` 分支表达。

## 7. 持久化（提议，需裁决）

**前提**：新增 4 张表属提议，未执行、未评审。DDL 手工执行、应用不建表/不改表（[平台存储设计 §7.1](../存储-PostgreSQL平台-v0.6.0-20261202-0055.md)）；SQL、Mapper、PO 与表结构只在 `metanet4j-store-sql`；是否新增表由平台存储负责人裁决（本节全部挂 OQ-BE-AR-01，映射领域 `OQ-AR-09` 与核心 §12 第 8 条）。以下只给列与索引约定，不给可执行 DDL。

| 表 | 用途 | 主键 | 时间语义 | 重建方式 |
| --- | --- | --- | --- | --- |
| `artifact_projection` | 资产详情投影（可重建读模型，`D-AR-07`） | `inscription_id` | `created_at`/`observed_at` 为 epoch ms `bigint`；`create_time`/`update_time` 为 `timestamp` | 按 `inscription_id` 幂等覆盖；重建不清 `artifact_operation` |
| `artifact_number_observation` | 编号观测，只追加（`V-AR-01`、`D-AR-09`） | `observation_id` | `observed_at` epoch ms + `create_time`；**无 `update_time`**（只追加） | 追加；当前结论取 `observation_success = 1` 且 `observed_at` 最近的行；失败观测只作诊断与恢复材料 |
| `artifact_binding` | 关联索引，可重建、非权威（`D-AR-08`） | `binding_id` | `started_at`/`ended_at`/`observed_at` epoch ms | 按证据重放；保留 `end_reason` 与原时点 |
| `artifact_operation` | 操作受理与技术状态（服务端受理引用） | `operation_id` | `observed_at`、`create_time`/`update_time` | 不重建（恢复材料）；投影重建不删除 |

索引与约束（草案，未执行）：

| 表 | 唯一索引 | 部分唯一索引 | `CHECK` 约束 |
| --- | --- | --- | --- |
| `artifact_projection` | `uq_artifact_projection_origin (origin)` | 无 | `ck_artifact_projection_id CHECK (inscription_id ~ '^[0-9a-f]{64}_[0-9]+$')`；`ck_artifact_projection_status CHECK (status IN ('CREATED'))`（DRAFT/CREATING/CANCELLED/FAILED/UNKNOWN 是客户端操作/草稿态，不写服务端投影）；`ck_artifact_projection_ownership CHECK (ownership_status IN ('VERIFIED','PENDING','TRANSFER_PENDING','ORIGIN_INVALID'))` |
| `artifact_number_observation` | `uq_artifact_number_observation (inscription_id, observed_at, source)` | 无 | `ck_artifact_number_status CHECK (number_status IN ('NUMBER_PENDING','NUMBER_RESOLVING','NUMBER_ASSIGNED','NUMBER_STABLE','NUMBER_REORGED','NUMBER_UNVERIFIED'))` |
| `artifact_binding` | `uq_artifact_binding_id (binding_id)`（幂等键） | `uq_artifact_binding_active_bap (bap_id) WHERE state = 'ACTIVE' AND evidence_verified = 1`；`uq_artifact_binding_active_origin (origin) WHERE state = 'ACTIVE' AND evidence_verified = 1` | `ck_artifact_binding_active_verified CHECK (state <> 'ACTIVE' OR evidence_verified = 1)`；`ck_artifact_binding_state CHECK (state IN ('ACTIVE','HISTORICAL','INVALID'))`；`ck_artifact_binding_end_reason CHECK (end_reason IN ('REPLACED','REMOVED','TRANSFERRED','ORIGIN_INVALID','IDENTITY_UNAVAILABLE') OR end_reason IS NULL)` |
| `artifact_operation` | 无（`idx_artifact_operation_txid (txid)` 普通索引，允许一笔交易承载多个子操作） | 无 | `ck_artifact_operation_txid CHECK (txid ~ '^[0-9a-f]{64}$' OR txid IS NULL)`；`ck_artifact_operation_kind CHECK (kind IN ('CREATE','BIND','REMOVE','TRANSFER'))`；`ck_artifact_operation_evidence CHECK (evidence_state IN ('NOT_OBSERVED','EVIDENCE_RECEIVED','EVIDENCE_INCOMPLETE','SIGNATURE_VERIFIED','REJECTED','OBSERVED','UNKNOWN'))` |

关键列（类型与来源，草案）：

- `artifact_projection`：`inscription_id text`、`origin text`、`ordinal_number text`（超安全整数范围仍保真）、`current_outpoint text`、`current_sequence integer`、`content_type text`、`content_uri text`（CREATE 201 存 Inscription ID 原值）、`inscription_name text`、`map_name text`、`owner text`（CREATE 201 取 1-sat 输出 P2PKH 地址，ownership 仍为 `PENDING`）、`creator_bap_id text`（只由已验证 SIGMA 签名地址经 `BapId.derive` 写入）、`status text`、`ownership_status text`、`transfer_txid text`、`network text`、`scope text`（主网/模拟或不同 scope 严格隔离）、`created_at bigint`、`observed_at bigint`、`source text`、`coverage text`（CREATE 201 为 `PARTIAL`）、`create_time/update_time timestamp`。**不存编号**（编号只在观测表，避免双写漂移）。
- `artifact_number_observation`：`observation_id text`、`inscription_id text`、`number_status text`、`inscription_number text`、`confirmations integer`、`source text`、`coverage text`、`network text`、`scope text`、`observed_at bigint`、`observation_success integer`（1=成功观测，0=失败/待核实诊断）、`reorg_detected integer`（0/1）、`previous_number text`、`failure_reason text`、`create_time timestamp`。
- `artifact_binding`：`binding_id text`（主键，由 operationId/evidenceTxid 派生，幂等键）、`bap_id text`、`origin text`、`inscription_id text`（与 `origin` 不得互推）、`state text`、`evidence_verified integer`（0/1）、`authorization_ref text`、`started_at bigint`（可空：无生效证据的 INVALID 行不补造开始时间）、`ended_at bigint`、`end_reason text`、`replaced_by text`、`network text`、`scope text`、`observed_at bigint`、`create_time/update_time timestamp`。
- `artifact_operation`：`operation_id text`、`kind text`、`bap_id text`、`inscription_id text`、`origin text`、`txid text`、`evidence_state text`（领域 §6.2 技术状态取值）、`signature_verified integer`（只由 `SigmaArtifactSignatureVerifier` 的 `VERIFIED` 置 1；`UNKNOWN`/材料缺失保持 0，不得用 AIP-only 结果置 1）、`conclusion text`、`rejection_code text`、`network text`、`scope text`、`observed_at bigint`、`create_time/update_time timestamp`。**不存 rawTx 明文**，只存 TxID 引用 Transaction 证据。

- `artifact_projection` 的 `origin` 唯一仅在**当前范围禁止重铭刻/Burn**的假设下成立；开放重铭刻前须重新裁决 Origin 与 Inscription ID 的键/唯一约束（核心 §6.8 已将重铭刻列为后续能力）。
- `artifact_number_observation` 的“当前结论”只取 `observation_success = 1` 的最近一行；`NUMBER_UNVERIFIED` 或来源不可用的观测记为 `observation_success = 0`，用于诊断与展示上次成功结果，不得覆盖当前结论（核心 `V-AR-01`、领域 `D-AR-09`）。
- `artifact_binding` 的 `ACTIVE` 只在 OwnWord Binding 验证通过时可写：应用层拒绝 + `ck_artifact_binding_active_verified`；两个方向的部分唯一索引（谓词含 `evidence_verified = 1`，与 `CHECK` 双保险）分别保证 `REL-07` 与 `REL-08`，历史行（`HISTORICAL`/`INVALID`）不参与唯一约束、不被删除。
- `artifact_operation.evidence_state` 只取证据/观测阶段的 7 个技术状态；投影类状态（`PROJECTED`/`STALE`/`REBUILDING`/`CONFLICT`）属于投影侧表达，不写入操作行（领域 §6.2）。
- `artifact_operation` 幂等键 `operation_id`：同键同 `txid` 返回 200（`status=replayed`），同键换 `txid`/内容返回 409；同 `txid` 不同 `operationId` 允许多个子操作，不以 `txid` 做全局唯一；未知相位保留 `evidence_state` 原值，不改写为失败。
- 与既有 8 张表的关系：**不修改** `bap_id`/`bap_signer`/`bsocial_tx_record`/`bap_attest`/`bap_tx_record`/`tx_utxo`/`tx_rawkey_index`/`block_task`；新增 4 表同库 `bap_user`，命名 `artifact_*`、归属 Artifact 上下文，不加跨表外键（跨上下文不做数据库约束，`bap_id` 只存原值）；store-sql 侧新增 `query/ArtifactQueryRepository`、`write/ArtifactProjectionStore`、`write/ArtifactBindingStore`、`write/ArtifactOperationStore` 与 `query/model/Artifact*Row`，Mapper 落 `src/main/resources/mapper/artifact/*.xml`（提议）。
- 4 张表不使用 `data` JSON + 生成列（与 `bsocial_tx_record` 不同）：Artifact 字段都是可查询的离散事实，全部建显式列，避免 JSON 与生成列双写漂移；上游原始响应只保留 `source`/`coverage` 摘要，若确需留存整段响应须由平台存储负责人另行裁决（OQ-BE-AR-01）。
- 时间语义沿用平台约定：epoch 毫秒 `bigint`，`create_time`/`update_time` 为 `timestamp`；只追加表不设 `update_time`。索引与 DDL 由运维/存储负责人手工执行，`persist` 不建表、不建索引、不开多表事务。

## 8. DTO 与契约（frozen v1，映射到冻结稿）

### 8.1 API 全景（`F-API-AR-01`~`07`）

| 编号 | Method | Path | 请求 VO | 响应 VO | 成功状态 | 幂等键 | 依赖端口/字段 | 覆盖与来源 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `F-API-AR-01` | GET | `/api/v1/artifacts/{inscriptionId}` | 路径参数 | `ArtifactDtos.DetailView` | 200 | 安全方法 | `ArtifactProjectionReader`、`ArtifactBindingReader` | `meta.source`/`observedAt`/`coverage` 取投影与观测来源 |
| `F-API-AR-02` | GET | `/api/v1/artifact-inventory?bapId={bapId}` | 查询参数 | `ArtifactDtos.InventoryView` | 200 | 安全方法 | `ArtifactBindingReader` | current/history 来自本地索引；held 由前端合并 |
| `F-API-AR-03` | GET | `/api/v1/artifacts/by-number/{number}` | 路径参数 | `ArtifactDtos.NumberLookupView` | 200 / 202 / 404 | 安全方法 | `InscriptionNumberQuery`(pending)、`ArtifactProjectionReader`、`ArtifactBindingReader` | 编号源不可用时 202 `UNVERIFIED` |
| `F-API-AR-04` | POST | `/api/v1/artifact-operations/sync` | `ArtifactDtos.SyncRequest`（`operationId/kind/bapId/txid/rawTx/inscriptionId?/origin?/outpoint?`）+ `Idempotency-Key` | `ArtifactDtos.OperationView` | 200 / 201 / 202 | `Idempotency-Key = operationId`；`txid` 普通索引；`rawTx` 接受 raw/EF/BEEF，服务端识别，请求键集不加 `format`；CREATE 由 SIGMA 验证后写投影；BIND/REMOVE 必须带 `inscriptionId` 并由 EF/BEEF prevout 验 owner 花费签名；TRANSFER 在 v0.1.0 不接受 | `ArtifactTransactionDecoder`、`ArtifactProtocolVerifier`、`SigmaArtifactSignatureVerifier`、`OwnWordBindingVerifier`、`OrdinalQueryPort`、4 个 Repository | 受理与投影分列；SIGMA/Binding 验签；`meta.source=storage`；声明与 rawTx 不一致 422 |
| `F-API-AR-05` | GET | `/api/v1/artifact-operations/{operationId}` | 路径参数 | `ArtifactDtos.OperationView` | 200 / 404 | 安全方法 | `ArtifactOperationReader` | 只读受理与相位，不触发重签 |
| `F-API-AR-06` | POST | `/api/v1/artifacts/{inscriptionId}/observations` | `ArtifactDtos.ObservationRequest`（`{kind: NUMBER\|OWNERSHIP}`） | `ArtifactDtos.ObservationView` | 200 / 202 | 按 `(inscription_id, observed_at, source)` 收敛，不要求 `Idempotency-Key` | `OrdinalQueryPort`、`InscriptionNumberQuery`(pending)、`ChainObservationReader`、观测/投影仓储 | 只追加；来源不可用 202 `NUMBER_UNVERIFIED`/`PENDING` |
| `F-API-AR-07` | GET | `/api/v1/artifacts/{inscriptionId}/content` | 路径参数 | `byte[]` + `Content-Type`/`Content-Length` | 200 / 404 / 413 / 415 / 502 / 503 | 安全方法 | `ArtifactProjectionReader`、`ArtifactContentReader` | 仅静态 PNG/JPEG；不内联 HTML/SVG/脚本；`X-Content-Type-Options: nosniff` |
| `F-API-AR-08` | GET | `/api/v1/artifact-operations` | `?bapId=` | `ArtifactDtos.OperationView[]` | 200 / 400 / 503 | 安全方法 | `ArtifactOperationReader` | 返回 conclusion 为空或 UNKNOWN 的未决操作；新 sync 前由服务端据此阻断同 BAP/资产冲突 |
| 复用 | GET | `/api/v1/transactions/{txid}` | — | — | — | — | **当前不存在**（§13 漂移）：证据只经 `TransactionEvidenceReader` 端口读取，不在本文新增端点 | — |

上表 8 条路由的信封一致：成功 `{data, meta}`、错误 `{error, meta}`（§8.6）；`meta` 均追加 `scope`、`coverage`。

### 8.2 逐端点状态码与结论

| 端点 | 状态 | 结果/错误码 | 触发点 |
| --- | --- | --- | --- |
| `F-API-AR-01` | 200 | 详情视图（含未知编号状态） | 投影已登记；证据不齐只在 `coverage`/`number` 表达 |
| `F-API-AR-01` | 400 | `INVALID_REQUEST`/`INVALID_IDENTIFIER` | 路径缺失、`inscriptionId` 非 `txid_vout` |
| `F-API-AR-01` | 404 | `ARTIFACT_NOT_FOUND` | 本平台投影未登记（不表示链上不存在） |
| `F-API-AR-01` | 503 | `STORAGE_UNAVAILABLE` | 投影/索引读取失败 |
| `F-API-AR-02` | 200 | 库存视图（空数组 = 已核实为空） | 索引可读 |
| `F-API-AR-02` | 400 | `INVALID_IDENTIFIER` | `bapId` 形态非法 |
| `F-API-AR-02` | 503 | `STORAGE_UNAVAILABLE` | 索引读取失败（不返回空库存） |
| `F-API-AR-03` | 200 | `FOUND` / `UNASSOCIATED` | 资产已定位；关联有无分列 |
| `F-API-AR-03` | 202 | 结果 `UNVERIFIED`（错误码 `ARTIFACT_EVIDENCE_PENDING`） | 编号源不可用或未接入（`OQ-BE-AR-03`）：不写业务投影，返回上次成功观测 |
| `F-API-AR-03` | 400 | 结果 `INVALID_INPUT`（错误码 `INVALID_NUMBER`） | 非规范十进制串（前导零、负数、小数、科学计数法、分隔符）；`#` 由前端剥离，后端路径只接受数字；空串/超长按契约冻结值处理 |
| `F-API-AR-03` | 404 | 结果 `NOT_FOUND`（错误码 `ARTIFACT_NOT_FOUND`） | 编号已定位但无资产记录（不表示链上不存在） |
| `F-API-AR-03` | 502 | 结果 `SERVICE_ERROR`（错误码 `UPSTREAM_UNAVAILABLE`） | 编号源返回错误（与未找到分开） |
| `F-API-AR-04` | 200 | `status=replayed` | 同 `operationId` 且同 `txid` 已登记 |
| `F-API-AR-04` | 201 | `status=registered` | CREATE：SIGMA 验证通过且资产投影已写；BIND/REMOVE：EF/BEEF prevout 与双签/重锁/顺序通过且关联写入；重放走 200 |
| `F-API-AR-04` | 202 | `status=evidence-pending`（`ARTIFACT_EVIDENCE_PENDING`）；`status=unattributed` 保留但 SIGMA 路径不产生 | CREATE 的 SIGMA 材料未齐；BIND/REMOVE 的 raw 无 prevout 或 EF/BEEF prevout 不齐；只登记操作，不写业务投影与关联 |
| `F-API-AR-04` | 400 | `INVALID_REQUEST`/`INVALID_IDENTIFIER` | 键集不是 `{operationId,kind,bapId,txid,rawTx,inscriptionId?,origin?,outpoint?,target?}`、非 CREATE 缺 `inscriptionId`、`Idempotency-Key != operationId`、标识非法 |
| `F-API-AR-04` | 409 | `ARTIFACT_OPERATION_CONFLICT`/`ARTIFACT_BINDING_CONFLICT` | 同一 `operationId` 换 `txid`/内容、`ACTIVE` 双向唯一冲突；同 `txid` 不同 `operationId` 允许多个子操作 |
| `F-API-AR-04` | 413 | `REQUEST_TOO_LARGE` | `RequestBoundary` 6 MiB 直写（无 `field`） |
| `F-API-AR-04` | 422 | `ARTIFACT_PROTOCOL_INVALID`/`ARTIFACT_ELIGIBILITY_FAILED`/`ARTIFACT_SIGNATURE_INVALID`/`INVALID_ADDRESS`/`ARTIFACT_OPERATION_UNSUPPORTED` | raw/EF/BEEF 解析、ord 信封/单聪校验失败、声明资产不一致、资格确定不成立、SIGMA/owner 花费签名确定无效、`TRANSFER` 不在 v0.1.0 范围 |
| `F-API-AR-04` | 502 | `UPSTREAM_UNAVAILABLE` | 证据/链上观测失败 |
| `F-API-AR-04` | 503 | `STORAGE_UNAVAILABLE` | 存储写入失败（不显示完成后允许重复提交） |
| `F-API-AR-05` | 200 | 操作视图 | 已登记 |
| `F-API-AR-05` | 400 | `INVALID_IDENTIFIER` | `operationId` 为空或非 UUID 形式（前端生成 UUID v4、代理按 36 位限制；契约冻结前按此校验） |
| `F-API-AR-05` | 404 | `ARTIFACT_OPERATION_NOT_FOUND` | 未登记 |
| `F-API-AR-05` | 503 | `STORAGE_UNAVAILABLE` | 读取失败 |
| `F-API-AR-06` | 200 | 观测成功并已写入：`NUMBER` 为 6 值之一；`OWNERSHIP` 为 4 值之一 | 按 `kind` 分列；`NUMBER` 在编号源关闭前恒走 202，`OWNERSHIP` 成功即 200 |
| `F-API-AR-06` | 202 | `ARTIFACT_EVIDENCE_PENDING` | 来源不可用：只追加 `observation_success=0` 的诊断观测，当前结论保持最近成功观测；`NUMBER` 源未接入时恒 202 |
| `F-API-AR-06` | 400 | `INVALID_REQUEST`/`INVALID_IDENTIFIER` | `kind` 非 `NUMBER\|OWNERSHIP`、`inscriptionId` 非法 |
| `F-API-AR-06` | 404 | `ARTIFACT_NOT_FOUND` | 投影未登记 |
| `F-API-AR-06` | 502 | `UPSTREAM_UNAVAILABLE` | 编号/Ordinal 上游错误 |
| `F-API-AR-06` | 503 | `STORAGE_UNAVAILABLE` | 观测或投影写入失败（保留上次结论） |
| `F-API-AR-07` | 200 | 静态 PNG/JPEG 字节 | 内容类型/解码检查通过，大小 ≤ 预览上限 |
| `F-API-AR-07` | 404 | `ARTIFACT_NOT_FOUND` | 投影或内容引用不存在 |
| `F-API-AR-07` | 413 | `CONTENT_TOO_LARGE` | 内容超过 2 MiB |
| `F-API-AR-07` | 415 | `UNSUPPORTED_CONTENT_TYPE` | 非 PNG/JPEG 或解码失败 |
| `F-API-AR-07` | 502 | `UPSTREAM_UNAVAILABLE` | 内容源失败 |
| `F-API-AR-07` | 503 | `STORAGE_UNAVAILABLE` | 内容读取/缓存写入失败 |

### 8.3 错误码清单（frozen v1）

| 状态 | 错误码 | 触发点 | 本轮状态 | 说明 |
| --- | --- | --- | --- | --- |
| 400 | `INVALID_REQUEST` | 键集/类型/`kind`/`Idempotency-Key` 不合法 | frozen v1（沿用） | 与 `/transactions/sync` 同语义 |
| 400 | `INVALID_IDENTIFIER` | `inscriptionId`/`txid`/`bapId`/`operationId` 形态非法 | frozen v1（沿用） | 既有 `INVALID_IDENTIFIER` 一致 |
| 400 | `INVALID_NUMBER` | 数字 ID 非规范十进制串 | frozen v1 | 前导零给规范形式在 `error.field="number"` |
| 422 | `INVALID_ADDRESS` | `target` 地址非法 | frozen v1 | 只做格式校验，不构造交易；与 §8.2 `F-API-AR-04` 及前端 §5.5 一致 |
| 404 | `ARTIFACT_NOT_FOUND` | 本平台投影未登记 | frozen v1 | 不表示链上不存在 |
| 404 | `ARTIFACT_OPERATION_NOT_FOUND` | `operation_id` 未登记 | frozen v1 | — |
| 409 | `ARTIFACT_OPERATION_CONFLICT` | `operationId` 换 `txid`、`txid` 复用 | frozen v1 | 与既有 `OPERATION_CONFLICT` 二选一待裁决（OQ-BE-AR-10） |
| 409 | `ARTIFACT_BINDING_CONFLICT` | `ACTIVE` 双向唯一冲突（`DUPLICATE_ACTIVE`） | frozen v1 | 拒绝新关联，要求先替换/移除 |
| 413 | `REQUEST_TOO_LARGE` | POST 请求体超 6 MiB | 既有（`RequestBoundary` 直写，无 `field`） | 与 1Sat 参考实现单笔 50 MiB 上限（reference，本仓未验证）冲突，见 OQ-BE-AR-02 |
| 413 | `CONTENT_TOO_LARGE` | 内容读取超过 2 MiB 预览上限 | frozen v1 | 不替代 POST 体积限制 |
| 415 | `UNSUPPORTED_CONTENT_TYPE` | 内容不是静态 PNG/JPEG 或解码失败 | frozen v1 | 只影响预览 |
| 422 | `ARTIFACT_PROTOCOL_INVALID` | ord 信封、单聪输出、输出数量校验失败 | frozen v1 | 不用 `INVALID_PROTOCOL`，避免与 B/MAP 协议混淆 |
| 422 | `ARTIFACT_ELIGIBILITY_FAILED` | 资格 7 类原因之一 | frozen v1 | 原因码随 `error.field` 或 `data.reason` 输出，待契约定 |
| 422 | `ARTIFACT_SIGNATURE_INVALID` | 身份签名覆盖或验签复核失败 | frozen v1 | 与既有 `SIGNATURE_INVALID` 关系待裁决 |
| 422 | `ARTIFACT_OPERATION_UNSUPPORTED` | `TRANSFER` 在 v0.1.0 不接受 | frozen v1 | v0.1.1 开放 |
| 202 | `ARTIFACT_ATTRIBUTION_UNKNOWN` | 归属无唯一结论 | frozen v1 | 不落投影，不当作失败 |
| 202 | `ARTIFACT_EVIDENCE_PENDING` | 证据未齐、来源不可用 | frozen v1 | 保留原引用与上次结果 |
| 502 | `UPSTREAM_UNAVAILABLE` | 上游失败 | 可复用（`identity/adapter/*` 已用） | 未知语义，不折叠为 404 |
| 503 | `STORAGE_UNAVAILABLE` | 存储失败 | 可复用（`ApiExceptionHandler` 已映射） | `retryable=true` |
| 403 | `ORIGIN_MISMATCH` | POST `Origin` 不在白名单 | 既有（过滤器直写，无 `field`） | 沿用 |

- 上表错误码以[契约冻结稿](../../contracts/artifact/Contracts-Artifact-v0.1.0-20261205.md) §5.1 为准；实现与冻结稿不一致按缺陷处理，不新增码字。

### 8.4 不复用 `POST /api/v1/transactions/sync`（证据与决策）

- `ProtocolClassifier.classify` 只读**首输出**的协议 cell：`metanet4j-sdk 0.2.0` 的 `TransactionRoute` 只有 `BAP`/`CONTENT`/`ASSET`/`UNSUPPORTED_MIME`/`UNSUPPORTED`（本次 `javap` 实测），**无 Ord 分支**；`ProtocolCodec.fields` 在首输出无 `OP_RETURN` 时抛 `INVALID_PROTOCOL`。
- Ord 铭文的 scriptPubKey 顺序是**前缀 + `OP_0 OP_IF "ord" … OP_ENDIF` + 后缀 P2PKH/MAP**，不是 `P2PKH + OP_IF`；`ArtifactProtocolVerifier` 必须扫描 envelope 段（`OP_0 OP_IF "ord"`）并允许任意 vout，不能假设首输出或无 `OP_RETURN`。
- 带 `ord` MAP/SIGMA 时后缀含 `OP_RETURN`，`ProtocolClassifier` 返回 `UNSUPPORTED`；不带 MAP/SIGMA 的裸铭文无 `OP_RETURN`，`ProtocolCodec.fields` 抛 `INVALID_PROTOCOL`。两条路径最终都被 `/transactions/sync` 映射为 **422 `INVALID_PROTOCOL`**，但原因不同；这是能力缺口，不是配置问题。测试须覆盖 MAP、SIGMA、无 MAP 三种形态，并优先取 reference `readme/test-vectors.md` 的真实 txid 冻结 fixture。
- 决策：Artifact 新建 `POST /api/v1/artifact-operations/sync`（`F-API-AR-04`），不修改 SDK 分类器、不修改 `transaction` 包。**替代方案**（本文不选）：在 `metanet4j-sdk` 的 `TransactionRoute` 增加 `ORD` 分支并复用 `/transactions/sync` —— 会改变已冻结的同步语义（无回执、txid 单键、202 未归属），且需 SDK 发版，故不采用。两个方案与请求体上限问题一并登记为 `OQ-BE-AR-02`（映射领域 `OQ-AR-04`），最终选型由裁决确认。
- 与 `TransactionSyncApi` 的差异需在契约中写明：本端点用 `Idempotency-Key = operationId`（而非 `txid`）并保存受理记录（`artifact_operation`），因为 `F-API-AR-05` 要求可查操作；该差异属 `OQ-BE-AR-05`。

### 8.5 OpenAPI 与契约测试冻结

- 新增路由必须带 `@Operation` + `@OwnWordApi`（`fid`/`module`/`sideEffect`/`idempotency`/`compatibility`）+ `@Tag`；不手写 YAML，由 springdoc 运行期生成到 `target/openapi/ownword-api.yml`。
- 实现时必须同步更新 `OpenApiContractTest`，否则 `clean test` 失败：`EXPECTED_PATHS` **7 → 14**、`OPERATION_METHODS` 同增 7 条、`EXPECTED_TAGS` 由 4 值增 `Artifact`、`info.description` 中的字面断言“7 条 GET/POST 路由”改为实际条数、`x-api-panorama` 行数随 `EXPECTED_PATHS.size()` 自动对齐。`OPERATION_METHODS` 当前用 `Map.of` 最多 10 对，14 条需改用 `Map.ofEntries`；`common/api/OpenApiConfig` 的 `addTagsItem` 也要补 `Artifact` tag。**未实现前不得先改该测试**（不得用测试造假实现）。
- `fid` 取值：本文用 `F-API-AR-01`~`06`；现有约定是 `F-API-nn`（`F-API-03/05/06/07/08` 已用）与产品功能编号 `F-ID-nn`，新前缀是否接受由 Contracts 裁决（`OQ-BE-AR-10`）。`@OwnWordApi` 注释中的“当前 10 条”与实际 7 条不符，属待修漂移，不在本文改动。

### 8.6 信封与边界

- 成功 `{data, meta}`、错误 `{error{code, retryable, field}, meta}`；`retryable = status >= 500` 固定；`meta` 键序固定，Artifact 只追加 `scope`/`coverage`；不引入第二套信封或第二套 DTO。
- **错误详情（frozen v1）**：409 `ARTIFACT_BINDING_CONFLICT` 与 422 `ARTIFACT_ELIGIBILITY_FAILED` 向前端提供 `reason`，409 另带 `conflict` 五键；只对 Artifact 的 409/422 出现，其他状态省略 `details`。
- POST 沿用 `RequestBoundary`：`Origin` 白名单（`OWNWORD_ALLOWED_ORIGINS`）与 6 MiB 上限；`F-API-AR-04`/`F-API-AR-06` 受其约束。`rawTx` 以十六进制字符串传输，体积约为二进制交易的 2 倍；6 MiB body 约容纳 3 MiB 二进制交易。v0.1.0 的 2 MiB 图片交易（约 2.0–2.1 MiB 二进制约 4.2 MiB hex + JSON）接近上限，50 MiB 单笔铭文则远超；该口径与铭文上限冲突，登记 `OQ-BE-AR-02`。
- 公开响应不回传授权材料原文、内部原因原文、账户标识与存储细节（领域 §7.5）；`proof` 只给引用与验证结论。
- 读侧不实时查链：详情与库存只读投影/索引，链上不可用不影响读取（返回 `coverage=UNKNOWN` 而非 502）；只有 `F-API-AR-03`/`F-API-AR-06` 与写侧同步会触达上游，其失败映射 502。

## 9. CONTEXT.md（建议新增）

建议新增 `artifact/CONTEXT.md`：Artifact 是新上下文，与 `content`（唯一现有样例，41 行）同属“对外提供读侧 + 写侧小段”的上下文；`identity`/`transaction` 缺该文件是现状缺口，不能作为 Artifact 不写的理由。内容控制在 80 行内，建议如下（实现阶段落盘时按实际类名核对）。

```markdown
# artifact

## Purpose
按 Inscription ID、Inscription Number 与 BAP ID 提供 Artifact 详情、库存与数字 ID 查找读取，并承接 Artifact 操作同步的证据登记、资格判定与可重建投影。

## Domain language
| Term | Meaning |
| --- | --- |
| InscriptionId | `txid_vout` 形式的资产身份键，唯一不可变 |
| Origin | 单聪输出链起点，关联与查询的定位键，不是资产主键 |
| BapNFT | 资产产品实体快照（不可写，无聚合写权） |
| InscriptionNumberObservation | 带来源、覆盖与时点的编号观测，只追加 |
| IdentityNFTBinding | BAP ID 与 Origin 的关联记录；`ACTIVE` 双向唯一 |
| BindingEligibility | 从 Origin、ownership、编号与现有关联派生的资格与 7 类原因 |
| ArtifactProof | 创建、关联、转移各层证据引用，不复制原交易正文 |
| ArtifactOperation | 操作受理、技术相位与结论；`operationId` 幂等 |

## Boundaries
- Public surface: `ReadArtifactUseCase`、`ListArtifactInventoryUseCase`、`ResolveArtifactByNumberUseCase`、`SyncArtifactOperationUseCase`、`QueryArtifactOperationUseCase`、`ObserveArtifactUseCase`
- Depends on: `common`、`artifact.domain`、`artifact.port`、`identity.port`
- Used by: HTTP 客户端（4 条读/观测路由、2 条写侧路由）；Explorer/Identity 后续只读消费
- 不依赖 `identity.web/app/persist/adapter`，不直读 `bap_id`/`bap_signer`

## Invariants
- 本域没有可写聚合：资产、编号、owner 由链上观测回填，Binding 只是可重建索引。
- 未验证证据不得写 `ACTIVE`；写入成功不得宣称关联已公开可验证。
- 接收不等于确认：同步成功只表示已登记，编号与 ownership 状态单独表达。
- 不构造、签名、广播交易，不接触私钥；不访问钱包、不读取钱包持仓。
- 编号只由 Indexer 回填，不本地发号；来源不可用写 `NUMBER_UNVERIFIED`，不写空编号冒充事实。
- 读取失败不返回空库存/空结果；未知与未找到分别表达。
- `domain` 不出现 Spring/BSON/Jackson；`web` 不返回 `Document`。

## Key flows
- 详情：`ArtifactController.detail` → `ReadArtifactUseCase.read` → 投影 + 编号观测 + 关联索引。
- 库存/查找：`ListArtifactInventoryUseCase.list`、`ResolveArtifactByNumberUseCase.resolve` → 关联索引与编号源（pending）。
- 同步：`ArtifactOperationController.sync` → `SyncArtifactOperationUseCase.sync` → `ArtifactProtocolVerifier` → `IdentityAttributionPort` → 证据登记 → 投影/关联/操作写入。
- 观测：`ObserveArtifactUseCase.observe` → `OrdinalQueryPort`/`InscriptionNumberQuery` → `NumberStatePolicy`/`OwnershipVerificationPolicy` → 只追加观测。
```

## 10. 骨架范围与实施状态

当前实现状态：**基线 0 个 Artifact 类、0 条 Artifact 路由、0 张 Artifact 表、0 个 Artifact 测试**。本文所有类、表、路由与错误码均为目标；不得把任一项表述为已完成。创建签名验证的设计状态已从 `pending` 改为 `SigmaArtifactSignatureVerifier`（adapter）；实现与 201 证据仍未完成。

**Contracts 冻结门禁**：Contracts 已冻结 v1（2026-12-05），8 条 API、错误码与 `fid` 以[契约冻结稿](../../contracts/artifact/Contracts-Artifact-v0.1.0-20261205.md)为准；后续语义变更按新版本处理。P2/P3 可以按冻结稿写注解与代理放行，但不得先改测试迁就实现。

| 阶段 | 产出 | 门禁 | 未决依赖 |
| --- | --- | --- | --- |
| P0 | `artifact/domain` 值对象与 4 个策略、`ArtifactProtocolVerifier`；单测 | domain 无框架依赖；6 值状态、7 类资格、双向唯一、查找解析、协议解析、操作相位用例通过 | `OQ-BE-AR-03`/`04`/`06` 决定可判定范围 |
| P1 | `artifact/port` 接口与 model、`persist` 6 个类 + `record`、`ArtifactTransactionDecoder`、store-sql 窄接口 | 端口无框架类型；行映射单测；raw/EF/BEEF 解析与 prevout 提取；表/索引裁决记录 | `OQ-BE-AR-01` 必须先裁决 |
| P2 | 3 条读路由（`F-API-AR-01/02/03`）+ `ReadArtifactUseCase`/`ListArtifactInventoryUseCase`/`ResolveArtifactByNumberUseCase` + `ArtifactDtos` | MockMvc 路径/状态/字段顺序/信封；`coverage` 与 `source` 语义 | `OQ-BE-AR-07`/`08` |
| P3 | `SyncArtifactOperationUseCase` + `QueryArtifactOperationUseCase` + `ArtifactOperationController` + `SigmaArtifactSignatureVerifier` + 3 个写侧结果 | CREATE 201/202/422、BIND/REMOVE 201/202/422 分支；SIGMA/EF/BEEF；幂等重放 | `OQ-BE-AR-02`/`05`/`06`/`11` |
| P4 | `ObserveArtifactUseCase` + `F-API-AR-06`、事件端口；事件发布仅在 `OQ-BE-AR-09` 裁决落地后启用 | 观测只追加、当前结论取最近成功、重建幂等、事件幂等键 | `OQ-BE-AR-09` |
| P5 | OpenAPI 注解与 `OpenApiContractTest` 7→14、`ArchitectureRulesTest` 追加规则、`CONTEXT.md`、golden 快照 | `clean test` 全绿、Checkstyle 0、架构规则全绿、契约测试同步 | `OQ-BE-AR-10`（fid 已冻结，剩余测试对齐） |

未验证（本文不主张已可用）：真实 Ord 铭文解析与单聪校验（reference `readme/test-vectors.md` 已列真实 txid，尚未取回/冻结 fixture）、Inscription Number 生产接口（无）、OwnWord Binding 真实交易向量（设计级，编码已冻结）、SIGMA 创建签名实现与真实向量（adapter 目标，未实现）、Yours parity 夹具与 Node/Java 双向验签、钱包创建/转移执行与签名封装（无）、4 张表 DDL 与索引（未评审未执行）、HTTP E2E 与前端联调（未执行）。

### 10.1 未决裁决（OQ-BE-AR）

| 编号 | 事项 | 对应上层 | 拥有方 | 关闭证据 | 未关闭影响 |
| --- | --- | --- | --- | --- | --- |
| `OQ-BE-AR-01` | 新增 4 张 `artifact_*` 表、列/索引约定与 DDL 执行 | 领域 `OQ-AR-09`、核心 §12 第 8 条 | 平台存储负责人 + 本仓 | 覆盖说明、重建演练、DDL 评审与手工执行记录 | §7 只是草案；`persist` 无表可写；7 条路由均无可读写数据 |
| `OQ-BE-AR-02` | Ord 交易同步端点形态（新端点 vs 扩展 SDK 分类）、受理回执与 6 MiB 请求体上限 vs 铭文 50 MiB | 领域 `OQ-AR-04`、K-13 | 本仓 + SDK 维护方 + Contracts | 端点选型结论、契约冻结、幂等/未归属/冲突/超限样例 | 写侧不可实现；大内容铭文无法登记 |
| `OQ-BE-AR-03` | 编号查询能力与 `OrdinalQueryPort` 是否承担编号（SUP-10 接口路径未定） | 领域 `OQ-AR-01`、核心 §12 第 1 条 | metanet4j（Indexer） | 编号与 Inscription ID/Origin 对应、确认数、重组、未找到与服务错误样例 | `F-API-AR-03` 恒 202；编号 6 值只有 `UNVERIFIED` 可达 |
| `OQ-BE-AR-04` | OwnWord Binding 协议编码/版本/验证器与 `ACTIVE` 判据 | 领域 `OQ-AR-02`、核心 §12 第 4 条 | 本仓 + Contracts | 协议冻结、验证器、正反/转移失效/双向唯一样例 | 编码已冻结；仍缺真实交易向量与验证器实现 |
| `OQ-BE-AR-05` | 同步幂等键与受理回执：`operationId` + `txid` 双键、保存 `artifact_operation`，与现有 txid 单键、无回执不同 | 领域 `OQ-AR-04`、K-12 | Contracts + 本仓 | 契约冻结、双键语义样例（重放/换键/换 txid） | 幂等与 409 语义未冻结 |
| `OQ-BE-AR-06` | 门禁所需 Identity 端口的实现：`IdentityAvailabilityReader`/`IdentityDestructionReader` 当前未接入 | Identity 核心 §12 第 9、10 条；Identity `OQ-ID-10`、`OQ-ID-11` | Identity 上下文 | 端口实现、停用/销毁样例、fail-closed 行为 | 写侧门禁只能 fail-closed；creator 只按已有证据显示 |
| `OQ-BE-AR-07` | 库存来源与覆盖：后端不访问钱包，`ArtifactInventoryView` 是否只承 current + associationHistory | 领域 `OQ-AR-05`、核心 §12 第 6 条 | Contracts + 前端 | held 合并口径与覆盖字段样例 | 库存字段未冻结；空与错误表达未被契约锁定 |
| `OQ-BE-AR-08` | 受限内容读取端点、字节上限、格式/解码与安全测试 | 领域 `OQ-AR-06`、核心 §12 第 7 条 | 前端 + 本仓 | 内容端点契约、安全测试与浏览器验证 | 详情 `content` 仍只给类型与引用，不内联预览 |
| `OQ-BE-AR-09` | 事件 schema、事件归属（`EV-ID-08` vs `EV-AR-03`）与 `DomainEventPublisher` 是否落地 | 领域 `OQ-AR-11`、`OQ-AR-08` | Contracts + 核心认知维护人 | 事件 schema 与版本、消费方幂等样例、编号归属裁决 | 只留接口，不发布事件 |
| `OQ-BE-AR-10` | `x-fid` 取值约定（`F-API-AR-nn`）与错误码去重（`ARTIFACT_OPERATION_CONFLICT` vs 既有 `OPERATION_CONFLICT`、`ARTIFACT_SIGNATURE_INVALID` vs `SIGNATURE_INVALID`） | Contracts | Contracts | fid 约定与错误码冻结清单 | 已冻结；剩余为 OpenAPI 测试对齐，不再阻塞实现 |
| `OQ-BE-AR-12` | Ordinal 查询上游（OrdFS/1sat-stack 等）的可用性、鉴权、配额、覆盖、404 与上游故障样例；`OrdinalQueryPort` 的 OWNERSHIP 200 依赖它 | 领域 `OQ-AR-05`/`OQ-AR-06`、基线 R-07 | Chain Query 与运维 | 固定响应样例、配额/鉴权说明、404 vs 5xx 样例、离线 fixture | OWNERSHIP 可能只能 202/502；不得把上游 404 当资产不存在 |
| `OQ-BE-AR-11` | 操作归属与签名验证的实现：`SigmaArtifactSignatureVerifier`、SIGMA 正反向量、EF/BEEF prevout、Yours parity、`creator` 由 `BapId.derive` 判定，以及现有 `WhatsOnChainTransactionReader.identitySignature` 空输出误报 `valid` 的修正；**设计口径已由 2026-12-05 决策关闭** | 领域 `OQ-AR-12`、核心 §12 第 9 条 | Wallet Adapter、Identity 验证器、本仓、测试工程 | SIGMA 正反与 EF/BEEF 样例、Node/Java 双向验签、parity 逐字节比对、reader 误报修复记录 | 实现落地前 CREATE 仍 202；`creator` 只按 SIGMA 证据显示；不得用 AIP-only 结果冒充 |

### 10.2 验收映射（设计级，未执行）

本节把产品/领域验收映射到后端用例与测试 seam；状态一律“设计级（未执行）”。纯前端呈现项（草稿、图片预览、页面文案、320px/键盘）不在后端落点，标“前端承接”，不表示后端已验收。

| 来源 | 场景/条目 | 后端落点（UseCase / API） | 测试 seam | 状态 |
| --- | --- | --- | --- | --- |
| A01 工作台 | A01-A/B/C | `ListArtifactInventoryUseCase` + `F-API-AR-02`；`ReadArtifactUseCase` + `F-API-AR-01` | `ListArtifactInventoryUseCaseImplTest`、`ArtifactControllerTest` | 设计级（未执行） |
| A02 创建草稿 | A02-A/B | 无后端落点；草稿/图片/离开保护归前端 | 前端承接 | 设计级（未执行） |
| A03 Review/签名/创建 | A03-A/B/C/D/E | `SyncArtifactOperationUseCase` + `F-API-AR-04`；CREATE SIGMA 201/202/422；`QueryArtifactOperationUseCase` + `F-API-AR-05` | `SigmaArtifactSignatureVerifierTest`、`SyncArtifactOperationUseCaseImplTest`、`ArtifactOperationControllerTest` | 设计级（未执行） |
| A04 详情与 Proof | A04-A/B/C | `ReadArtifactUseCase` + `F-API-AR-01`；内容安全预览归前端 | `ReadArtifactUseCaseImplTest`、`ArtifactControllerTest` | 设计级（未执行） |
| A05 编号追踪 | A05-A/B/C/D | `ObserveArtifactUseCase` + `F-API-AR-06`；`ResolveArtifactByNumberUseCase` + `F-API-AR-03` | `ObserveArtifactUseCaseImplTest`、`NumberStatePolicyTest` | 设计级（未执行） |
| A06 多 Artifact 与 Current | A06-A/B | `SyncArtifactOperationUseCase`（`kind=BIND`）+ `F-API-AR-04`；`ArtifactBindingRepository` | `BindingEligibilityPolicyTest`、`BindingUniquenessPolicyTest` | 设计级（未执行） |
| A07 转移 | A07-A/B/C | `SyncArtifactOperationUseCase`（`kind=TRANSFER`）+ `F-API-AR-04`；ownership 观测 | `OwnershipVerificationPolicyTest`、`SyncArtifactOperationUseCaseImplTest` | 设计级（未执行） |
| A08 无效关联 | A08-A/B | `SyncArtifactOperationUseCase`（`kind=REMOVE`）+ `F-API-AR-04`；`ArtifactBindingRepository` | `BindingUniquenessPolicyTest`、`ArtifactOperationControllerTest` | 设计级（未执行） |
| A09 数字 ID 查找 | A09-A/B/C/D | `ResolveArtifactByNumberUseCase` + `F-API-AR-03` | `ResolveArtifactByNumberUseCaseImplTest`、`ArtifactLookupInputTest` | 设计级（未执行） |
| X01 语言/主题 | X01 | 无后端落点；快照不随主题变化由前端与契约冻结保证 | 前端承接 | 设计级（未执行） |
| X02 320px/键盘 | X02 | 无后端落点 | 前端承接 | 设计级（未执行） |
| X03 多标签页/存储失败 | X03 | `artifact_operation` 幂等与 409；503 不写成成功 | `SyncArtifactOperationUseCaseImplTest`、`SqlArtifactOperationRepositoryTest` | 设计级（未执行） |
| X04 多笔/历史签名 | X04 | 子操作独立 `operationId`；`ArtifactProof` 证据引用；历史验签由 Identity 提供 | `ArtifactOperationTest`、`SyncArtifactOperationUseCaseImplTest` | 设计级（未执行） |
| X05 未保存/结果未知 | X05 | 202 不写业务投影；`OUTCOME_UNKNOWN` 只查原操作 | `SyncArtifactOperationUseCaseImplTest` | 设计级（未执行） |
| 核心 §11 | 2/4/5/12–15/28–47 | 按条目落到读/写/观测用例；编号 2/38/39 的输入解析在 domain，5/13/14/42 在观测策略，12/15 在 Binding/归属，45–47 在 SIGMA/EF/BEEF/parity，29/30/32–37/40/41 多为前端或跨层 | 对应单测与契约快照；UI-only 项前端承接；parity 由 test-java 承接 | 设计级（未执行） |
| `artifact.feature` | 3 个场景 | 编号未分配仍可绑定 → `OwnWordBindingVerifier`/`BindingEligibilityPolicy`；owner 不能推导 Binding；转移后旧 Binding 历史 → 投影组合 | `OwnWordBindingVerifierTest`、`BindingEligibilityPolicyTest`、`ReadArtifactUseCaseImplTest` | 设计级（未执行） |

后端只承接协议/资格/投影/幂等与证据边界；草稿、图片、页面状态、文案与无障碍由前端设计承接。上表不表示任何场景已通过；补充 BDD 场景与契约冻结前不扩大通过口径。

## 11. 命名

- 包用小写单数：`artifact.web/app/domain/port/persist/adapter`；子包 `app/dto`、`port/model`、`persist/record`（与 identity/content 一致）。
- 类名 UpperCamel、方法/变量 lowerCamel，不含数字与下划线；`InscriptionId`、`Origin`、`BapNFT` 沿用核心认知术语原形（`BapNFT` 保留核心写法，不改 `BapNft`）。
- `UseCase` 用动宾 + `UseCase` 后缀，一接口一 `*Impl`：`ReadArtifactUseCase`、`SyncArtifactOperationUseCase`；方法用业务动词 `read`、`list`、`resolve`、`sync`、`query`、`observe`。
- 端口后缀固定：读 `XxxReader`、外部查询 `XxxQuery`/`XxxPort`、可写持久化 `XxxRepository`、存储写 `XxxStore`（store-sql 侧）。
- 端口 model 后缀：读结果 `*Record`、写入入参 `*Write`、外部观测 `*Observation`、公开证据 `*Evidence`。
- 实现类前缀 `Sql`（`persist/`）或来源名（`Ordfs*`、`Pending*`）；不出现 `Manager`、`Helper`、`Service` 后缀。
- store-sql：`query/ArtifactQueryRepository`、`write/ArtifactProjectionStore`/`ArtifactBindingStore`/`ArtifactOperationStore`；表 `artifact_projection`、`artifact_number_observation`、`artifact_binding`、`artifact_operation`（snake_case 单数）；索引前缀 `uq_`/`idx_`/`ck_`。
- 错误码 UPPER_SNAKE（§8.3）；HTTP 路径一律 `/api/v1/...`，资源名复数、动作段用 `by-number`、`observations`、`artifact-operations`。
- 事件名过去式：`ArtifactCreated`、`InscriptionNumberObserved`、`ArtifactBindingChanged`、`ArtifactOwnershipObserved`、`ArtifactTransferVerified`（`EV-AR-01`~`05`）；本域领域事件前缀 `DEV-AR-`，实现阶段不新增第二套命名。
- 日志、异常、判空、并发与资源规则按 `standard/engineering/`；日志键沿用 `txid`、`bapId`、`operationId`、`inscriptionId`。

## 12. 测试 seam

| 层 | 测试 | 内容 | 状态 |
| --- | --- | --- | --- |
| domain | `NumberStatePolicyTest` | 6 值状态与阈值边界（5/6 确认）、重组的降级与恢复、来源不可用 → `UNVERIFIED` | 未实现 |
| domain | `BindingEligibilityPolicyTest` | 7 类资格原因逐条成立与不成立；未知不判为永久失效 | 未实现 |
| domain | `BindingUniquenessPolicyTest` | `REL-07`/`REL-08` 双向唯一；冲突对象与替换目标 | 未实现 |
| domain | `OwnershipVerificationPolicyTest` | 4 值核实分层；过期输出 → `PENDING`；未知不等于不持有 | 未实现 |
| domain | `ArtifactLookupInputTest`（或 `NumberLookupResultTest`） | `165`/`#165` 等价；前导零、负数、小数、科学计数法、分隔符、多 `#` 无效 | 未实现 |
| domain | `ArtifactProtocolVerifierTest` | ord 信封、单聪输出、内容类型、输出数量；golden 向量（需真实铭文向量，见 §10 未验证） | 未实现 |
| domain | `ArtifactOperationTest` | kind 与相位取值、子操作独立结论、未产生交易不留 TxID | 未实现 |
| app | `ReadArtifactUseCaseImplTest`、`ListArtifactInventoryUseCaseImplTest`、`ResolveArtifactByNumberUseCaseImplTest` | mock 端口：读失败不返回空、编号源不可用 → 202、旧代次不覆盖 | 未实现 |
| domain | `SigmaArtifactSignatureVerifierTest` | SIGMA tape 两种分隔符；三个哈希；BSM 验签；地址派生 `bapId`；tape 缺失/不完整/签名篡改/地址不匹配/vin 越界/多段/非 BSM；AIP-only 不得通过 | 未实现（设计冻结） |
| adapter | `ArtifactTransactionDecoderTest` | raw/EF/BEEF 识别、同一交易三格式同 txid、prevout 提取、EF/BEEF 解析失败 422、raw 无 prevout 不判失败 | 未实现 |
| 对照 | test-java `artifact_v010` parity | 锁定 `@1sat/templates` 0.0.44 / `@bsv/sdk` 2.8.11 / `@1sat/actions` 0.0.235；CREATE 脚本归一化签名字段后逐字节一致；Node/Java 双向验签；BIND/REMOVE 只比 1Sat 形态 | 未执行（需夹具） |
| app | `SyncArtifactOperationUseCaseImplTest` | 分支顺序（幂等 → 格式/解析 → 协议 → SIGMA/Binding → 资格 → 证据 → 投影）；CREATE 201/202/422；BIND/REMOVE 201/202/422；409 冲突；不得把接收当确认 | 未实现 |
| app | `ObserveArtifactUseCaseImplTest` | 只追加、来源不可用保留上次结果、`written=false` 不写稳定值 | 未实现 |
| web | `ArtifactControllerTest`、`ArtifactOperationControllerTest` | MockMvc standalone + 端口桩；路径/状态码/字段顺序/空值/`meta` 键序；`RequestBoundary` 403/413 差异 | 未实现 |
| web | `ArtifactContractSnapshotTest` + golden | 7 条路由的响应快照逐字段比对（参照 content 11 份 golden 做法） | 未实现 |
| 契约 | `OpenApiContractTest` 更新 | `EXPECTED_PATHS` 7→14、`OPERATION_METHODS`、`EXPECTED_TAGS` 加 `Artifact`、`info.description` 条数、`x-api-panorama` | 未实现（不得先行修改） |
| persist | `SqlArtifactProjectionReaderTest`、`SqlArtifactBindingRepositoryTest`、`SqlArtifactOperationRepositoryTest` | 行映射、幂等覆盖、部分唯一索引冲突、未知相位保留；PostgreSQL 集成需环境变量 | 未实现 |
| 架构 | `ArchitectureRulesTest` 追加 §1.4 规则 | 源码扫描，不引 ArchUnit | 未实现 |

命令（带固定前缀；**本次未执行，不得写通过**）：

```bash
export JAVA_HOME=$HOME/.sdkman/candidates/java/25.0.4.1-tem
MVN="$HOME/.sdkman/candidates/maven/3.9.16/bin/mvn -s $HOME/.m2/metanet4j-settings.xml -B"
cd /home/haodev/ownword/backend/metanet4j-component
$MVN -o -pl metanet4j-ownword clean test
$MVN -o -pl metanet4j-ownword verify -DskipTests          # Checkstyle 硬门禁
$MVN -o -pl metanet4j-store-sql clean test -DexcludedGroups=integration,external
$MVN -o -pl metanet4j-store-sql clean test -Dgroups=integration -DexcludedGroups=   # 需 PostgreSQL
```

- 判定口径：看 `metanet4j-ownword/target/surefire-reports/` 的执行数，以本次改动前的执行数为固定基线，**0 新增失败**；`ArchitectureRulesTest` 全绿；Checkstyle 0 违规；`OpenApiContractTest` 与新路由同步后全绿。
- 实现阶段不得以“文档存在”替代测试；固定基线数值需在 P0 记录实测值，不在本文预填。

## 13. 附录：目标类与现有类的关系

当前**没有任何 Artifact 类**，§2 全部为新建。下表只列直接复用与明确不复制，避免二次实现。

| 现有组件 | 位置 | Artifact 用法 |
| --- | --- | --- |
| `common/web/ApiResponses` | `common/web/ApiResponses.java` | 直接复用：`{data,meta}`/`{error,meta}`、`meta` 键序、`retryable` 规则 |
| `common/api/ApiError`、`common/web/ApiExceptionHandler` | `common/api`、`common/web` | 直接复用：错误码载体与基础映射；控制器继承并追加 `ProtocolException` 处理 |
| `common/web/RequestBoundary` | `common/web/RequestBoundary.java` | 直接复用：POST `Origin` 白名单与 6 MiB 上限（403/413 无 `field`） |
| `common/api/OwnWordApi`、`common/api/OpenApiConfig` | `common/api` | 直接复用：`x-fid` 等扩展与 `x-api-panorama` |
| `common/runtime/OwnWordRuntime` | `common/runtime` | 直接复用：共享 `HttpClient`、`OWNWORD_*` 环境取值（`OrdfsOrdinalAdapter` 使用） |
| `identity.port.IdentityAttributionPort` + `AuthorOwnership` | `identity/port`、`identity/domain` | 直接注入：归属结论；不复制归属逻辑（`AR-17`） |
| `identity.port.BapIdentityReader` + `BapIdentityRecord` | `identity/port` | 直接注入：身份读取与 `isDestroy` 输入 |
| `identity.port.TransactionEvidenceReader` + `TransactionEvidence` | `identity/port` | 直接注入：证据引用；不复制原交易接收与验签复核 |
| `identity.port.ChainObservationReader` + `ChainObservation` | `identity/port` | 直接注入：确认数观测；不按高度差推算 |
| `metanet4j-sdk` 的 `ProtocolCodec`/`ProtocolException` | `com.metanet4j.sdk.protocol`，0.2.0 | 只用于标识校验与错误映射；不假设存在 Ord 分类（`TransactionRoute` 无 Ord 分支） |
| `metanet4j-sdk` 的 `Sigma`、`com.metanet4j.sdk.sigma` | `Sigma.getInputHash/getDataHash/getMessageHash/verify` | SIGMA 哈希与验签的 Java 参照；不复制一套新的地址映射 |
| `com.metanet4j.base.aip.AipHelper.verifySign` | `metanet4j-base` | SIGMA BSM compact 验签；只接受签名、地址与 messageHash |
| `com.metanet4j.ownword.identity.domain.BapId.derive` | `identity/domain` | 从 SIGMA 签名地址派生 BAP ID；不另建地址映射 |
| `metanet4j-bsv-sdk` 的 `Transaction.fromHexEF/fromHexBEEF` | `com.metanet4j.bsv.transaction` | raw/EF/BEEF 解析与 prevout 提取；`txid` 按交易本体重算 |
| store-sql 窄接口与 `query/model` record | `metanet4j-store-sql` | 仅在 `artifact/persist` 内调用；新增 Artifact 窄接口按 §7 提议 |

不复制清单：不复制 `TransactionSyncApi` 的同步编排与 `Document` 内存模型（不用 BSON 承载 Artifact 数据）；不复制 `ContentController` 的读侧 `outcome` 枚举（Artifact 用 `NumberStatus`/`OwnershipStatus` 与 §6 结论）；不复制 `ContentCursor`（Artifact 列表暂不分页，若需要再按 `(observed_at, inscription_id)` 设计）；不新建 `Artifact*Controller` 之外的入口包装层。

文档漂移提醒（引用以最新代码与测试为准）：

- `identity/CONTEXT.md`、`transaction/CONTEXT.md` **不存在**；当前只有 `content/CONTEXT.md`（41 行）。Identity 代码结构设计 §2 的包树与现状有差异（如 `SqlBapIdentityReader`/`SqlBapIdentityStore` 在 `identity/adapter` 而非 `persist`，`transaction/web/TransactionController` 不存在）。
- `metanet4j-api-ownword` 目录只有 `target/`、无源码与 `pom.xml`，旧路径引用失效。
- 平台存储设计 §5.3 提到的 `common/persist/SqlContentReadStore` 已迁为 `content/persist/SqlContentReader`；`common/persist` 包不存在。
- `common/api/OwnWordApi` 注释写“当前 10 条 GET/POST 路由”，实际 `OpenApiContractTest.EXPECTED_PATHS` 与注解只有 7 条；`contracts/README.md` 记“10 条路由”同属漂移。
- `GET /api/v1/transactions/{txid}` 不在当前 7 条契约内（无 `TransactionController`），Artifact 不依赖该形状。
- `backend/metanet4j-component` 为独立 git 仓库，根仓库不跟踪其源码；引用后端路径时不能假定根仓库可回溯。
- 本轮基线与此前取证记录的差异：`metanet4j-component` 现为 `280ecfe5`、`ownword-web` 为 `58923283`（此前记录为 `1d3c261`/`14e1142`），以本次实测为准。
