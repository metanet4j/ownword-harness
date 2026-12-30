# frontend-prototype-parity-v1.0.0

本次前端对齐最新原型的任务 harness。这里只放任务登记、状态与验证入口；业务代码工作副本在前端 worktree。

```text
frontend-prototype-parity-v1.0.0/
├── AGENTS.md
├── README.md
├── feature_list.json
├── progress.md
├── session-handoff.md
├── init.sh
└── evidence/
```

| 仓库 | 路径 | 分支 / 基线 |
| --- | --- | --- |
| 前端 | `../../fronted-worktree/prototype-parity-v1.0.0/ownword-web` | `feature/prototype-parity-v1.0.0`（自 `feature/frontend-dry-yagni-v1.0.0 @ 1282bec`，当前 `4896399`） |
| 最新原型（实时参照） | `../../prototype-worktree/prototype-review-fixes-20261229/ownword-prototype` | `fix/prototype-review-fixes`，当前 `f12fc34`（v1.0.0-r19，代码 `6b42985` + `review/` 归档 `a37fed3`/`f12fc34`） |

说明：

- `feature_list.json` 是本任务唯一登记入口；既有前端优化提交 `22687ee`、`8fdcc10`、`1282bec` 与首轮对齐 `2a467b1` 保留在分支历史中。
- 最新原型含 2026-12-29 首轮 54 条与 2026-12-30 第二轮 54 条格莱美评审整改，摘要见 `../../prototype-worktree/prototype-review-fixes-20261229/progress.md`；以已提交工作树代码为最终参照。
- 评分标准、首轮/第二轮评审报告、结论/修后记录与两轮前后对照统一在原型 worktree `review/`（入口 `review/README.md`）；任务 evidence/grammy-review-round2/ 保留原型/前端修后截图、frontend-fix-reports 与验收日志。详见 `../../../prototype-worktree/prototype-review-fixes-20261229/ownword-prototype/review/README.md`。
- 任务补充材料放 `doc/` 与 `evidence/`；产品事实与设计契约仍在 `_task/system-design/spec`、`standard/STYLING.md`。
