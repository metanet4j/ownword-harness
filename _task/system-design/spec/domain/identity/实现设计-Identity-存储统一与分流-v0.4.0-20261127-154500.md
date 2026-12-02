# Identity 存储统一与分流实现设计（OwnWord v0.4.0）

> 状态：superseded；与[简化设计 v0.1.0](实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md)冲突的条款以新设计为准。
> 角色：`SD-01` Identity 的存储与分流实现设计；只定义集合、字段、索引、分流、写入语义与验收。
> 代码基线：实施 `metanet4j-component@feature/ownword-identity-code-structure`（分流提交 `47078c5`）；主线 `dev@6bdeaaf`。

## 文档关系

| 关系 | 文档 | 作用 | 变更影响 |
| --- | --- | --- | --- |
| 上位（产品事实） | [核心认知 · 共有](../核心认知-共有.md) | 术语、不变量、§5.5 协议互通、§5.4 支撑边界 | 变更时同步本文相关字段与验收 |
| 上位（领域事实） | [核心认知 · Identity](核心认知-Identity.md) | `E-ID`/`V-ID`/`Q-ID`/`ID-nn`、§6.4/§6.6、§7、§9.2 | 同上 |
| 上位（领域模型） | [Identity 领域设计](领域设计-Identity-v0.4.0-20261126-150643.md) | `D-ID`、端口、状态迁移、事件、事务边界 | needs-review；变更时本文同步 |
| 实施依据（分层/契约） | [Identity 代码结构设计](../../backend/identity/代码结构设计-Identity-v0.4.0-20261126-163000.md) | 包、DTO、HTTP 契约、错误码 | 本文不重复；冲突时该文为准 |
| 契约与验收 | [生成态 OpenAPI](../../contracts/openapi/ownword-generated-v0.4.0-20261126-1800.yaml)、[identity.feature](../../contracts/acceptance/identity.feature)、[supporting.feature](../../contracts/acceptance/supporting.feature) | API 形状、BDD 场景 | 契约以代码注解生成物为准 |
| 下游入口 | [Identity 领域入口](README.md) | 稳定入口与编号登记 | 本文登记于此 |
| 代码基线 | `metanet4j-component` worktree / 主线 | 现状取证与实施落点 | 见 §1.1 |

冲突处理：产品事实以核心认知为准；聚合、端口与状态以领域设计为准；分层与 HTTP 契约以代码结构设计为准；集合、字段、索引与分流以本文为准。详见 §1.4、§1.5。

> 装配路线：**V2**——在 `metanet4j-ownword` 内复用 `component-bap` 的 `MongoStoreBapDtoHandler` 与 `component-bsocial` 的 `MongoBsocialService` 写入；ES/MySQL 采用**最小解耦**（删未使用注入 + POM 排除），见 §2.1、§4.7、§11-D1。
> 落盘说明：按用户 2026-11-27 指示放在 `spec/domain/identity/`；本文是实现设计，领域语义仍以核心认知与领域设计为准。

## 1. 目的与范围

### 1.1 现状（代码取证）

代码取证分两份基线：

- **实施基线**：`_task/backend-worktree/ownword-identity-refactor/metanet4j-component`，分支 `feature/ownword-identity-code-structure`（结构重构基线 `a247367`；分流提交 `47078c5`）。下文路径均相对此目录。
- **主线基线**：`backend/metanet4j-component`，分支 `dev@6bdeaaf`，仍是重构前的 `metanet4j-api-ownword` 单模块。两者在 live 代码上的差异见 §4.8 对照表；本文的改造落在实施基线，经合并进入主线。

路径均相对实施基线目录。

| 编号 | 现状 | 证据 | 后果 |
| --- | --- | --- | --- |
| S1 | `POST /transactions/sync` 只写控制面回执、`chain_events`、内容投影与头像资产，身份业务数据没有独立写入管线 | `metanet4j-ownword/.../transaction/TransactionSyncApi.java:264-286`（`receipts.insertOne` → `ensureAsset` → `recordEvents` → `content.project`） | 身份投影只能依赖外部管线写 `identity_projection`，OwnWord 自身没有可重建的业务存储 |
| S2 | 内容投影在**每次读**时全量重建：读取全部内容回执、重算修订、重写全部 `chain_contents`/`chain_content_relations` | `metanet4j-ownword/.../content/ContentApi.java:165-176`、`184-286`；`read`/`list`/`versions` 都调用 `rebuild()` | 读放大，P95 随历史回执线性增长；并发读互相覆盖 |
| S3 | `identity_projection` 只读，本仓无写入管线 | `metanet4j-ownword/.../identity/persist/MongoIdentityProjectionReader.java:15-20`；`identity/port/IdentityProjectionReader.java` | 写权在外部索引链；退场与否未定 |
| S4 | 组件已有 BAP Mongo 写入，但整文档 `save` 会擦除既有 `signers`/`identity`；`saveSigner` 先清零所有 `isCurrent` 再 `$push`，无 upsert 与唯一约束 | `metanet4j-component-bap/.../handler/MongoStoreBapDtoHandler.java:27-135`；`metanet4j-store-mongo/.../repository/bapid/CustomizedBapIdRepositoryImpl.java:34-67` | 重放会重复 signer、乱序会丢当前地址；不可直接用于幂等 sync |
| S5 | bsocial Mongo 写入未完成：`saveOrUpdateBsocialTx` 恒返回 `false`；Handler 只覆盖 post/repost/comment/like 等动作；`BsocialBase` 缺 `network`/`scope`/`rootTxid`/`previousTxid`/`contentDigest` 等字段；`BConverter` 的 `bytes` 局部变量恒为 `null`，图片二进制未落库 | `metanet4j-component-bsocial/.../service/MongoBsocialService.java`（`saveOrUpdateBsocialTx` 直接 `return false`）；`.../handler/MongoStoreBsocialHandler.java`；`metanet4j-store-mongo/.../bsocail/po/BsocialBase.java`；`metanet4j-tx-convertor/.../bsocial/BConverter.java:23-60` | 内容/头像不能直接复用现有写入；模型字段不足，读侧无法还原契约 |
| S6 | 现有业务集合与目标模型不同：`chain_contents`、`chain_content_relations`、`chain_content_sources`、`chain_avatar_assets` 等 | `metanet4j-ownword/.../common/persist/OwnWordCollections.java`；`content/ContentApi.java:89-105`；`identity/persist/MongoIdentityIndexes.java` | 业务投影散在 OwnWord 自建集合，未统一到 bap/bsocial |
| S7 | 引入 `component-bap`/`component-bsocial` 会带入 SQL 与 ES：`component-bap` 直接依赖 `store-sql`、`store-search`、`tx-convertor`；`component-bsocial` 依赖 `component-bap` | `metanet4j-component-bap/pom.xml`；`metanet4j-component-bsocial/pom.xml`；`metanet4j-store-sql/pom.xml`（mybatis-plus、mysql-connector、druid）；`metanet4j-store-search/pom.xml`（elasticsearch-java） | 启动加载未使用的中间件，见 §1.1-a |
| S8 | 本仓无数据源/ES 配置，配置全部来自 `OWNWORD_*` 环境变量；`@SpringBootApplication` 只扫描 `com.metanet4j.ownword` | `metanet4j-ownword/.../OwnWordApplication.java:11-31`；无 `application.yml` | 组件的 Spring bean 不会被扫描，需显式装配 |

**§1.1-a ES/MySQL 的启动期耦合**

1. **ES 被一行未使用的注入绑进来。** `BapDtoHandlerAbstract.java:12` 有 `@Autowired private BapSearchService bapSearchService;`，全文唯一使用处是第 38 行被注释掉的 `saveIdentity`；而 `BapSearchService` 是 `@Component`，其 `BapIdentityRepository` 来自 `metanet4j-store-search`。注册 Mongo Handler 时 Spring 必须解析该字段 → 必须有 ES 仓储 bean。
2. **MySQL 被传递依赖拖进来。** `store-sql` 带 mybatis-plus + `mysql-connector-j` + druid starter。没有 `spring.datasource.url` 时，Spring Boot 的 `DataSourceAutoConfiguration` 会在启动期失败；而 `MongoStoreBapDtoHandler` 只用 `BapIdRepository`/`BapAttestRepository`，不碰 SQL。
3. **同类坑：事务。** `BapDtoHandlerAbstract.handle()` 上的 `@Transactional` 需要 `PlatformTransactionManager`；OwnWord 没有（单节点 Mongo 也没有 Mongo 事务管理器），调用即失败。

因此“最小解耦”只有三处：删掉未使用的 ES 注入；让 OwnWord 不加载 SQL/ES 自动配置；把 `@Transactional` 移回 MySQL Handler。**不拆模块、不改组件业务语义**，见 §4.3、§4.7。

### 1.2 目标

1. **分流**：sync 验签后按链上协议（BAP、B + MIME）把身份、内容、头像分别交给 bap / bsocial 存储；路由粒度是交易级。
2. **统一**：业务投影写入 `bap_id`、`bsocial`（头像含 `asset` 子文档与本地文件），不再由 OwnWord 自建集合承载业务投影；控制面回执、事件与证据保留。
3. **单一存储**：只有一套本地集合与一套读写路径；不做迁移模式、双写或灰度切读。
4. **契约不变**：HTTP 路径、字段、字段顺序、空值、状态码、错误码、响应头全部不变。

### 1.3 非目标

- 不新增业务能力：`ATTEST`/`DATA`/`REVOKE`、身份销毁、可用性门禁、Binding、Relationship 写入均不在本期。
- 不设计 `metanet4j-sdk` `protocol` 包内部实现，只固定分类契约与依赖顺序（§4.6）。
- 不做第三方全量索引、不做后台管理、不改前端、不改原型。
- 不新增或修改 HTTP 契约，不新增路径、响应字段与错误码。
- 不把控制面迁入 bap/bsocial；不回填控制面集合。
- 不迁移、不读取、不写入旧业务集合（`identity_projection`、`chain_contents`、`chain_content_relations`、`chain_avatar_assets`、`chain_content_sources`）；不做双写、影子读与灰度切读。
- 读路径不调用 live；live（Chain Query）是支撑域，只用于链上交互（同步、交易真实性校验），后续接入。

### 1.4 权威边界

| 主题 | 权威文档 | 本文的处理 |
| --- | --- | --- |
| 术语、产品实体/属性、不变量、业务状态、验收编号 | [核心认知 · Identity](核心认知-Identity.md)、[核心认知 · 共有](../核心认知-共有.md) | 只按 `§` 编号引用，不复述定义 |
| 聚合归属、端口、状态迁移、领域事件 | [Identity 领域设计](领域设计-Identity-v0.4.0-20261126-150643.md) | 引用 `D-ID-*`/`EV-ID-*`/`§`；本文只落存储实现 |
| 分层、包、类命名、DTO、JSON 契约与错误码 | [Identity 代码结构设计](../../backend/identity/代码结构设计-Identity-v0.4.0-20261126-163000.md) | 引用；本文 §9 只列 API 全景 |
| 集合、字段、索引、分流规则、写入语义与验收 | 本文 | 与代码结构设计 §7 的集合清单冲突时以本文为准，其余仍以该文为准 |
| 阶段与端到端用例 | 本文 §13、§15 | 自包含，不引用外部计划 |

### 1.5 引用映射（本文对核心认知与领域设计的依赖）

本文不复制定义，按主题引用。阅读或评审某段时按下表回查权威：

| 本文主题 | 核心认知依据 | 领域设计依据 | 本文落点 |
| --- | --- | --- | --- |
| 交易分流与协议分类 | [共有 §5.5](../核心认知-共有.md#55-链上协议与互通性)、[共有 §4 不变量 22](../核心认知-共有.md#4-全局不变量)；[Identity §6.4](核心认知-Identity.md#64-全部链上交易的身份归属)、[§6.6](核心认知-Identity.md#66-全部链上业务数据的身份归属) | 领域设计 §3.1（`AttributeChainData`、`ConsumeVerifiedEvidence`）、§3.4 | §3.3、§4.6 |
| 身份字段映射 | [Identity §7.2](核心认知-Identity.md#72-bapidentity)（`E-ID-01`、`ID-A01`、`ID-A05`）、[§7.10](核心认知-Identity.md#710-identity-证明与查询模型)（`V-ID-02`） | 领域设计 §2.2（`D-ID-14`）、§3.1（`VerifyKeyRotation`） | §7.2 |
| 内容与修订字段 | Content 核心认知；[共有 §4 不变量 6](../核心认知-共有.md#4-全局不变量) | Content 领域设计未建立（[子域清单](../子域清单.md) OQ-SD-01） | §7.4 |
| 头像资产 | [Identity §7.3](核心认知-Identity.md#73-bapprofile)（`PR-A03`）、[§7.10](核心认知-Identity.md#710-identity-证明与查询模型)（`V-ID-03`） | 领域设计 §2.2（`D-ID-08`）、§4.3（`IdentitySignatureVerifier`） | §7.5 |
| 归属门禁 | [Identity §6.6](核心认知-Identity.md#66-全部链上业务数据的身份归属)、`V-ID-06`、[共有 §4 不变量 20/21](../核心认知-共有.md#4-全局不变量) | 领域设计 §3.1、§4.3（`IdentityAttributionReader`） | §8.3 |
| 身份读适配 | [Identity §9.2.1](核心认知-Identity.md#921-业务生命周期)、[§9.2.2](核心认知-Identity.md#922-公共身份查询)、`Q-ID-01`、`ID-A06` | 领域设计 §3.2（查询）、§6.1、§6.2 | §8.5 |
| 幂等、重放与事务 | [共有 §4 不变量 14](../核心认知-共有.md#4-全局不变量)；[Identity §9.2.4](核心认知-Identity.md#924-本人操作与结果边界) | 领域设计 §7.2 | §10 |
| 不新增状态与事件 | [Identity §9.2](核心认知-Identity.md#92-identity)、[§7.11](核心认知-Identity.md#711-identity-相关集成事件)（`EV-ID-09`/`EV-ID-10`） | 领域设计 §6.8 | §11-D4 |
| live 支撑域与防腐层 | [共有 §5.4](../核心认知-共有.md#54-支撑能力与产品领域的责任)、[§10.8](../核心认知-共有.md#108-生产集成与测试事实)、[§5.5](../核心认知-共有.md#55-链上协议与互通性) | [支撑域领域设计](../../domain/supporting/领域设计-支撑域-v0.4.0-20261118-141904.md) §8、[链与 Ordinal 查询实现设计](../../backend/supporting/实现设计-链与Ordinal查询-v0.4.0-20261118-164032.md) | §4.8 |

与上述文档冲突时，以核心认知和领域设计为准；本文只补存储、字段、索引、分流与验收。

## 2. 口径

### 2.1 已确认决策

| 编号 | 决策 | 内容 | 来源 |
| --- | --- | --- | --- |
| C1 | 存储目标 | 业务数据统一落到 `component-bap`/`component-bsocial` 的存储模型（`bap_id`、`bap_attest`、`bap_record`、`bsocial`、`bsocial_record` 等） | 用户 2026-11-27 |
| C2 | 分流 | 同步入口按交易类型路由到身份或内容存储；控制面数据与业务数据分开 | 用户 2026-11-27 |
| C3 | 类型最小化 | 新 API 与新存储不定义链上没有的合成类型；路由用链上协议字段；响应中的 `kind` 只作兼容保留 | 用户 2026-11-27 |
| C4 | 文件访问 | 文件本地保存；对外用配置域名访问；Mongo 与 API 不暴露本地绝对路径 | 用户 2026-11-27 |
| C5 | 文件路径与域名 | 本机默认根目录 `/home/haodev/ownword/files`，由 `OWNWORD_ASSET_DIR` 覆盖；按 `live/`、`simulated/` 分目录；本机域名 `file.ownword.xyz`（nginx 映射 80）；`publicUrl` 由 `OWNWORD_ASSET_BASE_URL` 配置，不从请求 `Host` 推导；公网域名/TLS 延后 | 用户 2026-11-27 |
| C6 | 解析器归宿 | 协议解析统一放 `metanet4j-sdk` 的 `protocol/*` 子包；OwnWord 只保留产品语义、错误码与存储映射 | 用户 2026-11-27 |
| C7 | 交易格式 | sync 仍接收 `rawTx` hex；Atomic BEEF 不作为请求格式 | 沟通结论 |
| C8 | 装配路线 | **V2**：复用 `MongoStoreBapDtoHandler` 与 `MongoBsocialService` 写入 | 用户 2026-11-27 |
| C9 | ES/MySQL | **最小解耦**：删未使用 ES 注入、`@Transactional` 移回 MySQL Handler、OwnWord POM 排除 `store-sql`/`store-search`；运行期只依赖 Mongo | 用户 2026-11-27 |
| C10 | 共享模块 | 允许修改 `component-bap`/`component-bsocial`/`store-mongo`，但必须回归旧索引链消费者 | 用户 2026-11-27 |

### 2.2 本设计的假设

| 编号 | 假设 | 理由 | 验证方式 |
| --- | --- | --- | --- |
| A1 | 读**只查本地**：先查本地 `bap_id`/`bsocial`，未命中返回 `unknown`/404，**不调用 live** | 用户 2026-11-27“未命中也不要查 live” | E2E 本地命中/未命中用例 |
| A2 | 只有一个本地库与一套集合；OwnWord 是 `bap_id`/`bsocial` 的**唯一写入方**；live 属支撑域，只用于链上交互（同步、真实性校验），不写本地集合 | 用户 2026-11-30“旧集合当作不存在” | 启动配置与 E2E |
| A6 | 旧业务集合视为不存在：不读、不写、不迁、不建索引；上线后历史内容不重建 | 用户 2026-11-30 | 代码与启动检查 |
| A3 | 数据面只写**归属成立**的记录；live 与 simulated 都要求产出作者（`authorBapId` 非空才展示）；未归属记录留在本地回执并以 202 读回，不写 `bsocial`、不查 live | 核心认知 §6.6、不变量 20；用户 2026-11-30 要求 live 内容必须有作者 | E2E 用例 6/10、13.3；OQ-S-11 |
| A4 | 本期不写 `bap_record` | `bap_record._id = txId` 单条，无法表达同交易的 ID + ALIAS 多输出 | 待 OQ-S-02 确认 |
| A5 | HTTP/JSON 冻结、Mongo 集合允许变更；`projectionStatus` 是内部控制字段 | 代码结构设计 §8 的冻结口径 | 契约快照回归 |

### 2.3 与早期方案的口径差异

原 2026-11-27 计划稿已删除；下表保留当时的方案差异，供追溯，不再引用外部文档。

| 早期方案 | 本文处理 | 理由 | 确认位置 |
| --- | --- | --- | --- |
| 混合路线（BAP Handler + 内容 V1） | 两侧统一 V2 | 用户 2026-11-27 选择 V2；写入语义集中，减少两套实现 | C8 |
| `bsocial {network,scope,txId}` 唯一索引 | 不新增该索引 | `_id = txId` 已保证唯一，再加同构唯一索引是死约束 | §7.6、D7 |
| `proof` 子文档 | 不落库，读时由回执组合 | `proof` 含确认数、观测时点等会变化的事实，复制会形成第二份易过期证据；回执才是控制面事实源 | §8.5、D5 |
| 同集合 + `scope` | 单库单模式，`scope` 仅作证据字段 | 用户 2026-11-30：旧集合不存在，无迁移与双模式 | §7.8、D6 |
| 数据迁移与灰度/回滚 | 不做 | 旧集合视为不存在，没有可迁移数据；回滚只回代码 | §7.7、§8.7 |
| `bap_record` 写入 | 本期不写 | 主键粒度不支持多输出交易 | A4、OQ-S-02 |
| 同步第 8 步无条件写数据面 | 数据面仅归属成立时写；未归属记录留在本地回执，读侧 202 | 核心认知 §6.6 要求归属先于投影；链上事实仍可读 | §8.3、D4 |
| 现实现 live 内容恒不产出作者（`ContentApi.bindAuthor` 只在 simulated 置 `authorBapId`） | 目标要求 live 也产出作者 | 用户 2026-11-30“live 内容必须产出作者”；需关闭 OQ-S-11 并重定 live 快照 | §8.3、OQ-S-11 |
| `profile` → `Document{name,type,bio,imageUrl}` | 存 ALIAS 原始 schema，读时映射 | 组件 `updateIdentityById` 按协议原样写，避免第二份 profile 形态 | §7.2、§8.5 |

## 3. 总体设计

### 3.1 控制面与数据面

| 面 | 数据 | 归属 | 集合/文件 | 说明 |
| --- | --- | --- | --- | --- |
| 控制面 | 同步回执、幂等键、`rawTx`、`networkAccepted`、`observation`、`chain_events`、操作记录 | OwnWord | `chain_sync_receipts`/`simulated_sync_receipts`、`identity_operations`/`simulated_operations`、`chain_events` | 决定同步响应、重放与证据；不迁入 bap/bsocial |
| 数据面 | 身份投影（根地址、签名者、资料）、内容贴/修订、头像元数据 | component 存储模型 | `bap_id`、`bsocial`（+ 本地文件） | 读侧经适配层还原现有 HTTP 响应 |

`operationId` 由客户端生成，只存于控制面回执与操作查询，不写入 bap/bsocial；数据面与回执的关联只用链上 `txid`。旧业务集合不存在，读侧没有旧集合回退。

### 3.2 目标结构与调用关系

```text
POST /api/v1/transactions/sync（Transaction）
  校验形状 → operationId/txid 幂等 → 验签 → 写控制面回执与 chain_events
        │
        ▼
  SyncRouter（新增，交易级分类）
        ├─ BAP ──────────────▶ BapStorageSink ──▶ component-bap MongoStoreBapDtoHandler ──▶ bap_id
        ├─ B + text/markdown ─▶ BsocialStorageSink（内容）──▶ component-bsocial MongoBsocialService ──▶ bsocial
        ├─ B + image/* ───────▶ BsocialStorageSink（头像）──▶ 本地文件 + MongoBsocialService ──▶ bsocial.asset
        └─ B + 其他 MIME / 非法 ─▶ 422（不写数据面）
        │
        ▼
  响应：回执公开投影（字段与顺序不变；projectionStatus 为内部字段）

读侧：
GET /identities/{bapId}         → bap_id（+ 回执证据）；未命中 unknown
GET /contents/{txid}            → bsocial；未归属回退本地回执（202），未命中 404
GET /contents?authorBapId       → bsocial 游标分页（有效修订过滤）
GET /contents/{txid}/versions   → bsocial 按 rootTxid 聚合
GET /assets/{id}                → bsocial.asset + 本地文件（回退旧资产集合）
GET /operations、/transactions  → 控制面（不变）
```

### 3.3 分流判据

分类只看首个含 `OP_RETURN` 的输出中、第一个协议 cell 的首个 push。cell 布局与字段来源见[核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性)、[BAP PROTOCOL](../../../../../reference/bap-master/bap-master/PROTOCOL.md) 与 [Social Schema](../../../../../reference/schema-master/schema-master/docs/social_schema.md)。

| 分类 | 判据 | 目标 | 失败 |
| --- | --- | --- | --- |
| `BAP` | 首个协议 cell 首 push = BAP 地址（`1BAPSua…`） | `BapStorageSink` → `bap_id` | 结构/签名错误 → 422（现有错误码） |
| `B_CONTENT` | 首 push = B 地址（`19Hxig…`），B cell 字段 2 = `text/markdown` | `BsocialStorageSink`（内容） | 修订字段非法 → 422 `INVALID_REVISION` |
| `B_ASSET` | 首 push = B 地址，B cell 字段 2 以 `image/` 开头 | `BsocialStorageSink`（头像） | 图片/签名错误 → 413/415/422（现有错误码） |
| `B_UNSUPPORTED_MIME` | 首 push = B，MIME 不在上述两类 | 不写 | 422 `CONTENT_UNSUPPORTED` |
| `UNSUPPORTED` | 无 `OP_RETURN`、首输出无协议字段、首 push 不是 BAP/B | 不写 | 422 `INVALID_PROTOCOL` |

边界：

1. 分流粒度是**交易级**：一笔交易只进一个 sink。分类器对首输出无 `OP_RETURN` 抛 422 `INVALID_PROTOCOL`；`UNSUPPORTED_MIME` 路由到内容分支、`UNSUPPORTED` 路由到身份分支，保持现有错误码与分支顺序。同一交易混合 BAP 与 B 协议时，由 OP_RETURN 数量与逐输出校验拒绝（422），不做跨 sink 拆分。
2. 身份交易的多输出（ID + ALIAS 同交易）仍进 `BapStorageSink`，由 sink 内部按输出分别写根身份/签名者/资料（§8.2）。
3. `ATTEST`/`DATA`/`REVOKE` 当前 sync 不支持（验证器只识别 `ID`/`ALIAS`），不写 `bap_attest`；`bap_attest` 只登记映射，不产生写入（§7.3）。
4. 内容与头像要求 `006a` 前缀；身份分支保持现有接受范围（含纯 `OP_RETURN` 向量），接入时不得收紧。
5. 空输出、无 `OP_RETURN`、首输出不是协议输出、未验签交易都不进入 sink。
6. 路由结果只取决于 `rawTx` 与运行模式；同一交易在任何重放下进入同一 sink。
7. `networkAccepted` 只影响 `chain_events`、头像文件与元数据落盘；`bap_id` 的写入以验签结论为准（§8.2）。

### 3.4 写入权与字段级更新

1. OwnWord 在**本地库**内是 `bap_id`/`bsocial` 的唯一写入方；读只查本地，live 只读（A2、D6）。
2. 所有数据面写入使用**字段级 upsert**（`$set`/`$setOnInsert`/pipeline update），**禁止整文档 `replace`**：未知字段不得被删除，其他写入方的字段不得被覆盖。
3. `_id` 是业务主键（`bap_id._id = identityKey`，`bsocial._id = txid`）；同一主键的重复写入必须收敛为同一份文档。
4. 组件层只负责按 `BapDto`/`BsocialDto` 落字段；不新增业务判断、不决定路由、不读写控制面。
5. 组件抛出的存储异常由 OwnWord 映射为 `503 STORAGE_UNAVAILABLE`/`ASSET_STORAGE_UNAVAILABLE`，不新增错误码。

### 3.5 读侧数据源与回退

读**只查本地**：未命中返回 `unknown`/404，不调用 live。live（Chain Query）是支撑域，只用于链上交互（同步、交易真实性校验），不参与读路径。只有一套集合，没有灰度模式。

| API | 读取来源（本地） | 本地未命中 | 约束 |
| --- | --- | --- | --- |
| `GET /identities/{bapId}` | `bap_id` | `unknown` | 字段、顺序、空值不变 |
| `GET /contents/{txid}` | `bsocial` + 本地回执（未归属） | `404` | `200/202/422/404` 判定不变 |
| `GET /contents?authorBapId` | `bsocial` 游标分页 | 空列表 | `limit` 1..50、游标格式不变 |
| `GET /contents/{txid}/versions` | `bsocial`（`rootTxid`） | `404` | 分页行为不变 |
| `GET /assets/{id}` | `bsocial.asset` + 文件 | `404` | ETag/Cache-Control/三个响应头不变 |
| `/operations`、`/identity-operations`、`/transactions` | 控制面 | `404` | 不变 |

## 4. 模块拆分

### 4.1 模块职责

| 模块 | 职责 | 本文改动 |
| --- | --- | --- |
| `metanet4j-ownword` | HTTP、编排、验签、分流、回执、读适配 | 新增 router/sink/端口/读适配；改 sync 与读路径（§4.2） |
| `metanet4j-component-bap` | BAP 交易的 Mongo 写入 | 修幂等/并发、去 ES 注入、事务归属（§4.3） |
| `metanet4j-component-bsocial` | B/MAP/AIP 记录的 Mongo 写入 | 实现 Mongo 写入、扩展模型字段（§4.4） |
| `metanet4j-store-mongo` | PO 与仓储 | 扩展 `BsocialBase`；不新增集合（§4.5） |
| `metanet4j-sdk` | 协议 cell/分类/字段解析 | 前置：新增 `protocol/*`（§4.6） |
| `metanet4j-tx-convertor` | Planaria 适配器 | 只改为调用 SDK `protocol`，不进入 OwnWord 运行时分类（§4.6） |

### 4.2 `metanet4j-ownword` 改动清单

| 落点 | 类 | 类型 | 职责 |
| --- | --- | --- | --- |
| `transaction/app` | `SyncRouter` | 新增 | 按分类选择 sink，返回 `ProjectionOutcome`；不写库 |
| `transaction/app` | `ProjectionOutcome` | 新增 | `APPLIED`/`PENDING`/`SKIPPED`，写入回执内部字段 |
| `transaction` | `TransactionSyncApi` | 改 | 验签后调用 `SyncRouter`；写 `projectionStatus`；sink 异常映射 503；响应不变 |
| `identity/port` | `IdentityStore` | 新增 | `applyIdentity(IdentityWrite)`、`findByIdentity(BapId)` |
| `identity/port/model` | `IdentityWrite` | 新增 | 根身份/签名者/资料的不可变写入模型（字段见 §7.2） |
| `identity/adapter` | `ComponentBapIdentityStore` | 新增 | 调 `BapDtoHandler`；`BapIdRepository` 读 |
| `identity/persist` | `MongoStorageIndexes` | 新增 | 启动幂等创建 `bap_id`/`bsocial`/控制面索引（替代/并入 `MongoIdentityIndexes`） |
| `identity/port` | `AvatarAssetStore` | 改 | 增加 `storageKey`、`publicUrl` 解析；保留读写/存在性 |
| `identity/adapter` | `FileAvatarAssetStore` | 改 | `${OWNWORD_ASSET_DIR}/${mode}/${assetId}`；`CREATE_NEW`；哈希校验 |
| `identity/app` | `ResolvePublicIdentityUseCaseImpl` | 改 | 首读 `bap_id`；按模式保留原有字段与分支顺序 |
| `identity/app` | `ReadIdentityAssetUseCaseImpl` | 改 | 只读 `bsocial.asset` + 文件 |
| `identity/domain` | `VerifiedOutput` | 改 | 保留 ALIAS 原始 JSON，供 sink 写 `bap_id.identity`；不能只用 `IdentityProfile` 反序列化结果 |
| `identity/domain` | `IdentityProfile` | 改 | `fromAliasSchema` 提升为公共工厂，读适配可调用 |
| `identity/persist` | `MongoProfileImageEvidenceReader` | 改 | 资料图片证据改读 `bsocial.asset`，旧资产集合保留回退 |
| `content/port` | `ContentStore` | 新增 | `applyContent(ContentWrite)`、`findByTxid`、`findByAuthorPage`、`findByRoot` |
| `content/persist` | `ComponentBsocialContentStore` | 新增 | 写入走 `BsocialService`；读取用 `MongoTemplate`（游标语义，§11-D8） |
| `content` | `ContentApi` | 改 | 读路径改 `ContentStore`；删除读时全量 `rebuild`；保留 `PostProtocol`/`ContentRelations` 规则 |
| `common/persist` | `OwnWordCollections` | 改 | 增加 `bap_id`/`bsocial` 常量；删除旧业务集合名 |
| `common/runtime` | `OwnWordRuntime` | 改 | `OWNWORD_ASSET_BASE_URL`；不引入存储模式/读源开关 |

- 端口实现放 `adapter`（组件）与 `persist`（Mongo）；`web`/`app` 不出现 `org.bson.Document`（沿用代码结构设计 §1）。
- 分类器本期先落 `common/protocol`（`TransactionRoute`、`ProtocolClassifier`），保持纯静态、无 Spring/BSON；P1a 原样抽到 SDK，分类契约与枚举值不变。
- 新增端口按 [deep-modules](../../../../../standard/deep-modules.md) 的 Depth Test 取舍：`IdentityStore`/`ContentStore` 在 app 测试中有替身（代码结构设计 §12），并隐藏 BSON、Spring 与组件类型；不新增 controller → service → manager → repository 的转发链，也不为单次调用再抽一层。
- 状态机、归属判定、验签与错误码仍由现有 domain 类承担；本文不新增第二套判定。

### 4.3 `metanet4j-component-bap` 改动

| 文件 | 改动 | 原因 | 回归 |
| --- | --- | --- | --- |
| `handler/BapDtoHandlerAbstract.java` | 删除未使用的 `BapSearchService` 注入；删除 `handle()` 上的 `@Transactional` | 去掉 ES bean 强依赖；Mongo 无事务管理器 | `BapDtoHandlerAbstract` 无行为变化 |
| `handler/MysqlStoreBapDtoHandler.java` | 类级 `@Transactional(rollbackFor = Throwable.class)` | 保留 MySQL 消费者原有事务语义 | `MysqlStoreBapDtoHandlerContractTest` |
| `handler/MongoStoreBapDtoHandler.java` | 根/轮换/ALIAS 统一为单次 pipeline upsert（§8.2）；signers 按 address 去重 | 重放不能擦 `signers`/`identity`，乱序不能丢 | 新增重放/乱序/并发用例 |
| `repository/bapid/CustomizedBapIdRepositoryImpl.java` | `saveSigner` 改为单次 pipeline 更新（过滤同 address、其余 `isCurrent=0`）；`updateIdentityById` 增加 upsert | 单文档原子、幂等 | 契约测试 |
| `handler/MongoStoreBapDtoHandlerContractTest.java` | 断言从“replace 整文档”改为“保留既有 signers/identity” | 行为按设计收敛 | 组件模块 `clean test` |

- 不写 `bap_record`（A4）；`ATTEST`/`DATA`/`REVOKE` 分支保持现状，不纳入本期 sync。
- `handle()` 的 `boolean` 返回值沿用现状（恒 `false`，不表示失败）；sink 以异常判断失败。

### 4.4 `metanet4j-component-bsocial` 改动

| 文件 | 改动 | 原因 |
| --- | --- | --- |
| `service/MongoBsocialService.java` | 实现 `saveOrUpdateBsocialTx(BsocialDto)`：按 `_id=txId` 字段级 upsert；成功返回 `true`，失败抛异常 | 现有方法恒 `false`，不能作为写入入口 |
| `handler/MongoStoreBsocialHandler.java` | `handlePost`/`handleRepost` 改调 `MongoBsocialService`，不再整文档 `save` | 避免覆盖其他写入方字段 |
| `dto/BsocialDto`（`metanet4j-base`） | 增加 `network`、`scope`、`rootTxid`、`previousTxid`、`contentDigest`、`byteLength`、`title`、`summary`、`asset`（`Map`） | 承载 OwnWord 读侧所需字段；不动 `BsocialBean` |
| `converter/BsocialDtoConverters` | 复用 `ConverterHelper` 同名复制；不新增业务转换 | 减少映射代码 |
| 测试 | 新增重放幂等、字段保留、图片元数据用例 | 组件模块 `clean test` |

- 图片二进制**不由组件保存**：OwnWord 已从原交易取得字节并写文件；组件只存 `asset` 元数据。这避开 `BConverter` 的二进制缺口（S5），也不引入 OSS 依赖。
- `MongoBsocialService` 必须显式用回执 `createdAt` 写 `eventTime`，不能沿用 `BsocialDtoConverters` 里的 `DateUtil.current()`，否则 `firstObservedAt` 会变成写库时间。

### 4.5 `metanet4j-store-mongo` 改动

| 文件 | 改动 | 说明 |
| --- | --- | --- |
| `bsocail/po/BsocialBase.java` | 增加 `network`、`scope`、`rootTxid`、`previousTxid`、`contentDigest`、`byteLength`、`title`、`summary`、`asset`（`Map<String,Object>`） | 增量字段，旧消费者读取不受影响 |
| `bap/po/BapId.java`、`BapSigner.java` | 不改字段；补充索引注解或在 OwnWord 启动建索引 | 见 §7.6 |
| 仓储接口 | 不新增查询方法；读查询由 OwnWord persist 执行 | §11-D8 |

- `BsocialBase.txId` 是 `@Id`，文档中实际存储为 `_id`；本文所有 `txId` 即 `_id`。
- 不新增集合，不新增 `scope` 主键，不拆 mongo-only 子模块。

### 4.6 `metanet4j-sdk` 前置（契约，不含内部设计）

- 新增 `com.metanet4j.sdk.protocol`：`cell/ProtocolCell`、`ProtocolClassifier`、`bap/`、`b/`、`map/`、`aip/`、`content/`、`avatar/`。
- 本文只依赖其**分类契约**：输入 `Transaction`，输出 `BAP`/`B_CONTENT`/`B_ASSET`/`B_UNSUPPORTED_MIME`/`UNSUPPORTED` 与解析后的字段；不依赖 Spring/Mongo/BSON/`ApiError`。
- 同时接受 `6a` 与 `006a` 前缀；身份纯 `OP_RETURN` 向量必须继续通过（现网既有向量）。
- OwnWord 保留：ALIAS → `IdentityProfile`、修订关系、作者归属、标题/摘要、头像尺寸与配额、`ApiError` 错误码。
- `metanet4j-tx-convertor` 的 `Planaria*Convertor` 只作 Planaria 适配，内部改调 SDK；不进入 OwnWord 运行时分类。
- 发布顺序：`parent → base → bsv-sdk → sdk → component/ownword`；SDK 不得包含产品规则。

### 4.7 依赖与启动（V2 + 最小解耦）

| 依赖/配置 | 处理 | 理由 |
| --- | --- | --- |
| `metanet4j-component-bap` | 引入（compile） | 复用 `MongoStoreBapDtoHandler` |
| `metanet4j-component-bsocial` | 引入（compile） | 复用 `MongoBsocialService` |
| `metanet4j-store-sql` | 在 `component-bap` 与 `component-bsocial` 两条直接依赖上都做 POM `exclusion` | `component-bsocial → component-bap` 路径也会带回 SQL，只排一条不够 |
| `metanet4j-store-search` | 同上，两条依赖都排除 | 不用 ES；ES 注入已删除 |
| `metanet4j-tx-convertor` | 保留传递依赖 | `component-bap` 编译期依赖，纯解析库 |
| `@EnableMongoRepositories` | 限定 `com.metanet4j.store.mongo.bap.repository` 与 `...bsocail.repository` | 提供 `BapIdRepository`/`BapAttestRepository`/`BsocialRepository` 等 |
| `@Import` | 只导入 `MongoStoreBapDtoHandler`、`MongoBsocialService`、`BsocialDoConverters`、自定义仓储实现 | 不整包扫描，避免把 MySQL/Search bean 带进来 |
| 事务管理器 | 不引入 | 单文档原子写 + 幂等重放；Mongo 单节点无事务 |
| 启动断言 | `mvn dependency:tree` 无 `mysql`/`druid`/`mybatis`/`elasticsearch` | 防回归 |

备选（不采用）：保留全量依赖并给 OwnWord 配 `spring.datasource.*` 与 ES 客户端。代价是多两套中间件的凭据、健康检查与启动依赖，而这两条路径没有写入。

### 4.8 live 支撑域（Chain Query）与防腐层

live 代码仍在，只是端口与 ACL 没有按支撑域归位；本节同时补上 `chainquery` 的落位（新增范围见 F-S-12、D10）。两份基线的现状不同，先对照：

| 维度 | 主线 `dev@6bdeaaf` | 实施基线 `feature/...@47078c5` |
| --- | --- | --- |
| 模块与包 | `metanet4j-api-ownword`、`com.metanet4j.api.ownword` | `metanet4j-ownword`、`com.metanet4j.ownword` |
| 分层 | 单模块；控制器直连 Mongo 与 HTTP | `web/app/domain/port/persist/adapter` |
| live 交易读取 | `IdentityApi.transaction`：WhatsOnChain `/hex` 与 `/tx`，`IdentityProtocol.verify` 内联 | `WhatsOnChainTransactionReader` 实现 `TransactionEvidenceReader` 与 `ChainObservationReader` |
| live 公共身份 | `IdentityApi.identity`：1sat profile 只取状态码、丢弃正文 | `OneSatPublicBapReader` 同样只取状态码 |
| 端口与 ACL | 无端口、无适配器；上游 URL、HTTP、验签、降级全在控制器 | 有端口，但端口在 `identity/port`、适配器在 `identity/adapter`，验签仍在适配器 |
| 结论 | 没有支撑域与 ACL，耦合集中在控制器 | 有端口形态，但未归位、ACL 不纯 |

两份代码的共同问题：上游 URL、HTTP、验签与业务读取耦合；差异只是耦合位置。下面按实施基线列细节，主线按同一目标收口。

**现状（实施基线）**

| 项 | 现状 | 问题 | 证据 |
| --- | --- | --- | --- |
| 端口归属 | `TransactionEvidenceReader`、`ChainObservationReader`、`PublicBapProfileReader` 在 `identity/port` | Chain Query 的端口落在 Identity 内；Content、Transaction 经 Identity 读链，边界反了 | `identity/port/*.java`；`content/ContentApi.java:59`；`transaction/app/ReadTransactionEvidenceUseCaseImpl.java:18` |
| 适配器 | `WhatsOnChainTransactionReader` 同时实现两个端口；`OneSatPublicBapReader` 只读状态码 | 按供应商命名、放在 Identity；1sat 正文被丢弃，构不成资料 ACL | `identity/adapter/WhatsOnChainTransactionReader.java:27`、`OneSatPublicBapReader.java:17` |
| ACL 纯度 | WhatsOnChain 适配器内调用 `IdentityProtocolVerifier.verify` 做 BAP 验签 | 领域判定进入防腐层，adapter 反向依赖 Identity domain | `WhatsOnChainTransactionReader.java:60-64` |
| 错误与覆盖 | `details()` 吞 `ApiError` 返回空 `Document`；`networkAccepted` 由 `confirmations > 0` 推断 | 上游失败与“无确认数”不可区分；缺来源、覆盖、原始证据分离 | `WhatsOnChainTransactionReader.java:97-105` |
| 模型 | `TransactionEvidence`、`ChainObservation` 只有状态与确认数 | 缺 `source`/`coverage`/提交观测与主链证据分离 | `identity/port/model/*.java` |
| 上游实施 | 支撑域实现设计的 `OneSatStackClient`、覆盖与重组尚未实施 | 代码停在 WhatsOnChain + 1sat 状态码探测 | [链与 Ordinal 查询实现设计](../../backend/supporting/实现设计-链与Ordinal查询-v0.4.0-20261118-164032.md) §1–§3 |

**目标结构**

```text
Identity / Content / Transaction
        │ 只依赖 chainquery.port
        ▼
chainquery/port（Chain Query 支撑域端口）
  TransactionEvidenceReader / ChainObservationReader / PublicBapReader
        ▲
        │ 只做传输、字段映射、错误归一、覆盖记录
chainquery/adapter（每上游一个 ACL）
  OneSatTransactionAdapter / OneSatPublicBapAdapter / WhatsOnChainObservationAdapter
```

**ACL 规则**

1. 只翻译、不判定：不做 BAP/AIP 验签、不做身份归属；验签与归属回到 Identity 的 domain/app（核心认知 §6.4、§6.6）。
2. 每个返回值带 `source`、`observedAt`、`coverage`；上游失败返回 `UPSTREAM_UNAVAILABLE` 或 `UNKNOWN`，禁止用空文档降级。
3. 不写本地集合、不做缓存；缓存与回执归控制面（§3.1）。
4. 供应商字段、错误码、分页变化只影响 adapter；端口模型保持稳定。
5. 读 API 不调用 chainquery（用户 2026-11-27 规则）；它只服务同步、鉴权与链上交易真实性校验。

**迁移步骤**

| 步骤 | 内容 | 判据 |
| --- | --- | --- |
| M1 | 端口与模型移到 `chainquery/port`，保持类名、方法签名与错误码；更新调用方 import | 编译通过；live 17/18 基线不变 |
| M2 | 把 BAP 验签从 WhatsOnChain 适配器移到 Identity app（`ReadTransactionEvidenceUseCase` 组合），adapter 只返回 rawTx 与观测 | 证据字段与状态码不变；adapter 不再 import `identity.domain` |
| M3 | 补 `source`/`coverage`/错误语义；`details()` 失败不再返回空文档 | 上游失败与无确认数可区分；单测覆盖 |
| M4 | 按支撑域实现设计切 `OneSatStackClient`；WhatsOnChain 只保留观测或退场 | 原交易、提交观测、主链证据分别落字段 |
| M5 | live 17/18 基线、同步重放与失败映射回归 | `diff` 为空；503/502 语义不变 |

**验收**

- `ArchitectureRulesTest` 增加：`identity`/`content`/`transaction` 不 import 供应商 adapter；`chainquery` 不 import `identity.domain`。
- ACL 单测用录制的上游响应 fixtures，断言字段映射、错误归一与覆盖字段。
- M1/M2 后 live 17/18 基线逐字节一致；M4 后按支撑域验收另行确认。

## 5. 开发规范

### 5.1 异常处理

- 错误码与状态码沿用代码结构设计 §8，不新增；数据面失败一律映射 `503 STORAGE_UNAVAILABLE` 或 `ASSET_STORAGE_UNAVAILABLE`。
- 组件异常（`MongoException`、`IllegalArgumentException`）在 OwnWord 边界转换；不得把组件异常类型泄漏到 `web`。
- sink 失败必须把回执 `projectionStatus` 置为 `PENDING` 后再抛出；已写的控制面回执保留，重放可继续。

### 5.2 空值与未知

- 响应空值字段保留（显式 `null`），不省略、不换默认值；字段顺序按现有 DTO。
- 未归属不得填作者；未知不得写成 `NOT_PUBLISHED`、`enabled` 或空列表；缺证据不得补零、补 TxID。
- `bap_id.identity`/`bsocial.asset` 缺失时读适配必须降级，不伪造字段。

### 5.3 日志

- 结构化字段：`operationId`、`txid`、`bapId`、`mode`、`route`、`sink`、`projectionStatus`、`elapsedMs`。
- 不记录 `rawTx` 全文、资料原因原文、可用性记录的操作方（§9.2.5）；错误日志带异常类型与集合名。
- 契约重采差异单列 `contract-diff` 日志，包含接口、字段与两侧来源。

### 5.4 并发

- 不使用分布式锁；依赖唯一索引与单文档原子更新收敛（§10.3）。
- 同一 `operationId` 只允许一次 Wallet 执行（既有）；同一交易的重放可并行，写入必须幂等。
- 读路径不得触发写（删除读时 `rebuild`）。

## 6. 功能清单

| 编号 | 功能 | 概要 | 承载 |
| --- | --- | --- | --- |
| `F-S-01` | 交易分类路由 | 验签后按协议分类选择 sink，交易级 | `SyncRouter` |
| `F-S-02` | BAP 身份写入 | 根身份、签名者、资料写 `bap_id`；多输出按地址幂等 | `BapStorageSink`/`ComponentBapIdentityStore` |
| `F-S-03` | 内容写入 | 原帖/修订写 `bsocial`；摘要、标题、修订字段 | `BsocialStorageSink` |
| `F-S-04` | 头像写入 | 文件 + `bsocial.asset` 元数据 + `publicUrl` | `BsocialStorageSink`/`FileAvatarAssetStore` |
| `F-S-05` | 回执投影状态 | `projectionStatus` 内部记录、不进响应 | `TransactionSyncApi` |
| `F-S-06` | 身份读适配 | `bap_id` → 现有 `/identities` 契约 | `ResolvePublicIdentityUseCaseImpl` |
| `F-S-07` | 内容读适配 | `bsocial` → `/contents*` 契约；游标与修订 | `ContentStore` |
| `F-S-08` | 资产读适配 | `bsocial.asset` + 文件 → `/assets` | `ReadIdentityAssetUseCaseImpl` |
| `F-S-09` | 契约重采 | 按新集合重采 simulated 19 / live 17/18 基线 | 验收脚本 |
| `F-S-10` | 旧集合清理 | 删除旧集合读写、索引与回退分支 | P4 |
| `F-S-11` | 索引初始化 | 启动幂等建 `bap_id`/`bsocial`/控制面索引 | `MongoStorageIndexes` |
| `F-S-12` | live 支撑域 ACL | 端口迁到 `chainquery/port`、验签移出适配器、补覆盖与错误语义 | `chainquery`（§4.8） |

## 7. 数据库设计

### 7.1 集合总览

| 集合 | 归属 | 写入方 | 本期动作 |
| --- | --- | --- | --- |
| `bap_id` | 数据面 | OwnWord（sync） | 唯一写入；读侧唯一来源 |
| `bap_attest` | 数据面 | 无（预留） | 不写，只登记映射 |
| `bap_record` | 数据面 | 无（本期） | 不写（A4） |
| `bsocial` | 数据面 | OwnWord（内容/头像） | 新增写入；读侧切读 |
| `bsocial_record` | 数据面 | 无 | 不写（本期无独立交易记录需求） |
| 旧业务集合（见 §7.7） | — | 无 | 视为不存在：不建、不读、不写 |
| `chain_sync_receipts`/`simulated_sync_receipts` | 控制面 | OwnWord | 保留；新增内部字段 `projectionStatus` |
| `chain_events` | 控制面 | OwnWord | 保留，逻辑不变 |
| `identity_operations`/`simulated_operations` | 控制面 | OwnWord | 保留只读 |


### 7.2 `bap_id` 字段映射

字段语义引用[核心认知 §7.2](核心认知-Identity.md#72-bapidentity)与[§7.10](核心认知-Identity.md#710-identity-证明与查询模型)；本地对象与端口见领域设计 §2.2、§4.3。

| 字段 | 类型 | 来源 | 写入语义 | 约束 |
| --- | --- | --- | --- | --- |
| `_id` / `identityKey` | string | 请求 `bapId`（与 BAP 输出 `hash` 校验一致） | `$setOnInsert` | 唯一、不可变 |
| `rootAddress` | string | 根 ID 输出的 `signer` | 仅缺失时补齐 | 仅根 ID |
| `txId` | string | 根 ID 交易 `txid` | 仅缺失时补齐 | 不可变 |
| `block` | int/null | 链上观测（本期 `null`） | `$setOnInsert` | 可空 |
| `eventTime` | long | 回执 `createdAt` 的 epoch 毫秒 | `$setOnInsert` | — |
| `signers[]` | array | 每个 ID 输出（根 + 轮换） | pipeline 按 `address` 去重 | 每文档最多一个 `isCurrent=1` |
| `signers[].address` | string | ID 输出 `sequence`（新地址） | 同上 | 唯一 |
| `signers[].signatureAddress` | string | ID 输出 `signer` | 同上 | — |
| `signers[].txId` | string | 该 ID 输出 `txid` | 同上 | — |
| `signers[].isCurrent` | 0/1 | 最后应用的 ID 输出 | 更新 | — |
| `signers[].block` | int/null | 观测（本期 `null`） | 同上 | 可空 |
| `signers[].eventTime` | long | 回执 `createdAt` 毫秒 | 同上 | — |
| `identity` | Document | ALIAS 原始 schema（`name`/`@type`/`description`/`image`） | 条件 `$set`：`identityEventTime` 不晚于本次观测 | 可空；协议原样；旧 ALIAS 后到不覆盖新资料 |
| `identityTxId` | string | ALIAS 输出 `txid` | 同上 | 可空 |
| `identityEventTime` | long | 本次 ALIAS 观测时间（回执 `createdAt` 毫秒） | 同上 | 仅用于排序，不是链上时间 |
| `isDestroy` | 0/1 | 默认 `0`，只由已验证销毁证据置 `1` | `$ifNull` 补齐 | 销毁能力不在本期 |

- 读适配把 `identity` 经 `IdentityProfile.fromAliasSchema` 还原为契约 `profile`（`name`/`type`/`bio`/`imageUrl`），与原 `identity_projection.profile` 形状一致。
- `BapSigner` 继承 `Base`，`eventTime`/`latestProcessTime`/`version` 由组件写入；本文只依赖 `eventTime`。

### 7.3 `bap_attest` 与 `bap_record`（只登记，不写）

| 集合 | 主键 | 可表达 | 本期结论 |
| --- | --- | --- | --- |
| `bap_attest` | `txId` | ATTEST/DATA/REVOKE 单条 | sync 不支持这些类型，不写；映射保留 |
| `bap_record` | `txId` | 单个 BAP 动作的原始记录 | 同交易 ID + ALIAS 多输出无法表达，不写（OQ-S-02）；交易级记录继续由回执承担 |

### 7.4 `bsocial` 字段映射

字段语义引用 Content 核心认知与[共有 §4 不变量 6](../核心认知-共有.md#4-全局不变量)；Content 领域设计尚未建立，见[子域清单](../子域清单.md) OQ-SD-01。

| 字段 | 类型 | 来源 | 写入语义 | 说明 |
| --- | --- | --- | --- | --- |
| `_id` / `txId` | string | 内容/头像 `txid` | upsert | 主键 |
| `identityKey` | string | 归属结果（`bapId`） | `$set` | 只写归属成立的记录（A3） |
| `bList` | array | B cell（`contentType`/`encoding`/`content`） | `$set` | 文本内容；头像只存 MIME |
| `mapList` | array | MAP cell（`app=ownword`、`type=post`、修订键） | `$set` | 协议原样 |
| `aipList` | array | AIP cell（算法、签名地址、签名） | `$set` | 归属证据引用 |
| `network` | string | 恒 `main` | `$set` | 与回执一致 |
| `scope` | string | `live`→`mainnet`；`simulated`→`broadcast-mock` | `$set` | 证据字段，不作隔离键 |
| `rootTxid` | string | `PostProtocol.rootTxid`（根帖 = 自身 `txid`） | `$set` | 修订聚合 |
| `previousTxid` | string/null | 修订的前一 `txid` | `$set` | 根帖为 `null` |
| `contentDigest` | string | SHA-256（正文字节） | `$set` | 与回执 `contentDigest` 一致 |
| `byteLength` | int | 正文字节数 | `$set` | — |
| `title` | string | CommonMark 顶层 H1 | `$set` | — |
| `summary` | string | 全部顶层非标题块文本归一后截 180 code points（`PostProtocol.metadata`） | `$set` | 与既有响应一致 |
| `eventTime` | long | 回执 `createdAt` 毫秒 | `$set` | 响应 `firstObservedAt` 由它还原 |
| `block` | int/null | 观测（本期 `null`） | `$setOnInsert` | — |
| `asset` | Document | 头像：`assetId`/`contentType`/`contentHash`/`byteLength`/`storageKey`/`publicUrl`/`uri`/`ownerBapId`/`signer` | `$set`（仅头像） | 内容文档无此字段；读适配把 `ownerBapId` 映射为 `bapId` |

- 修订号、修订状态、分支不落库；读取时由 `rootTxid`/`previousTxid` 现场计算（`ContentRelations`）。
- 不写 `parserVersion`：它是响应字段，读适配固定输出 `2`（与现实现一致）；解析器升级需同步契约与快照。
- 计数类字段（`likeCount` 等）不由本期写入。

### 7.5 头像文件与 `publicUrl`

| 项 | 规则 |
| --- | --- |
| 本地路径 | `${OWNWORD_ASSET_DIR}/${mode}/${assetId}`，`mode` 为 `live`/`simulated`，`assetId = txid` |
| `storageKey` | `${mode}/${assetId}`（不含根目录，不含绝对路径） |
| `publicUrl` | `${OWNWORD_ASSET_BASE_URL}/${storageKey}`；本地 `http://file.ownword.xyz`，正式 `https://file.ownword.xyz` |
| 写入 | `CREATE_NEW`；已存在时校验 SHA-256，不重复写；写前检查配额（沿用 5 MiB 单文件与目录配额） |
| `uri` | 保留链上引用 `b://<txid>`；与 `publicUrl` 同时存 |
| 读取 | `/assets/{id}` 读文件并回三个响应头；文件缺失按回执回填（现有逻辑） |

### 7.6 索引

```javascript
// bap_id
db.bap_id.createIndex({ "signers.address": 1 }, { name: "idx_signer_address" })
db.bap_id.createIndex({ rootAddress: 1 }, { name: "idx_root_address" })

// bsocial
db.bsocial.createIndex({ identityKey: 1, eventTime: -1, _id: -1 }, { name: "idx_author_time" })
db.bsocial.createIndex({ rootTxid: 1 }, { name: "idx_root_txid" })
db.bsocial.createIndex({ previousTxid: 1 }, { name: "idx_previous_txid" })
// asset.assetId = txid = _id，不再建同构唯一索引
```

- 不加 `{network, scope, txId}` 唯一索引：`_id = txId` 已唯一（D7）；`identityKey`、`assetId` 同理，不再建与 `_id` 重复的唯一索引。
- `signers.address` 用普通索引：同一地址可被多个 BAP ID 引用，冲突由归属判定输出 `CONFLICT`（核心认知 §6.6），不能用唯一索引把冲突变成写入失败。
- 控制面索引不变（回执 `operationId`/`txid`、`chain_events` 三元组）；旧集合索引不再创建。
- 索引在 OwnWord 启动时幂等创建；组件不负责建索引。

### 7.7 旧数据

- 旧业务集合（`identity_projection`、`chain_contents`/`simulated_contents`、`chain_content_relations`、`chain_avatar_assets`/`simulated_avatar_assets`、`chain_content_sources`、`avatar_assets`）视为不存在：不建、不读、不写、不迁、不建索引。
- 不做历史回填、双写或影子读；上线后由 sync 写入 `bap_id`/`bsocial`，历史内容不重建。
- 控制面回执与 `chain_events` 保留，只用于同步幂等与重放；不把历史回执批量重放成数据面。
- 旧代码中的旧集合读写、索引与回退分支在 P4 删除。

### 7.8 本地存储与 live 边界

- 本地库是**唯一数据源与写入存储**：`bap_id`/`bsocial` 只由 OwnWord 本地写入；读只查本地，未命中不查 live（A1、A2）。
- live（Chain Query）是支撑域，只用于链上交互（同步、交易真实性校验、查询），不参与读路径，不写本地集合。
- `network`/`scope` 写入文档作为证据与响应 `meta`；不存在主网/模拟同库写的冲突，`scope` 不参与唯一键与隔离过滤（OQ-S-04/05 关闭）。

## 8. 核心流程设计

参与结构（领域语义引用领域设计，不在此重复定义）：

| 结构 | 领域编号 | 本文落点 | 参与流程 |
| --- | --- | --- | --- |
| 同步回执与幂等记录 | 控制面（领域设计 §3、§4、§7.2） | `chain_sync_receipts`/`simulated_sync_receipts` | 8.1、8.6 |
| 身份根、签名者与资料 | `E-ID-01`、`V-ID-01`、`E-ID-02` | `bap_id` | 8.1、8.2、8.5 |
| 归属结果 | `V-ID-06`、`D-ID-20` | 写入门禁（只写 `ATTRIBUTED`） | 8.3、8.5 |
| 内容与修订 | [Content 核心认知](../content/核心认知-Content.md) | `bsocial` + `ContentRelations` | 8.3、8.5 |
| 头像资产与证据 | `V-ID-03`、`D-ID-08` | `bsocial.asset` + 本地文件 | 8.4、8.5 |
| 路由与投影结论 | — | `ProjectionOutcome` | 8.1、8.6 |

### 8.1 sync 总流程

| 步骤 | 动作 | 数据 | 失败/异常 | 改动 |
| --- | --- | --- | --- | --- |
| 1 | 校验请求形状、`operationId`、`bapId`、`txid`、`rawTx`，`Transaction.fromHex`，复算 TxID | 请求 | 400/422（现有） | 无 |
| 2 | 按 `operationId`/`txid` 查回执，命中进入重放 | 回执 | — | 无 |
| 3 | 解析当前地址（回执 → `identity_projection` → 模拟操作） | 控制面 | 无 | 无（后续可优先 `bap_id`） |
| 4 | 分类（SDK `ProtocolClassifier`） | `rawTx` 输出 | 422 | **新增** |
| 5 | 按分类解码与验签（BAP → `IdentityProtocolVerifier`；内容 → `PostProtocol`；头像 → `AvatarProtocol`） | 输出脚本 | 422（现有错误码） | 无 |
| 6 | 通用校验：OP_RETURN 数 = 验签记录数、对应输出金额为 0、未验签标记 `unverified` | 交易 | 422 | 无 |
| 7 | 写控制面回执（含 `projectionStatus=PENDING`）；BAP/头像且签名有效、主网已接受时写 `chain_events` | 回执/事件 | 503 | **新增字段** |
| 8 | 按分类写数据面（`SyncRouter` → sink） | 数据面 | 503，回执记 `PENDING` | **新增** |
| 9 | 回执 `projectionStatus` 更新为 `APPLIED`/`SKIPPED`；返回公开投影 | 回执 | — | **新增（内部）** |

- 第 7 步先于第 8 步：回执是幂等闸门，数据面失败可由重放收敛（§10.2）。
- `projectionStatus` 必须加入 `IdentityOperationView.INTERNAL_FIELDS`（`identity/port/model/IdentityOperationView.java:16-17`），否则 sync 与 `/identity-operations` 响应会多字段（P0，见 §12.1）。

### 8.2 BAP 分支

对应领域设计 §3.1 的 `ConsumeVerifiedEvidence` 落点；`VerifyKeyRotation` 的旧/新路径与链序校验本期未实现，见 OQ-S-11。

1. 输入 `VerifiedTransaction`（`kind` 为 `identity-init`/`create`/`profile-update`）与逐输出 `VerifiedOutput`。
2. 按 `vout` 升序为每个输出构造 `BapDto`：`identityKey=bapId`、`txId`、`type`（`ID`=1、`ALIAS`=3）、`hash=bapId`、`sequence`（ID：新地址；ALIAS：原始 JSON）、`signatureAddress=signer`、`isRoot`（`rootAddress != null` ? 1 : 0）、`isDestroy=0`、`eventTime=回执 createdAt 毫秒`、`block=null`。ALIAS 的 `sequence` 必须是原始 JSON；`IdentityProfile` 反序列化结果不能替代，需由 `VerifiedOutput` 保留原文或 sink 从 `lockingScript` 重解析。
3. 组件对每个输出执行**一次 pipeline upsert**（filter `_id=identityKey`，`upsert=true`），一次写入完成合并：
   - `identityKey`/`isDestroy`/`eventTime`/`block` 用 `$ifNull` 补默认值（pipeline update 不支持 `$setOnInsert`）；
   - 根 ID 的 `rootAddress`/`txId` 仅在缺失时写入；
   - `signers` 按 `address` 去重、其余 `isCurrent=0`、本次为 `1`；
   - ALIAS 的 `identity`/`identityTxId` 仅在 `identityEventTime` 不晚于本次观测时更新，并写 `identityEventTime`；旧 ALIAS 后到不覆盖新资料。
4. 轮换先于根 ID 到达时，第 3 步的 `$ifNull` 仍补齐 `identityKey`/`isDestroy`/`eventTime`；根到达后只补 `rootAddress`/`txId`，不覆盖已有 `signers`。每一步都幂等，不需要事务。
5. `sequence` 为 `"0"` 或不是合法地址时，视为销毁候选：不写 `signer`、不更新 `currentAddress`，回执记录 `destruction-candidate`；本期不产生 `DESTROYED`（核心认知 §9.2.6）。
6. 失败：异常向上抛 → 回执 `PENDING` → 503；重放重新执行同一组写。
7. 不写 `bap_attest`/`bap_record`；`ATTEST`/`DATA`/`REVOKE` 不进入本期 sync。

### 8.3 内容分支

1. `PostProtocol.decode` 解析正文、`contentDigest`、`byteLength`、`title`、`summary`、`rootTxid`、`previousTxid`，并验 AIP 签名（现有逻辑）。
2. 归属：`IdentityAttributionPort.resolve(signer)` 用本地 ID 历史（`bap_id.signers` + 回执证据）解析，输出四值；live 与 simulated 都要求产出作者，只有 `ATTRIBUTED` 才写 `bsocial`、才展示作者；`UNATTRIBUTED`/`UNKNOWN`/`CONFLICT` 保留回执并 202。`expectedBap` 不一致 → 422 `IDENTITY_MISMATCH`（现有）。OQ-S-11 关闭前不得宣称 live 作者可用。
3. 归属成立（`authorBapId != null`）：构造 `ContentWrite`，写 `bsocial`（§7.4）；`rootTxid` 为根帖自身 `txid`。
4. 归属不成立：不写 `bsocial`，`projectionStatus=SKIPPED`；记录仍保留在本地回执，读侧从回执回退返回 `202`（作者为 null），不变成 404。`SKIPPED` 不自动重试；补到 ID 记录后按同一 `operationId` 重放，后续可由事件触发重扫（§10.5）。
5. 修订关系（两种归属结果都执行）：以 `rootTxid` 从 `bsocial` 取已归属文档，并合并本地回执中的未归属同 root 文档，跑 `ContentRelations.resolve`；未归属记录参与图计算，但不作为作者展示。把 `revision` 写回回执；`invalid`/`incomplete`/`unverified` 时回执状态回退为 `sync-pending`。
6. 写前校验 `validateReferences` 的数据来源同样改为 `bsocial` + 本次解析结果；不读旧集合、不做全量重建。
7. 读取不触发写：删除 `ContentApi.rebuild()` 的写回行为，读路径只读 `bsocial`/证据。

### 8.4 头像分支

1. `verifyAvatar` 解析并校验图片（现有：PNG/JPEG/WebP、≤5 MiB、尺寸限制、AIP 验签、当前地址一致）。
2. 落盘门禁：`simulated` 或 `networkAccepted=true`；否则不写文件/元数据（`SKIPPED`），回执状态不变。
3. 写文件：`${ASSET_DIR}/${mode}/${txid}`，`CREATE_NEW`；已存在则校验 SHA-256；配额超限 → 429。
4. 写元数据：`bsocial` upsert，`asset` 子文档含 `assetId`/`contentType`/`contentHash`/`byteLength`/`storageKey`/`publicUrl`/`uri`/`ownerBapId`；`identityKey=bapId`。
5. 任一步失败 → `PENDING` → 503；重放幂等（文件 `CREATE_NEW` + 哈希校验，文档 upsert）。

### 8.5 读侧适配

**`/identities/{bapId}`**

| 场景 | 数据源 | 输出 |
| --- | --- | --- |
| `simulated` | `bap_id` | `scope`、`kind`（`stored`/`incomplete`/`empty`）、`bapId`、`profile`、`currentAddress`、`idTxid`、`profileTxid`、`signatureStatus`、`networkAccepted=null`、`missingFields`、`indexCoverage`；顺序同 `IdentityDtos.SimulatedIdentity` |
| `live` | `bap_id` → `identity_projection`（存量只读） | 命中：`bapId`、`profile`、`currentAddress`、`idTxid`、`profileTxid`、`missingFields`、`signatureStatus`、`scope`；未命中：`kind=unknown`、`indexCoverage`（`status=unknown`、`provider=null`、`observedAt=null`、`lastResponse=null`）、`scope=mainnet`、`currentAddress=null`；顺序同 `IdentityDtos.UnknownIdentity` |

- `profile` ← `identity` 经公共工厂 `IdentityProfile.fromAliasSchema`；`currentAddress` ← `signers[]` 中 `isCurrent=1` 的 `address`；`idTxid` ← `txId`；`profileTxid` ← `identityTxId`；`missingFields` ← 资料必填派生；`signatureStatus` ← 有当前地址为 `valid`，否则 `unverified`。
- 读不调用上游；本地未命中返回 `unknown`，不判断链上是否存在（核心认知 §9.2.2）。
- `PUBLISHED` 需要本地回执中的链上证据；只有 `bap_id` 文档不等于已发布，读适配需组合回执的 `networkAccepted`/`observation`，见 OQ-S-14。

**`/contents*` 与 `/assets/{id}`**

| 响应字段 | 来源 | 说明 |
| --- | --- | --- |
| `txid`/`vout` | `_id`/`0` | 内容固定首输出 |
| `markdown` | `bList[0].content` | 列表项移除（现有） |
| `contentDigest`/`byteLength` | 同名字段 | — |
| `mediaType`/`encoding` | `bList[0].contentType`/`encoding` | — |
| `signer` | `aipList[0].signatureAddress` | — |
| `title`/`summary` | 同名字段 | — |
| `rootTxid`/`previousTxid`/`revision` | 同名字段 + `ContentRelations` | 修订现场计算 |
| `authorBapId`/`identityEvidenceStatus`/`identityTxids` | 读时归属（`IdentityAttributionPort`） | live 与 simulated 都要求作者非空才展示；未归属不显示作者，记录从本地回执回退返回 `202` |
| `firstObservedAt` | `eventTime` 毫秒 → ISO-8601 UTC | 游标键不变；带小数秒的 ISO 由契约脚本归一化 |
| `network`/`scope` | 同名字段 | — |
| `proof` | 读时由回执 `networkAccepted`/`observation` 组合 | `simulated` 下为 `null`（现逻辑） |
| `authorDisplay` | `bap_id.identity` + 观测时点 | `source=current-profile` |
| `parserVersion` | 常量 `2` | 不落库；与现实现一致 |
| `/assets/{id}` | `bsocial.asset` + 文件 | 三个响应头不变 |

### 8.6 失败、重放与补偿

| 场景 | 处理 | 保留材料 |
| --- | --- | --- |
| 分类/验签失败 | 422，不写数据面，回执不推进（现有） | 无 |
| 控制面写失败 | 503，不写数据面 | 请求 |
| 数据面写失败 | 503；回执 `PENDING`；重放按同一路由重写 | 回执、`rawTx` |
| 重放命中回执 | 重算分类与验签；`PENDING`/`SKIPPED` 时重试 sink；`APPLIED` 可跳过或幂等重写 | 回执 |
| 部分输出失败（BAP 多输出） | 整笔回执 `PENDING`；重放从第一个输出重写（幂等） | 回执 |

### 8.7 发布与回滚

- 只有一套本地存储：写 `bap_id`/`bsocial`，读同一套；没有 `ownword`/`dual`/`shadow`/`component` 模式，也没有 `OWNWORD_STORAGE_MODE`/`OWNWORD_STORAGE_READ`。
- 发布前：新建/清空本地库，执行索引初始化；不导入旧集合。
- 回滚：只回代码，不回数据；`bap_id`/`bsocial` 保留。旧版本读旧集合，无法直接回滚，只能前滚修复（forward-fix）。
- 失败：sink 失败记 `PENDING`，重放收敛；不回写旧集合。

## 9. 接口设计

### 9.1 API 全景

契约文件为代码注解生成的 [OpenAPI](../../contracts/openapi/ownword-generated-v0.4.0-20261126-1800.yaml)，本文不新增契约文件。

| 调用端/tag | 所属模块 | 功能点 | Method | Path | 请求 VO | 响应 VO | 副作用 | 幂等 | 兼容说明 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| ownword-web | identity | `F-ID-05` 公共身份 | GET | `/api/v1/identities/{bapId}` | 路径参数 | `IdentityDtos` 身份视图 | 无写库；不访问上游 | 是 | 数据源改为 `bap_id`；本地未命中返回 `unknown`，不再触发上游 502 |
| ownword-web | identity | 操作回执（兼容） | GET | `/api/v1/identity-operations/{id}` | 路径参数 | `OperationResponse` | 无 | 是 | `projectionStatus` 不出现在响应 |
| ownword-web | identity | 操作白名单 | GET | `/api/v1/operations/{id}` | 路径参数 | `OperationResponse` | 无 | 是 | 不变 |
| ownword-web | identity | 资产读取 | GET | `/api/v1/assets/{id}` | 路径参数 | `byte[]` + 3 响应头 | 缺文件按回执回填 | 是 | 元数据改读 `bsocial.asset`，响应不变 |
| ownword-web | transaction | 交易证据 | GET | `/api/v1/transactions/{txid}` | 路径参数 | `OperationResponse`/`TransactionResponse` | 无 | 是 | 本地命中不变；live 未命中不再查链，返回 404（OQ-S-14） |
| wallet | transaction | 同步写 | POST | `/api/v1/transactions/sync` | `TransactionSyncRequest` + `Idempotency-Key` | 回执公开投影 | 回执、`chain_events`、数据面、文件 | `operationId`+`txid` | 响应不变；内部新增 `projectionStatus` |
| ownword-web | content | 内容读取 | GET | `/api/v1/contents/{txid}` | 路径参数 | 内容视图 | 无（删除读时重建与 live 回读） | 是 | 数据源改为 `bsocial` + 本地回执回退；未归属仍 202，本地未命中 404 |
| ownword-web | content | 内容列表 | GET | `/api/v1/contents` | `authorBapId`、`limit`、`cursor` | 内容分页视图 | 无 | 是 | 数据源改为 `bsocial`，游标不变 |
| ownword-web | content | 修订列表 | GET | `/api/v1/contents/{txid}/versions` | 路径变量、`limit`、`cursor` | 修订分页视图 | 无 | 是 | 数据源改为 `bsocial`，404/分页不变 |
| ops | common | 健康检查 | GET | `/health` | 无 | 健康视图 | 无 | 是 | 不变 |

### 9.2 组件调用契约

| 调用 | 输入 | 输出/异常 | 事务 | 说明 |
| --- | --- | --- | --- | --- |
| `BapDtoHandler.handle(BapDto)` | 单个 BAP 输出（§8.2） | `boolean`（恒 `false`）；失败抛异常 | 无（Mongo 单文档） | 一个输出一次调用；返回不表示成功 |
| `MongoBsocialService.saveOrUpdateBsocialTx(BsocialDto)` | 内容/头像字段（§7.4） | `true`；失败抛异常 | 无（单文档 upsert） | 本期实现的唯一 bsocial 写入口 |
| `BapIdRepository.findById` / MongoTemplate 读 | `bapId` | `BapId`/`Document` | — | 只读，不回写 |

### 9.3 契约不变性检查

- 响应信封 `{data, meta}` / `{error, meta}` 与字段顺序不变；`meta` 的 `source`/`observedAt` 语义不变。
- `projectionStatus`、`storageMode` 等内部字段不得进入响应；新增内部字段必须加入 `IdentityOperationView.INTERNAL_FIELDS`，且不得进入 `OperationView.WHITELIST`。
- 错误码集合不变；不新增 4xx/5xx 语义。
- 读本地化的差异需单独登记：live 未命中 `unknown`/404、上游 502 退场、`identity-upstream-unknown` 快照重定基线（OQ-S-14）。
- 契约快照：按新集合重采的 simulated 19 / live 17/18 基线归一化后逐字节一致（§13.4）；读本地化与 live 作者差异按 OQ-S-14 登记。

## 10. 数据一致性、幂等与事务

### 10.1 唯一键与幂等矩阵

| 键 | 集合 | 约束/机制 | 重复写入结果 |
| --- | --- | --- | --- |
| `identityKey` | `bap_id._id` | 主键 | 幂等：`$setOnInsert` + 缺失补齐 |
| `signers.address` | `bap_id.signers[]` | 普通索引 + pipeline 去重 | 幂等：同 address 替换；跨身份复用由归属判定输出 `CONFLICT` |
| `rootAddress` | `bap_id.rootAddress` | 索引（非唯一） | 反查当前身份 |
| `txid` | `bsocial._id` | 主键 | 幂等：字段级 `$set` |
| `assetId` | `bsocial.asset.assetId` | 唯一部分索引 | 幂等：同 `txid` 同一文档 |
| `operationId` | 回执 | 唯一索引 | 冲突：409 或重放 |
| `txid` | 回执 | 唯一索引 | 冲突：409 或重放 |
| `storageKey` | 文件系统 | `CREATE_NEW` + SHA-256 校验 | 幂等：已存在不重写 |

### 10.2 写入顺序与可见性

1. 校验与幂等查询（无写）。
2. 验签与分类（无写）。
3. 写控制面回执（`projectionStatus=PENDING`）——幂等闸门。
4. 写 `chain_events`（现有门禁）。
5. 写数据面（字段级 upsert / 文件）。
6. 回执更新为 `APPLIED`/`SKIPPED`。
7. 返回响应。

- 数据面可见性：写完成后读侧才可见；`PENDING` 期间读侧按旧行为（`sync-pending`/202 或证据回退），不返回半成品。
- 回执先写保证：数据面失败可从回执重放；不存在“数据面已写、回执丢失”的路径（回执在前）。

### 10.3 事务与锁

- **不使用跨文档事务**：Mongo 单节点无事务；回执与数据面不原子，靠“回执先行 + 幂等重放”收敛（领域设计 §7.2 的同口径）。
- **不使用分布式锁**：并发由唯一索引与单文档原子更新兜底。
- 单文档内部原子性：`bap_id` 的 signer 更新用一次 pipeline update 完成“去重 + 当前标记”，避免“先清零再 push”的中间态。
- 文件与文档不原子：文件先写、文档后写；文档失败时重放会因文件已存在而校验哈希后继续（幂等）。

### 10.4 并发场景

| 场景 | 结果 |
| --- | --- |
| 同一 `operationId` 并发 sync | 一个插入回执，另一个走重放；集合计数不增（现有唯一索引） |
| 同一 `txid` 不同 `operationId` | 回执 `txid` 唯一；`rawTx`/`bapId` 一致则重放，否则 409 `OPERATION_CONFLICT` |
| 同一交易重放并行 | 数据面 upsert 收敛；文件 `CREATE_NEW` 后校验哈希 |
| 轮换先于根 ID 到达 | signer pipeline upsert 建文档；根到达后补 `rootAddress`；`identity` 不丢 |
| ALIAS 先于根 ID 到达 | ALIAS upsert 建文档；根到达后补根字段；不互相覆盖 |
| 多 ID 输出并发 | signer pipeline 各自去重；`isCurrent` 以最后应用为准；乱序时当前地址可能短暂偏差，重放后收敛（已知限制，§12.3） |

### 10.5 重试与补偿

- HTTP 层：5xx 可重试，客户端沿用同一 `operationId`；服务端不造新交易、不换号。
- 回放任务：按回执 `projectionStatus=PENDING` 或时间窗口重跑 sink；`APPLIED` 可跳过。
- 补偿不删除已写数据；冲突保留双方证据，按 §10.4 收敛。
- `SKIPPED` 记录需要显式重扫：补到对应 ID/接受证据后，按 `operationId` 或 `bapId` 重新执行 sink；本期先由回填 CLI 承担，事件触发见 OQ-S-11 关闭后补。

### 10.6 单一数据源

- `bap_id`/`bsocial` 是唯一数据源；不存在旧集合双写、影子读或一致性对账。
- 契约快照按新集合重新采集；归一化按 `tools/capture-contract.sh` 的规则执行：`requestId` 固定、`respondedAt` 固定、带小数秒的 ISO 时刻统一归一；其余字段逐字节一致。

## 11. 决策记录

| 编号 | 决策 | 理由 | 备选/代价 |
| --- | --- | --- | --- |
| D1 | 采用 V2 复用组件 Handler/Service | 写入语义集中，避免 OwnWord 再写一套 upsert；用户 2026-11-27 选择 | V1：0 新依赖，但重复实现幂等与映射；V2 需处理依赖（C9） |
| D2 | 最小解耦：删未使用 ES 注入、`@Transactional` 移回 MySQL Handler、POM 排除 SQL/ES | 未使用的中间件不应参与启动；不拆模块、不改组件语义 | 全量依赖并配置 MySQL/ES：多两套中间件与凭据 |
| D3 | 所有数据面写入用字段级 upsert，禁止整文档 replace | 多写入方与重放不能互相擦字段；单文档原子 | replace 简单但会丢 `signers`/`identity`/其他写入方字段 |
| D4 | 数据面只写归属成立的记录 | 核心认知 §6.6、不变量 20；`identityKey` 非空 | 写未归属数据需改模型并新增归属状态字段，超出本期 |
| D5 | `proof` 不落库，读时由回执组合 | 观测会变化，复制产生第二份易过期证据 | 落 `proof` 子文档：列表读更省一次查询，但需持续同步观测 |
| D6 | 单库单模式，`scope` 只作证据 | 用户 2026-11-30：旧集合不存在，无迁移/双模式 | 多模式需另立主键与迁移方案 |
| D7 | 不加 `{network, scope, txId}` 唯一索引 | `_id = txId` 已唯一，重复约束无收益 | 照抄早期方案：多一个永不触发的索引 |
| D8 | 读查询由 OwnWord persist 执行，写入走组件 | 游标分页、修订过滤、作者展示是产品语义，不塞进共享模块 | 组件加游标查询：共享模块承担 OwnWord 契约 |
| D9 | `projectionStatus` 作为内部字段，不进响应 | HTTP 契约冻结 | 进响应：破坏 19/18 快照 |
| D10 | 读只查本地，不查 live；live 只作支撑域 | 用户 2026-11-27：数据统一从本地来 | live 未命中响应与上游 502 退役，需重定契约基线（OQ-S-14） |
| D11 | live 端口与 ACL 独立到 `chainquery` | 支撑域边界；ACL 不承担验签 | 需要端口迁移与回归（§4.8） |
| D12 | 旧业务集合视为不存在：不迁移、不双写、不灰度、不做数据回滚 | 用户 2026-11-30 | 上线从空集合开始；回滚只回代码 |

## 12. 影响面

### 12.1 阻塞性 P0（动工前必须闭环）

| 编号 | 风险 | 触发条件 | 处理 |
| --- | --- | --- | --- |
| P0-1 | V2 依赖/启动失败 | 直接引入组件，DataSource/ES 自动配置生效，或 ES bean 缺失 | 按 §4.7 装配 + 最小解耦；启动测试与 `dependency:tree` 断言 |
| P0-2 | `bap_id` 被擦除 | 根 ID 使用整文档 `save`，或重放 `saveSigner` | 按 §8.2 单次 pipeline upsert；先补测试再切换 |
| P0-3 | 契约被 `projectionStatus` 破坏 | 未加入 `INTERNAL_FIELDS` | 加入排除集合，快照回归 |
| P0-4 | 读路径误调 live | 新读适配复用上游/链上 adapter，或用回退结果补齐本地 | 读适配只依赖本地端口；E2E 断言本地未命中时不发外部请求 |
| P0-5 | 写权冲突 | 旧索引链与 OwnWord 同库写同一集合 | 字段级 upsert + 写权确认（OQ-S-04） |
| P0-6 | 组件共享模型回归 | `BsocialBase`/`BapId` 字段与写入语义变化 | 组件模块 `clean test` + 旧消费者回归 + 发布顺序 |
| P0-7 | sync 写入口无鉴权 | 任意来源可 POST sync 写本地身份/内容 | 部署级网关白名单或鉴权；限制来源（OQ-S-13） |
| P0-8 | live 内容无作者 | 归属能力未实现（OQ-S-11） | 关闭 OQ-S-11 前 live 内容不上线作者展示，或只保留 202 |

### 12.2 其他影响面

- **调用方**：钱包、前端、Ops 的 HTTP 行为不变；sync 响应字段与顺序不变。
- **契约**：生成态 OpenAPI 不变；快照按新集合重新采集一次。
- **发布**：`parent → base → bsv-sdk → sdk → component → ownword`；`component-bap`/`bsocial` 版本升级需协调其他消费者。
- **运维**：模拟/主网分库；`OWNWORD_ASSET_DIR`/`OWNWORD_ASSET_BASE_URL`；nginx 文件服务与域名；配额。
- **性能**：sync P95 与内容列表 P95 不超过基线 120%；读路径不再全量重建，预期改善。
- **数据**：不迁移旧数据；上线后从空集合开始积累。
- **回滚**：只回代码，不回数据；新集合保留（§8.7）。

### 12.3 已知限制

- `isCurrent` 在乱序到达时可能短暂指向错误的当前地址；重放后收敛（§10.4）。
- `firstObservedAt` 精度从纳秒降为毫秒（游标边界可能多/漏一条，客户端重翻页即可）。
- 本地未命中返回 `unknown`/404，不判断链上是否存在；需要链上结论时由支撑域单独返回，不混入读接口。

## 13. 验收标准

验证层编号按本节定义：L1 解析器、L2 存储集成、L3 HTTP E2E、L4 契约回归、L5 迁移/灰度、L6 文件/域名。

### 13.1 需求覆盖矩阵

| 需求权威 | 设计要求 | 验收方式 |
| --- | --- | --- |
| [§3 目标 10](../核心认知-共有.md#3-目标)、[§4 不变量 20/21](../核心认知-共有.md#4-全局不变量)、[§6.6](核心认知-Identity.md#66-全部链上业务数据的身份归属) | 只写归属成立的数据；未归属不显示作者 | 领域验收映射 A19/A20/A21/A25；L2/L3 |
| [§5.5](../核心认知-共有.md#55-链上协议与互通性)、不变量 22 | 分类只用公开协议字段；SDK 解析 | L1 向量；L4 契约 |
| [§6.4](核心认知-Identity.md#64-全部链上交易的身份归属)、[§11 验收 16](核心认知-Identity.md#11-可验证验收) | 验签与记录逐输出，不因存储改写 | 现有 `IdentityProtocolVerifierTest`/`PostProtocolTest` |
| `F-ID-02`/`F-ID-03`（[§6.1](核心认知-Identity.md#61-mvp)） | 发布/资料同步写 `bap_id` | 领域验收映射 A27（投影幂等）、A32（资料映射）；L3 |
| `F-S-01`~`F-S-12`（本设计功能清单） | 分类、sink、读适配、契约重采、ACL | §13.3 分层表；无独立 BDD 场景 |
| `F-API-06/07/08`（内容读） | `/contents*` 契约与判定不变 | L4 快照；L3 用例 6/7 |
| [§9.2.5](核心认知-Identity.md#925-身份可用性)、[§9.2.6](核心认知-Identity.md#926-身份销毁) | 不在本期；存储层不引入门禁字段 | 设计评审确认 |
| [§10.8](../核心认知-共有.md#108-生产集成与测试事实) | 控制面证据保留、模拟隔离 | L3/L5 |

### 13.2 既有验收场景

验收文档：[identity.feature](../../contracts/acceptance/identity.feature)（38 场景，版本 v0.4.0）与 [supporting.feature](../../contracts/acceptance/supporting.feature)。两份文件当前都是 `@draft` 设计断言，未作为可执行测试运行；下表只做映射：

| 场景 | 本文对应 |
| --- | --- |
| `Re-synchronizing identical operation and transaction is idempotent` | §8.1、§10.1 |
| `Reusing an operation ID with a different transaction is rejected` | §10.4 |
| `Every projected on-chain record has one verified identity attribution` | §8.3、§7.4 |
| `Missing or mismatched signature cannot produce an author` | §8.3 |
| `Address, owner or self-declared identity cannot replace attribution` | §8.3 |
| `Explicit identityKey attribute agrees with the signature` / `conflicts with the signature` | §8.3 |
| `Signature-only identity attribute is allowed where the protocol defines no field` | §8.3 |
| `Simulated evidence is isolated from live chain conclusions` | §7.8、§8.7 |
| `A successful mock broadcast is not a verified mainnet publication` | §7.8、§8.4 |
| `Final raw transaction is extracted from returned Atomic BEEF or fetched by txid` | §8.1（`rawTx` 契约） |
| `A multi-transaction flow has separate synchronization operation identifiers` | §10.1、§10.4 |

### 13.3 场景缺口与验证方法

以下行为没有既有 BDD 场景，由实现测试覆盖；不另建第二份验收文档。

| 行为 | 验证层 | 断言 |
| --- | --- | --- |
| 交易级分流（BAP/内容/头像/非法） | L1 + L2 | 分类结果与 sink 选择；非法不写 |
| `bap_id` 多输出与重放 | L2 | 重放计数不增、`signers` 不丢、`identity` 不被擦 |
| 内容写入字段 | L2 | `content/contentDigest/byteLength/title/summary/rootTxid/previousTxid/network/scope` |
| 头像文件与 `publicUrl` | L2 + L6 | 文件存在/644/SHA-256/`storageKey`/URL 可达 |
| 读适配字段与顺序 | L4 | 按新集合重采的 simulated 19 / live 17/18 基线归一化逐字节一致 |
| live 作者 | L2/L3 | `ATTRIBUTED` 记录 `authorBapId` 非空；`UNATTRIBUTED`/`CONFLICT` 不显示作者且 202 |
| 本地未命中不发外部请求 | L3 | 断言零出站调用；返回 `unknown`/404 |
| 未归属内容 202 回退 | L3 | 作者 null、正文可读、状态 202 |
| ALIAS/轮换乱序 | L2 | 旧 ALIAS 不覆盖新资料；轮换先到仍补 `identityKey` |

### 13.4 通过判据

1. 契约：按新集合重采的 simulated 19 / live 17/18 基线归一化后逐字节一致；`identity-upstream-unknown` 依赖 `api.1sat.app` 可达性（基线已登记 502 例外）。读本地化与 live 作者会改变 live 响应，两项按 OQ-S-14 重定基线后再纳入判据。
2. 测试：`metanet4j-ownword` `clean test` 全绿，执行数不少于现有 117；`ArchitectureRulesTest` 通过；新增路由/sink/映射/回填测试。
3. 组件：`component-bap`/`component-bsocial`/`store-mongo` `clean test` 全绿，旧消费者回归通过。
4. 启动：仅 Mongo 可用时启动成功；`dependency:tree` 无 MySQL/ES artifact。
5. 对账：新集合写入计数与回执一致；抽样响应与回执证据一致。
6. 性能：sync P95、内容列表 P95 ≤ 基线 120%。
7. 回滚：完成一次 `component → ownword` 演练，记录切读前后计数与抽样 diff，断言回滚后无新增 404；RPO 见 OQ-S-15。
8. 证据：命令、日志、请求/响应、集合 dump、文件 hash、契约 diff 落 `evidence/`。

## 14. 待确认

| 编号 | 事项 | 状态 | 拥有方 | 关闭证据 | 未关闭影响 |
| --- | --- | --- | --- | --- | --- |
| `OQ-S-01` | V2 依赖排除清单（`store-sql`/`store-search` 是否可完全排除，`tx-convertor` 是否保留） | 已关闭（待构建验证） | 后端/构建负责人 | C9 已定方案；`dependency:tree` + 启动记录验证两条依赖路径 | — |
| `OQ-S-02` | `bap_record` 是否纳入本期；若要写，主键需改为 `(txId, type)` 或 `txId+vout` | 待确认 | 用户 | 模型变更与回归结论 | 本期不写，交易级记录由回执承担 |
| `OQ-S-03` | `identity_projection` 的外部写入方是否退场 | 已关闭 | 用户 2026-11-30 | 旧集合视为不存在，不读不写 | — |
| `OQ-S-04` | `bap_id`/`bsocial` 写权归属：旧索引链是否同库写 | 已关闭 | 用户 2026-11-30 | 只有 OwnWord 写本地库；无旧索引链 | — |
| `OQ-S-05` | 模拟/主网隔离采用独立数据库还是同集合 `scope` | 已关闭 | 用户 2026-11-30 | 单库单模式，无迁移与双模式 | — |
| `OQ-S-06` | live 内容归属（核心认知 §12.11）关闭前，`bsocial` 只有 simulated 数据是否接受 | 已关闭 | 用户 2026-11-27 | 读不查 live；未归属记录留在本地回执并 202，不写 `bsocial`；归属质量见 OQ-S-11 | — |
| `OQ-S-07` | 头像归属 `bsocial` 还是 `bap` | 待确认 | 用户 | 评审结论 | 本设计按 `bsocial`；改 `bap` 需换 sink 与模型 |
| `OQ-S-08` | 公网域名、DNS、TLS、正式反代/CDN | 已关闭（延后） | 用户 2026-11-27 | 本期只做本地访问；正式域名/TLS 不在本期 | — |
| `OQ-S-09` | 回填范围、双写观察时长 | 已关闭 | 用户 2026-11-30 | 不回填旧数据，不双写 | — |
| `OQ-S-10` | `parserVersion` 固定为 `2` 的升级策略（何时允许变） | 待确认 | 后端/契约负责人 | 解析器版本与快照策略 | 解析器升级可能改契约 |
| `OQ-S-11` | 归属四值（`ATTRIBUTED`/`UNATTRIBUTED`/`UNKNOWN`/`CONFLICT`）与签名时路径、轮换校验未实现；当前只按本地 ID 记录解析 | 待确认（阻塞 live 内容） | Identity 验证器 | 各协议真实向量、轮换/歧义 fixtures；关闭后重定 live 快照 | live 内容必须有作者，关闭前不能上线作者展示 |
| `OQ-S-12` | `signers.isCurrent` 与回执 `currentAddress` 没有一致性断言，乱序到达可能指向旧地址 | 待确认 | 后端 | 倒序/并发应用用例 + 对账断言 | 主页当前地址、头像与内容校验可能 422 |
| `OQ-S-13` | sync 写入口的鉴权/来源限制 | 待确认 | 用户/运维 | 网关白名单或鉴权方案 | 任意来源可写本地身份与内容 |
| `OQ-S-14` | 读本地化后的契约重定基线（live 未命中 `unknown`/404、上游 502 退役） | 待确认 | 用户/契约负责人 | 重新采集的 live 快照与差异清单 | 与“契约不变”冲突，不能直接宣称不变 |
| `OQ-S-15` | 切读回滚 RPO：`component` 期间旧集合停写，回滚只能回到切读时刻 | 已关闭（D12） | 用户 2026-11-30 | 无旧集合、无双写、无数据回滚；回滚只回代码 | — |
| `OQ-S-16` | BAP 0.3.0 前后 `rootAddress` 派生公式不同（identity-0 vs 裸地址） | 已关闭（延后） | BAP 验证器/Indexer | 不迁移历史数据；接历史链上数据时再开 | — |

## 15. 实施阶段与门槛

| 阶段 | 内容 | 退出条件 |
| --- | --- | --- |
| P0 口径 | 裁决 OQ-S-02/07；执行 OQ-S-01 的依赖排除验证；冻结映射与索引；采集基线 | 决策记录、映射表、基线证据 |
| P1a 解析器 | SDK `protocol/*`（cell、分类、BAP/B/MAP/AIP、内容/头像字段） | L1 向量通过；OwnWord 未接入前不改变行为 |
| P1b 组件补齐 | BAP 幂等/并发/去 ES 注入/事务归属；bsocial Mongo 写入与模型扩展；索引 | 组件 `clean test`；重放/乱序用例通过 |
| P1c live 支撑域 | 端口与 ACL 迁到 `chainquery`、验签移出适配器、补覆盖与错误语义、按实现设计切 1sat | 编译通过；live 17/18 基线不变；ACL 单测通过；M4 另见 §4.8 |
| P2 OwnWord 改造 | sink、router、读适配、`projectionStatus` | 单测/契约测试；本地库启动 |
| P3 契约与验收 | 按新集合重采 simulated 19 / live 17/18 基线；E2E | 差异已登记；证据入 `evidence/` |
| P4 收口 | 删除旧集合读写、索引与回退分支；文档 | 代码无旧集合引用；交付报告 |

阶段顺序固定；工作量按团队排期，不在本文维护。

## 16. 不在本文范围

- 代码实现、分支/worktree 创建、提交与部署。
- 可用性/销毁/ATTEST/Relationship/Binding 等新业务能力。
- HTTP 路径、字段、错误码变更；OpenAPI 手写。
- SDK `protocol` 包内部实现与测试细节（前置项，另文设计）。
- 第三方数据全量索引、后台管理、前端与原型。
- 生产 Mongo/ES/MySQL 拓扑与容量规划。
