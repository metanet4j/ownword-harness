# Frontend / Identity

- **v0.1.0 当前实现设计（needs-review）**：[Frontend Identity v0.1.0 创建/编辑/查询实现设计](实现设计-Identity-v0.1.0-20261202-165946.md)。只覆盖身份创建、编辑、查询；可用性/销毁门禁与 Key Rotation 延期。
- **Review 无快照改造（needs-review）**：[Review 与本地状态改造说明](改造说明-Review无快照-20261218-170000.md)。Review 只展示当前输入，删除 Review 快照、`OperationJournal`、`OUTCOME_UNKNOWN` 恢复、部分创建恢复与表单持久化；钱包切换清空重填，重新进入按已有身份分流。
- **核心模型与状态**：[共有核心认知](../../domain/核心认知-共有.md)与 [Identity 核心认知](../../domain/identity/核心认知-Identity.md)；[Identity 领域设计](../../domain/identity/领域设计-Identity-v0.1.0-20261126-150643.md)提供会话、意图、Review 当前输入、状态与端口；[Domain / Identity 入口](../../domain/identity/README.md)汇总领域设计入口。
- **共享支撑能力**：[钱包身份、交易执行及链/Ordinal 查询](../../domain/supporting/README.md)。
- **钱包接入实施**：[钱包与交易执行实现设计](../supporting/实现设计-钱包与交易执行-v0.1.0-20261118-164032.md)。
- **API / BDD**：[Contracts](../../contracts/README.md)。
- **Content 当前实现**：[Frontend Content v0.1.0 实现设计](../content/实现设计-Content-v0.1.0-20261203-1315.md)；v0.2.0 内容设计与旧 v0.1.0 真实集成设计已清理，历史见 Git。
- **正式前端代码**：[ownword-web `feature/ownword-v0.1.0`](https://github.com/metanet4j/ownword-web/tree/feature/ownword-v0.1.0)。

本目录不以 `v0.4.0` 的目标版本宣称实际前端已完成同版本实现。验收状态与 Git SHA 以[版本清单](../../versions/v0.1.0.yaml)为准。
