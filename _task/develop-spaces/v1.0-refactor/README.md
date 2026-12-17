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
| 后端 | `../../backend-worktree/reviewfix-stateless/metanet4j-component` | `feature/v1.0-refactor @ 24ccccc` |
| 前端 | `../../fronted-worktree/refactor-v1.0/ownword-web` | `feature/v1.0-refactor @ a90ca11` |
| 原型 | `../../prototype-worktree/ownword-v0.1.0/ownword-prototype` | `codex/prototype-v0.1.0 @ 10201c5`（本任务不改） |

改造方案：`_task/system-design/spec/backend/artifact/改造方案-Artifact统一幂等-20261216-171527.md`。

说明：

- `feature_list.json` 是本任务唯一登记入口；后端/前端代码改动仍在各自 worktree 内提交。
- 任务相关补充材料放 `doc/`；方案正文在 system-design，不在此复制。
