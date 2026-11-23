# 工程规范

本目录是 OwnWord 的工程规范基线，覆盖编码、评审、测试、数据库、接口、日志、时序图和依赖验证。工作区通用规则仍在上一级 `standard/`：沟通与写作、测试与验证、自主执行、子代理协作、指令与技能边界、git-commit、deep-modules、设计与设计系统。

## 规范清单

| 规范 | 内容 |
| --- | --- |
| [behavioral-guide.md](behavioral-guide.md) | 改动范围、方案取舍、完成判据；编码评审的行为基线和问题分级 |
| [code-rules.md](code-rules.md) | 命名、异常、判空、并发、资源 IO、数据库访问等编码约束 |
| [logging.md](logging.md) | 日志级别、上下文字段和使用要求 |
| [testing.md](testing.md) | 单元测试、多来源兜底、集成测试和提交前测试要求 |
| [execution-rules.md](execution-rules.md) | 脏工作区、多仓库 worktree、真实环境验证、计划中的 Git 命令、计划变更、数据库查询时机 |
| [database-design.md](database-design.md) | MySQL 字符集、时间字段、审计字段、索引与软删除唯一约束；Mongo 集合设计 |
| [api-design.md](api-design.md) | 请求方法、报文格式、API 全景清单、VO 契约、路径命名和 OpenAPI |
| [sequence-diagram.md](sequence-diagram.md) | participant、箭头描述、接口入口一致性和交互边界 |
| [dependency-verification.md](dependency-verification.md) | 确认编译期依赖 jar 中类字段/方法可用 |

## 何时使用

先按根 [AGENTS.md](../../AGENTS.md#按场景加载规范) 的场景表判断任务类型，再加载对应规范。

- 写代码、改代码、修复或重构前，读 `behavioral-guide.md`、`code-rules.md`、`logging.md`；涉及测试时补 `testing.md`。
- 评审代码结构、事务、并发、日志或数据库访问时，按 `code-review-structure` 技能的维度清单取证，定级用 `behavioral-guide.md`。
- 设计或评审 MySQL 表结构、Mongo 集合时，用 `database-design.md`。
- 设计或评审 HTTP 接口时，用 `api-design.md`；契约以 `spec/contracts/openapi/ownword.yaml` 为准。
- 编写或评审时序图时，用 `sequence-diagram.md`。
- 新增、调整或审查日志时，用 `logging.md`。
- 暂存、提交、推送前，用上一级 [git-commit.md](../git-commit.md)。
- 选择验证范围时先用上一级 [测试与验证](../测试与验证-20260917-194638.md)；设计或编写测试时再补 `testing.md`。
- 引用依赖 jar 中类的字段或方法时，用 `dependency-verification.md`。
- 设计或重构模块结构时，用上一级 [deep-modules.md](../deep-modules.md)。

## 使用原则

- 这里定义仓库级基线；具体模块可以在设计文档里补充更严格的约束，不能放宽强制规则。
- 规范变更先改本目录，再在设计文档里引用，避免重复维护。
- 与本目录冲突的项目事实（核心认知、PRD、领域设计、契约）优先；发现冲突先报告，不自行裁决。
