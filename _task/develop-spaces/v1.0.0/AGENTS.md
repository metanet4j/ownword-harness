# AGENTS.md — OwnWord v1.0.0

本目录是 OwnWord v1.0.0 原型新增实施的唯一任务 harness。业务代码在前端、后端、原型与 E2E 仓库中，按本文件登记的路径和分支修改。

## 启动顺序

1. 从工作区根读取 `AGENTS.md`、`_task/system-design/AGENTS.md` 和本文件。
2. 读 `feature_list.json`、`progress.md`；续接时读 `session-handoff.md`。
3. 运行 `./init.sh baseline` 核对四仓 HEAD 与登记值；漂移时停止并报告，不自行改写基线。
4. 只处理 `activeFeature` 指定的一项；先读它的 `requiredDocuments`。
5. 修改页面前对照 `prototype` 或 `prototypeRef`，保存实现前截图；完成后保存同条件实现后截图。

## 当前基线

- 前端：`frontend/ownword-web`，`dev @ 6702e4f`（`d0860bd` 之上的 README 基线更新）。
- 后端：`backend/metanet4j-component`，`dev @ 035fd06`（含库存索引、Tags 与 Social 投影 DDL 设计）。
- 原型：`_task/prototype-worktree/ownword-v0.1.0/ownword-prototype`，`codex/prototype-v0.1.0 @ cafdbfd`，`v1.0.0-r7`。
- E2E：`frontend/ownword-e2e`，`main @ affe467`。
- 批准计划：`_task/develop-spaces/v1.0-refactor/doc/实施计划-v1.0.0原型新增-20261218-231217.md`。

## 工作规则

- 一次只允许一个 `in-progress`；`needs-review` 表示代理交付完成、等待胡先生复核，可作为下一项前置。
- 先核心认知与方案设计，后前后端开发，再 E2E；契约未冻结不改写侧代码。
- 交易构造、签名、广播按 ADR-002 归属 Yours Wallet；不支持时停止裁决，不新增前端交易构造器。
- Review 无快照；仅 Content 草稿及其经确认的媒体/回复草稿持久化。
- 所有页面改动必须保存实现前、实现后截图；至少覆盖 1440 与 390，受影响状态补 320、中英、深浅主题。
- 高保真验收以原型同数据截图为基准，核对布局、字级、间距、组件、状态与交互；不把代理自评写成人工通过。
- 每个可独立验收功能项在对应仓库提交；根仓库只提交任务与设计文档。未经明确要求不 push、不打 tag。
- 跳过、未执行、设计级断言和外部依赖分别登记，不写成通过。

## 验证入口

```bash
./init.sh baseline       # 四仓 HEAD 与登记值、tracked 工作区状态
./init.sh design-check   # JSON、链接、Markdown 结构与 git diff --check
./init.sh prototype      # 原型 build + check
./init.sh frontend       # 前端 typecheck/lint/test
./init.sh backend        # 后端既有任务验证入口
./init.sh e2e            # E2E typecheck + e2e:ci
```

## 完成判据

- 功能目标、核心认知、Contracts、前后端设计与验收编号一致。
- 单元/契约/集成/E2E 实际执行，命令、退出码、计数和证据路径完整。
- 实现前后截图与原型对照已保存，关键交互实际操作通过。
- 人工复核前保持 `needs-review`，不标记 `done`。

## 收工顺序

1. 更新 `feature_list.json`、`progress.md`、`session-handoff.md`。
2. 核对只包含本任务改动，按仓库提交。
3. 记录未验证项、基线漂移和唯一下一步。
