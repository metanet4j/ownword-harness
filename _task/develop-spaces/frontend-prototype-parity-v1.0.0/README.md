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
| 前端 | `../../fronted-worktree/prototype-parity-v1.0.0/ownword-web` | `feature/prototype-parity-v1.0.0`（自 `feature/frontend-dry-yagni-v1.0.0 @ 1282bec`） |
| 最新原型（实时参照） | `../../prototype-worktree/prototype-review-fixes-20261229/ownword-prototype` | `fix/prototype-review-fixes`，`bfbc9de` + 37 个未提交整改文件（v1.0.0-r19） |

说明：

- `feature_list.json` 是本任务唯一登记入口；既有前端优化提交 `22687ee`、`8fdcc10`、`1282bec` 保留在新分支历史中。
- 最新原型含 2026-12-29 格莱美评审 54 条整改，摘要见 `../../prototype-worktree/prototype-review-fixes-20261229/progress.md`；以实时工作树代码为最终参照。
- 任务补充材料放 `doc/` 与 `evidence/`；产品事实与设计契约仍在 `_task/system-design/spec`、`standard/STYLING.md`。
