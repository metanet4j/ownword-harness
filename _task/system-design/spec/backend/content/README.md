# Backend / Content

- **统一幂等改造方案（needs-review，2026-12-17）**：[Content 统一幂等改造方案](改造方案-Content统一幂等-20261217-132934.md)：`POST /api/v1/contents/sync`（`F-API-10`，`bapId`+`rawTx`，服务端派生 txid，成功统一 200、未归属 422、`CONTENT_SYNC` 幂等）；`transactions/sync` 只保留身份/头像。实现已落地，待人工复核。
- **v1.0.0 媒体与 Tags（r17 对齐）**：[Content v1.0.0 后端实现设计](实现设计-Content-v1.0.0-20261219-121500.md)：双输出解析、2 MiB 媒体、Tags 投影/查询、Tags-only Revision、服务端归档上传与归档优先读取；后端基线 `feature/v1.0.0 @ b336fa5`。
- **代码结构设计（needs-review）**：[Content 代码结构设计](代码结构设计-Content-v0.1.0-20261203-122935.md)：分层落位、领域模型、端口与持久化、DTO 与契约、测试 seam；只定义结构重构，不新增产品能力。
- **实现状态（2026-12-04）**：代码结构 P0–P4 与单线修订、两个错误码、读侧去链、本地快照 Proof、TxID 幂等已落地，提交 `b9aa262`；ownword 202/0/0/1、Checkstyle 0、`component-bsocial` 78/78、reactor 14 模块全绿；E2E 11 批 81/81（run `20261204-2005-content-revision-final`）。不同作者并发固定 201+409、真实链上确认与 OpenAPI 持久化生成未验证。
- **范围**：Content 属于 v1.0.0 产品交付范围；媒体/Tags/Social/Comment 与媒体归档增量已实现，待人工复核。
- **领域依据**：[Content 领域设计](../../domain/content/领域设计-Content-v0.1.0-20261203-1315.md)（七维、needs-review）与[读取与投影实现设计](../../domain/content/实现设计-Content-读取与投影-v0.1.0-20261203-1315.md)（存储、读写路径、协议错误码、本地快照 Proof、TxID 幂等）；产品事实见[Content 核心认知](../../domain/content/核心认知-Content.md)与[共有核心认知](../../domain/核心认知-共有.md)。读取不实时查链、不返回 502；Proof/确认来自本地快照。
- **存储**：[平台 PostgreSQL 存储实现](../存储-PostgreSQL平台-v0.6.0-20261202-0055.md)：`bsocial_tx_record` 为内容与头像唯一事实源。
- **实施计划**：Content 重构计划 P0–P4、文件归属与验证门禁；原文档已清理，历史追溯 Git。
- **参考结构**：[Identity 代码结构设计](../identity/代码结构设计-Identity-v0.1.0-20261126-163000.md)：分层、端口、DTO、异常映射与架构规则。
