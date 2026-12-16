# Backend / Artifact

- **统一幂等改造方案（needs-review）**：[Artifact 统一幂等改造方案](改造方案-Artifact统一幂等-20261216-171527.md)：新增平台幂等表与组件，Artifact 删除 `artifact_operation`，同步成功统一 200，结果页按 txid 保留，前端只组装与提交。
- **创建与绑定时序（现状梳理，needs-review）**：[Artifact 创建与绑定时序](时序图-Artifact-创建与绑定-20261216-141513.md)：CREATE 与 BIND/REMOVE 的完整调用链、钱包签名与广播边界、失败与幂等分支，以及待裁决的流程观察项。
- **实现设计（needs-review）**：[Artifact 读写与投影实现设计](../../domain/artifact/实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md)：读写行为、同步/观测/查找流程、表与索引、幂等/错误映射、验收矩阵。
- **代码结构设计（needs-review）**：[Artifact 代码结构设计](代码结构设计-Artifact-v0.1.0-20261205-145354.md)：目标包结构、能力类、领域结构映射、端口、查询模型、持久化提议、6 条 proposed API、命名与测试 seam。
- **实现状态（2026-12-05）**：**无 Artifact 业务代码**。最新 `dev` 后端 `280ecfe5` 的 `metanet4j-ownword` 只有 `common/content/identity/transaction` 包；无 Artifact 路由、表或测试。本文全部为目标设计，不代表已实现或已验证。
- **契约状态**：7 条 API（`GET /artifacts/{inscriptionId}`、`GET /artifact-inventory`、`GET /artifacts/by-number/{number}`、`POST /artifact-operations/sync`、`GET /artifact-operations/{operationId}`、`POST /artifacts/{inscriptionId}/observations`、`GET /artifacts/{inscriptionId}/content`）全部 proposed，需 Contracts 冻结后实现；不复用 `POST /transactions/sync` 登记 Ord 交易。
- **存储提议**：`artifact_projection`、`artifact_number_observation`、`artifact_binding`、`artifact_operation` 四张 active 表；SQL/DDL 只在 `metanet4j-store-sql`，手工执行且需平台存储负责人裁决（`OQ-BE-AR-01`）。
- **领域依据**：[Artifact 核心认知](../../domain/artifact/核心认知-Artifact.md)与[Artifact 领域设计](../../domain/artifact/领域设计-Artifact-v0.1.0-20261205-145354.md)；[前端实现设计](../../frontend/artifact/实现设计-Artifact-v0.1.0-20261205-145354.md)。
- **参照结构**：[Identity 代码结构设计](../identity/代码结构设计-Identity-v0.1.0-20261126-163000.md)、[Content 代码结构设计](../content/代码结构设计-Content-v0.1.0-20261203-122935.md)、[平台 PostgreSQL 存储设计](../存储-PostgreSQL平台-v0.6.0-20261202-0055.md)。
- **未关闭能力**：编号查询（SUP-10）、OwnWord Binding 协议编码/验证器、普通转移身份签名（v0.1.1）、Ord 交易同步端点形态、Wallet 能力与 DDL 裁决；实现前保持降级/待核实。
