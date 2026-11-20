# 当前进展

当前事项为 `responsibility-structure-v040`，状态 needs-review。已新增设计方、代码模块与 reference 的职责结构文档；任务范围和证据见[feature_list.json](feature_list.json)。

## 当前产出

- [职责结构](spec/职责结构.md)：三方结构图、三方定位、7 个代码子仓库定位、产品原型与设计系统定位、事实归属简表、四条边界规则、变更流向和检查点。
- [spec 入口](spec/README.md)：增加“职责结构”稳定入口。
- `backend/metanet4j-component` 采用已确认定位：围绕链上交易数据、关系与上链动作的后端组件总成；不保存内容草稿等非上链业务数据，当前仍包含通用文件、消息、缓存等基础设施及历史交易构造/广播路径。
- `designs/ownword-design-prototype` 定位为产品高保真交互原型，`designs/react-spectrum-s2` 定位为 Spectrum S2 设计系统资源副本；两者归设计方，不归代码模块。
- `reference/` 下 12 个外部资料目录逐项给出定位；`xLog-dev` 只在用户明确要求时参考架构、组件和实现，其中编辑器作为参考；版本、commit、tree、许可证与核对范围只引用 `reference/README.md` 和 `sources.lock.json`。

## 解决的问题

此前设计文档、代码子仓库和 `reference` 的职责只分散在 AGENTS、README 和子仓库说明中。现在用一页结构文档统一说明：设计方定义目标与验收，代码模块按设计实现并反馈证据，reference 提供上游事实；每类事实只有一个归属。

## 验证范围

- `feature_list.json` 可解析且 27 个事项 id 唯一；新文档无相对链接；只新增/修改文档与任务文件。
- 未运行产品代码、原型、真实钱包、Java/TS 运行时或主网验证；本次仅文档。

## 实施限制与下一步

职责结构文档尚未加入 `AGENTS.md` 或 `reference/README.md` 的交叉引用，等人工复核后再决定。代码按 DDD 重构后，再更新子仓库定位与“限界上下文 → 代码模块”映射。

唯一下一步：人工复核职责结构和子仓库定位。
