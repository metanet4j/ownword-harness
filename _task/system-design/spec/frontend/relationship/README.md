# Frontend / Relationship

- **Review 无快照（2026-12-18）**：[Review 无快照改造说明](改造说明-Review无快照-20261218-170000.md)：Follow/Unfollow/Friend 的 Review 只确认当前操作方、目标方与动作；删除 Journal、已签材料持久化、pending targets、恢复选择与 `OUTCOME_UNKNOWN`；钱包切换清空输入；失败直接显示错误。
- **产品与领域依据**：[Relationship 核心认知](../../domain/relationship/核心认知-Relationship.md)、[共有核心认知](../../domain/核心认知-共有.md) §4 第 24 条与 §6.3、[ADR-Review无快照](../../decisions/ADR-Review无快照-20261218-170000.md)。
- **改造前实现落点**：`app/u/_components/RelationshipActions.tsx`、`lib/relationship/{api,execute,journal,model}.ts`、`tests/relationship-*.test.mts`。改造按本文删除 journal/execute 的恢复路径；实现尚未开始。
- **设计状态**：本文是 Relationship 目前唯一的前端改造结论，待人工复核；本域没有独立领域设计。
