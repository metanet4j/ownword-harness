# 当前交接

当前事项 `frontend-identity-v010-create-edit-query-design`，状态 needs-review，无 in-progress。v0.1.0 是当前 Identity-only 产品目标；本期只做身份创建、编辑、查询。设计文档已写入 `spec/frontend/identity`，前端 worktree 已建立并验证。范围与证据见[feature_list.json](feature_list.json)与[progress.md](progress.md)。

## 已完成

- 前端 worktree：`_task/fronted-worktree/identity-v0.1.0`，分支 `feature/ownword-v0.1.0` @ `04bb127`，与 origin 同步；根仓库 `.gitignore` 已覆盖。`npm ci` 完成，`npm run build`、`npm run typecheck` 通过，`npm test` 10 通过 / 21 跳过 / 0 失败。
- 新增 [Frontend Identity v0.1.0 实现设计](spec/frontend/identity/实现设计-Identity-v0.1.0-20261202-165946.md)：范围与非目标、依据与冲突处置、路由与解析分流、端口与模块、HTTP 契约、本地对象与状态、创建/编辑/查询流程、账户切换与恢复、28 条 BDD 映射、现有实现差距、实施顺序。
- 契约按后端 identity-refactor worktree 实际代码校准：`GET identities` 命中响应不含 `kind`，未命中返回 `kind=unknown`；`POST transactions/sync` 只接受 `bapId`/`txid`/`rawTx`，幂等键必须等于 txid，200/201 已应用、202 未归属、409 冲突；proof 接口尚未实现。
- 旧 v0.1.0 真实集成设计与生成态 OpenAPI 的 `broadcast-mock`、`operationId`、`identity-operations`、旧 `transactions/{txid}` 回执条款在文档中标记失效。
- 按用户 2026-12-02 要求删除 4 份过时前端文档：v0.1.0 真实集成设计、v0.1.0 实现核心认知、v0.1.0 实现计划、v0.4.0 前端 Identity 实现设计。两个版本清单、子域清单、Identity 入口和两份 v0.2.0 文档中的引用已同步；原文见 Git 历史。v0.2.0 Content 设计与钱包实现设计保留。
- 用户 2026-12-02 决定：可用性/销毁门禁本期延期；Key Rotation 按 PRD v0.1 下放 v0.1.1。

## 未决

- 分支基线：当前 worktree 使用 `feature/ownword-v0.1.0`，是否直接推进或另建本期分支待用户确认。
- 原型提交：实际 worktree 为 `9723962`，`versions/v0.1.0.yaml` 记录 `50673d0`，待复核后更新清单。
- `GET /transactions/{txid}/proof` 落地前，缺广播回执的恢复只能保持 `UNKNOWN`。
- 可用性/销毁字段需后端补充后才能设计门禁与展示。

## 验证边界

本机构建需设置 `SWC_NATIVE_BINDING_CACHE` 与 `SWC_NATIVE_BINDING_CACHE_SKIP_SECURITY_CHECK=1`，属于沙箱目录权限绕过，不写入仓库。未运行真实钱包、后端联调或 E2E。

唯一下一步：人工复核新设计文档；确认分支基线与原型提交口径后，按 §11 顺序开始契约对齐与创建流程实施。
