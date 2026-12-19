# Backend / Artifact

- **BAP 归属与转移改造方案（needs-review）**：[Artifact BAP 归属与转移改造方案](改造方案-Artifact-BAP转移与归属-20261217-171608.md)：归属改为 `ownerBapId`，CREATE 创建者 BAP 为初始 owner，TRANSFER 为 BAP→BAP 并复用 MAP `toBapId`，BIND 只选 Current；广播即生效，实时事件确认，重组待办。
- **统一幂等改造方案（needs-review）**：[Artifact 统一幂等改造方案](改造方案-Artifact统一幂等-20261216-171527.md)：新增平台幂等表与组件，Artifact 删除 `artifact_operation`，同步成功统一 200，结果页按 txid 保留，前端只组装与提交。
- **创建与绑定时序（现状梳理，needs-review）**：[Artifact 创建与绑定时序](时序图-Artifact-创建与绑定-20261216-141513.md)：CREATE 与 BIND/REMOVE 的完整调用链、钱包签名与广播边界、失败与幂等分支，以及待裁决的流程观察项。
- **实现设计（needs-review）**：[Artifact 读写与投影实现设计](../../domain/artifact/实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md)：读写行为、同步/观测/查找流程、表与索引、幂等/错误映射、验收矩阵。
- **v1.0.0 实现设计（needs-review）**：[Artifact v1.0.0 协议、迁移与库存](实现设计-Artifact-v1.0.0-20261219-112000.md)：OWB2、BAP 密钥历史、旧 BIND 迁移、库存 held 与 owner 证据。
- **代码结构设计（needs-review）**：[Artifact 代码结构设计](代码结构设计-Artifact-v0.1.0-20261205-145354.md)：目标包结构、能力类、领域结构映射、端口、查询模型、持久化提议、6 条 proposed API、命名与测试 seam。
- **实现状态（2026-12-19）**：Artifact 读写、幂等、结果页与 BAP 归属/转移已实现并合入 `dev @ 6af5d1a`；D1 已冻结目标契约，OWB2、迁移、库存与轮换验签待 I1。
- **契约状态**：写侧以 [Contracts v0.3.0](../../contracts/artifact/Contracts-Artifact-v0.3.0-20261217.md) 为准；当前 OWBAP1 代码待迁移。
- **存储提议**：`artifact_projection`、`artifact_number_observation`、`artifact_binding`、`idempotency_record`；BAP 方案新增 `artifact_transfer`。SQL/DDL 只在 `metanet4j-store-sql`，手工执行且需平台存储负责人裁决（`OQ-BE-AR-01`）。
- **领域依据**：[Artifact 核心认知](../../domain/artifact/核心认知-Artifact.md)与[Artifact 领域设计](../../domain/artifact/领域设计-Artifact-v0.1.0-20261205-145354.md)；[前端实现设计](../../frontend/artifact/实现设计-Artifact-v0.1.0-20261205-145354.md)。
- **参照结构**：[Identity 代码结构设计](../identity/代码结构设计-Identity-v0.1.0-20261126-163000.md)、[Content 代码结构设计](../content/代码结构设计-Content-v0.1.0-20261203-122935.md)、[平台 PostgreSQL 存储设计](../存储-PostgreSQL平台-v0.6.0-20261202-0055.md)。
- **未关闭能力**：编号查询（SUP-10）、Transfer 私有协议治理、Contracts v0.3.0 冻结、旧 BIND 迁移、库存 ownerBapId 口径、ADR-002 钱包编码能力；重组与定时任务列待办。
