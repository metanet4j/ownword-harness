# OwnWord 设计与开发指南

> **当前设计目标：v0.1.0（Identity + Artifact 设计，待评审，不代表已经发布）。** [版本基线清单](versions/v0.1.0.yaml)记录原型、前端、后端当前证据及实际 Git 提交；`versions` 是产品版本，不是 Maven/npm 依赖版本。v0.4.0 目标已于 2026-12-02 移除。

## 从哪里开始

1. [共有核心认知](domain/核心认知-共有.md)与各领域核心认知（`domain/<领域>/核心认知-*.md`）：产品事实和跨版本不变量的**唯一权威来源（SSOT）**；原统一核心认知已移入 `Archive/product/` 并标为过期只读，按工作区规则不读取归档内容，追溯走 Git 历史。
2. [PRD v0.1](prd/v0.1/设计文档v0.1.md)：当前 v0.1.0 目标的产品范围与原型验收，覆盖 Wallet、Identity 与 Artifact；v0.4.0 PRD 属历史资料，历史版本见 [PRD 目录](prd/)。
3. [领域设计入口](domain/README.md)：引用核心认知的模型和状态，描述聚合归属、上下文责任、用例编排、端口与验收映射；由各领域实现共同遵循。子域与上下文的对照见[子域清单](domain/子域清单.md)。
4. [契约入口](contracts/README.md)：当前 API、协议验证的契约状态和 BDD 验收映射。
5. [前端仓库实现入口](frontend/identity/README.md)和[后端仓库实现入口](backend/identity/README.md)：领域用例如何在各自代码仓库中实施、验证和恢复；Content 结构重构的后端设计见 [backend/content](backend/content/README.md)，Artifact 的前后端实现设计见 [frontend/artifact](frontend/artifact/README.md) 与 [backend/artifact](backend/artifact/README.md)（属于 v0.1.0 设计范围，当前无实现）。
6. [架构决策](decisions/README.md)与[统一版本清单](versions/v0.1.0.yaml)：明确决策、待决问题及交付进度。
7. [职责结构](职责结构.md)：设计方、代码模块与 reference 的定位、子仓库职责和事实归属。

Content 当前设计（不属于 v0.1.0 交付范围）：[领域设计](domain/content/领域设计-Content-v0.1.0-20261203-1315.md)、[读取与投影实现设计](domain/content/实现设计-Content-读取与投影-v0.1.0-20261203-1315.md)、[前端实现设计](frontend/content/实现设计-Content-v0.1.0-20261203-1315.md)、[后端代码结构设计](backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)；评审结论见[Content 设计评审报告](domain/content/评审报告-Content-v0.1.0-20261203-1328.md)与[Content 设计审查报告](domain/content/评审报告-Content设计审查-20261204-0759.md)（§9.1 记录实现状态），验收草案见 [content.feature](contracts/acceptance/content.feature)（15 个设计级场景；`ACC-09` 第三方互通迁移后单独验收，不阻塞本轮），验收执行清单与状态见[Content 修订单线与签名前检查验收清单](contracts/acceptance/验收清单-Content修订单线与签名前检查-20261203-1813.md)（`BE-01`～`BE-17`、`FE-01`～`FE-22`；状态列区分通过层级/部分验证/未执行；19 个前端既有失败已修复）。本轮后端实现提交 `b9aa262`、前端 `0506ad2`（含 `532b43a`/`7fb08e5`）；后端 HTTP/DB E2E 11 批 81/81、前端真实 API 61/61 已通过。主网验证、OpenAPI 持久化生成、不同作者并发固定 201+409、第三方协议与部分浏览器场景仍未执行，故文档仍为 needs-review，不代表内容功能已验收。

Artifact 当前设计（产品目标 `v0.1.0`）：[核心认知](domain/artifact/核心认知-Artifact.md)、[七维领域设计](domain/artifact/领域设计-Artifact-v0.1.0-20261205-145354.md)、[BAP 归属与转移方案](backend/artifact/改造方案-Artifact-BAP转移与归属-20261217-171608.md)、[Contracts v0.3.0](contracts/artifact/Contracts-Artifact-v0.3.0-20261217.md)（draft）、[后端实现设计](domain/artifact/实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md)、[前端实现设计](frontend/artifact/实现设计-Artifact-v0.1.0-20261205-145354.md)、[评审报告](domain/artifact/评审报告-Artifact设计-20261205-163449.md)；入口见 [domain/artifact](domain/artifact/README.md)。创建/读取/幂等/结果页已实现；BAP 归属与转移为 needs-review：CREATE 创建者 BAP 为初始 owner，TRANSFER 为 BAP→BAP 并强制 BAP 身份签名，BIND 只选 Current；接收地址使用 BAP 当前可签名 Artifact 地址（默认 signing，不使用 root）。编号查询（SUP-10）、BAP 转移签名封装与地址接口仍未闭环；验收映射见领域设计「验收映射」。

## 版本原则

- **一个 OwnWord 产品目标版本**，目前为 `v0.1.0`（Identity + Artifact 设计）；Domain、Contracts、Frontend、Backend 文档共同服务该目标。其中 Frontend、Backend 是各自代码仓库的实现设计，不作为领域上下文。不另行发明领域语义版本号。
- 各模块的**设计审批、实现、模拟验证、真实集成与主网验收状态分别记录**。同属 `v0.1.0` 不等于同一天完成，更不等于全部生产验收通过。
- 已批准的旧能力继续沿用，不因目标版本提高而复制或重写没有变化的领域事实。
- 发布前将所用**文档主仓、原型、前端及后端组件的完整 Git SHA** 写入清单；审批前 `specSnapshot` 为空，不误标为已锁定的发布基线。
- 独立 Git 仓库保留自身的构建与依赖版本（例如 `package.json`、Maven `pom.xml`），与 OwnWord 产品目标版本分离。
- 新独立设计 Markdown 继续保留时间戳；各目录使用不随版本变动的 `README.md` 做稳定入口。历史文件原则上留原位并标注作用；按用户要求归档的核心认知移入 `Archive/`，入口和受影响文档必须说明归档状态与当前路径，需要追溯时走 Git 历史。

## 工程现状与开发边界

以下 Content、公开主页等历史实现记录保留作证据，不属于 v0.1.0 范围；Artifact 设计属于 v0.1.0，但当前无业务实现。

- [Identity v0.1.0 PRD](prd/v0.1/设计文档v0.1.md)与[Frontend Identity v0.1.0 实现设计](frontend/identity/实现设计-Identity-v0.1.0-20261202-165946.md)对应当前身份闭环；旧真实集成设计已于 2026-12-02 删除，历史见 Git。
- Content 当前设计见[frontend/content](frontend/content/README.md)与[backend/content](backend/content/README.md)；v0.2.0 两份内容设计已于 2026-12-03 清理，历史追溯 Git；真实钱包扩展、公共历史及主网发布仍有门禁。
- Artifact 当前设计见[domain/artifact](domain/artifact/README.md)、[frontend/artifact](frontend/artifact/README.md)与[backend/artifact](backend/artifact/README.md)；创建/读取/幂等/结果页已实现，BAP 归属与转移为 needs-review；编号查询、BAP 转移签名封装、地址接口与重组处理仍未闭环。
- [Frontend Tailwind-first 迁移计划](frontend/Tailwind迁移计划-20261202-180433.md)：OwnWord 自写 UI 样式迁移到 Tailwind utility，S2 控件保留官方实现；待 review。
- 历史 PRD（[Artifact v0.3.0](prd/v0.3.0/设计文档v0.3.0-20260918-215142.md)、[公开主页 v0.4.0](prd/v0.4.0/设计文档v0.4.0-个人主页-20260918.md)）以原型为主，生产链上契约不能从样例推断。
- 原型仓库、前端仓库和后端组件仓库为独立 Git 仓库；提交关系及当前核查值见[版本清单](versions/v0.1.0.yaml)，不使用根仓库 HEAD 冒充全部工程状态。

## 文档职责与实现顺序

`核心认知 → PRD → Domain → Contracts → Frontend/Backend Implementation → BDD/集成证据`。

核心认知定义稳定的产品实体、属性、关系、业务状态、跨上下文集成事件和约束；PRD 描述用户任务；Domain 引用这些定义，并负责聚合归属、用例编排、内部领域事件、端口与职责分配；Contracts 描述系统交互的可验证输入输出；Frontend/Backend 文档描述各自代码仓库的实现映射。其他文档不维护第二份模型或状态定义。涉及变更时先更新核心事实并核对用例和 API 兼容性，再改应用代码；验证证据的状态来自[_task/system-design/feature_list.json](../feature_list.json)及各版本验收报告。

**Identity 与支撑边界**：[支撑域设计](domain/supporting/README.md)按 Yours Wallet 与 SDK 源码明确身份管理、交易签名/提交、链状态和 Ordinal 查询职责。[Identity 技术 Review](domain/identity/评审报告-Identity-v0.4.0-20261118-103500.md)中的独立初始化资格方案已按钱包管理边界修订；当前设计不再要求 OwnWord 自建 Root 控制型初始化协议。钱包实际集成、历史验签、提交恢复及主网门禁仍待实证。

支撑域入口按领域语义、上游接入依据、钱包实现和 Java 实现分层导航；HTTP 路径、凭据与源码取证归 Contracts，跨仓库调用与代码示例归各自实现设计。版本含义与发布快照遵循[统一版本规则](versions/README.md)。

**Review 无快照改造**：2026-12-18 决策见 [ADR-Review无快照](decisions/ADR-Review无快照-20261218-170000.md)；模块文档在 `frontend/{artifact,identity,content,relationship,supporting}/改造说明-Review无快照-20261218-170000.md`。

**当前待评审**：v0.1.0 目标与清单（Identity + Artifact 设计）、重命名后的简化设计文档、Identity 领域边界（已合并前后端设计）、身份本地可用性（停用/启用）、协议销毁（DESTROYED）、全链业务数据身份归属与数据维护边界、Binding 公共协议和 Mainnet 验收缺口；Artifact 的核心认知、七维领域设计与前后端实现设计（2026-12-05，needs-review，协议闭环前不代表可实施契约）。v0.4.0 清单已删除，相关文档只作历史资料。设计编写完成不自动将任何任务标为 `done`。
