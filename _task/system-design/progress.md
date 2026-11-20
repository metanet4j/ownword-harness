# 当前进展

当前事项为 `identity-domain-review-remediation-v040`，状态 needs-review。已按四个子代理评审意见整改 Identity 的前端、后端领域设计和跨端契约；任务范围和证据见[feature_list.json](feature_list.json)。

## 当前产出

- [核心认知](spec/核心认知.md)：修正 §10.1 的 metanet4j 构造表述；§7.2 签名路径字段承接方改为 Backend Identity；§9.2.1 明确 IdentityStatus 派生端；§5.1.2 补 SD-10 广播边界。
- [Identity 前端领域设计](spec/domain/identity/领域设计-Identity-前端-v0.4.0-20261120-114539.md)：意图状态机收敛，补支撑域执行状态映射、账户切换 Journal 保留、同步/Artifact 读端口、SD-01、映射模式与 OQ。
- [Identity 后端领域设计](spec/domain/identity/领域设计-Identity-后端-v0.4.0-20261120-114539.md)：改为无可写聚合的只读投影型上下文；原交易同步归 Backend Transaction；补 IdentitySigningPath、AttributionEvidence、PENDING/STALE 状态和 network/scope 键。
- [Identity 跨端领域契约](spec/domain/identity/领域设计-Identity-v0.4.0-20261117-175100.md)：状态/端口改为索引；F-ID、ID-06/07/08、数据所有权和集成事件生产方按新分工修正。
- 前后端实现设计、Identity 入口、版本清单、core-principle 与 domain-design 的 skill/模板同步更新。

## 解决的问题

评审发现的主要阻断项：签名路径字段拆分后悬空、Backend Identity 与 Transaction 争抢原交易同步、IdentityStatus/IdentityResolution 两端各自判定、前端复制支撑域状态机、端口重复/缺失、核心 §10.1 与 §5.4 冲突。本次逐项收口，并更新了会继续制造同类问题的 skill/模板旧口径。

## 验证范围

- `feature_list.json` 可解析且 26 个事项 id 唯一；修改文档相对链接与锚点 0 缺失、围栏成对；`versions/v0.4.0.yaml` 可解析；`git diff --check`（CRLF-aware）通过。
- 未运行产品代码、原型、真实钱包、Java/TS 运行时或主网验证；本次仅文档与 skill/模板。

## 实施限制与下一步

前端实现中的 transport→IdentityResolution 映射、Journal 字段与现有 TypeScript 结构的逐项对应，以及后端证据引用与现有 Java/Mongo 的映射，仍需实现设计确认。Content、Artifact、Relationship、Explorer 尚未按同样方式整改。

唯一下一步：人工复核整改后的核心、前后端领域设计和跨端契约。
