---
name: ownword-repo-sync
description: 收口 OwnWord 工作区与全部子仓库：扫描未提交与未推送内容、按仓库提交、推送最新分支、以 --no-ff 合入各仓库 dev，根仓库最后推送并复核。Use when committing or pushing OwnWord content across the root repo and its sub-repositories/worktrees, or merging the latest branches into dev.
---

# OwnWord 多仓库收口

**收口** = 把工作区里散落的改动、本地分支和未推送提交，整理成远端可见且主线一致的状态。顺序固定：**先扫全 → 再提交 → 再推分支 → 再合 dev → 根仓库最后**。

开工前读根 `AGENTS.md` 与 `standard/git-commit.md`；提交信息按其中的 Conventional Commits 中文格式，合并提交统一为 `chore(merge): 将 <来源> 合入 <主线>`。

## 仓库地图

| 仓库 | 远端 | 主线 | 说明 |
| --- | --- | --- | --- |
| `ownword-harness`（工作区根） | metanet4j/ownword-harness | `dev` | 只放文档、设计、技能 |
| `backend/metanet4j-base` | metanet4j/* | `dev` | 可写 |
| `backend/metanet4j-bsv-sdk` | bitcoin-sv/bitcoinj-sv（上游） | `dev` | 新提交可推 `dev`，9 月实验分支无写权限 |
| `backend/metanet4j-component` | metanet4j/* | `dev` | 可写 |
| `backend/metanet4j-junglebus` | metanet4j/* | `master` | 无 `dev` |
| `backend/metanet4j-parent` | metanet4j/* | `dev` | 可写 |
| `backend/metanet4j-sdk` | metanet4j/* | `dev` | 可写 |
| `backend/bitcoinj-sv` | bitcoin-sv/* | `master` | 只读上游 |
| `frontend/ownword-web` | metanet4j/ownword-web | `dev` | 2026-12-04 从 `master` 创建；分支命名 `feature/*` |
| `designs/own-word-prototype-pick` | metanet4j/ownword-design-prototype | `dev` | 分支命名 `codex/*`、`prototype/*` |

根仓库 `.gitignore` 已忽略上表子仓库路径、`/files/` 与 `/_task/evidence/`；根仓库通过忽略规则管理子仓库，不记录 gitlink。

## worktree

`_task/backend-worktree/`、`_task/fronted-worktree/`、`_task/prototype-worktree/` 下的目录是上表仓库的 worktree：`.git` 是文件，内容属于父仓库。改动在父仓库提交，分支推父仓库远端。

扫描用 `find . -name .git -not -path './.git'`，同时命中目录与文件；只扫固定层级会漏掉 worktree。用 `git -C "$repo" worktree list` 可核对某个仓库的全部 worktree 是否都已纳入。

## 1. 全量扫描

逐仓库/worktree 记录：当前分支、dirty、upstream、ahead/behind、各分支未推送提交数、远端同名分支是否存在。比较前先 `git -C "$repo" fetch origin`，避免本地跟踪引用过期。

```bash
find . -name .git -not -path './.git' | sed 's|/.git$||' | sort

git -C "$repo" status --porcelain=v1 -b
git -C "$repo" rev-parse --abbrev-ref HEAD
git -C "$repo" rev-list --left-right --count HEAD...@{u}
git -C "$repo" rev-list --count <branch> --not --remotes=origin
git -C "$repo" ls-remote --heads origin <branch>
```

`reference/`、`Archive/`、无远端本地仓库只做标记，不深入。完成标准：每个仓库/worktree 都有这五项记录，跳过项写明原因。

## 2. 判定最新分支

- 最新分支 = 近期提交最多、最后提交时间最近、且以主线为基点的业务分支。
- 用 `git rev-list --left-right --count <dev>...<branch>` 判断：`L=0` 表示主线是源分支祖先，`--no-ff` 合并无冲突；`L>0` 时先看 merge-base 与冲突范围再决定。
- 同标题提交先用 `git patch-id` 比对：patch-id 相同即内容重复，跳过并说明。
- 分叉的业务线分别列出，向用户确认取哪条，再合并。

完成标准：每个仓库给出“最新分支 → 主线”的候选与合并可行性（可快进 / 需合并 / 有冲突）。

## 3. 按仓库提交

- 每个仓库单独提交，只暂存该仓库本次目标文件。
- 提交信息直接说明改了什么；合并提交用固定格式 `chore(merge): 将 <来源> 合入 <主线>`。
- 无改动不空提交；`reference/`、`Archive/` 保持只读。
- 任务证据留在本地（`_task/evidence/` 已忽略）。

完成标准：`git status --porcelain` 为空，或剩余项已进入跳过清单。

## 4. 先推最新分支

```bash
git push -u origin <branch>   # 远端还没有该分支
git push                      # 已有 upstream
```

新分支先上远端，再合主线，PR 可直接创建。网络失败重试一次；`unable to get credential storage lock ... Read-only file system` 是沙箱写凭据文件的提示，可忽略。

完成标准：分支 `HEAD...@{u}` 为 `0/0`，远端可见。

## 5. 合入主线

在仓库主工作树（主线已 checkout）执行：

```bash
git merge --no-ff -m "chore(merge): 将 <来源> 合入 dev" <branch>
git push origin dev
```

- 无 `dev` 的仓库（`metanet4j-junglebus`）以 `master` 为主线。
- 需要 `dev` 而没有时，按用户要求从 `origin/master` 建：`git checkout -b dev origin/master`，再合并并 `push -u`。
- 冲突时停止，报告冲突文件与两侧来源，业务取舍交给用户。

完成标准：主线 `ahead/behind = 0/0`，合并提交有两个父提交。

## 6. 根仓库最后收口

子仓库全部推送后，再处理根仓库：

```bash
git add <paths>
git commit -m "docs(<scope>): ..."
git push origin dev
```

根仓库只放文档、设计与技能；`_task/evidence/`、`/files/` 与子仓库内容留在忽略规则里。完成标准：根仓库 `0/0`，工作区无未跟踪文件（忽略项除外）。

## 7. 复核与清单

重跑第 1 步扫描，逐仓库确认：主线 `0/0`、工作区干净、新分支远端存在。输出清单：

- 已提交/已合并/已推送：仓库、来源分支 → 主线、合并提交 SHA、推送范围。
- 未处理：对象、原因（无写权限、非最新、本地无远端、归档、第三方）。

## 跳过规则

| 对象 | 处理 |
| --- | --- |
| `reference/*` | 第三方参考仓库，只读；其工作树可能有大面积既有删除，不动 |
| `Archive/prototype/*` | 归档内容，不读不改 |
| 无远端本地仓库（`_task/book-scrape`、`_task/iteration-tests-*`） | 只本地提交，报告中注明无法 push |
| 上游无写权限的仓库与分支（`backend/bitcoinj-sv`、bsv-sdk 的 9 月实验分支） | 报告，不尝试推送 |
| 9 月备份/实验分支（`backup/*`、`codex/*-202609*`） | 非当前工作，跳过并报告 |
| patch-id 相同的重复提交 | 跳过 |
