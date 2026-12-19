# OwnWord 设计与开发指南

> **当前设计目标：v1.0.0，状态 needs-review，不代表已经发布。** [版本基线清单](versions/v1.0.0.yaml)记录原型、前端、后端、E2E 的当前证据及未关闭门禁；`versions` 是产品版本，不是 Maven/npm 依赖版本。

## 从哪里开始

1. [共有核心认知](domain/核心认知-共有.md)与各领域核心认知：产品事实和跨版本不变量的**唯一权威来源（SSOT）**。
2. [v1.0.0 PRD 入口](prd/v1.0.0/设计文档-OwnWord-v1.0.0-20261219-105000.md)：全版范围、模块索引和验收编号；[Content v1.0.0 设计](prd/v1.0.0/content/设计文档-Content多媒体管理-v1.0.0-20261211-101700.md)定义媒体、Tags、Social 与评论页面。
3. [领域设计入口](domain/README.md)：引用核心认知的模型和状态，描述聚合归属、用例编排、端口与验收映射。
4. [契约入口](contracts/README.md)：API、协议验证、OpenAPI 与 BDD 验收映射。
5. [Identity 前端](frontend/identity/README.md)、[Content 前端](frontend/content/README.md)、[Artifact 前端](frontend/artifact/README.md)、[Relationship 前端](frontend/relationship/README.md)与[后端入口](backend/content/README.md)：各代码仓库的实施与验证落点。
6. [架构决策](decisions/README.md)与[统一版本清单](versions/v1.0.0.yaml)：决策、待决问题及交付进度。
7. [职责结构](职责结构.md)：设计方、代码模块与 reference 的定位、子仓库职责和事实归属。

## 当前实现状态

- Identity：创建、编辑、公开读取与 Security/Rotation 已实现；D2 已冻结方案 C、r6 A01–A03 与 profile/轮换去快照设计，代码待 I2 落地。
- Content：Markdown 发布、Revision、Reader/History/Share、统一 `/contents/sync` 与 Review 无快照已实现；D3 媒体/Tags 已评审通过，D4 Social/Comment 契约与评论树设计待评审。
- Artifact：CREATE/BIND/REMOVE、BAP 归属、BAP→BAP 转移、双签名与只读回执已实现；D1 已冻结 `OWB2|` 目标契约，旧 BIND 迁移、库存 held 与轮换验签待 I1 修补。
- Relationship：Follow/Unfollow、Friend 申请/接受、公开名单与 Review 无快照已实现。
- Explorer：公开主页、内容流、类型筛选、Following/Followers 已实现；D5 已交付媒体/Tags/Social/Comment 整合、Find 几何与 E2E 基线设计，待评审。
- E2E：`frontend/ownword-e2e` 记录 65 pass / 0 fail / 0 skip；v1.0.0 新增场景尚未执行。

## 版本原则

- **一个 OwnWord 产品目标版本**，目前为 `v1.0.0`；Domain、Contracts、Frontend、Backend 文档共同服务该目标。
- 各模块的设计审批、实现、模拟验证、真实集成与主网验收状态分别记录；同属 v1.0.0 不等于全部生产验收通过。
- 已批准的旧能力继续沿用，不因目标版本提高而复制或重写没有变化的领域事实。
- 发布前将文档主仓、原型、前端、后端与 E2E 的完整 Git SHA 写入清单；审批前 `specSnapshot` 为空。
- 独立 Git 仓库保留自身构建与依赖版本，与 OwnWord 产品目标版本分离。
- 新独立设计 Markdown 保留时间戳；各目录使用不随版本变动的 `README.md` 做稳定入口。

## 文档职责与实现顺序

`核心认知 → PRD → Domain → Contracts → Frontend/Backend Implementation → BDD/集成证据`。

核心认知定义稳定产品事实；PRD 描述用户任务；Domain 负责聚合归属、用例编排和职责分配；Contracts 描述系统交互；Frontend/Backend 描述各代码仓库的实现映射。实际执行状态和证据写验收报告与任务 harness，不在设计正文中预填通过。

## 当前关键决策

- [ADR-002：交易执行归属钱包](decisions/ADR-002-交易执行归属钱包-20261119-140000.md)：交易构造、签名、广播由 Yours Wallet 完成；自定义 B/MAP/AIP 能力必须实际验证。
- [ADR：Review 无快照](decisions/ADR-Review无快照-20261218-170000.md)：Review 当前值、后端状态权威、仅 Content 草稿持久化。
- [实施计划](../../develop-spaces/v1.0-refactor/doc/实施计划-v1.0.0原型新增-20261218-231217.md)：D0–D5 设计、I0–I6 开发与 E2E。
- [v1.0.0 任务 harness](../../develop-spaces/v1.0.0/feature_list.json)：唯一进行中事项、基线与证据。

## 未关闭门禁

主网广播、生产 Indexer、编号源、reorg、真实钱包扩展、Artifact Transfer 私有协议治理、ADR-002 钱包编码能力、Content 媒体上限/MIME、Tags/Social/Comment Contracts 与人工复核均未关闭；不得把原型、测试钱包或本地数据库结果写成生产通过。
