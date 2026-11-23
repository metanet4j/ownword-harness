# 当前进展

当前事项为 `frontend-domain-design-consistency-v040`，状态 needs-review。已把设计一致性作为前端领域设计的必填边界约束；任务范围和证据见[feature_list.json](feature_list.json)。

## 当前产出

- [Identity 前端领域设计](spec/domain/identity/领域设计-Identity-前端-v0.4.0-20261120-114539.md)：新增 §8.1 设计一致性约束，覆盖 Review/状态/错误/取消/未知文案、S2 组件与 Token、标识展示、主题/语言、无障碍；验收映射新增四项。
- [domain-design 技能](../../.agents/skills/domain-design/SKILL.md)：边界维要求前端上下文写设计一致性约束，交付检查增加对应项。
- [七维模版](../../.agents/skills/domain-design/references/domain-design-template.md)：新增 Frontend 设计一致性小节；[七维要点](../../.agents/skills/domain-design/references/domain-essentials.md)补两条反模式。
- [Domain 入口](spec/domain/README.md)：要求前端领域设计引用核心 §10.5 与设计系统指南，不复制视觉规范。

## 解决的问题

此前前端领域设计只写会话、意图、状态和端口，设计一致性留在设计总指南或实现设计中，跨页面容易出现组件、文案、状态和标识展示漂移。现在把设计一致性写成前端领域的边界约束和验收项，同时不把视觉规范搬进领域文档。

## 验证范围

- `feature_list.json` 可解析且 28 个事项 id 唯一；修改文档相对链接可解析；只修改文档与 skill/模板。
- 未运行浏览器、原型、真实钱包、Java/TS 运行时或主网验证；本次仅文档。

## 实施限制与下一步

当前只对 Identity 前端上下文落地；Content、Artifact、Relationship、Reading 是否复用同一设计一致性约束待人工复核。设计一致性的具体视觉实现仍以设计总指南、Spectrum S2 和当前版本设计文档为准。

唯一下一步：人工复核前端领域设计的设计一致性约束与验收项。
