# Content 代码结构设计（OwnWord v0.1.0）

> 状态：needs-review；P0–P4 与读取侧本地快照 Proof、不实时查链、同一 TxID 并发幂等均已实现（`b9aa262`），并通过本轮 E2E 11 批 81/81（`20261204-2005-content-revision-final`）；设计待复核。
> 范围：`metanet4j-component` 单模块 `metanet4j-ownword` 内 Content 域的结构重构；读侧与写侧内容段落到 `web/app/domain/port/persist`，外部 HTTP 契约、PostgreSQL 表与写入语义零变化。
> 定位：Content 不属于当前 v0.1.0 Identity-only 产品交付范围；本文只定义代码结构与既有行为的落位，不新增产品字段、状态或协议。
> 依据：[核心认知 · Content](../../domain/content/核心认知-Content.md)（§6.1、§7.4、§7.5、§10.3）、[共有核心认知](../../domain/核心认知-共有.md)、[Content 领域设计](../../domain/content/领域设计-Content-v0.1.0-20261203-1315.md)、[读取与投影实现设计](../../domain/content/实现设计-Content-读取与投影-v0.1.0-20261203-1315.md)、[v0.1.0 版本清单](../../versions/v0.1.0.yaml)、[Identity 代码结构设计](../identity/代码结构设计-Identity-v0.1.0-20261126-163000.md)（分层、端口、DTO、测试 seam）、[平台 PostgreSQL 存储实现](../存储-PostgreSQL平台-v0.6.0-20261202-0055.md)（`bsocial_tx_record`）、[Content 重构计划](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md)（阶段与验证）。
> 文档只保留当前设计；变更原因写入 git commit。

## 1. 分层与依赖规则

```text
web (ContentController)
  -> app (ReadContentUseCase / SyncContentUseCase / ContentDtos / ContentCursor)
     -> domain (ContentPost / ContentNode / ContentRevision / ContentRelations / PostProtocol)
     -> port (ContentReader / ContentProjectionRepository / model)
  persist (SqlContentReader / SqlContentProjectionRepository) 实现 port
```

- `web` 只依赖 `app` 与 `common`；不 import `domain`、`port`、`persist`，不返回 `org.bson.Document`。
- `app` 依赖 `domain`、`port`；不 import 本域的 `web`；不 import `persist` 实现与 store-sql 类型。
- `domain` 只依赖 JDK、BSV SDK、`common.api`、既有纯工具（commonmark、`AipHelper`）；不 import Spring、BSON、Mongo、HTTP 客户端、Jackson，也不 import 其他上下文的 domain。
- `port` 只放接口与不可变 model；不依赖 Spring、BSON、Mongo；可不依赖 identity，读侧通过 `identity.port` 的接口与端口 model 协作。
- `persist` 实现 `port`，由 Spring 构造注入；`web` 不直接调用。`persist` 之外不出现 `org.bson.Document`。
- Content 与 Identity 只经 `identity.port` 和端口返回值协作；Content 不 import `identity.app`、`identity.web`、`identity.persist`、`identity.adapter`，可引用端口签名暴露的 `identity.domain` 值对象。
- Transaction 只经 `content.app`、`content.port` 与端口返回值协作；不 import `content.web`、`content.persist`、`content.adapter`。
- 不建 controller → service → manager → repository 的转发链：控制器只做 HTTP；用例编排分支与幂等；协议、修订规则在 domain。
- 本仓没有 `@Profile("local")` 桩；Content 不引入本地假数据分支。

## 2. 包结构

```text
com.metanet4j.ownword.content
├── CONTEXT.md                              # 模块上下文，≤80 行
├── web
│   └── ContentController.java              # GET /contents、/contents/{txid}、/contents/{txid}/versions
├── app
│   ├── package-info.java
│   ├── ReadContentUseCase.java
│   ├── ReadContentUseCaseImpl.java
│   ├── SyncContentUseCase.java
│   ├── SyncContentUseCaseImpl.java
│   ├── VerifiedContent.java                # 写侧结果：ContentPost + 可空 BapId
│   ├── ContentCursor.java                  # 不透明游标编解码
│   └── dto
│       ├── package-info.java
│       └── ContentDtos.java                # 唯一 Web DTO 容器
├── domain
│   ├── ContentPost.java
│   ├── ContentNode.java
│   ├── ContentRevision.java
│   ├── RevisionState.java
│   ├── ContentRelations.java
│   └── PostProtocol.java
├── port
│   ├── package-info.java
│   ├── ContentReader.java
│   ├── ContentProjectionRepository.java
│   └── model
│       ├── package-info.java
│       ├── ContentRecord.java
│       └── ContentProjectionWrite.java
└── persist
    ├── package-info.java
    ├── SqlContentReader.java
    └── SqlContentProjectionRepository.java
```

Identity 侧新增的作者展示读取：

```text
com.metanet4j.ownword.identity
├── port
│   ├── AuthorProfileReader.java
│   └── model/AuthorDisplayRecord.java       # bapId + IdentityProfile + observedAt
└── persist
    └── SqlAuthorProfileReader.java
```

- 包名用小写单数；`app/dto`、`port/model` 与 Identity 一致。
- `content` 不建 `adapter`：内容读只走 PostgreSQL 与本地快照，不依赖链上证据端口，没有新的外部系统或文件适配。
- 现有 `common/persist/SqlContentReadStore` 与 `common/persist/Documents` 在重构完成后删除；`common` 不再承担内容存储。

## 3. 能力类职责

| 能力 | 公开面 | 领域承载 | 说明 |
| --- | --- | --- | --- |
| 单条内容读取 | `ContentController.read` → `ReadContentUseCase.read` | `ContentRecord`、`ContentRevision`、`ContentPost` 无关 | 组装快照、proof、作者展示；返回 `OK/PENDING/NOT_FOUND/INVALID` |
| 作者内容列表 | `ContentController.list` → `ReadContentUseCase.list` | 同上 | keyset 分页；过滤 `invalid`；列表项去掉 `markdown` |
| 修订版本列表 | `ContentController.versions` → `ReadContentUseCase.versions` | 同上 | 按 `rootTxid` 聚合；带顶层 `revision` |
| 作者展示 | `ReadContentUseCase` 内部 | `identity.port.AuthorProfileReader` | 批量取当前资料；空行/坏 JSON 保持 `profile=null` |
| 内容同步写侧 | `SyncContentUseCase.sync` | `PostProtocol`、`ContentRelations`、`VerifiedContent` | 解析、归属、修订校验；写投影由同用例在归属后调用 `ContentProjectionRepository` |
| 内容投影写入 | `ContentProjectionRepository.apply` | `ContentProjectionWrite` | 单表 upsert `bsocial_tx_record`；字段与旧 sink 一致 |
| 健康检查 | `common.health` | 无 | 不在本次范围 |

- `ContentController` 继承 `common/web/ApiExceptionHandler`，补 `NullPointerException → 400 INVALID_REQUEST` 与 `ProtocolException → 400 INVALID_IDENTIFIER`（旧实现非法 `authorBapId` 为 500，P2 修正）；`ApiError`、`DataAccessException`、`IllegalArgumentException`/`ClassCastException` 沿用基类。控制器为校验 `authorBapId` 直接调用 SDK `ProtocolCodec.identifier`，与 §1「web 只依赖 app 与 common」存在已知张力，登记为 P2 待收敛。
- `ReadContentUseCase` 返回 `ContentDtos.QueryResult(data, coverage, outcome)`；控制器按 `outcome` 映射 200/202/404/422，并组装 `meta`。
- `SyncContentUseCase` 返回 `VerifiedContent`；`TransactionSyncApi` 依据 `attributed()` 返回 201/202，并复用既有幂等检查。

## 4. 领域结构

| 结构 | 领域含义 | 关键约束 |
| --- | --- | --- |
| `ContentPost` | 一个 B+MAP+AIP 内容输出的协议事实：`txid`、`vout`、`markdown`、`contentDigest`、`byteLength`、`mediaType`、`encoding`、`signer`、`title`、`summary`、`rootTxid`、`previousTxid`、`parserVersion`、AIP 算法与签名 | 字段位置固定；正文 `text/markdown`、`utf-8`；正文不超过 102400 字节；UTF-8 严格解码；正文不得含 NUL、不得为空；AIP 验签通过；输出唯一 OP_RETURN 且首输出零额 |
| `ContentNode` | 修订图节点：`txid`、`rootTxid`、`previousTxid`、`authorBapId` | `authorBapId` 是存储键，用 `String` 承载；缺作者时关系为 `unverified` |
| `ContentRevision` | 关系结论：`rootTxid`、`previousTxid`、`revisionNo`、`state`、`latestKnownTxid`、`branches` | 分支不以时间或 txid 决定胜者；多叶子为 `conflict`，缺口为 `incomplete`，环/根不符为 `invalid` |
| `RevisionState` | `valid`、`invalid`、`incomplete`、`unverified`、`conflict` | 序列化字符串与现有 JSON 一致 |
| `ContentRelations` | 修订图算法：环、根/前版一致性、作者一致性、深度、叶子与缺口 | `resolve` 返回完整关系（含 `invalid`），读侧按状态过滤；`requireValid` 供写侧抛 422 `INVALID_REVISION` |
| `PostProtocol` | B+MAP+AIP 解析、验签、Markdown 标题/摘要 | 不依赖 BSON/Spring；`metadata` 逻辑与当前一致 |

- 现有 `ownword.revision`、`ownword.rootTxid`、`ownword.previousTxid` 是 v0.2.0 legacy 行为；本次只搬运，不扩展，也不作为新协议依据（核心认知 §7.5、§12）。
- 领域内不出现 `identity.*` 类型；`VerifiedContent` 放在 app，持有 `BapId`。

## 5. 端口

| 端口 | 方法 | 实现 | 使用方 |
| --- | --- | --- | --- |
| `ContentReader` | `findById(String)`、`findByRootTxids(Set<String>)`、`pageByAuthor(String, Instant, String, int)`、`findProjectionOwner(String)` | `persist/SqlContentReader` | `ReadContentUseCase`、`SyncContentUseCase`、`TransactionSyncApi` |
| `ContentProjectionRepository` | `apply(ContentProjectionWrite)` | `persist/SqlContentProjectionRepository` | `SyncContentUseCase` |
| `AuthorProfileReader`（identity） | `read(Collection<String>)` → `List<AuthorDisplayRecord>` | `identity/persist/SqlAuthorProfileReader` | `ReadContentUseCase` |
| `IdentityAttributionPort`（identity） | `resolve(String signer)` → `Optional<AuthorOwnership>` | `identity/persist/SqlIdentityAttributionReader` | `SyncContentUseCase` |

- 内容读侧不消费 `TransactionEvidenceReader`：Proof/确认字段取本地快照，缺失为 `null` 或省略，链上证据由支撑域异步补写（[读取与投影实现设计](../../domain/content/实现设计-Content-读取与投影-v0.1.0-20261203-1315.md) §5.3.6）。
- 端口 model 放 `port/model`，不建统一大容器；model 不依赖 Spring、BSON、Mongo。
- `ContentReader.findProjectionOwner` 返回 `Optional<String>` 存储键，供 Transaction 的幂等比较；不在端口层做 `BapId` 校验。
- `ContentProjectionWrite.identityKey` 用 `String` 存储键，`content/port` 不依赖 identity.domain。
- `ContentReader` 与 `ContentProjectionRepository` 各只有一个实现，但它们是持久化边界与测试 seam，不是纯转发接口。

## 6. 查询模型与写侧结果

| 类型 | 位置 | 承载 | 用途 |
| --- | --- | --- | --- |
| `ContentRecord` | port/model | `txid`、`authorBapId`、`rootTxid`、`previousTxid`、`markdown`、`contentDigest`、`byteLength`、`mediaType`、`encoding`、`signer`、`title`、`summary`、`firstObservedAt`、`network`、`scope` | 读侧快照输入 |
| `AuthorDisplayRecord` | identity.port/model | `bapId`、`IdentityProfile`、`observedAt` | 作者展示输入 |
| `ContentProjectionWrite` | port/model | 已验证的 `identityKey`、`txid`、正文、类型、编码、摘要、修订引用、AIP、时间 | 写侧投影输入 |
| `VerifiedContent` | app | `ContentPost` 加可空的 `BapId` 归属 | 同步 201/202 判定 |
| `ContentDtos.QueryResult` | app/dto | `data`、`Coverage`、`Outcome` | 控制器映射状态 |
| `ContentDtos.View` / `ListItem` | app/dto | 单条字段；列表项无 `markdown` | 200/202/422 的 `data` |
| `ContentDtos.Proof` / `Revision` / `Coverage` / `AuthorDisplayView` / `AuthorProfile` / `NotFound` | app/dto | 嵌套视图 | 响应体 |

- 不新增 `CommandAck` 或通用回执；同步结果就是既有 HTTP JSON。
- `ContentDtos.QueryResult` 的 `data` 允许 `View`、`Items`、`VersionPage` 或 `NotFound`；控制器按 `outcome` 决定状态码与信封。
- 已知字段按现有构造顺序输出；`null` 字段显式保留，不省略。`proof.observation` 沿用 `TransactionEvidence.toOrderedMap()` 的未定型透传例外。

## 7. 持久化

- 内容与头像唯一事实源仍是 `bsocial_tx_record`；内容读只读该表，不合并同步回执、不回退旧集合。
- `SqlContentReader` 把 `BsocialTxRow` 转成 `ContentRecord`：生成列直接取值；`data` JSON 只解析 `bList[0].content` 与 `bList[0].encoding`，以及提供的 `aipList[0].signatureAddress` 等展示字段；不使用 `Map` 承接数据库结果。
- `SqlContentProjectionRepository` 把 `ContentProjectionWrite` 转成 `BsocialDto` 并调用 `BsocialService.saveOrUpdateBsocialTx`：字段与当前 `BsocialStorageSink.applyContent` 一致；单表 upsert，主键 `tx_id`；不新增索引、事务或锁。
- 索引与 DDL 仍由运维按[平台 PostgreSQL 存储实现](../存储-PostgreSQL平台-v0.6.0-20261202-0055.md)手工执行；persist 不创建索引。
- `SqlAuthorProfileReader` 读 `bap_id`：`identity` 为空或 JSON 坏时返回 `profile=null`、`observedAt=null`；有资料时取 `identityEventTime`，缺失回退 `timestamp`。
- 写入日志保留 `txid`、`author`、`revision` 字段。

## 8. DTO 与契约

- 响应信封 `{data, meta}` / `{error, meta}`；`meta` 键序 `requestId`、`network`、`respondedAt`、`source`、`observedAt`、`scope`、`coverage`。
- 200/202/404/422 返回 `{data, meta}`；`ApiError`（400/503）返回 `{error, meta}`。读侧不实时查链，目标实现不再有 502 上游错误。
- `ContentDtos` 的 record 组件顺序即 JSON 顺序；`AuthorDisplayView.profile` 用 `AuthorProfile(name,type,bio,imageUrl)`，不用 `Map`。
- 三条路由与字段顺序以[Content 重构计划 §6](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md)为准；本文件不复制完整字段清单，避免两处维护。
- OpenAPI 仍由 `@Operation`/`@OwnWordApi` 注解生成；路径、`operationId`、`x-fid`（`F-API-06/07/08`）、tag 不变。
- `ContentCursor` 是不透明 token：编码 `binding`、`scope`、`firstObservedAt`、`txid`；必须能解码旧版本游标；校验失败返回 400 `INVALID_CURSOR`。

## 9. CONTEXT.md

`content/CONTEXT.md` 不超过 80 行，内容至少包含：

```text
# content

## Purpose
按 bsocial_tx_record 提供内容单条、作者列表与修订版本读取，并承接内容同步写侧的解析、归属与投影。

## Domain language
| Term | Meaning |
| --- | --- |
| ContentPost | 一个 B+MAP+AIP 内容输出的协议事实 |
| ContentRevision | 同一 root 下的修订关系与分支结论 |
| ContentRecord | bsocial_tx_record 行到读模型的映射 |
| ContentProjectionWrite | 已验证、待写入 bsocial_tx_record 的内容字段 |
| ContentCursor | 作者/root 分页的不透明位置 token |

## Boundaries
- Public surface: ReadContentUseCase、SyncContentUseCase
- Depends on: common、content.domain、content.port、identity.port
- Used by: transaction（同步写侧）、web（HTTP）

## Invariants
- 内容只读 bsocial_tx_record，不合并同步回执、不回退旧集合。
- 未归属内容同步 202 不落库，之后读 404。
- 修订关系不完整或非法时不猜测最新版本。
- ownword.* 修订字段是 legacy，只搬运不扩展。
- domain 不出现 BSON，web 不返回 Document，JSON 字段与顺序不变。

## Key flows
- 单条：ContentController → ReadContentUseCase → ContentReader、本地快照 Proof、AuthorProfileReader。
- 列表/版本：ReadContentUseCase → ContentReader 分页与修订图 → ContentCursor。
- 同步：TransactionSyncApi → SyncContentUseCase → PostProtocol、ContentRelations、ContentProjectionRepository。
```

## 10. 骨架范围与实施状态

已完成：

- 目标结构、现类映射、契约冻结、阶段划分与验证门禁，见[Content 重构计划](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md)。
- 基线：`metanet4j-ownword clean test` 执行 133、失败 0、skipped 1（HEAD `2fb0f46`，2026-12-03）。

实施结果（2026-12-03）：

- P0–P4 已落代码：`content` 分层、record 模型、端口与持久化、控制器/用例、投影仓库、`content/CONTEXT.md`、11 份 golden、18 条架构规则。
- 证据：component `04e4a0a`、`11b5ed4`、`e04f5d3`、`2c60ead`、`99c56c2`、`614c78c`、`05669a5`、`ee7c690`、`b9aa262`；`clean test` 202/0/0/1；Checkstyle 0；本轮 E2E 11 批 81/81（证据 `.tmp/test-evidence/20261204-2005-content-revision-final/`）。基线 `ee7c690` 的证据为 183/0/1、E2E 64/64。
- 未覆盖：Revision 公开协议迁移与第三方互通、媒体读取、真实链上 Proof/确认与异步补写、多输出/乱序、不同作者并发固定 201+409、OpenAPI 持久化重生成、前端发布链路。

实施顺序：

| 阶段 | 产出 | 退出条件 |
| --- | --- | --- |
| P0 | 内容 HTTP 快照测试与 golden | 当前代码录制通过；`PostProtocolTest` 6 用例仍执行 |
| P1 | domain、port、persist、identity 作者读端口 | 快照一致；领域/持久化单测通过 |
| P2 | 读用例、控制器、DTO、游标 | 快照一致；OpenAPI 通过；同步 201/202/200/409 |
| P3 | 内容投影仓库、sink 拆分 | `BsocialDto` 字段逐项一致；同步与快照全绿 |
| P4 | 架构规则、CONTEXT.md、文档与 E2E | `clean test`、`verify`、快照、E2E 全绿 |

## 11. 命名

- 类名 UpperCamel，方法/变量 lowerCamel，不含数字与下划线。
- `UseCase` 接口与唯一 `*Impl`：`ReadContentUseCase`、`SyncContentUseCase`。
- 读端口 `XxxReader`，可写持久化 `XxxRepository`：`ContentReader`、`ContentProjectionRepository`。
- 实现类用 `Sql` 前缀：`SqlContentReader`、`SqlContentProjectionRepository`、`SqlAuthorProfileReader`。
- 端口 model 用 `*Record` / `*Write`：`ContentRecord`、`AuthorDisplayRecord`、`ContentProjectionWrite`。
- `txid` 跨层仍用 `String`，入口校验 64 位小写 hex；已验签作者用 `BapId`，存储键用 `String`。
- 错误码 UPPER_SNAKE，沿用现有集合；不新增错误码。控制器与实现类 `public final`，构造注入。
- 日志、异常、判空、并发与资源规则按 `standard/engineering/` 执行。

## 12. 测试 seam

| 层 | 测试 | 内容 |
| --- | --- | --- |
| domain | `PostProtocolTest`（含 ContentRelations 分支用例） | 6 个既有用例与断言全部保留；修订环、分支、缺口、作者不一致 |
| app | `ReadContentUseCaseImplTest`、`SyncContentUseCaseImplTest` | mock 端口；分支顺序、202/422、幂等前置 |
| controller | `ContentControllerTest`、`ContentContractSnapshotTest` | MockMvc standalone＋端口桩；状态码、字段顺序、空值、`meta` |
| persist | `SqlContentReaderTest`、`SqlContentProjectionRepositoryTest`、`SqlAuthorProfileReaderTest` | 行映射、data JSON、`BsocialDto` 全字段、坏 JSON/缺行 |
| 架构 | `ArchitectureRulesTest` | 源码扫描，不引入 ArchUnit；规则见计划 §7 P4 |

契约快照只在 P0 用当前 `ContentApi` 录制，P2 改指向 `ContentController`，golden 逐字段不变；`nextCursor` 比较解码后的载荷。

## 13. 附录：现类迁移映射

完整表见[Content 重构计划 §5](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md)。关键落点：

```text
ContentApi                -> content/web/ContentController + content/app/{ReadContentUseCase,SyncContentUseCase}
PostProtocol              -> content/domain/PostProtocol（返回 ContentPost）
ContentRelations          -> content/domain/ContentRelations（ContentNode/ContentRevision）
SqlContentReadStore       -> content/persist/SqlContentReader + identity/persist/SqlAuthorProfileReader
BsocialStorageSink.applyContent -> content/persist/SqlContentProjectionRepository
common/persist/Documents  -> 删除
```

## 14. 验证

```bash
export JAVA_HOME=$HOME/.sdkman/candidates/java/25.0.4.1-tem
MVN="$HOME/.sdkman/candidates/maven/3.9.16/bin/mvn -s $HOME/.m2/metanet4j-settings.xml -B"

cd _task/backend-worktree/ownword-identity-refactor/metanet4j-component
$MVN -o -pl metanet4j-ownword clean test
$MVN -o -pl metanet4j-ownword verify -DskipTests
```

| 门禁 | 判定 |
| --- | --- |
| 测试 | `clean test` 全绿，执行数不少于 133；`PostProtocolTest` 6 用例 |
| 契约 | 内容快照归一化后逐字段一致；OpenAPI 路径/operationId/x-* 不变 |
| 静态 | Checkstyle 0；新增架构规则通过 |
| 写入 | `SqlContentProjectionRepositoryTest` 覆盖 `BsocialDto` 全部字段；201/202/200/409 |
| E2E | Java HTTP 24、Python P0/P1/local、Java DB 22；内容用例 CT-03/07/08、RD-05/06/09 |
| 工作区 | `git status --short` 只含本阶段改动；不推送 |

未覆盖：真实链上 Proof/确认与异步补写、多输出、乱序、不同作者并发固定 201+409 与 `blockTime`；同一 TxID 同作者并发已由 E2E `[200,201]`/单行覆盖。
