# 前端任务工作区

OwnWord 根仓库只跟踪本目录第一级文件；任务子目录由根 `.gitignore` 忽略，新建任务目录自动适用。

## 当前任务

| 目录 | 分支 / 提交 | 状态 |
| --- | --- | --- |
| `refactor-v1.0/ownword-web` | `feature/v1.0-refactor @ a90ca11` | Artifact 无状态化已完成，已合入本地 `dev`（`ff3db91`），未 push |

完整前端仓库及 Git 数据库在 `frontend/ownword-web/`，远端 `https://github.com/metanet4j/ownword-web.git`；主仓库当前 `dev @ ff3db91`。任务分支合并后保留该 worktree，供任务 harness 和人工复核使用。

## 已清理

以下任务均已完成、分支已合入 `dev`、工作区无未提交改动，worktree 已删除；分支保留在主仓库：

- `artifact-v0.1.0/ownword-web`（`feature/artifact-v0.1.0-web`）
- `homepage-remaining-v0.1.0/ownword-web`（`feature/homepage-remaining-r22`）
- `identity-v0.1.0`（`feature/ownword-v0.1.0`）
- `identity-v0.1.0-parity`（`feature/identity-v0.1.0-parity`）
- `identity-v0.1.0-v0.2.0`（`feature/identity-v0.1.0-on-v0.2.0`）
- `ownword-v0.2.0-custom-ui`（`feature/ownword-v0.2.0-custom-ui`）

删除后执行了 `git worktree prune`；当前 `git worktree list` 只剩主仓库、当前任务和本任务的后端/原型 worktree。

## 约定

- 源码在独立前端仓库提交和推送；根仓库管理知识库与工作区说明。
- 清理 worktree 前确认：分支已合入 `dev`、`git status --porcelain` 为空、任务文档已归档/迁移。
- 任务目录只放工作副本与临时资料；长期文档迁入知识库。
