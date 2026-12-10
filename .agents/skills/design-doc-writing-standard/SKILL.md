---
name: design-doc-writing-standard
description: 编写后端服务或模块的实现设计文档；用户要求“功能设计文档”或“后端设计文档”时使用。不用于 PRD、领域设计、原型设计。
---

## 目标

产出可直接支持上线决策、减少追问的文档：以决策为中心，内容可度量、可验证、可落地。

## 开工

1. 先读根 `AGENTS.md`、`_task/system-design/AGENTS.md`、`feature_list.json`、`progress.md`，再读核心认知、相关 PRD、Domain 与 Contracts。信息不足或来源冲突时列待确认，不自行补规则。
2. 确认落盘位置：`_task/system-design/spec/backend/<上下文>/实现设计-<模块>-<版本>-<YYYYMMDD-HHMMSS>.md`；不改 `spec/` 之外的目录，不覆盖既有文档。
3. 设计评审默认只读；需要写文件时按任务授权执行，未授权先询问。

## 设计原则
禁止过度设计、遵守YAGNI原则

## 设计方法
- 适当使用领域驱动设计 、 确定 ubiquitous language。
- 软件设计哲学 deep-modules：读取项目内的 deep-modules 规范（如 `standard/deep-modules.md`）；项目没有该规范时跳过本项。


## 流程

- 新建：按 [设计文档模板](references/design-doc-template.md) 完成各章节。
- 验收标准：使用 `acceptance-doc-writing-standard` 技能定义需求覆盖、BDD 场景和验证方法；已有独立验收文档时只引用路径与场景编号。
- 更新：未改章节从简；文档只保留当前内容，不添加变更摘要，修改原因通过 Git 提交追溯。

## 完成判据

- 每个决策都有来源或明确假设；待确认项列明负责人和状态。
- 影响面覆盖调用方、契约和回滚；验收映射到既有 PRD/领域/契约场景编号。
- 人工复核前不把任务标记为 done。



