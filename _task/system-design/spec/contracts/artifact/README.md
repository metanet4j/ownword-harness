# Contracts / Artifact（v0.3.0）

> 状态：**frozen v3（D1 目标契约，2026-12-19）**。v1.0-refactor 替换写侧幂等；v0.3.0 增加 BAP 归属、Transfer v2、库存与迁移。当前 `OWBAP1` 代码待 I1 迁移。
> 权威关系：业务事实以[Artifact 核心认知](../../domain/artifact/核心认知-Artifact.md)为准；写侧接口以 [v0.3.0 冻结稿](Contracts-Artifact-v0.3.0-20261217.md) 为准；v0.3.0 未改部分沿用 v0.2.0，v0.2.0 未改部分回退 [v0.1.0 冻结稿](Contracts-Artifact-v0.1.0-20261205.md)。冲突时停止实现，先裁决再改契约。

## 本目录有什么

| 文件 | 用途 |
| --- | --- |
| [Contracts-Artifact-v0.3.0-20261217.md](Contracts-Artifact-v0.3.0-20261217.md) | BAP 归属与 Transfer v2：`OWB2|` canonical JSON、MAP 非权威提示、BAP 身份签名、`artifact_transfer` 账本、库存 held 与迁移 |
| [Contracts-Artifact-v0.2.0-20261217.md](Contracts-Artifact-v0.2.0-20261217.md) | v1.0-refactor 增量：sync 按 txid 幂等、统一 200、结果查询按 txid、删除未决列表与操作台账 |
| [Contracts-Artifact-v0.1.0-20261205.md](Contracts-Artifact-v0.1.0-20261205.md) | 基础冻结稿：其余 API、信封与错误码、OwnWord Binding v1、内容读取、外部依赖 |
| [验收清单-Artifact-v0.1.0-20261205.md](../acceptance/验收清单-Artifact-v0.1.0-20261205.md) | A01–A09、核心 §11 与 `artifact.feature` 的用例映射、依赖分类与放行条件；状态全部未执行 |
| [DDL-Artifact-v0.1.0.sql](../../../../../backend/metanet4j-component/metanet4j-store-sql/src/main/resources/ddl/artifact-v0.1.0.sql) | 可执行 PostgreSQL DDL：4 张 `artifact_*` 表、全部索引与 `CHECK`、注释、手工执行与回滚说明 |

## 与核心认知、后端设计的关系

- [核心认知](../../domain/artifact/核心认知-Artifact.md)定义产品事实：Binding 语义、当前归属、编号状态、资格原因、操作结果与验收项。本文不复制这些业务结论，只把它们落成可执行的接口与编码。
- [后端代码结构设计](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md) §8 给出 7 条路由、DTO 字段名、状态码与错误码的提议；本目录冻结这些提议，并修正两处不一致：202 使用成功信封，`DUPLICATE_ACTIVE` 映射 409。
- [后端实现设计](../../domain/artifact/实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md) §4、§6、§7、§12 给出同步、读侧、错误与验收行为；§8 的字段名是本文的来源。
- [决策记录](../../domain/artifact/决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)确定 Binding 上链、独立 OP_RETURN、双签、转移失效与 v0.1.0 范围；本文冻结其字节编码与验证器。
- [artifact.feature](../acceptance/artifact.feature) 是设计级 BDD；执行状态只写入验收清单，不写入场景文件。
- 实现落地后，代码注解生成的 OpenAPI 是 schema 机读形态；生成物与本文不一致按缺陷处理，不用实现反推契约。

### Binding v1 的 `outpoint` 修正

冻结稿把载荷 `outpoint` 定义为**本次交易花费的 Artifact 当前输出**，新 outpoint 由交易和唯一 1-sat 输出派生。核心 §7.14 字段表写成“本次交易创建的新 1-sat 输出”，但 OP_RETURN 属于同一交易，txid 又由包含该载荷的输出决定，直接写入新 txid 会形成哈希自引用，无法构造。语义以核心 §7.14 “协议只承载 `bapId` 与 Artifact 当前 outpoint 的关联”为准，字段表已按冻结稿 §6.2.1 同步；实现按该节执行。

## 7 条 API

| 编号 | Method | Path | 成功 | 幂等键 | 触达上游 |
| --- | --- | --- | --- | --- | --- |
| `F-API-AR-01` | GET | `/api/v1/artifacts/{inscriptionId}` | 200 | 安全方法 | 否 |
| `F-API-AR-02` | GET | `/api/v1/artifact-inventory?bapId={bapId}` | 200 | 安全方法 | 否 |
| `F-API-AR-03` | GET | `/api/v1/artifacts/by-number/{number}` | 200 / 202 | 安全方法 | 是（编号源） |
| `F-API-AR-04` | POST | `/api/v1/artifact-operations/sync` | 200 | `txid`（服务端从 `rawTx` 派生） | 是（证据/Ordinal/归属） |
| `F-API-AR-05` | GET | `/api/v1/artifact-operations/{txid}` | 200 | 安全方法 | 否 |
| `F-API-AR-06` | POST | `/api/v1/artifacts/{inscriptionId}/observations` | 200 / 202 | `(inscription_id, observed_at, source)` | 是（编号/Ordinal） |
| `F-API-AR-07` | GET | `/api/v1/artifacts/{inscriptionId}/content` | 200 | 安全方法 | 是（内容源） |

`fid` 使用 `F-API-AR-01`～`F-API-AR-07`，与既有 `F-API-nn`、`F-ID-nn` 并列；不覆盖既有编号。v0.2.0 删除 `F-API-AR-08` 未决列表。

## 错误码索引

| 状态 | 错误码 | 出现端点 | 说明 |
| --- | --- | --- | --- |
| 400 | `INVALID_REQUEST` | 01、04、06 | 键集、类型、`kind` 不合法 |
| 400 | `INVALID_IDENTIFIER` | 01、02、04、05、06、07 | 标识形态非法 |
| 400 | `INVALID_NUMBER` | 03 | 数字 ID 非规范十进制串 |
| 403 | `ORIGIN_MISMATCH` | 04、06 | 过滤器：`Origin` 不在白名单；无 `field`/`details` |
| 404 | `ARTIFACT_NOT_FOUND` | 01、03、06、07 | 本平台投影未登记；不表示链上不存在 |
| 404 | `ARTIFACT_OPERATION_NOT_FOUND` | 05 | txid 未登记 |
| 409 | `ARTIFACT_OPERATION_CONFLICT` | 04 | 同 txid 换 operation/内容 |
| 409 | `ARTIFACT_BINDING_CONFLICT` | 04 | `ACTIVE` 双向唯一冲突 |
| 413 | `REQUEST_TOO_LARGE` | 04、06 | 过滤器：POST 请求体超过 6 MiB；无 `field`/`details` |
| 413 | `CONTENT_TOO_LARGE` | 07 | 内容超过 2 MiB |
| 415 | `UNSUPPORTED_CONTENT_TYPE` | 07 | 非静态 PNG/JPEG 或解码失败 |
| 422 | `ARTIFACT_PROTOCOL_INVALID` | 04 | ord 信封、单聪输出、载荷、声明一致性失败 |
| 422 | `ARTIFACT_ELIGIBILITY_FAILED` | 04 | `ORIGIN_INVALID`、`NOT_OWNER` |
| 422 | `ARTIFACT_SIGNATURE_INVALID` | 04 | BAP 签名或 owner 花费签名无效 |
| 422 | `ARTIFACT_OPERATION_UNSUPPORTED` | 04 | `TRANSFER` 不在 v0.1.0 范围 |
| 422 | `INVALID_ADDRESS` | — | 预留；v0.1.0 无 `target`，不产生 |
| 502 | `UPSTREAM_UNAVAILABLE` | 03、04、06、07 | 上游不可用；`retryable=true` |
| 503 | `STORAGE_UNAVAILABLE` | 01～07 | 本仓存储不可用；`retryable=true` |

`F-API-AR-04` 不再返回 202；`ARTIFACT_ATTRIBUTION_UNKNOWN`、`ARTIFACT_EVIDENCE_PENDING` 不再用于写侧。编号/观测接口的 202 语义仍按 v0.1.0。409/422 的 `error.details` 形状与原因枚举见 v0.1.0 §5.3、§5.4。

## 阅读顺序

1. 先读[核心认知 §7.14、§9.4、§11](../../domain/artifact/核心认知-Artifact.md)，确认产品事实。
2. 先读写侧[增量冻结稿](Contracts-Artifact-v0.2.0-20261217.md)；其余 API 与 Binding v1 读[v0.1.0](Contracts-Artifact-v0.1.0-20261205.md) §2–§6。
3. 数据层读冻结稿 §7 与 [DDL](../../../../../backend/metanet4j-component/metanet4j-store-sql/src/main/resources/ddl/artifact-v0.1.0.sql)。
4. 验收读[清单](../acceptance/验收清单-Artifact-v0.1.0-20261205.md)；状态列只表示设计与执行依赖，不表示通过。

## 外部依赖

编号源、创建签名 verifier、钱包 `inscribe`/SIGMA、Ordinal/内容源、主网与真实交易向量均未关闭，明细与责任见冻结稿 §9。相关端点按 202 降级；不得把夹具、模拟钱包或本地数据库结果写成主网事实。
