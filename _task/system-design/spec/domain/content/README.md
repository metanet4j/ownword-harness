# Content 领域入口

> 不属于当前 v0.1.0 Identity-only 产品交付范围；范围见[当前版本清单](../../versions/v0.1.0.yaml)。本入口只做导航，产品事实以核心认知为准；评审通过前保持 `needs-review`。

## 当前入口

| 文档 | 状态 | 说明 |
| --- | --- | --- |
| [Content 领域设计](领域设计-Content-v0.1.0-20261203-1315.md) | needs-review | 七维领域设计：目的、结构、功能、关系、属性、状态、边界；含 §11 第 7/8/9 项验收映射与 10 项待确认 |
| [Content 实现设计（读取与投影）](实现设计-Content-读取与投影-v0.1.0-20261203-1315.md) | needs-review | 同步写侧的内容投影，以及单条、作者列表、修订版本三条读侧路径；记录当前实现状态，不代表已验收 |
| [Content 设计评审报告](评审报告-Content-v0.1.0-20261203-1328.md) | needs-review | 四份设计的交叉核对；2 个 P0、4 个 P1、2 个 P2，含未验证范围与下一步 |
| [Content BDD 草案](../../contracts/acceptance/content.feature) | needs-review | 7 个设计级场景；`@requires-revision-protocol` 阻塞项不作通过证据 |
| [Content 代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md) | needs-review | `metanet4j-ownword` 中 Content 的分层、端口与持久化落位；只定义结构，不新增产品能力 |
| [核心认知 · Content](核心认知-Content.md) | 事实来源 | `Content`、`ContentRevision`、`REL-03`、`REL-04`、状态、界限、验收与待确认 |
| [共有核心认知](../核心认知-共有.md) | 事实来源 | 跨领域术语、不变量、协议互通与平台责任 |
| [上下文映射](../上下文映射-20261117-175100.md) | needs-review | Content 与 Wallet、Identity、Transaction、Chain Query、Explorer 的协作方向 |
| [子域清单](../子域清单.md) | needs-review | `SD-02` 的承载上下文、文档落点与缺口 |

## 历史实现依据（v0.2.0）

- [v0.2.0 集成核心认知](../../frontend/content/集成核心认知v0.2.0-20261014-215514.md)：内容闭环的实现边界、来源隔离与恢复要求。
- [v0.2.0 真实集成设计](../../frontend/content/设计文档v0.2.0-内容真实集成-20261014-215514.md)：页面、接口、存储与实施映射。

两份文档描述 v0.2.0 的已批准方案与本地验收记录，继续作为历史依据，不替代当前领域设计。文中 `ownword.revision`、`ownword.rootTxid`、`ownword.previousTxid` 已标记 legacy，只描述现状，不扩展，不作为新实现或新发布依据。

## 未关闭的门禁

- Revision 公开协议迁移未关闭：目标协议、字段映射、第三方解析与测试向量由 Content 与 Contracts 在[核心认知 §12](核心认知-Content.md#12-待确认)的迁移设计中给出；关闭前新 Revision 不依赖私有字段。
- 公开媒体读取未关闭：支持格式、MIME、编码、载荷获取、作者签名归属与不可用状态见[核心认知 §12 第 6 条](核心认知-Content.md#12-待确认)。
- 作者归属只消费 Identity 的结论；Draft 归属、并发与多设备分支的现状与限制见领域设计 §7。
