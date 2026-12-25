# Content 领域入口

> Content 属于当前 v1.0.0 产品交付范围；范围见[当前版本清单](../../versions/v1.0.0.yaml)。本入口只做导航，产品事实以核心认知为准；评审通过前保持 `needs-review`。

## 当前入口

| 文档 | 状态 | 说明 |
| --- | --- | --- |
| [Content 领域设计](领域设计-Content-v0.1.0-20261203-1315.md) | needs-review | 七维领域设计：目的、结构、功能、关系、属性、状态、边界；含 §11 第 7~11 项验收映射与 11 项待确认事项 |
| [Content 完整时序图](时序图-Content-完整流程/README.md) | needs-review | 当前实现的发布、修订、媒体、Tags、社交动作、评论、同步与读取投影时序；含现状观察与待确认 |
| [Review 无快照改造说明](../../frontend/content/改造说明-Review无快照-20261218-170000.md) | needs-review | Content Review 当前值、草稿简化、删除 ReviewSnapshot/Journal/恢复；草稿是唯一持久化例外 |
| [Content 实现设计（读取与投影）](实现设计-Content-读取与投影-v0.1.0-20261203-1315.md) | needs-review | 同步写侧的内容投影，以及单条、作者列表、修订版本三条读侧路径；实现已落地（`b9aa262`），单测/合同测试通过，E2E 11 批 81/81 通过；不同作者并发与主网未验证，不代表已验收 |
| [Content 统一幂等改造方案](../../backend/content/改造方案-Content统一幂等-20261217-132934.md) | needs-review | 写侧迁出为 `POST /contents/sync`：200/4xx、`CONTENT_SYNC` 幂等、未归属 422；前端只保留草稿；替换实现设计 §5.1、§6、§7 的旧写侧表述 |
| [Contracts · Content v0.2.0](../../contracts/content/Contracts-Content-v0.2.0-20261217.md) | frozen v2 | `F-API-10` 请求/响应/错误码与 `transactions/sync` 内容路由迁出；读侧契约不变 |
| [Content 设计评审报告](评审报告-Content-v0.1.0-20261203-1328.md) | needs-review | 四份设计的交叉核对；2 个 P0、5 个 P1、3 个 P2，含 2026-12-03 用户裁决、未验证范围与下一步；实现落地状态见审查报告 §9.1 |
| [Content 设计审查报告](评审报告-Content设计审查-20261204-0759.md) | needs-review | 验收、状态/一致性、事务/功能符合性三轴审查；4 个 P0、22 个 P1、P2；2026-12-04 修复结果见 §9，实现落地状态、执行证据与仍未验证项见 §9.1 |
| [Content BDD 草案](../../contracts/acceptance/content.feature) | needs-review | 15 个设计级场景；`ACC-08` 以钱包广播成功 + OwnWord 写入 + 本地可读为准，不依赖 indexer/pending；legacy 场景按已登记例外可执行；`ACC-09` 第三方互通迁移后单独验收，不阻塞本轮；实现已落地并通过 E2E 81/81，但场景未接入 BDD 执行器，主网/第三方协议未验证 |
| [Content 代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md) | needs-review | `metanet4j-ownword` 中 Content 的分层、端口与持久化落位；只定义结构，不新增产品能力 |
| [核心认知 · Content](核心认知-Content.md) | 事实来源 | `Content`、`ContentRevision`、`REL-03`、`REL-04`、状态、界限、验收与待确认 |
| [共有核心认知](../核心认知-共有.md) | 事实来源 | 跨领域术语、不变量、协议互通与平台责任 |
| [上下文映射](../上下文映射-20261117-175100.md) | needs-review | Content 与 Wallet、Identity、Transaction、Chain Query、Explorer 的协作方向 |
| [子域清单](../子域清单.md) | needs-review | `SD-02` 的承载上下文、文档落点与缺口 |

## 历史实现依据

v0.2.0 两份内容设计（集成核心认知与真实集成设计）已于 2026-12-03 清理，历史内容追溯 Git 提交；当前设计见上表。`ownword.revision`、`ownword.rootTxid`、`ownword.previousTxid` 作为[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性)已正式登记的临时例外继续使用，当前接受范围见[实现设计](实现设计-Content-读取与投影-v0.1.0-20261203-1315.md) §5.2.3；仅限三个既有字段，不新增、不扩展，迁移关闭后失效；第三方互通迁移后单独验收。

## 未关闭的门禁

- Revision 公开协议迁移未关闭：目标协议、字段映射、第三方解析与测试向量由 Content 与 Contracts 在[核心认知 §12](核心认知-Content.md#12-待确认)的迁移设计中给出；关闭前不新增或扩展私有字段，legacy 三字段的继续接受是已登记例外，迁移关闭后失效。
- 公开媒体读取未关闭：支持格式、MIME、编码、载荷获取、作者签名归属与不可用状态见[核心认知 §12 第 6 条](核心认知-Content.md#12-待确认)。
- 作者归属只消费 Identity 的结论；Draft 归属、并发与多设备修订的现状与限制见领域设计 §7。
- 链上查询为支撑域：内容读取只读本地快照，Proof/确认缺失显示 `-` 或省略；读取不实时查链、不因链上查询失败阻塞或返回 502；异步补写另立任务。
