# 跨端验收（Acceptance）

BDD 文件是将已批准 PRD 行为转换为可执行验收的**派生资产**；PRD 和[核心认知分册](../../domain/README.md)仍是规则权威。

| 文件 | 当前范围 | 状态 |
| --- | --- | --- |
| [identity.feature](identity.feature) | 47 个 Identity 场景：钱包委托、公共状态、Profile、Rotation、同步、可用性、销毁、归属与 D2 视觉/无快照 | 已按 Review 无快照、ADR-002 与 D2 重整；设计级场景 |
| [content.feature](content.feature) | 44 个 Content 场景：发布、Revision、媒体、Tags、Like/Unlike、Reply、Repost、评论树与读侧边界 | 已按 Contracts、Review 无快照与 D3/D4 重整；设计级场景 |
| [supporting.feature](supporting.feature) | Wallet 交易执行、自定义编码门禁、真实错误、TxID 幂等、链状态与 Ordinal 查询 | 已按 ADR-002/Review 无快照重写；设计级场景 |
| [artifact.feature](artifact.feature) | Artifact 编号、Binding、Transfer v2、库存、迁移与轮换 | 已按 r7 与 D1 契约重整；设计级场景 |
| [explorer.feature](explorer.feature) | 公开主页、媒体/Tags/Social/Comment 整合、Find 几何与读取失败 | D5 新增；设计级场景 |
| [Content v1.0.0 设计](../../prd/v1.0.0/content/设计文档-Content多媒体管理-v1.0.0-20261211-101700.md) | M01–M13、T01–T05、S01–S05、X01 | 原型已实现；生产 Contracts/BDD 待 D3/D4 冻结 |
| [Artifact 验收清单](验收清单-Artifact-v0.1.0-20261205.md) | A01–A09 与核心验收映射 | D1 更新 BAP 转移与迁移/库存场景 |

规则：

- 场景文件只保留当前设计断言，不写通过标记；实际执行结果写验收报告。
- `@requires-*` 表示执行前置，不表示测试已通过。
- `@draft` 表示设计级、未执行；冻结的是场景来源与预期，不是通过状态。
- Review 无快照：场景不得要求 ReviewSnapshot、Journal、恢复、unknown 操作状态或同 TxID 重试。
- TxID 是全局幂等键；内容写侧成功统一 200，未归属返回 422，冲突按 Contracts 执行。
- 模拟钱包、原型样例、本地数据库和主网事实分别记录，不得混写为全部通过。
- v1.0.0 新增媒体、Tags、Social/Comment 场景在 D3/D4 并入执行矩阵；未执行项不计通过。
