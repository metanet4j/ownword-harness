# 当前交接

当前事项 `shared-domain-docs-deversion`，状态 needs-review；无 in-progress 项。[上下文映射](spec/domain/上下文映射-20261117-175100.md)与[领域设计-支撑域](spec/domain/supporting/领域设计-支撑域-20261118-141904.md)已去掉文件名版本号；v0.1.0 仍是当前 Identity-only 产品目标，v0.4.0 作为历史目标保留。范围和证据见[feature_list.json](feature_list.json)及[progress.md](progress.md)。

2026-12-02 用户决策：新建 v0.1.0 产品目标，只实现 Identity；复用 `prd/v0.1` 作为该目标的 PRD；简化设计文档版本固定为 v0.1.0；`identity-single-mode-storage-simplification-v050` 与 `identity-transaction-proof-v050` 保留 `-v050` 作为稳定标识。`identity-single-mode-storage-simplification-v050` 与 `platform-postgresql-storage-design-v060` 仍为 needs-review；`identity-transaction-proof-v050` 的 proof 设计并入 v0.1.0 目标；旧 `identity-storage-routing-design-v040` 已归档。

2026-12-02 用户确认方案 A：保留前端 OperationJournal；新增只读 `GET /api/v1/transactions/{txid}/proof`，由 OwnWord 按 txid 返回 rawTx 与链上证据；不恢复旧 `/transactions/{txid}` 回执接口。proof 设计写在[简化设计 v0.1.0](spec/domain/identity/实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md) §1/§4.5/§5/§6。

已落地：

- 新增 [v0.1.0 版本清单](spec/versions/v0.1.0.yaml)：Identity-only specification、原型 `50673d0` / 前端 `04bb127` / 后端 `2fb0f46` 的观察基线、继承的 Yours/SDK 依赖证据，以及 Identity 与支撑域开放门禁。
- 复用 [PRD v0.1](spec/prd/v0.1/设计文档v0.1.md)；v0.4.0 PRD 作为历史目标保留。
- [简化设计 v0.1.0](spec/domain/identity/实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md) 由 v0.5.0 重命名，标题、范围与版本口径同步；13 个引用文件的旧路径与指代已更新，PostgreSQL 存储与按 TxID proof 章节保留。
- 原统一核心认知移至 `Archive/product/核心认知.md`，权限 0444，文首标记归档只读；活跃入口改用共有与领域核心认知。

验证：`feature_list.json` 41 个事项 id 唯一、activeItem 存在、无 in-progress；`versions/v0.1.0.yaml` 可解析且路径存在；被改文档相对链接仅 progress.md 保留 3 条既有历史悬空链接；表格列数与围栏一致；`git diff --check` 无输出。未运行代码、接口、E2E 或链上验证。

Content Revision 私有 MAP 冲突已按用户裁决处理：`ownword.*` 标记 legacy，不再扩展，不得作为新实现依据；§5.5、Content §7.5/§10.3/§12 写明迁移要求，v0.2.0 两份实现文档加 legacy 提示，ADR-002 同步标注。

唯一下一步：人工复核去版本号后的上下文映射与支撑域领域设计及全部引用，并点名第三个公用部分（候选：Identity 领域设计、支撑域两份实现设计）；随后复核 v0.1.0 manifest、简化设计文档与 SUP-07 proof 场景。
