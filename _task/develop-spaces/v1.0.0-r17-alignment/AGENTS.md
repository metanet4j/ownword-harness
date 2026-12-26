# AGENTS.md — OwnWord v1.0.0-r17 全原型对齐

本目录是 r17 全原型前后端实现的唯一任务 harness。业务代码在前端、后端与 E2E 仓库，按本文件登记的路径和分支修改。

## 启动顺序

1. 从工作区根读取 `AGENTS.md`、`_task/system-design/AGENTS.md` 和本文件。
2. 读 `feature_list.json`、`progress.md`；续接时读 `session-handoff.md`。
3. 运行 `./init.sh baseline` 核对四仓 HEAD；漂移时停止并报告。
4. 只处理 `activeFeature` 指定的一项；先读其 `requiredDocuments`。
5. 修改页面对照原型 r17，保存实现前、实现后截图。

## 当前基线

- 原型：`codex/prototype-v0.1.0 @ 4eb07d8`，`v1.0.0-r17`。
- 前端：`frontend/ownword-web / feature/v1.0.0 @ 6554131`。
- 后端：`backend/metanet4j-component / feature/v1.0.0 @ 687a876`。
- E2E：`frontend/ownword-e2e / main @ ce7a6b0`。
- 批准计划：`doc/实施计划-v1.0.0-r17全原型对齐-20261226-121341.md`。

## 已确认决策

- D1：新增幂等媒体上传 API、媒体归档投影与存储复用。
- D2：统一为三层评论均可回复；三级回复展平为同二级下的兄弟节点并显示回复对象。
- D3：使用现有分支直接实施，不新建分支、不 push、不打 tag。

## 工作规则

- 一次只允许一个 `in-progress`；`needs-review` 表示等待胡先生复核。
- 先冻结契约，再改前后端写侧；Review 无快照，交易执行归 Yours Wallet。
- 所有页面改动保存 1440/390 截图；受影响状态补 320、中英、深浅主题。
- 每个可独立验收功能项在对应仓库独立提交；根仓库只提交任务与设计文档。
- 跳过、未执行、设计级断言和外部门槛分别登记，不写成通过。

## 验证入口

```bash
./init.sh baseline
./init.sh design-check
./init.sh frontend
./init.sh backend
./init.sh e2e
```

## 完成判据

- 功能目标、核心认知、Contracts、前后端设计与验收编号一致。
- 单元、契约、集成、E2E 实际执行，命令、退出码、计数和证据路径完整。
- 实现前后截图与原型对照齐全，关键交互实际操作通过。
- 人工复核前保持 `needs-review`，不标记 `done`。

## 收工顺序

1. 更新 `feature_list.json`、`progress.md`、`session-handoff.md`。
2. 核对只包含本任务改动，按仓库提交。
3. 记录未验证项、基线漂移与唯一下一步。
