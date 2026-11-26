# 当前进展

当前事项为 `domain-merge-frontend-backend-v040`，状态 needs-review：Identity 三份领域设计已合并为一份，核心认知与上下文模型改为“一个领域一个上下文”，职责结构补充领域到代码仓库的说明。范围与证据见[feature_list.json](feature_list.json)。

历史事项 `identity-attribution-v040` 的证据保留如下。

历史事项为 `identity-attribution-v040`，状态 needs-review。已把“所有进入 OwnWord 业务模型的链上数据必须具备 identityKey 身份属性（协议显式字段或身份签名），并归属到唯一 BAP ID”写入核心认知，并明确 Identity 域是唯一的归属能力提供方；Content、Relationship、Artifact、Explorer 只消费归属结果。任务范围和证据见[feature_list.json](feature_list.json)。

## 当前产出

- [核心认知](spec/核心认知.md)：新增 `IdentityAttribution` 术语、目标 10、不变量 20/21、§5.2 归属能力、§6.4 身份属性一致性、§6.6 全链归属与 identityKey 身份属性、V-ID-06、ID-15、§10.6 责任、验收 25/26 与 §12.11。
- [Identity 跨端契约](spec/domain/identity/领域设计-Identity-v0.4.0-20261117-175100.md)：ID-15 端责任、归属验收与 §12.11 映射。
- [Identity 后端领域设计](spec/domain/identity/领域设计-Identity-后端-v0.4.0-20261120-114539.md)：`AttributeChainData`、D-BE-13、§7.6 归属结果、`IdentityAttributionReader` 与 OQ-BE-07。
- [后端实现设计](spec/backend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)：记录现有 AIP/ID/ALIAS/Post/ContentAuthors 能力与主网 `history-coverage-unknown`、协议覆盖缺口。
- [支撑域](spec/domain/supporting/领域设计-支撑域-v0.4.0-20261118-141904.md)、[上下文映射](spec/domain/上下文映射-v0.4.0-20261117-175100.md)：其他上下文只消费归属，不按地址/owner/creator 推断。
- [OpenAPI](spec/contracts/openapi/ownword.yaml)、[Identity BDD](spec/contracts/acceptance/identity.feature)：`attributionStatus`/`attributionBapId` 与 9 个归属场景（38 个），含显式字段一致、冲突与仅签名形式。
- [PRD v0.4.0](spec/prd/v0.4.0/设计文档v0.4.0-个人主页-20260918.md)、[前端领域设计](spec/domain/identity/领域设计-Identity-前端-v0.4.0-20261120-114539.md)：作者/端点只在归属通过后显示，未归属显示待核实。

## 代码现状

底层能力已有：`AipHelper.verifySign` 验签；`IdentityProtocol` 校验 BAP ID/ALIAS；`PostProtocol` 校验 Post AIP；`ContentAuthors` 从 ID 输出重建 root/轮换地址到 BapId 的映射，地址歧义返回 `null`；`ContentApi` 仅在 simulated 模式标为 verified，live 为 `history-coverage-unknown`。Social 记录的 MAP `bapID` 属显式字段，但尚未与签名归属比对；Post/Revision 无显式字段。

尚未统一：Follow/Friend 的显式 `bapID` 未与签名比对；Artifact/Binding 未接入归属；`metanet4j-component-bap` 的 `verifySig` 只按 root 地址验签，不是按签名时路径的通用验证。统一能力、显式字段一致性与主网历史覆盖登记为 §12.11/OQ-BE-07。

## 解决的问题

此前只有 OwnWord 发起的交易要求身份签名，且 Content/Relationship/Artifact 各自可能用签名地址、owner、creator 或自报 `bapId` 推断归属。现在统一为“一条链上业务数据最多一个 BapId 归属，无法验证就明确未归属”，并禁止用其他字段替代。

## 验证范围

- 修改文档相对链接与锚点可解析；OpenAPI YAML 可解析；`feature_list.json` 可解析且 30 个事项 id 唯一；Markdown 表格列数检查通过。
- 未运行真实交易向量、主网历史/checkpoint、Follow/Friend 与 Artifact 归属、浏览器或 Java/TS 运行时验证；本次仅文档。

## 文档收敛

`spec-identity-backend-doc-dedup`：删除 `spec/backend/领域设计-Identity-v0.1.0-20261117-165000.md`，后端 Identity 领域设计只保留[后端领域设计](spec/domain/identity/领域设计-Identity-后端-v0.4.0-20261120-114539.md)。旧草案把 TransactionSync、原交易持久化与 Profile 投影留在 Identity，与 v0.4.0 划给 Backend Transaction 的边界冲突，且缺 F-ID-06 可用性、ID-14 销毁、ID-15 全链归属，属并行结论而非历史记录。

旧草案独有内容核对后未另存：B01–B15 → [Identity BDD](spec/contracts/acceptance/identity.feature) 38 场景；INV-01~12 → 核心认知 §4/§6.6；R01–R06 → OQ-BE-01~07 与实现设计 §7；HTTP 表 → Contracts 与实现设计 §4；持久化 → 实现设计 §5；事件风暴与发布时序 → 支撑域设计 §4.2–4.4、§5、§6.1 与前端真实集成设计。原文保留于 Git 历史，`backend-identity-ddd-design-v010` 归档并指向取代文档。

## 后端领域设计重写

`backend-identity-domain-restructure`：[Identity 后端领域设计](spec/domain/identity/领域设计-Identity-后端-v0.4.0-20261120-114539.md)按七维模版重写，节序改为目的、结构、功能、关系、属性、状态、边界。

- 目的：`SD-01` 职责依据、支撑目标、与 Frontend Identity 分工、明确不追求。
- 结构：结构清单说明本上下文没有可写聚合，只有证据引用、可重建投影与只追加可用性记录；`D-BE-01~14`（新增 `IdentityAvailabilityView`）、稳定内核与可变策略、编号缺口。
- 功能：9 个命令、4 个查询、4 个无状态策略，每个命令含成功结果与失败分支（拒绝/取消/结果未知）。
- 关系：聚合内依附（不适用）、聚合间只读引用、上下文映射、13 个端口与分层依赖。
- 属性：识别方式、术语唯一性、8 条业务唯一约束、本地对象字段约束。
- 状态：8 层状态分开命名、证据状态图、20 条迁移责任、事件分类、操作状态与未知、归属结果四种取值。
- 边界：上下文边界、聚合边界与事务、模块归属与术语解释权、边界随六维变化。

同时修复原文档两处内部不一致：事件表补 `EV-ID-10`（端口已声明发布但事件表缺失）；`IdentityAvailabilityView` 补 `D-BE-14`。验收映射 32 条均引用 `identity.feature` 真实场景名。

## 子域清单

`subdomain-registry-v040`：新增[子域与上下文清单](spec/domain/子域清单.md)，作为 `SD-01~12` 的稳定索引。

- 子域索引：12 个子域各自的类型引用、承载上下文与设计承载；`SD-05` 无独立后端上下文，`SD-09~12` 不建 OwnWord 上下文，都写明理由。
- 上下文落点：12 个上下文逐行列出领域设计、实现设计与契约/BDD；Content、Artifact、Relationship、Reading 的前后端缺口显式登记。
- 跨域约束落点：身份签名、全链归属、可用性、销毁、编号与 Binding、模拟隔离、私钥边界、未知与不存在，只标执行与判定位置。
- 缺口：3 项待确认（`OQ-SD-01~03`）与 5 项文档缺口，均写拥有方与关闭证据。

入口同步：`spec/domain/README.md`、`spec/README.md`、上下文映射 §4 已加链接。

## 实施限制与下一步

已在 simulated 模式验证的作者归属不能提升为主网证明；主网归属在历史/checkpoint 覆盖关闭前保持 `history-coverage-unknown`。未归属数据不得进入个人主页、关系人数或身份时间线。

唯一下一步：人工复核全链归属规则与 Identity 能力边界，再以各协议真实交易向量关闭 §12.11。

## Identity 领域设计合并前后端

`domain-merge-frontend-backend-v040`：[Identity 领域设计](spec/domain/identity/领域设计-Identity-v0.4.0-20261126-150643.md)由原跨端契约、前端领域设计、后端领域设计合并而成，按七维组织，一个领域一个上下文。

- 合并覆盖三份输入的全部 76 个编号与 21 个端口；本地对象统一为 `D-ID-01~21`、待确认统一为 `OQ-ID-01~13`，文末附迁移表；验收映射 A1–A46；运行位置用 `Wallet` / `OwnWord` / `Indexer` 表达，不再分前后端。
- [核心认知-共有](spec/domain/核心认知-共有.md) §5.1.2 改为 8 个领域上下文（Wallet、Identity、Content、Artifact、Relationship、Explorer、Transaction、Chain Query），§5.2 能力表按领域重写；[上下文映射](spec/domain/上下文映射-v0.4.0-20261117-175100.md)、[子域清单](spec/domain/子域清单.md)、[Domain 入口](spec/domain/README.md)、[spec 入口](spec/README.md)同步。
- [职责结构](spec/职责结构.md) 新增“领域与代码仓库”：8 个领域由各自代码仓库实现；现有 `frontend/`、`backend/` 子仓库标为当前基线，领域仓库命名与拆分待确认。
- 原三份 Identity 设计保留原位并标注 superseded，避免断链并保留追溯；原 `核心认知.md` 标注已拆分，入口改指共有与领域核心认知。
- 验证：502 条相对链接与锚点可解析；合并文档 46 张表列数一致、6 个围栏成对；三份输入编号 0 缺失；`versions/v0.4.0.yaml` 可解析并移除前后端分册键。

唯一下一步：人工评审合并后的 Identity 领域设计与 8 上下文模型，确认领域仓库命名与拆分方案。
