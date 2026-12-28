# 前端任务工作区

OwnWord 根仓库跟踪本目录第一级文件与 `doc/` 长期文档目录；其余任务子目录由根 `.gitignore` 忽略，新建任务目录自动适用。

## 当前任务

| 目录 | 分支 / 提交 | 状态 |
| --- | --- | --- |
| `refactor-v1.0/ownword-web` | `feature/v1.0-refactor @ 7248a48` | Artifact、Content、Identity 契约重构已合入 `dev`（`395566b`）；任务分支领先 1 个 README 提交，未推送 |

完整前端仓库及 Git 数据库在 `frontend/ownword-web/`，远端 `https://github.com/metanet4j/ownword-web.git`；主仓库当前 `dev @ 395566b`。任务分支合并后保留该 worktree，供任务 harness 和人工复核使用。

### 原型基线

- 前端代码的原型基线为 `designs/own-word-prototype-pick` 的 `v0.4.0-r22`，交付提交 `fbe812f`；原型 `dev` 的合并提交为 `7f6cc1a`，两者树一致。实现截止在该版本。
- 原型后续 `v1.0.0-r1`～`v1.0.0-r6`（`a5b9e33`、`764eeff`、`8d95976`、`50ea111`、`5985f61`、`10201c5`）只在原型 `codex/prototype-v0.1.0` 分支实现，状态为 `needs-review`，前端尚未实现。
- 权威任务记录在根任务 harness [feature_list.json](../develop-spaces/v1.0.0/feature_list.json) 的 `prototype` 与功能项 `prototypeRef`；前端长期文档在 `doc/`。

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
- 任务目录只放工作副本与临时资料；长期文档迁入 `doc/`（根仓库跟踪）或知识库。
