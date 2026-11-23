# 行为准则

Behavioral guidelines to reduce common LLM coding mistakes. Merge with project-specific instructions as needed.

**Tradeoff:** These guidelines bias toward caution over speed. For trivial tasks, use judgment.

## 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:
- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

## 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

## 3. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

When editing existing code:
- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it - don't delete it.

When your changes create orphans:
- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

## 4. Goal-Driven Execution

**Define success criteria. Loop until verified.**

Transform tasks into verifiable goals:
- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

For multi-step tasks, state a brief plan:
```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.

---

**These guidelines are working if:** fewer unnecessary changes in diffs, fewer rewrites due to overcomplication, and clarifying questions come before implementation rather than after mistakes.

## 工作区适配

- 编码细节以 `code-rules.md` 为准；本文约束改动范围、方案取舍和完成判据。
- 何时停：涉及授权、破坏性操作、需求方向，或同一需求存在多种合理解释时才问。能从代码、核心认知或仓库惯例推断的，直接做并写明假设。
- 何时推进：目标明确就自主做到可验证完成，不因改动可逆、影响小跳过门禁。

## 问题分级与交付判定

编码自审、结构评审和修复交付统一使用本节，不在技能中另定义级别。

| 级别 | 判定 | 处理 |
| --- | --- | --- |
| P0 | 本次引入的编译或启动失败、安全或权限缺陷、数据错误/丢失/重复、死锁、事务失效、破坏数据所有权的越界写、已交付行为回归；本次新增或修改命中代码规范禁止的数据库悲观写锁；关键交易写入或状态变更缺少关联标识，导致失败无法定位到单据 | 修复并完成受影响验证后才能报完成 |
| P1 | 有明确触发路径且现有控制不足，可能演化为 P0；跨模块或契约变更缺少必要边界隔离；关键分支、失败原因或外部调用结果缺失；显著影响维护或执行效率但尚未阻塞交付的问题 | 列明影响、修复方向和已修或未修原因 |
| P2 | 不影响当前正确性和交付的局部结构异味或简化机会 | 可延后，说明取舍 |

- 每条 finding 给出位置、证据、触发条件或失败时序、影响和定级理由；同一根因只计一次。规范禁令可通过可执行代码路径定级，无需等待线上事故。
- 证据不足时列“待确认”并注明潜在级别、缺失证据和验证方式，不计入已证实问题。缺设计依据列“设计待决”；未测运行指标列“未验证范围”，两者本身不构成 P2。
- 已证实 P0 阻止交付；只读评审输出问题，修复按已有授权进入编码流程，不因定级自动取得修改、提交或发布授权。未解决的潜在 P0/P1 必须报告，不得宣称风险已排除。
- diff 评审中的存量问题单列，不计本次新增问题；本次扩大可达范围或放大影响的，按本次问题处理。模块评审按指定范围的当前代码判定。
