# Frontend / Artifact

- **写侧实现设计（v1.0-refactor）**：[Frontend Artifact v0.2.0 增量](实现设计-Artifact-v0.2.0-20261217.md)：sync 按 txid、无 operationId/202/未决恢复、结果页按 txid。
- **基础实现设计（只读侧与原型依据仍适用）**：[Frontend Artifact v0.1.0 实现设计](实现设计-Artifact-v0.1.0-20261205-145354.md)：路由与页面状态、模块与端口、读侧 API、草稿/图片、A01–A09 流程、验收映射。
- **实现状态（2026-12-05）**：**无 Artifact 前端代码**。最新 `dev` 前端 `58923283` 的 `app/` 只有 identity、content、read 路由；同源代理白名单无 artifact 路径，`lib/` 无 `artifact` 模块。本文全部为目标设计，不代表已实现或已验证。
- **契约状态**：后端 7 条 API 均为 proposed；前端按契约消费并标“当前不可调用”。真实 API 测试需 `OWNWORD_API_TEST_URL`，跳过/未执行不计为通过。
- **依赖缺口**：钱包有 `listOutputs` 但尚未封装 `1sat` Ordinal 持仓；高层 `inscribe` 与 SIGMA 身份签名未接入；编号查询（SUP-10）未闭环；OwnWord Binding 协议已裁决、编码/验证器待冻结；v0.1.0 不含 Transfer；Ord 交易不能经现有 `/transactions/sync` 登记。相关能力按 `OQ-FE-AR-*` 保持降级/待核实。
- **产品与领域依据**：[Artifact 核心认知](../../domain/artifact/核心认知-Artifact.md)、[Artifact 领域设计](../../domain/artifact/领域设计-Artifact-v0.1.0-20261205-145354.md)、[后端代码结构设计](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md)。
- **参照实现**：[Frontend Identity 实现设计](../identity/实现设计-Identity-v0.1.0-20261202-165946.md)、[Frontend Content 实现设计](../content/实现设计-Content-v0.1.0-20261203-1315.md)。
- **原型**：`designs/own-word-prototype-pick`（`dev` @ `7e093a0`）的 Artifact 模块，作为页面结构、状态与交互的高保真依据；模拟数据不证明生产能力。
