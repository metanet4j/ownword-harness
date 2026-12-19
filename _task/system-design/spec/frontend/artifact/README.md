# Frontend / Artifact

- **Review 无快照（2026-12-18）**：[Review 与本地状态改造说明](改造说明-Review无快照-20261218-170000.md)：Review 只展示当前输入、提交当前值；删除 Review 快照、失效判断、创建草稿、Journal/恢复/unknown；钱包切换清空重填；资格由后端判定。
- **BAP 归属与转移（2026-12-17）**：[Frontend Artifact v0.3.0 增量](实现设计-Artifact-v0.3.0-20261217.md)：ownerBapId、BAP 选择/地址解析、BAP+owner 双签名、广播即生效、Current 失效。
- **v1.0.0 高保真与无快照（2026-12-19）**：[Frontend Artifact v1.0.0 实现设计](实现设计-Artifact-v1.0.0-20261219-112000.md)：r7 页面、库存 held、Transfer v2、轮换提示与截图验收。
- **写侧实现设计（v1.0-refactor）**：[Frontend Artifact v0.2.0 增量](实现设计-Artifact-v0.2.0-20261217.md)：sync 按 txid、无 operationId/202/未决恢复、结果页按 txid。
- **基础实现设计（只读侧与原型依据仍适用）**：[Frontend Artifact v0.1.0 实现设计](实现设计-Artifact-v0.1.0-20261205-145354.md)：路由与页面状态、模块与端口、读侧 API、图片、A01–A09 流程、验收映射；Review 与草稿部分以改造说明为准。
- **实现状态（2026-12-19）**：Artifact 创建/读取/幂等/结果页与 BAP 归属/转移已实现并合入 `dev @ 6702e4f`；D1 目标契约已冻结，OWB2、库存与轮换提示待 I1。
- **契约状态**：写侧以 [Contracts v0.3.0](../../contracts/artifact/Contracts-Artifact-v0.3.0-20261217.md) 为准；BAP 转移/地址接口为 v0.3.0 增量。真实 API 测试需 `OWNWORD_API_TEST_URL`，跳过/未执行不计为通过。
- **依赖缺口**：钱包普通转移的 BAP 身份签名封装未闭环；BAP Artifact 地址接口已由后端提供；编号查询（SUP-10）未闭环；库存暂按 binding 返回，已接收未 BIND 的资产可能不显示。相关能力按 `OQ-FE-AR-*` 保持降级/待核实。
- **产品与领域依据**：[Artifact 核心认知](../../domain/artifact/核心认知-Artifact.md)、[Artifact 领域设计](../../domain/artifact/领域设计-Artifact-v0.1.0-20261205-145354.md)、[后端代码结构设计](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md)。
- **参照实现**：[Frontend Identity 实现设计](../identity/实现设计-Identity-v0.1.0-20261202-165946.md)、[Frontend Content 实现设计](../content/实现设计-Content-v0.1.0-20261203-1315.md)。
- **原型**：`_task/prototype-worktree/ownword-v0.1.0/ownword-prototype` `codex/prototype-v0.1.0 @ cafdbfd`（`v1.0.0-r7`）的 BAP Artifact 页面，作为当前对齐基线；模拟数据不证明生产能力。
