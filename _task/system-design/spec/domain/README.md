# 共享领域设计（Domain）

本目录是各领域共用的用例与领域协作入口。**术语、产品实体/属性、关系、业务状态、跨上下文集成事件和不变量以[共有核心认知](核心认知-共有.md)与各领域核心认知（`domain/<领域>/核心认知-*.md`）为唯一权威；领域文件引用定义，负责聚合归属、用例编排、内部领域事件、上下文责任、端口与验收映射。**

限界上下文按领域划分，每个领域一个上下文；运行时与代码仓库划分见[职责结构](../职责结构.md)，边界定义见[核心认知 §5.1.2](核心认知-共有.md#512-限界上下文)。

子域编号 `SD-01~12`、承载上下文、设计/实现/契约文档落点与缺口见[子域与上下文清单](子域清单.md)；本 README 只做导航。

## 设计入口

上下文只使用领域简称（Wallet、Identity、Content、Artifact、Relationship、Explorer、Transaction、Chain Query）；代码仓库中的前端、后端实现设计不作为上下文。

| 子域 | 上下文 | 当前领域入口 | 状态 |
| --- | --- | --- | --- |
| 全局 | — | [上下文映射](上下文映射-20261117-175100.md) | 待评审 |
| Identity（SD-01） | Identity | [Identity 领域设计](identity/领域设计-Identity-v0.1.0-20261126-150643.md) | 已合并前后端设计，待评审 |
| Content（SD-02） | Content | [领域入口](content/README.md) | 当前七维领域设计已建，待评审；Revision 公开协议迁移未关闭 |
| Artifact（SD-03） | Artifact | [领域设计](artifact/领域设计-Artifact-v0.1.0-20261205-145354.md) | BAP 归属/转移主链路已实现并 E2E；D1 已冻结 OWB2 目标契约，迁移与库存待 I1 |
| Relationship（SD-04） | Relationship | [领域入口](relationship/README.md) | Follow/Friend 已实现，Review 无快照已合入；生产协议验证仍开放 |
| Explorer（SD-05） | Explorer | [核心认知](explorer/核心认知-Explorer.md) | 公开主页已实现；v1.0.0 媒体/Tags/Social/评论整合待设计 |
| 支撑能力（SD-06~10、SD-12） | Wallet / Transaction / Chain Query（SD-12 不建上下文） | [支撑域](supporting/README.md) | 基于本地源码划分职责与实施缺口，待评审 |

## 编写规范

- 领域设计按七维组织：目的、结构、功能、关系、属性、状态、边界。结构、各维判据与交付检查按 [domain-design 技能](../../../../.agents/skills/domain-design/SKILL.md)；可复制骨架见[七维模版](../../../../.agents/skills/domain-design/references/domain-design-template.md)。
- 一个领域一个上下文；运行时与代码仓库划分见[职责结构](../职责结构.md)。
- 统一使用核心认知中的 `BapIdentity / BapProfile / BapId / BapNFT / IdentityNFTBinding` 等术语。
- 稳定的实体/值对象、字段约束、关系基数、业务状态机、跨上下文集成事件的可信度和异常边界先定义于核心认知；聚合归属、端口、用例编排、内部领域事件和上下文本地对象由 Domain 定义。Domain 按编号/章节引用核心认知，写用例如何调用端口、分配责任及映射验收，不维护第二份产品定义表。
- 领域设计中涉及本地会话与交互的，必须写数据一致性约束（本地会话、意图、Journal、Draft、缓存、后端回读、账户切换、部分成功）；组件/Token/交互/无障碍的一致性归设计系统说明，不在领域重复。
- DTO 字段/状态转换和代码调用归各代码仓库的实现设计（Frontend/Backend），实现接口归 Contracts；Domain 不写 React Hook、Spring Controller 或 Mongo 集合细节。
- 领域设计不自动成为生产验证；协议未查实标注「待验证」，附负责人和关闭证据。
- 新需求影响全局事实时先评审[共有核心认知](核心认知-共有.md)，影响契约时同步[Contracts](../contracts/README.md)和实现设计。
- 对每个领域保持 `README.md` 稳定入口；新增独立设计文件按仓库规则带时间戳，批准前保留 `needs-review`。
