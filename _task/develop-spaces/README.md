# develop-spaces

任务 harness 的统一入口。这里只放任务文件，代码 worktree 仍放在 `_task` 下的三个管理器。

```text
_task/
├── backend-worktree/          # 后端代码 worktree
├── fronted-worktree/          # 前端代码 worktree
├── prototype-worktree/        # 原型代码 worktree
└── develop-spaces/
    ├── README.md
    └── v1.0-refactor/         # 本次任务 harness（AGENTS、feature_list、progress、init.sh 等）
```

- 任务 harness 只登记任务、状态、验证入口和补充文档，不复制源码或构建产物。
- `v1.0-refactor` 的代码工作副本：
  - `../../backend-worktree/reviewfix-stateless/metanet4j-component`
  - `../../fronted-worktree/refactor-v1.0/ownword-web`
  - `../../prototype-worktree/ownword-v0.1.0/ownword-prototype`
- 移动 worktree 后已执行 `git worktree repair`；如再移动，需对相应主仓库重新执行。
- 旧任务路径就是当前的实际路径，不再依赖顶层软链。
