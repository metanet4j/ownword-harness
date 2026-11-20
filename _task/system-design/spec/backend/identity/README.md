# Backend / Identity

- **统一 v0.4.0 目标的实现指南（needs-review）**：[Identity Java 后端实现设计](实现设计-Identity-v0.4.0-20261117-175100.md)。
- **核心模型与状态**：[核心认知](../../核心认知.md)；[Backend Identity 领域设计](../../domain/identity/领域设计-Identity-后端-v0.4.0-20261120-114539.md)提供聚合、验签、同步、投影、状态与端口；[Domain / Identity 入口](../../domain/identity/README.md)汇总跨端契约。
- **共享支撑能力**：[钱包、交易及公共链/Ordinal 查询](../../domain/supporting/README.md)。
- **查询接入实施**：[Java 链与 Ordinal 查询实现设计](../supporting/实现设计-链与Ordinal查询-v0.4.0-20261118-164032.md)。
- **契约与验收**：[Contracts](../../contracts/README.md)。
- **现有代码**：[metanet4j-component / metanet4j-api-ownword](https://github.com/metanet4j/metanet4j-component/tree/dev/metanet4j-api-ownword)。
- **历史综合领域/后端草案**：[v0.1.0 原文](../领域设计-Identity-v0.1.0-20261117-165000.md)，保留作为迁移依据，不作为两个并行可写的领域真相。

Maven 组件版本独立于 OwnWord 产品目标版本。实际构建、验证和主网状态见[统一版本清单](../../versions/v0.4.0.yaml)。
