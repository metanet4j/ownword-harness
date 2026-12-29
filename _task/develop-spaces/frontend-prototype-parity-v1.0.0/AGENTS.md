# AGENTS.md — 前端对齐最新原型（格莱美评审整改）

本目录是本次前端原型对齐任务的唯一任务 harness。业务代码只在 `../../fronted-worktree/prototype-parity-v1.0.0/ownword-web` 修改；本目录记录任务基线、状态与验证入口。

## 启动顺序

1. 从工作区根读取 `AGENTS.md`，再读本文件。
2. 读 `feature_list.json`、`progress.md`；跨会话再读 `session-handoff.md`。
3. 读最新原型基线 `../../prototype-worktree/prototype-review-fixes-20261229/progress.md`（含 2026-12-29 格莱美评审 54 条整改摘要），并查看当前原型工作树实际代码；原型以实时工作树为准（`git -C` 的 `HEAD` + 37 个未提交整改文件）。
4. 运行 `./init.sh baseline` 核对仓库基线与原型工作树；漂移时停止并报告。
5. 前端工作副本：`../../fronted-worktree/prototype-parity-v1.0.0/ownword-web`，分支 `feature/prototype-parity-v1.0.0`，自 `feature/frontend-dry-yagni-v1.0.0 @ 1282bec` 创建（保留 `22687ee`、`8fdcc10` 与 `1282bec` 之前全部优化提交）。前端 worktree 内附带的旧 `feature_list.json`、`progress.md`、`session-handoff.md`、`AGENTS.md` 属于历史任务，不作为本任务入口；本目录是权威登记。

## 当前基线

- 根仓库：`dev @ 3cf199b546c5c89c8641295d71966fb3bb201255`。
- 前端 worktree 基线：`feature/prototype-parity-v1.0.0`，`1282bec78d31a61d0d18b4e87d4bc4ce6163c151`（含 Tailwind 债务治理合并 `22687ee`、`8fdcc10` 与 DRY/YAGNI `1282bec`）。
- 最新原型基线：`../../prototype-worktree/prototype-review-fixes-20261229/ownword-prototype`，分支 `fix/prototype-review-fixes`，HEAD `bfbc9de881f8638df5558cc0961fe581816c6d81`（`v1.0.0-r19`），工作树含 37 个已修改文件的 54 条评审整改，未提交。
- 样式契约：`../../../standard/STYLING.md`；设计体系：`../../../standard/Ownword设计与设计系统.md`；核心认知与设计依据先查 `_task/system-design/spec`。

## 工作规则

- 一次推进本任务唯一 feature `frontend-prototype-parity`；按原型版块/页面拆分，完成一个版块即更新 `progress.md` 并在浏览器验证。
- 范围只覆盖前端 worktree 与任务文档；不修改后端、原型、共享设计正文；不顺手重构无关页面。
- 所有视觉/交互/文案/状态/可访问性差异以最新原型实时工作树为产品事实；原型与文档冲突时先停下报告，不自行降级。
- 保留既有优化提交，不 reset/rebase 重写历史；沿用既有 S2 组件与 Tailwind-first 约束，不新增组件 CSS、不复制已有组件/知识。
- 环境注意：当前 shell 默认 `NODE_ENV=production`，React 生产构建不导出 `act`。测试必须使用本目录 `./init.sh frontend`（内部以 `NODE_ENV=test` 运行 `npm test`）；不要直接依赖裸 `npm test`。
- 每轮实现后必须实际执行 `./init.sh baseline` 与 `./init.sh frontend`（typecheck、lint、verify:tailwind、build、test 全通过），并做必要的 1440 / 390 / 320 浏览器对照（截图与测量证据存入 worktree `.tmp/` 或任务 `evidence/`）。
- 未经胡先生明确要求不 commit、不 push、不打 tag；改动保留在工作树供复核。

## 验证入口

```bash
./init.sh baseline     # 根仓库、前端 worktree 与最新原型工作树基线
./init.sh design-check # feature_list JSON、Markdown 结构与局部空白检查
./init.sh frontend     # 依赖缺失时 npm ci --include=dev，再跑 typecheck/lint/verify:tailwind/build/test(NODE_ENV=test)
```

## 完成判据

- 最新原型 `progress.md` 列出的全部 54 条评审整改（P0/P1/P2）及 r19 既有页面在 frontend 中逐项对齐，页面、状态、文案、无障碍与 1440/390/320 布局经实测通过；无回归。
- 所有差异都有代码、测试或可复现证据闭环，未验证项不得写成通过。
- `./init.sh baseline`、`./init.sh frontend` 退出码 0；浏览器 1440/390/320 实测与截图证据已记录。
- 既有优化提交 `22687ee`、`8fdcc10`、`1282bec` 完整保留在分支历史中。
- `progress.md`、`feature_list.json`、`session-handoff.md` 记录最终状态与唯一下一步；人工验收前保持 `needs-review`，不标 `done`。
