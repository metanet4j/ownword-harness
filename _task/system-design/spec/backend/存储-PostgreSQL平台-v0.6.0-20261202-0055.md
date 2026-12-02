# 实现设计：平台 PostgreSQL 存储（v0.6.0，一套表）

> 状态：已按用户 2026-12-01 裁决实施完成（2026-12-02 文档收口）；设计待人工复核。
> 日期：2026-12-02 00:55。
> 范围：`metanet4j-component` 聚合内平台的默认持久化（PostgreSQL 18.7，一个库 `bap_user`、8 张表），以及 ownword 数据面在这套表上的落位。
> 依据：[实现设计-Identity-单一模式与简化存储-v0.1.0](../domain/identity/实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md)（Identity 行为语义与字段规则）；可执行 DDL：[DDL-平台PostgreSQL-v0.6.0-20261201-2100.sql](../../../backend-worktree/ownword-identity-refactor/doc/DDL-平台PostgreSQL-v0.6.0-20261201-2100.sql)。
> 不重复：单一 live、txid 幂等、作者归属、current 地址、proof 不落库等行为条款只在 v0.1.0 定义，本文只写存储实现与运维。

## 1. 目的与范围

把平台默认持久化从 MySQL + Mongo 切到 PostgreSQL 18.7，并让 ownword 的数据面复用平台同一套表，消除第二套库与第二套字段语义。

| 项 | 内容 |
| --- | --- |
| 在范围内 | `metanet4j-store-sql`（驱动、实体、仓储、SQL）、`component-bap`/`component-bsocial` 的 PG 服务、`component-test` 数据源、`mybatispuls-generator` 连接、`metanet4j-ownword` 适配器与配置、`infra-postgres`、E2E 落库核对 |
| 不在范围 | `bitcoinj-sv/legacy` 的 `MySQLFullPrunedBlockStore`；生产 ETL；Mongo 实现删除（保留可选）；ownword 的 `org.bson.Document` 内存 DTO 解耦（可选后续项） |
| 交付物 | 本设计、平台 DDL、PostgreSQL 默认实现与测试、E2E 证据 |

SQL 归属：所有 SQL、MyBatis Mapper 与表结构只在 `metanet4j-store-sql`；`component-bap`/`component-bsocial` 与 `metanet4j-ownword` 只调用 store 的窄接口，业务层不直接使用 Mapper/Repository。唯一例外是 ownword `common/health/*Adapter.java` 用 JDBC 连接校验，不发 SQL。

## 2. 决策

| 决策 | 结果 | 依据 |
| --- | --- | --- |
| 范围 | 全平台默认库，不只 ownword | 统一默认持久化，避免双栈维护 |
| 版本 | PostgreSQL 18.7 | 当前 minor，2025-09-25 首发，支持到 2030 |
| 方言 | 只保留 PostgreSQL，移除 MySQL 驱动、方言与 MySQL 专用测试 | 用户裁决 |
| 库/表 | 一个库 `bap_user`、一套表；ownword 复用 `bap_id`、`bap_signer`、`bsocial_tx_record` | 一套表同时承载平台与 ownword 数据 |
| 迁移 | 不迁移数据；空库直接建表 | 项目未上线、无历史数据 |
| DDL 执行 | 手工执行 DDL，不引入 Flyway，应用不自动建表/改表 | 用户裁决；DDL 作为交付物 |
| 默认实现 | PostgreSQL 为默认（`@Primary`）；Mongo 实现保留可选，不再默认 | 兼容回退与按需测试 |
| SQL 归属 | SQL 与表结构只在 `metanet4j-store-sql`；业务层只调 store 窄接口 | 用户 2026-12-02 要求“SQL 统一在 store 层收敛，不要扩散”（提交 `8e5f1bb`） |
| ownword 依赖 | 移除 `metanet4j-store-mongo` 与 `mongodb-driver`，只保留 `org.mongodb:bson` 作内存 DTO | 不直连 Mongo，也就没有第二数据源 |

## 3. 库与表布局

### 3.1 实例与库

| 项 | 值 |
| --- | --- |
| 实例 | 共享 `infra/docker-compose.yml` 的 `postgres` 服务，容器 `infra-postgres`；镜像 `postgres:18.7`（经 `docker.m.daocloud.io`）；端口 `5432` |
| 库 | `bap_user`；本机用户 `ownword` / `ownword123`（开发凭据，部署以环境变量为唯一事实来源） |
| 数据卷 | 挂 `/var/lib/postgresql`；PG 18 官方镜像 `PGDATA=/var/lib/postgresql/18/docker`，挂旧路径 `/var/lib/postgresql/data` 不会持久化 |
| 健康检查 | `pg_isready -U ownword -d bap_user` |
| 字符/时区 | 集群默认（UTF8、UTC）；时间列见 §3.3 |

### 3.2 八张表

| 表 | 归属 | 用途 |
| --- | --- | --- |
| `bap_id` | Identity | BAP 身份根字段、当前 ALIAS 资料、首次观测时间 |
| `bap_signer` | Identity | 签名地址历史与当前签名地址（原身份文档内的签名者数组拆出） |
| `bsocial_tx_record` | Identity | 内容与头像交易记录；`data` 为完整 `BsocialDto` JSON，12 个生成列作查询投影 |
| `bap_attest` | 平台 BAP | BAP 证明记录（`attest`/`revoke` 分支） |
| `bap_tx_record` | 平台 BAP | BAP 交易流水 |
| `tx_utxo` | 平台 UTXO | UTXO 索引 |
| `tx_rawkey_index` | 平台 UTXO | 原始 key 索引 |
| `block_task` | 平台区块 | 区块任务；`end` 是保留字，列名改 `end_pos`，实体字段 `endPos` |

- DDL 实测：8 张表、`bsocial_tx_record` 12 个 `GENERATED ALWAYS AS ... STORED` 列、8 个主键 + 18 个二级索引（共 26 个索引）。
- 表清单与列定义以 DDL 文件为准；本文只登记 Identity 三表的对外语义，不再复制完整 DDL。

### 3.3 Identity 三表的列与生成列

字段规则、JSON 内位置与索引作用见 [v0.1.0 §2.2~§2.4](../domain/identity/实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md)。实现侧固定事实：

| 表 | 主键 | 关键约束 | 时间列 |
| --- | --- | --- | --- |
| `bap_id` | `identity_key`（`bap_id_pkey`） | `ck_bap_id_is_destroy` 0/1 | `timestamp`/`identity_event_time` 为 epoch ms（`bigint`）；`create_time`/`update_time` 为 `timestamp` |
| `bap_signer` | `address`（主键名 `idx_signer_address`） | `fk_bap_signer_identity` → `bap_id`（`ON DELETE CASCADE`）；`uq_bap_signer_current` 为 `(identity_key) WHERE is_current = 1` 部分唯一；`ck_bap_signer_is_current` 0/1 | 同上 |
| `bsocial_tx_record` | `tx_id` | `ck_bsocial_txid` 匹配 `^[0-9a-f]{64}$` | `timestamp` 为 epoch ms |

`bsocial_tx_record` 生成列：`root_txid`、`previous_txid`、`content_digest`、`title`、`summary`、`byte_length`、`network`、`scope`、`signer`、`content_type`、`is_asset`、`asset_owner_bap_id`。生成列由 `data::jsonb` 计算，应用只写 `data`，避免双写漂移。

### 3.4 索引

Identity 相关索引：`idx_signer_address`（`bap_signer.address` 主键）、`uq_bap_signer_current`、`idx_bap_signer_identity_key`、`idx_signer_tx`、`idx_author_time`（作者 keyset 分页，`WHERE NOT is_asset`）、`idx_root_txid`、`idx_previous_txid`、`idx_bap_id_root_address`。

- `bap_id` 根地址索引的实际 DDL 名是 **`idx_bap_id_root_address`**（早期计划稿写 `idx_root_address`，以 DDL 与 `pg_indexes` 为准）；E2E 的 `indexExists` 断言按实际名。
- 平台另建 `idx_bap_id_identity_txid`、`idx_bap_id_timestamp`、`idx_bsocial_type_time` 及 5 张平台表的索引，属平台查询需要。
- 唯一性由主键、唯一索引与部分唯一索引在数据库层保证，不依赖应用去重。

## 4. ownword 概念到表的映射

| v0.1.0 概念 | PostgreSQL 落位 |
| --- | --- |
| `identityKey` / `bapId` | `bap_id.identity_key`（PK） |
| `rootAddress` / `txId` / `block` / `isDestroy` / `eventTime` | `bap_id.root_address` / `tx_id` / `block` / `is_destroy` / `timestamp`（首次观测，`COALESCE` 补齐） |
| `identity` / `identityTxId` / `identityEventTime` | `bap_id.identity`（JSON 文本）/ `identity_txid` / `identity_event_time` |
| `signers`（v0.1.0 概念的签名者集合；Mongo 时期内嵌数组，PG 中拆表） | `bap_signer` 行；`address` 主键、`is_current` + `uq_bap_signer_current` 维护唯一 current |
| `bsocial` 的 `txId` / `identityKey` / `eventTime` | `bsocial_tx_record.tx_id` / `identity_key` / `timestamp` |
| `bList` / `mapList` / `aipList` / `asset` / `network` / `scope` / `rootTxid` / `previousTxid` / `contentDigest` / `byteLength` / `title` / `summary` | `bsocial_tx_record.data` JSON 内的同名字段 |
| 内容 vs 头像 | 同表；`is_asset` 生成列判别，`asset_owner_bap_id` 取 `data.asset.ownerBapId` |
| 同步回执 / `operationId` 查询 / `identity_projection` | 不存在：不建表 |

## 5. 访问层

### 5.1 store-sql 窄仓储

`metanet4j-store-sql` 是 schema 与 SQL 的唯一归属：MyBatis-Plus 实体仓储（`IdRepository`、`SignerRepository`、`BapTxRecordRepository`、`BsocialTxRecordRepository` 等）与 Mapper 是 store-sql 的内部实现，对外只暴露窄接口。

| 接口 | 方法 | 用途 |
| --- | --- | --- |
| `com.metanet4j.store.sql.query.BapQueryRepository` | `findIdentity`、`findIdentities`、`findSigners`、`findIdentityKeyBySigner`、`findCurrentAddress`、`existsIdentityTxid`、`existsSignerTxid`、`existsAnyIdentityTxid`、`existsAnySignerTxid` | 身份读与 `txid` 幂等/冲突检查 |
| `com.metanet4j.store.sql.query.BsocialQueryRepository` | `findByTxId`、`findByTxIdWithoutData`、`findByRootTxids`、`pageByAuthor`、`findAsset`、`findAssetOwner`、`findIdentityKeyByTxId` | 内容读、头像投影、作者 keyset 分页 |
| `com.metanet4j.store.sql.write.BapWriteRepository` | `saveRoot`、`saveSigner`、`saveAlias`、`markDestroyed` | 根/轮换/ALIAS 的 PG upsert，以及销毁标记（`update bap_id set is_destroy = 1`） |
| `com.metanet4j.store.sql.write.BapTxRecordStore` | `findByTxId`、`insert`、`updateBlock` | `bap_tx_record` 交易记录窄写入口 |
| `com.metanet4j.store.sql.write.BsocialTxRecordStore` | `findById`、`insert`、`updateBlock` | `bsocial_tx_record` 内容/头像交易记录窄写入口（已存在只更新 block） |

- 返回模型为不可变 record：`BapIdentityRow`、`BapSignerRow`、`BsocialTxRow`、`BsocialAssetRow`、`AuthorPageCursor`；写入入参为 `BapRootWrite`、`BapSignerWrite`、`BapAliasWrite`。
- SQL 在 `src/main/resources/mapper/bap/BapQueryMapper.xml`、`BapWriteMapper.xml`、`mapper/bsocial/BsocialQueryMapper.xml`；生成列由 SQL 直接读取，应用不写。业务层不得出现 SQL、Mapper 或 MyBatis 类型。
- 装配入口 `com.metanet4j.store.sql.config.StoreSqlConfiguration`：`@MapperScan` 覆盖 bap/bsocial/utxo/slave 四组 Mapper，组件扫描覆盖仓储、实体服务与 `MetanetObjectHandler`。
- 实体 `BlockTask` 的 `end` 字段映射 `end_pos`；其余列名不需要引号。

### 5.2 Postgres* 服务与默认实现

| 模块 | 类 | 说明 |
| --- | --- | --- |
| `component-bap` | `PostgresBapService`（`@Primary`） | 写路径委托 `BapWriteRepository`（`saveRoot`/`saveSigner`/`saveAlias`/`markDestroyed`）；读路径委托 `BapQueryRepository`；交易记录委托 `BapTxRecordStore` |
| `component-bap` | `PostgresStoreBapDtoHandler`（`@Primary`） | 按 `isRoot`/`isDestroy`/ALIAS 分派 `saveRoot`/`destroy`/`saveSigner`/`saveAlias` |
| `component-bsocial` | `PostgresBsocialService`（`@Primary`） | `saveOrUpdateBsocialTx` 经 `BsocialTxRecordStore`：不存在则插入整行，已存在只在带 `block` 时更新 block；内容字段不重写 |
| `component-bsocial` | `PostgresStoreBsocialHandler`（`@Primary`） | 内容/头像写入口 |

- `@Primary` 从 `MongoBapService`/`MongoStoreBapDtoHandler` 与 Mongo bsocial 实现移到 PG 实现；Mongo 实现保留，需要时用 `@Qualifier` 显式指定。
- 冲突（例如轮换地址已属于其他身份）由 store-sql 抛 `StoreSqlConflictException`，服务层不捕获，交由调用方映射，与旧实现“数据库冲突冒泡”一致。
- 两个 PG 服务已删除 `IdRepository`/`BapTxRecordRepository`/`BsocialTxRecordRepository` 与 `LambdaUpdateWrapper` 依赖，只注入 store 窄接口；写入语义不变（提交 `8e5f1bb`）。

### 5.3 ownword 适配器与装配

| 适配器/组件 | 职责 |
| --- | --- |
| `identity.adapter.SqlBapIdentityStore` | `IdentityWrite` → `BapService.saveRoot/saveSigner/saveAlias`（`type=1` 根→`saveRoot`，非根→`saveSigner`；`type=3`→`saveAlias`） |
| `identity.adapter.SqlBapIdentityReader` | 身份读：`BapQueryRepository` |
| `identity.persist.SqlIdentityAttributionReader` | 作者归属：`findIdentityKeyBySigner` |
| `identity.persist.SqlIdentityCurrentAddressReader` | 当前地址：`findCurrentAddress` |
| `identity.persist.SqlAvatarAssetReader` | 头像投影：`BsocialQueryRepository.findAsset` |
| `identity.persist.SqlProfileImageEvidenceReader` | 资料图证据：`BsocialQueryRepository` |
| `common.persist.SqlContentReadStore` | 内容读：`findByTxId`/`findByRootTxids`/`pageByAuthor`，正文取 `data.bList[0].content` |
| `common.health.JdbcHealthAdapter` | `Connection.isValid(1)` 连接校验，不发送 SQL；失败映射 `DataAccessResourceFailureException` → 503 `STORAGE_UNAVAILABLE` |

- `OwnWordApplication` 不再扫描 Mongo Repository、不再自建 Mongo 客户端（Mongo 时期的装配代码已删除）；改为 `@Import({StoreSqlConfiguration, PostgresBapService, PostgresBsocialService, BapTxRecordConverters, BsocialTxRecordConverters})`。
- `src/main/resources/application.yml`：Druid 数据源，`driver-class-name: org.postgresql.Driver`，URL 默认 `jdbc:postgresql://127.0.0.1:5432/bap_user`，由 `OWNWORD_DB_URL`/`OWNWORD_DB_USER`/`OWNWORD_DB_PASSWORD` 覆盖；`initial-size: 0`（测试与只读启动不依赖数据库可达）；Druid 连接校验 `validation-query: SELECT 1` 属数据源层，与应用健康探测（`Connection.isValid`）无关。
- `/health` 响应键冻结为 `ready`/`mongo`/`chain`（`mongo: "ready"` 表示平台存储可用），不改名为 `postgres`，避免破坏既有契约。
- SQL 边界由 `ArchitectureRulesTest` 第 15 条守护：ownword 除 `common/health/*Adapter.java` 外禁止 import `java.sql`/`javax.sql`/`com.baomidou`/`org.apache.ibatis`；`Postgres*` 服务不注入任何 Mapper/Repository。

### 5.4 一致性、幂等与事务

- 事务边界在 store-sql：`BapWriteRepositoryImpl` 的 `saveRoot`/`saveSigner`/`saveAlias`/`markDestroyed` 都带 `@Transactional(rollbackFor = Exception.class)`；调用方（`PostgresBapService`、`PostgresStoreBapDtoHandler`、ownword sink）需提供 `PlatformTransactionManager`，Spring Boot JDBC 自动配置在有 `DataSource` 时即可提供。业务层只提交 store 调用，不持有 SQL 或事务内 SQL 片段。
- 锁顺序：先按主键写/补 `bap_id` 父行，再 `SELECT ... FOR UPDATE` 锁父行，最后清 current 并写 `bap_signer`；同一身份的根/轮换因此串行，`uq_bap_signer_current` 作为最终兜底。
- 冲突防护：轮换 upsert 带 `WHERE bap_signer.identity_key = excluded.identity_key`，地址属于其他身份时 0 行受影响并抛冲突，绝不静默迁移。
- 幂等：`bap_id.identity_key`、`bap_signer.address`、`bsocial_tx_record.tx_id` 主键 upsert；`bap_id.timestamp` 与根字段用 `COALESCE` 只补首次；ALIAS 用 `CASE WHEN COALESCE(identity_event_time, 0) <= EXCLUDED.identity_event_time` 三列同条件覆盖。
- 内容/头像：`data` 整段 JSON 单次写入；重放只更新 `block`，`data` 不可变，因此不需要字段级合并。

## 6. 写语义

| 场景 | SQL 语义（`BapWriteMapper.xml`） |
| --- | --- |
| 根 ID（`saveRoot`） | `insert ... on conflict (identity_key) do update set root_address = coalesce(bap_id.root_address, excluded.root_address)`；`tx_id`、`timestamp` 同法。随后锁父行；无 signer → 插入 current signer；已含同 `address` → 不动；否则清其他 current 后插入。`signer.address` 取授权后的当前地址，`signature_address` 缺失时按根地址兜底 |
| 轮换（`saveSigner`） | `ensureIdentity`（补最小父行，`on conflict do nothing`）→ 锁父行 → `clearCurrentSigners`（`is_current = 0 where identity_key = ? and address <> ?`）→ 按 `address` upsert，`is_current = 1`，`tx_id`/`signature_address`/`block`/`timestamp` 用 `coalesce(excluded, 既有)`；0 行受影响即冲突 |
| ALIAS（`saveAlias`） | `identity`/`identity_txid`/`identity_event_time` 三列按 `COALESCE(identity_event_time, 0) <= EXCLUDED.identity_event_time` 条件覆盖；`timestamp` 只 `COALESCE` 补首次 |
| 销毁（`markDestroyed`） | `update bap_id set is_destroy = 1 where identity_key = ?`；命中行数 > 0 即成功。由 `BapWriteRepository` 提供，`PostgresBapService.destroy` 只转调 |
| 交易记录（`BapTxRecordStore`/`BsocialTxRecordStore`） | 按 `tx_id`/`txId` 查询、插入、仅更新 `block`（block 为空不更新）；SQL 与表操作留在 store-sql，调用方只见接口 |
| 内容/头像（`PostgresBsocialService.saveOrUpdateBsocialTx`） | 由 `BsocialTxRecordConverters` 把整个 `BsocialDto` 序列化进 `data`；`tx_id` 已存在时只更新 `block`，不重写内容 |
| AIP 签名 | `data.aipList[0].signature` 按 Base64 写入（AIP 协议本身即 Base64）。原始 65 字节签名含 `0x00` 时，若按 UTF-8 解码进 JSON 会变成 `\u0000`，PostgreSQL `jsonb` 直接报 `unsupported Unicode escape sequence` 并使同步 503；`BsocialStorageSink` 统一 Base64 编码，`AIPConverter` 对含 NUL 的签名优先使用原始字节，正文含 NUL 直接 422 `CONTENT_ENCODING_INVALID`（提交 `0e79644`） |

- 非法 JSON 不允许写入：`data` 的生成列要求 `data::jsonb` 可解析，写路径由转换器保证合法 JSON。
- 头像文件与数据库行的先后：文件先落盘（`CREATE_NEW` + 哈希校验），再写 `bsocial_tx_record`；文件缺失时读路径 404，不回填。

## 7. 运维

### 7.1 DDL 执行

```bash
cd /home/haodev/ownword/infra && ./up.sh          # 启动共享 PostgreSQL 18.7
# 本机未装宿主机 psql 客户端，直接用容器内 psql（等价）
docker exec -i infra-postgres psql -U ownword -d postgres -c 'create database bap_user;'
docker exec -i infra-postgres psql -U ownword -d bap_user -v ON_ERROR_STOP=1 \
  < _task/backend-worktree/ownword-identity-refactor/doc/DDL-平台PostgreSQL-v0.6.0-20261201-2100.sql
# 有 psql 客户端的机器：
# psql "postgresql://ownword:ownword123@127.0.0.1:5432/bap_user" -v ON_ERROR_STOP=1 -f <DDL 路径>
```

- DDL 为 `BEGIN`/`COMMIT` 包裹的幂等脚本（`IF NOT EXISTS`），空库一次执行成功；不由应用、测试或 Liquibase/Flyway 自动执行。
- 应用启动前必须已完成建库与建表；应用不做启动自检式建表，缺表时由首次查询报错。

### 7.2 连接与配置

| 位置 | 配置 |
| --- | --- |
| `infra/docker-compose.yml` | `postgres` 服务：镜像、库、用户、端口、卷、healthcheck |
| `component-test` | `application.yml` 数据源改 `jdbc:postgresql://localhost:5432/bap_user`、`org.postgresql.Driver`；Druid `validation-query: SELECT 1` 不变 |
| `mybatispuls-generator` | 连接 URL 改 PG；只作开发工具，不补测试 |
| `metanet4j-ownword` | `application.yml` 的 `spring.datasource.druid.*` 与 `OWNWORD_DB_*`；删除 `OWNWORD_MONGO_URI`/`OWNWORD_DATABASE` |
| 依赖管理 | `org.postgresql:postgresql:42.7.13`（Spring Boot 4.1.1 BOM 托管）；移除 `com.mysql:mysql-connector-j` 与 MySQL 版本管理注释 |

### 7.3 空库切换与回滚

- 切换：先建库执行 DDL，再切应用配置；旧 MySQL/Mongo 库保留只读一个迭代，不迁数据、不双写、不做影子读。
- 回滚：`drop database bap_user`（或丢弃容器卷）后重建即可；代码按提交回退到切换前，配置同时回退 MySQL/Mongo。当前分支未 push，回滚成本低。
- 生产若已有 MySQL 数据，本设计不覆盖 ETL；需要另行提供 `SHOW CREATE TABLE` 与数据量评估。

## 8. 兼容与已知差异

| 项 | 现状 |
| --- | --- |
| HTTP 契约 | 路径、状态码、JSON 字段与错误码不变；`OpenApiContractTest` 与 springdoc 生成 YAML 为门槛 |
| SQL 边界 | SQL、Mapper 与 MyBatis 类型只在 `metanet4j-store-sql`；`component` 的 `Postgres*` 服务与 ownword 只调 store 窄接口。ownword 由 `ArchitectureRulesTest` 第 15 条约束，仅 `common/health/*Adapter.java` 允许 JDBC（`Connection.isValid`，无 SQL） |
| `/health` | 键名 `mongo` 保留表示平台存储；不新增 `postgres` 键 |
| ownword 的 BSON | 只用 `org.mongodb:bson` 的 `Document` 作内存 DTO（JDBC 行映射后组装）；依赖树无 `mongodb-driver-*`、无 `metanet4j-store-mongo`、无 `mysql-connector-j` |
| Mongo 实现 | 保留可选、不再 `@Primary`；按类型注入得到 PG 实现，Mongo 测试用 `@Qualifier` 显式指定 |
| 内容写入粒度 | 原来 Mongo 的字段级 `$set` 变为 `bsocial_tx_record.data` 整段 JSON；内容不可变，重放只更新 block，语义一致 |
| 重复签名地址 | PG 的 `bap_signer.address` 主键使重复地址不可能出现；ownword 读侧“多命中即数据错误”的分支自然消失 |
| 旧签名者数组顺序 | 用 `bap_signer.timestamp`（再按 `address`）稳定排序；当前读路径只用 `address`/`is_current` |
| `identity_projection` | 删除，不建表 |
| 索引名 | 根地址索引实际名 `idx_bap_id_root_address`；DDL 与 E2E 均按此名 |
| 生成列 vs 内容字段 | 查询投影只读生成列，应用不写；`data` 是唯一事实源，无双写 |
| `bap_id.root_address` 差异 | 沿用平台既有列与旧实现校验（`BapHelper.isRootAddress`）；ownword 读不到合法根地址时按未知身份处理 |

## 9. 验证证据

固定前置：`JAVA_HOME=~/.sdkman/candidates/java/25.0.4.1-tem`，Maven 走隔离仓库 `~/.m2/metanet4j`（`-s ~/.m2/metanet4j-settings.xml`）。

| 门禁 | 命令 | 结果 |
| --- | --- | --- |
| store-sql 单元 | `mvn -o -pl metanet4j-store-sql clean test -DexcludedGroups=integration,external` | 26/26 |
| store-sql PG 集成 | `mvn -o -pl metanet4j-store-sql clean test -Dgroups=integration -DexcludedGroups=` | 23/23（含 `TxRecordStorePostgresIntegrationTest`） |
| component-bap | `mvn -o -pl metanet4j-component-bap -am clean test` | 71/71 |
| component-bsocial | `mvn -o -pl metanet4j-component-bsocial -am clean test` | 76/76 |
| bsocial PG 链上集成 | `-Dgroups=integration` | 4/4 |
| bsocial Mongo 链上回归 | 同上（Mongo profile） | 6/6 |
| ownword | `mvn -o -pl metanet4j-ownword -am clean test` | 141/141（1 skipped） |
| 架构规则 | `ArchitectureRulesTest` | 15/15（含“SQL 只在 store-sql”第 15 条） |
| Checkstyle | `mvn -o -pl metanet4j-ownword -am verify -DskipTests` | 0 违规（硬门禁） |
| 全 reactor 单元门禁 | `mvn -o clean package -DexcludedGroups=integration,external` | 23/23 模块 SUCCESS（2026-12-02 06:12，耗时 04:38，HEAD `8e5f1bb`；Redis 依赖的契约用例已标记 `external`，提交 `a4c88b2`） |
| 应用连 PG | 启动 `metanet4j-ownword`，`GET /health` | 200，`data.mongo=ready` |
| E2E | Java HTTP 造数 → Python P0/P1/local → Java DB P0/P1 | Java HTTP 24/24、Python 18/18、Java DB 22/22；`bap_id=3`、`bap_signer=4`、`bsocial_tx_record=4`、头像文件 2 个 |
| NUL 修复 | 空库重放头像用例 + `data::jsonb #>> '{aipList,0,signature}'` | Base64 签名落库，`unsupported Unicode escape sequence` 0 次、503 0 次、ERROR 0 行 |

E2E 证据：`/home/haodev/ownword/.tmp/test-evidence/20261202-0045-pg-e2e-final/`（`README.md`、`summary.json`、`environment/`、`java/`、`python/`）。应用 HEAD `0e79644`，jar sha256 `c1ab666f…3cabe01`，数据库 `127.0.0.1:5432/bap_user`。`8e5f1bb` 的 SQL 收敛为行为等价重构（写入/读取语义不变，健康探测仍走同一 `DataSource`），未重跑 HTTP E2E；组件门禁与架构规则已覆盖该提交。

提交（component 仓库，未 push）：`e96dc58` store-sql 切 PG、`4ed0bc4` component-bap、`ded6276` component-bsocial、`1090eaf` ownword 接 PG、`effde45` 平台默认配置收口、`a4c88b2` Redis 契约用例标 `external`、`0e79644` AIP 签名 Base64、`8e5f1bb` SQL 收敛到 store 层（`BapTxRecordStore`/`BsocialTxRecordStore`/`markDestroyed`、健康探测改 `Connection.isValid`、架构规则第 15 条）。E2E 工程 `iteration-tests-java` `e3ce32c`（DB 用例切 PG）；Python 工程只做 HTTP 回归，本机 `common/config/local.env` 指向 `8080`。infra 在根仓库 `1787529`。

## 10. 引用

- [实现设计-Identity-单一模式与简化存储-v0.1.0](../domain/identity/实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md)：Identity 行为条款、字段规则、读路径与索引语义。
- [DDL-平台PostgreSQL-v0.6.0](../../../backend-worktree/ownword-identity-refactor/doc/DDL-平台PostgreSQL-v0.6.0-20261201-2100.sql)：可执行建表脚本。
- [计划-平台PostgreSQL切换](../../../backend-worktree/ownword-identity-refactor/doc/计划-平台PostgreSQL切换-20261201-1810.md)：切换范围、阶段、门禁、风险与回滚。
- [跨工程 E2E 测试计划](../../../iteration-tests-java/tasks/identity_storage_routing/docs/测试计划-Identity-单一live与简化存储-20261201-1730.md)：分层、数据、执行顺序与退出准则。
