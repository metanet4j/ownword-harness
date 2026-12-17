# 后端任务工作区

OwnWord 根仓库只跟踪本目录第一级文件，包括 [AGENTS.md](AGENTS.md)、[mvn-command.md](mvn-command.md) 和本文件。任务子目录由根 `.gitignore` 忽略，新任务目录自动适用。

## 当前任务

| 目录 | 分支 / 提交 | 状态 |
| --- | --- | --- |
| `refactor-v1.0/metanet4j-component` | `feature/v1.0-refactor @ 24ccccc` | 统一幂等与 Artifact 改造已完成，已合入并推送 `dev`（`97d04b5`） |

主仓库：

- `backend/metanet4j-component`：`dev @ 97d04b5`
- `backend/metanet4j-base`：`dev @ 4158f7d`
- `backend/metanet4j-sdk`：`dev @ 70fc103`

任务分支合并后保留该 worktree，供任务 harness 和人工复核使用。

## 已清理

以下任务 worktree 均已完成、分支已合入各自 `dev`、工作区干净，worktree 已删除；分支保留在主仓库：

- `artifact-v0.1.0/metanet4j-component`（`feature/artifact-v0.1.0-component`）
- `ownword-identity-refactor/metanet4j-component`（`feature/ownword-identity-code-structure`）
- `ownword-identity-refactor/metanet4j-base`（`feature/ownword-identity-storage-routing`）
- `ownword-identity-refactor/metanet4j-sdk`（`feature/ownword-identity-code-structure`）

任务文档、DDL、评审与证据仍保留在对应任务目录：

- `artifact-v0.1.0/doc/`
- `ownword-identity-refactor/doc/`、`evidence/`、`tools/`

`artifact-v0.1.0` 原 worktree 的运行时资产已移到 `artifact-v0.1.0/runtime-assets/ownword-assets/`，未随 worktree 删除。

清理后已对 `metanet4j-component`、`metanet4j-base`、`metanet4j-sdk` 执行 `git worktree prune`。

## 约定

- 工程与环境规则见 [AGENTS.md](AGENTS.md)，Maven 命令见 [mvn-command.md](mvn-command.md)。
- 删除 worktree 前确认：分支已合入目标分支、`git status --porcelain` 为空、任务文档已保留。
- 临时资料在任务目录维护；长期文档迁入知识库，源码在对应独立仓库提交。
