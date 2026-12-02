# 当前交接

当前事项 `identity-transaction-proof-v050` 已完成设计文档更新，状态 needs-review；无 in-progress 项。范围和证据见[feature_list.json](feature_list.json)及[progress.md](progress.md)。`identity-single-mode-storage-simplification-v050` 与 `platform-postgresql-storage-design-v060` 仍为 needs-review；旧 `identity-storage-routing-design-v040` 已归档。

用户 2026-12-01 要求简化 Identity：单一 live、删除同步记录/operation 查询、txid 幂等、实时 proof/观测、地址唯一归属、BAP ID 用 identityKey、删除 identityTxids。2026-12-02 用户确认方案 A：保留前端 OperationJournal；新增只读 `GET /api/v1/transactions/{txid}/proof`，由 OwnWord 按 txid 返回 rawTx 与链上证据；不恢复旧 `/transactions/{txid}` 回执接口。

历史用户要求：把原 `spec/核心认知.md` 移入归档目录并标为过期只读；在共有核心认知说明所有链上协议必须考虑互通性，链上数据任何服务商都可读取，按类似 HTTP 的公开协议构建，不得自定义协议，以 `reference/schema-master`、`reference/bap-master`、`reference/1sat-ordinals-master` 的文档和代码为准，后续实现与测试保持一致。

已落地：

- 原统一核心认知移至 `Archive/product/核心认知.md`，权限 0444，文首标记归档只读；原路径不再作为事实来源。
- [共有核心认知](spec/domain/核心认知-共有.md)：新增 §5.5 链上协议与互通性、不变量 22、验收 27；§6.5、§10.8、§13.2、§14 同步；§0 改为共有与领域分册共同构成 SSOT。[Identity 核心认知](spec/domain/identity/核心认知-Identity.md) §6.4/§6.6 引用该要求。
- 活跃入口与引用切到共有/领域核心认知：AGENTS、CLAUDE、spec README、Domain 入口、上下文映射、子域清单、Contracts、Decisions、前后端 Identity 入口、v0.4.0 清单、reference README、设计总指南。
- 历史文档、评审报告、旧 PRD 与 prototype worktree 保留指向原路径的旧链接，未改写。

验证：被改文档新增的相对链接与锚点 0 个悬空（progress 仍保留 2 条指向已删除历史文档的旧链接）；表格列数与围栏一致；`feature_list.json` 与 `versions/v0.4.0.yaml` 可解析，事项 id 唯一。未运行代码、集成或链上验证。

独立评审与整改：两路子代理评审已完成。已修正来源锁定状态、Sigma/BEEF/BRC-100 边界、公开规范判定、验收 27 可执行性、Contracts Binding 门禁、交易构造边界、不变量 22 重复、§13.2 跨分册引用、V6 旧链接、清单 domainCores、BDD Sources 与技能模板旧路径。

Content Revision 私有 MAP 冲突已按用户裁决处理：`ownword.*` 标记 legacy，不再扩展，不得作为新实现依据；§5.5、Content §7.5/§10.3/§12 写明迁移要求，v0.2.0 两份实现文档加 legacy 提示，ADR-002 同步标注。

当前无 in-progress 项；简化设计文档已提交（d9f6dae、56e3123），待人工复核。

唯一下一步：人工复核[简化设计 v0.5.0](spec/domain/identity/实现设计-Identity-单一模式与简化存储-v0.5.0-20261201-124500.md)（含 2026-12-02 PostgreSQL 存储与按 TxID proof 修订）、[平台 PostgreSQL 存储实现设计](spec/backend/存储-PostgreSQL平台-v0.6.0-20261202-0055.md)与[supporting.feature](spec/contracts/acceptance/supporting.feature) 新增的 SUP-07 proof 场景，确认“待确认”项。
