# OwnWord 统一版本基线

- **当前产品目标**：[v1.0.0.yaml](v1.0.0.yaml)，状态 `needs-review`，尚未锁定为正式发布。
- v1.0.0 覆盖 Identity、Artifact、Content（Markdown、媒体、Tags、Social/Comment）、Relationship 与 Explorer 公开页面；Review 无快照与后端状态权威适用于全部模块。
- 本目录的版本号是 **OwnWord 产品目标版本**，并非 `package.json`、Maven POM 或独立子仓库的构建版本。
- 一次产品版本涵盖 PRD、共享领域模型、HTTP/BDD 契约、前端/后端实现设计、原型和验收；各交付状态分别维护。
- 一个版本可以沿用此前已核实且未变更的能力，不重复复制已批准的领域规则。
- 支撑域沿用同一规则：领域、上游依据和前后端实现各有当前文档，由 Manifest 关联；SDK/Maven 版本只用于锁定实际依赖组合。
- 发布前填充 `specSnapshot` 的不可变 Git SHA/Tag，核实原型、前端、后端与 E2E 的完整提交和测试证据。当前只记录可核实的观察基线，不表示整版已通过主网验收。
- 产品目标变更时更新本目录清单；被移除目标的历史通过 Git 提交追溯，不再保留可点击的旧清单。

相关决策：[ADR-001](../decisions/README.md)；文档导航：[spec README](../README.md)。
