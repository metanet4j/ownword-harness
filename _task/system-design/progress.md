# 当前进展

当前事项为 `identity-domain-frontend-backend-v040`，状态 needs-review。本次只拆分 Identity：新增前端、后端两份领域设计，并把原跨端共享文档收缩为契约；任务范围和证据见[feature_list.json](feature_list.json)。

## 当前产出

- [Identity 前端领域设计](spec/domain/identity/领域设计-Identity-前端-v0.4.0-20261120-114539.md)：会话、意图、Review、Journal、Draft、前端端口与意图状态机；EV-ID-01~03 领域事件。
- [Identity 后端领域设计](spec/domain/identity/领域设计-Identity-后端-v0.4.0-20261120-114539.md)：BapIdentity 聚合、TransactionEvidence、验签归属、Identity/Profile 投影、同步与投影状态、后端端口。
- [Identity 跨端领域契约](spec/domain/identity/领域设计-Identity-v0.4.0-20261117-175100.md)：上下文边界、F-ID 端归属、模型分工、共享规则、状态分工、集成事件、端口归属和验收映射。
- [Identity 领域入口](spec/domain/identity/README.md)、[Domain 入口](spec/domain/README.md)、[前端入口](spec/frontend/identity/README.md)、[后端入口](spec/backend/identity/README.md)与两份实现设计已更新链接和职责表述。

## 解决的问题

原 Identity 领域设计把前后端的会话、聚合、端口、状态和事件放在同一份文档里，前端实现与后端实现只能在文档底部各自解释。现在按执行端拆成两个上下文：前端围绕用户意图、Review、执行恢复和本地状态；后端围绕原交易验签、历史归属、同步和可重建投影。跨端只保留契约与验收，不再承载任一端的聚合或端口。

## 验证范围

- `feature_list.json` 可解析且 25 个事项 id 唯一；修改文档相对链接与锚点 0 缺失、围栏成对；`git diff --check` 通过。
- 新增前端领域设计 202 行、后端领域设计 197 行，跨端契约 148 行；核心认知只改 §7.11 的事件归属措辞。
- 未运行产品代码、原型、真实钱包、Java/TS 运行时或主网验证；本次仅文档改动。

## 实施限制与下一步

前端 DTO、Journal 结构与现有 TypeScript 实现的具体映射，以及后端旧草案中 Artifact/Content/Explorer 边界的取舍，仍需在实现设计中确认。Content、Artifact、Relationship、Explorer 尚未按同样方式拆分。

唯一下一步：人工复核前后端 Identity 领域设计的聚合、状态和端口切分。
