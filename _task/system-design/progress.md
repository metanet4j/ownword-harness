# 当前进展

当前事项为 `frontend-domain-design-consistency-v040`，状态 needs-review。已把数据一致性作为前端领域设计的必填边界约束；设计一致性归设计系统说明，不再写入领域设计。任务范围和证据见[feature_list.json](feature_list.json)。

## 当前产出

- [Identity 前端领域设计](spec/domain/identity/领域设计-Identity-前端-v0.4.0-20261120-114539.md)：新增 §8.1 数据一致性约束，覆盖数据来源分层、同一 operationId 的意图/Journal/页面一致、缓存与后端回读、账户切换隔离、写入回读、多笔子操作和 Draft 边界；验收映射同步新增数据一致性项。
- [domain-design 技能](../../.agents/skills/domain-design/SKILL.md)：边界维要求前端上下文写数据一致性约束，交付检查同步。
- [七维模版](../../.agents/skills/domain-design/references/domain-design-template.md)：新增 Frontend 数据一致性表；[七维要点](../../.agents/skills/domain-design/references/domain-essentials.md)补两条反模式。
- [Domain 入口](spec/domain/README.md)：要求前端领域设计写数据一致性；设计系统负责组件/Token/交互/无障碍一致性，不在领域重复。

## 解决的问题

此前前端领域设计只写会话、意图、状态和端口，本地缓存、Journal、页面显示和后端回读之间可能出现矛盾或旧数据覆盖新事实。现在把数据一致性写成边界约束和验收项；设计一致性仍由设计系统和版本设计文档负责，不在领域文档重复。

## 验证范围

- `feature_list.json` 可解析且 28 个事项 id 唯一；修改文档相对链接可解析；只修改文档与 skill/模板。
- 未运行浏览器、原型、真实钱包、Java/TS 运行时或主网验证；本次仅文档。

## 实施限制与下一步

当前只对 Identity 前端上下文落地；Content、Artifact、Relationship、Reading 是否复用同一数据一致性约束待人工复核。设计一致性的具体实现仍以设计总指南、Spectrum S2 和当前版本设计文档为准。

唯一下一步：人工复核前端领域设计的数据一致性约束与验收项。
