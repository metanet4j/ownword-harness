# Frontend / Identity

- **v0.1.0 当前实现设计（needs-review）**：[Frontend Identity v0.1.0 创建/编辑/查询实现设计](实现设计-Identity-v0.1.0-20261202-165946.md)。只覆盖身份创建、编辑、查询；可用性/销毁门禁与 Key Rotation 延期。
- **Review 无快照改造（needs-review）**：[Review 与本地状态改造说明](改造说明-Review无快照-20261218-170000.md)。创建/编辑已删除 Review 快照、`OperationJournal`、`OUTCOME_UNKNOWN` 恢复、部分创建恢复与表单持久化；轮换仍残留快照比较，D2 收口。
- **v1.0.0 视觉与无快照（原型 r18 对齐）**：[Identity v1.0.0 实现设计](实现设计-Identity-v1.0.0-20261219-114000.md)：视觉与交互以原型 v1.0.0-r18 为准（开放档案、72/56px 头像、5 列开放式 ChainRecord、Adobe Clean / Source Code Pro 字体）；轮换无快照与截图验收。
- **核心模型与状态**：[共有核心认知](../../domain/核心认知-共有.md)与 [Identity 核心认知](../../domain/identity/核心认知-Identity.md)；[Identity 领域设计](../../domain/identity/领域设计-Identity-v0.1.0-20261126-150643.md)提供会话、意图、Review 当前输入、状态与端口；[Domain / Identity 入口](../../domain/identity/README.md)汇总领域设计入口。
- **共享支撑能力**：[钱包身份、交易执行及链/Ordinal 查询](../../domain/supporting/README.md)。
- **钱包接入实施**：[钱包与交易执行实现设计](../supporting/实现设计-钱包与交易执行-v0.1.0-20261118-164032.md)。
- **API / BDD**：[Contracts](../../contracts/README.md)。
- **Content 当前实现**：[Frontend Content v0.1.0 实现设计](../content/实现设计-Content-v0.1.0-20261203-1315.md)；v0.2.0 内容设计与旧 v0.1.0 真实集成设计已清理，历史见 Git。
- **正式前端代码**：[ownword-web `feature/v1.0.0`](https://github.com/metanet4j/ownword-web/tree/feature/v1.0.0)，当前基线 `50f4947`。

Identity 属于 v1.0.0 目标；视觉与交互按原型 v1.0.0-r18 对齐，Review 无快照与轮换去快照已实现。验收状态与 Git SHA 以[版本清单](../../versions/v1.0.0.yaml)为准。
