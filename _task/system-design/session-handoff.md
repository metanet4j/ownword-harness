# 当前交接

当前事项 `frontend-tailwind-first-migration-plan`，状态 needs-review，无 in-progress。用户确认目标为 OwnWord 自写代码使用 Tailwind CSS，S2 控件保留官方实现。v0.1.0 是唯一产品目标（Identity-only）；v0.4.0 目标与清单已于 2026-12-02 移除，四份当前 Identity 设计已改为 v0.1.0 命名，v0.2.0 Content 两份前端设计已移入 `spec/frontend/content`。范围与证据见[feature_list.json](feature_list.json)与[progress.md](progress.md)。

## 已完成

- 删除 `spec/versions/v0.4.0.yaml`；[版本入口](spec/versions/README.md)改为只维护 v0.1.0。
- [v0.1.0 清单](spec/versions/v0.1.0.yaml)新增 `productBasis`：设计文档与原型共同组成产品，冲突时报告用户（`conflictPolicy: report-to-user`）。
- v0.2.0 Content 两份前端设计移至 [frontend/content](spec/frontend/content/README.md)：集成核心认知与真实集成设计；spec、领域入口、子域清单、上下文映射与前端 Identity 入口引用同步。
- [spec 入口](spec/README.md)、[子域清单](spec/domain/子域清单.md)、Content/Artifact/Relationship/Identity 入口、contracts、上游接入依据、后端入口与 ADR-001 的 v0.4.0 目标表述和清单引用已改指 v0.1.0。
- `git mv` 四份当前设计并同步标题：[Identity 领域设计](spec/domain/identity/领域设计-Identity-v0.1.0-20261126-150643.md)、[Identity 代码结构设计](spec/backend/identity/代码结构设计-Identity-v0.1.0-20261126-163000.md)、[钱包与交易执行实现设计](spec/frontend/supporting/实现设计-钱包与交易执行-v0.1.0-20261118-164032.md)、[链与 Ordinal 查询实现设计](spec/backend/supporting/实现设计-链与Ordinal查询-v0.1.0-20261118-164032.md)；20 份文档与 v0.1.0 清单引用同步。
- v0.4.0 命名的历史文档与 PRD 保留，只去掉目标与清单引用，正文与路径之外的内容未改。
- 前端 worktree：`_task/fronted-worktree/identity-v0.1.0`，分支 `feature/ownword-v0.1.0` @ `04bb127`，与 origin 同步。`npm ci`、`npm run build`、`npm run typecheck` 通过，`npm test` 10 通过 / 21 跳过 / 0 失败。
- 新增 [Frontend Identity v0.1.0 实现设计](spec/frontend/identity/实现设计-Identity-v0.1.0-20261202-165946.md)：范围、依据与冲突、路由与解析分流、端口、HTTP 契约、本地状态、创建/编辑/查询、账户切换与恢复、28 条 BDD 映射、现状差距。
- 契约按后端 identity-refactor worktree 实际代码校准：`GET identities` 命中响应不含 `kind`，未命中返回 `kind=unknown`；`POST transactions/sync` 只接受 `bapId`/`txid`/`rawTx`，幂等键必须等于 txid，200/201 已应用、202 未归属、409 冲突；proof 接口尚未实现。
- 删除 4 份过时前端文档：v0.1.0 真实集成设计、v0.1.0 实现核心认知、v0.1.0 实现计划、v0.4.0 前端 Identity 实现设计；引用已同步，原文见 Git 历史。v0.2.0 Content 设计与钱包实现设计保留。
- 用户 2026-12-02 决定：可用性/销毁门禁本期延期；Key Rotation 按 PRD v0.1 下放 v0.1.1。
- 新增 [Tailwind 迁移计划](spec/frontend/Tailwind迁移计划-20261202-180433.md)：目标与边界、现状统计、Token/变体、复杂视觉配方、内容页与编辑器例外、分阶段实施、验收和风险。
- 新 worktree `_task/fronted-worktree/ownword-v0.2.0-custom-ui`，分支 `feature/ownword-v0.2.0-custom-ui`，基线 `feature/ownword-v0.2.0` @ `6f9bcca`；未安装依赖、未改代码。

## 未决

- Tailwind 迁移计划评审未通过：技术轴 approve with changes，交付轴 reject；需先裁决 v0.1 Identity 与 v0.2 Content 的 scope，再修订版本治理、S2 尺寸/44px、`short` 变体、`lib` 注入类、`@utility` 门禁、验收矩阵与执行前置。
- Markdown 方案待裁决：`@tailwindcss/typography` 与 `@utility markdown-body`；两路评审均建议先用后者。
- 编辑器内部覆盖是否作为唯一例外；`@utility` 是否计入“自写代码全 Tailwind”，需登记表与数量上限。
- `GET /transactions/{txid}/proof` 落地前，缺广播回执的恢复只能保持 `UNKNOWN`。
- 可用性/销毁字段需后端补充后才能设计门禁与展示。

## 验证边界

本机构建需设置 `SWC_NATIVE_BINDING_CACHE` 与 `SWC_NATIVE_BINDING_CACHE_SKIP_SECURITY_CHECK=1`，属于沙箱目录权限绕过，不写入仓库。未运行真实钱包、后端联调或 E2E。

唯一下一步：用户先裁决迁移 scope（只做 v0.1.0 Identity，或另立 v0.2.0 Content 迁移事项）；再按评审 P0 修订 [Tailwind 迁移计划](spec/frontend/Tailwind迁移计划-20261202-180433.md)，完成后复审。
