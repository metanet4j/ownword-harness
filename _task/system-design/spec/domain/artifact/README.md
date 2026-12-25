# Artifact 领域入口

> 状态：needs-review。Artifact 是 `SD-03` 核心域，产品目标为 `v1.0.0`；创建、读取、幂等、结果页与 BAP 归属/转移主链路已实现，协议治理、迁移与库存待 D1 收口。

## 当前设计

- [Artifact 核心认知](核心认知-Artifact.md)：术语、功能、实体/属性、关系、状态、界限、验收与待确认的唯一事实来源。
- [Artifact 领域设计](领域设计-Artifact-v0.1.0-20261205-145354.md)：七维领域设计、端口、状态与验收映射。
- [Artifact 完整时序图](时序图-Artifact-完整流程/README.md)：当前实现时序、跨流程与现状观察。
- [BAP 归属与转移改造方案](../../backend/artifact/改造方案-Artifact-BAP转移与归属-20261217-171608.md)：`ownerBapId`、CREATE 初始 owner、BAP→BAP 转移、BIND 仅 Current、广播即生效。
- [OwnWord Binding 决策](决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)：Binding 私有协议例外、双签、转移失效与编号不阻塞。
- [后端实现设计](实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md)与[前端实现设计](../../frontend/artifact/实现设计-Artifact-v0.3.0-20261217.md)：当前读写、转移、回执与 Review 无快照落点。
- [Contracts v0.3.0](../../contracts/artifact/Contracts-Artifact-v0.3.0-20261217.md)：BAP 归属/转移增量，D1 完成治理后冻结。
- [ADR-Artifact Transfer 协议族 v2](<../../decisions/ADR-Artifact Transfer协议族v2-20261219-111500.md>)：`OWB2|` canonical JSON、第二个受限例外与互通边界。
- [后端 v1.0.0 实现设计](../../backend/artifact/实现设计-Artifact-v1.0.0-20261219-112000.md)：协议验证、迁移、库存与轮换验签。
- [前端 v1.0.0 实现设计](../../frontend/artifact/实现设计-Artifact-v1.0.0-20261219-112000.md)：r7 高保真、无快照、库存与 Transfer。

## 实现与缺口

- CREATE/BIND/REMOVE、BAP 归属、BAP→BAP 转移、双签名与只读回执已实现，E2E 记录 65/65 全绿。
- Transfer 目标契约为 `OWB2|` + 第二个受限例外；当前 `OWBAP1` 代码待 I1 迁移。
- 旧 BIND 未回填 `artifact_transfer`，库存仍按 binding，已接收未 BIND 资产可能不显示。
- 编号查询、BAP 地址轮换后可花费性、ADR-002 钱包编码能力、重组与定时任务仍未关闭。
- 人工复核前保持 needs-review；发布状态见[版本清单](../../versions/v1.0.0.yaml)。
