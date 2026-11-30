# Backend / Identity

- **实现设计（needs-review）**：[Identity 代码结构设计](代码结构设计-Identity-v0.4.0-20261126-163000.md)：分层落位、外部契约冻结、端口与持久化边界、迁移与验证记录。
- **核心模型与状态**：[共有核心认知](../../domain/核心认知-共有.md)与 [Identity 核心认知](../../domain/identity/核心认知-Identity.md)；[Identity 领域设计](../../domain/identity/领域设计-Identity-v0.4.0-20261126-150643.md)提供聚合、验签、同步、投影、状态与端口；[Domain / Identity 入口](../../domain/identity/README.md)汇总领域设计入口。
- **共享支撑能力**：[钱包、交易及公共链/Ordinal 查询](../../domain/supporting/README.md)。
- **查询接入实施**：[Java 链与 Ordinal 查询实现设计](../supporting/实现设计-链与Ordinal查询-v0.4.0-20261118-164032.md)。
- **契约与验收**：[Contracts](../../contracts/README.md)。
- **现有代码**：[metanet4j-component / metanet4j-api-ownword](https://github.com/metanet4j/metanet4j-component/tree/dev/metanet4j-api-ownword)。

Maven 组件版本独立于 OwnWord 产品目标版本。实际构建、验证和主网状态见[统一版本清单](../../versions/v0.4.0.yaml)。
