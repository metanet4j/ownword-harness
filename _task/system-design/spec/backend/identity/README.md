# Backend / Identity

- **实现设计（needs-review）**：[Identity 代码结构设计](代码结构设计-Identity-v0.4.0-20261126-163000.md)：分层落位、外部契约冻结、端口与持久化边界、迁移与验证记录。
- **存储实现（v0.6.0）**：[平台 PostgreSQL 存储实现设计](../存储-PostgreSQL平台-v0.6.0-20261202-0055.md)：库表布局（8 张表）、ownword 映射、store-sql 窄仓储与 `Postgres*` 服务、写语义、运维与 E2E 证据；Identity 行为条款仍以[存储与简化设计 v0.1.0](../../domain/identity/实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md)为准。
- **核心模型与状态**：[共有核心认知](../../domain/核心认知-共有.md)与 [Identity 核心认知](../../domain/identity/核心认知-Identity.md)；[Identity 领域设计](../../domain/identity/领域设计-Identity-v0.4.0-20261126-150643.md)提供聚合、验签、同步、投影、状态与端口；[Domain / Identity 入口](../../domain/identity/README.md)汇总领域设计入口。
- **共享支撑能力**：[钱包、交易及公共链/Ordinal 查询](../../domain/supporting/README.md)。
- **查询接入实施**：[Java 链与 Ordinal 查询实现设计](../supporting/实现设计-链与Ordinal查询-v0.4.0-20261118-164032.md)。
- **契约与验收**：[Contracts](../../contracts/README.md)。
- **现有代码**：[metanet4j-component / metanet4j-api-ownword](https://github.com/metanet4j/metanet4j-component/tree/dev/metanet4j-api-ownword)。

Maven 组件版本独立于 OwnWord 产品目标版本。实际构建、验证和主网状态见[当前版本清单](../../versions/v0.1.0.yaml)。
