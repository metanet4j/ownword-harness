# AGENTS.md — 前端 DRY / YAGNI 整改

本目录是本次前端 DRY、YAGNI 与重复组件整改的唯一任务 harness。业务代码只在前端 worktree 修改，本目录保存任务登记、整改清单、状态与验证入口。

## 启动顺序

1. 从工作区根读取 `AGENTS.md`，再读本文件。
2. 读 `feature_list.json`、`progress.md`；跨会话再读 `session-handoff.md`。
3. 读 `doc/前端DRY与YAGNI整改清单-20261229-122506.md`；所有 A/B/C/D 条目都要处理，不按优先级取舍。
4. 运行 `./init.sh baseline` 核对根仓库与前端 worktree 基线；漂移时停止并报告。
5. 前端代码工作副本：`../../fronted-worktree/frontend-dry-yagni-v1.0.0/ownword-web`，分支 `feature/frontend-dry-yagni-v1.0.0`，自 `dev @ 22687ee` 创建。

前端 worktree 内附带的旧任务 `feature_list.json`、`progress.md`、`session-handoff.md` 属于历史任务，不作为本任务入口；本任务的权威登记在本目录。

## 当前基线

- 根仓库：`dev @ daa9d1fd36ffba20ce7829e75e27cf137894cc48`。
- 前端审查与实现基线：`frontend/ownword-web` `dev @ 22687ee8d684d047dbfbf7b6445a87454b0ac160`。
- 前端任务工作树：`../../fronted-worktree/frontend-dry-yagni-v1.0.0/ownword-web`。
- 整改清单：`doc/前端DRY与YAGNI整改清单-20261229-122506.md`，路径与行号以 `dev @ 22687ee` 为准。

## 待确认口径

- D1 Skip link 中文统一用「跳至内容」还是「跳至正文」。
- D2 BAP ID 唯一长度口径（当前存在 `{1,64}`、`{20,28}`、`{20,64}` 三种范围），需按 Contracts/后端契约确认。

涉及上述两项的条目在裁决前保持未完成并登记阻塞；其余条目按清单推进。遇到产品事实或核心认知冲突时停止并报告，不自行裁决。

## 工作规则

- 一次只处理一个 `activeFeature`；本任务只有一个 feature，清单内条目可按组推进。
- 范围只覆盖整改清单条目；不顺手改无关页面、不引入新设计系统或新的抽象层。
- 遵守根 `AGENTS.md` 的 DRY 与禁止过度设计/过度防御规则；实施与验证按 `standard/STYLING.md`、`standard/engineering/behavioral-guide.md` 执行。
- 删除防御分支前确认它属于不可达/重复防御；信任边界、外部输入、数据库查询结果、安全校验必须保留。
- 行为收敛后同步更新受影响测试，不把跳过或未执行写成通过。
- 每完成一组可独立验收的条目，在前端仓库提交；本目录只提交任务登记与文档。未经明确要求不 push、不打 tag。
- 每项完成后勾选清单条目并更新 `progress.md`、`feature_list.json`、`session-handoff.md`。

## 验证入口

```bash
./init.sh baseline     # 根仓库与前端 worktree 基线
./init.sh design-check # feature_list JSON、Markdown 结构、局部空白检查
./init.sh frontend     # npm ci（缺失时）、typecheck、lint、verify:tailwind、test、build
```

## 完成判据

- 整改清单 A/B/C/D 全部条目已处理并在清单中记录结果；阻塞项写明阻塞原因和裁决结果。
- 重复组件与重复知识已收敛到单一实现/单一权威来源；重复定义已删除。
- 过度设计、死导出、未读取 prop、不可达防御分支已清理；单次使用样式常量已回到 JSX。
- `./init.sh frontend` 全部命令实际执行并通过，测试计数与证据记录在 `progress.md` 和 `feature_list.json`。
- 前端改动在 `feature/frontend-dry-yagni-v1.0.0` 分支提交，未 push、未打 tag。
- 人工复核前 feature 保持 `needs-review`，不标 `done`。

## 收工顺序

1. 更新整改清单勾选状态。
2. 更新 `feature_list.json`、`progress.md`、`session-handoff.md`。
3. 核对只包含本任务改动，按仓库提交。
4. 记录未验证项、基线漂移与唯一下一步。
