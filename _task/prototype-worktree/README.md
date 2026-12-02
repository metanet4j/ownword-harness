# 原型 worktree 任务目录

采用“任务容器 + 独立原型 worktree”的结构。OwnWord 根仓库只跟踪本目录第一级文件；所有子目录及其中的任务说明、harness、源码、证据和缓存均由根 `.gitignore` 忽略，在本地保留。新的任务目录自动适用，原型源码在对应独立仓库提交。

| 任务 | 入口 | 原型目录与当前可用性 |
| --- | --- | --- |
| v0.1.0 身份原型 | [任务指南](ownword-v0.1.0/AGENTS.md) | `ownword-v0.1.0/ownword-prototype/`；分支 `codex/prototype-v0.1.0`，基线 `master` 合并提交 `50d08e2`（内容等同 `9723962`），`npm run build` 通过 |

基线、分支、启动方法与任务进展在任务容器内维护。

原型仓库为 `https://github.com/metanet4j/ownword-design-prototype.git`，`master` 是原型与版本清单的基线。本目录当前只保留 v0.1.0 一个 worktree：以 `master` 最新代码为基线，`v0.1.0` 只表示产品功能范围（身份闭环），保留全部页面，仅身份相关页面调整和修改，不重新实现。
