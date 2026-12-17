# v1.0-refactor

本次任务的 harness。这里只放任务登记、状态和验证入口，不放代码工作副本。

```text
v1.0-refactor/
├── AGENTS.md
├── feature_list.json
├── progress.md
├── session-handoff.md
├── init.sh
├── doc/
└── README.md
```

代码工作副本仍在三个管理器：

| 仓库 | 路径 | 分支 / 提交 |
| --- | --- | --- |
| 后端 | `../../backend-worktree/refactor-v1.0/metanet4j-component` | `feature/v1.0-refactor @ 2a0f01e` |
| 前端 | `../../fronted-worktree/refactor-v1.0/ownword-web` | `feature/v1.0-refactor @ 7248a48` |
| 原型 | `../../prototype-worktree/ownword-v0.1.0/ownword-prototype` | `codex/prototype-v0.1.0 @ 10201c5`（本轮要改） |
| E2E | `../../frontend/ownword-e2e` | `main @ 78ab4d1` |

当前任务队列：`artifact-bap-prototype → artifact-bap-backend → artifact-bap-frontend → artifact-bap-e2e`，顺序执行，不并行。

`artifact-bap-frontend` 对齐 `artifact-bap-prototype` 的最终提交/版本；`10201c5 / v1.0.0-r6` 只是原型改动前基线，不是最终交互。

方案：`_task/system-design/spec/backend/artifact/改造方案-Artifact-BAP转移与归属-20261217-171608.md`；Contracts v0.3.0：`_task/system-design/spec/contracts/artifact/Contracts-Artifact-v0.3.0-20261217.md`。

说明：

- `feature_list.json` 是本任务唯一登记入口；后端/前端代码改动仍在各自 worktree 内提交。
- 任务相关补充材料放 `doc/`；方案正文在 system-design，不在此复制。
