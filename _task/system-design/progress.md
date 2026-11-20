# 当前进展

当前事项为 `identity-domain-role-separation-v040`，状态 needs-review。已按方案 A 把聚合归属、钱包路径字段、操作分流与恢复、端口和内部事件从核心认知移入 Identity 领域设计；任务范围和证据见[feature_list.json](feature_list.json)。

## 当前产出

- [核心认知](spec/核心认知.md)：§5.2 改为跨端能力边界；§7.2 把 E-ID-01 定义为产品实体并迁出钱包路径字段；§7.11 只保留集成事件；§9.2.4 只保留产品约束；删除三个下游链接。
- [Identity 领域设计](spec/domain/identity/领域设计-Identity-v0.4.0-20261117-175100.md)：新增聚合结构、D-ID-01~03 本地对象、钱包路径字段、§6.3 分流表、§7 领域事件定义和 §8 端口映射。
- [Domain 入口](spec/domain/README.md)、[spec 入口](spec/README.md)、[ADR-001](spec/decisions/ADR-001-统一产品版本与文档职责-20261117-175100.md)、[domain-design 技能](../../.agents/skills/domain-design/SKILL.md)、[Identity 入口](spec/domain/identity/README.md)、[前端入口](spec/frontend/identity/README.md)、[后端入口](spec/backend/identity/README.md)、[后端实现设计](spec/backend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)、[ADR-002](spec/decisions/ADR-002-交易执行归属钱包-20261119-140000.md)、[历史草案](spec/backend/领域设计-Identity-v0.1.0-20261117-165000.md)同步职责表述。

## 解决的问题

核心认知原先把 Identity 的聚合根、钱包路径字段、端口名、恢复步骤和内部事件都写成产品事实；Identity 领域设计只剩引用。方案 A 把上下文决策迁回领域：核心保留共享实体、属性、状态、不变量和集成事件；领域负责聚合、本地对象、内部事件、端口与用例编排。

## 验证范围

- `feature_list.json` 可解析且 24 个事项 id 唯一；修改文件中相对链接与锚点 0 缺失、围栏成对；`git diff --check` 通过。
- 核心认知 911 行，Identity 领域 233 行。
- 未运行产品代码、原型、真实钱包、Java/TS 运行时或主网验证；本次仅文档改动。

## 实施限制与下一步

Content、Artifact、Relationship、Explorer 的端口仍在核心能力边界中按能力描述，待各自领域设计建立后再细化；ID-A02~A04 迁出后保留不复用，编号缺口是否登记待复核。

唯一下一步：人工复核 A 的职责切分与领域文档结构。
