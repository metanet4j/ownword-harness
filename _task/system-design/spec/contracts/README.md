# 跨端契约（Contracts）

本目录保存前后端对接、可自动检查的契约资产。**产品领域事实由[核心认知分册](../domain/README.md)定义**；契约给出 API/数据/错误/验收的具体接口形状，不独立定义另一套领域规则。

| 目录 | 当前入口 | 状态 |
| --- | --- | --- |
| OpenAPI | [v1.0.0 生成快照](openapi/ownword-generated-v1.0.0-20261219.yaml) | 已由代码重新生成并校验：31 条 GET/POST/PUT 路由、31 条 panorama |
| Acceptance | [BDD 入口](acceptance/README.md) | Identity、Content、Supporting、Artifact 场景按 Review 无快照与 v1.0.0 增量重整；执行状态写验收报告 |
| Artifact | [Artifact 契约入口](artifact/README.md) | v0.3.0 已冻结：`OWB2\|`、库存、迁移与地址历史；当前代码已实现 |
| Content | [Content 契约 v0.4.0](content/Contracts-Content-v0.4.0-20261226-121341.md) | frozen v4：媒体 2 MiB/12 MIME、Tags、媒体归档上传、幂等重试与读取回退；2026-12-26 胡先生确认 |
| Social/Comment | [Social 契约 v0.1.0](content/Contracts-Social-v0.1.0-20261219-123000.md) | frozen v1：Like/Unlike/Repost、Reply、3 层评论树、摘要与分页；2026-12-26 修订 |
| Upstream | [Yours 与 1sat 接入依据](upstream/接入依据-Yours与1sat-20261118-164032.md) | 外部接口、鉴权与固定版本源码证据；不等同于 OwnWord 已批准 HTTP 契约 |

开发规则：

1. 业务结果以核心认知为准；API 请求响应以确认后的 OpenAPI 为准；生成的 DTO 必须映射为各端领域结果模型。
2. 对 API 新增字段、错误、状态变化先检查现有前端类型、Java Controller 和测试样本，不按猜测填入正式 Schema。
3. `identitySignature=valid`、`networkAccepted`、`indexCoverage` 保留各自证据语义，不能合并为成功布尔值。
4. 用户授权、签名、广播、同步、公共链上可发现性是不同阶段；测试和合同不把模拟成功当成主网事实。
5. Review 无快照；前端不保存 Review、Journal、已签恢复材料或业务状态机，仅 Content 草稿及其经确认的媒体/回复草稿持久化。
6. Artifact Binding v1 与 Transfer v2 是已登记的 OwnWord 私有协议例外；当前前后端按 `OWB2|` 实现，第三方互通仍为外部门槛。
7. 公开身份、内容与关系读取必须表达 Identity 可用性与销毁结论，不得用 404、空列表或未发布伪装不可用。
8. 所有进入业务模型的链上数据必须按 Identity 核心认知归属到唯一 BAP ID；付款地址、owner、creator、Binding 或自报 `bapId` 不能替代身份签名。
9. 交易构造、签名、广播按 ADR-002 归属 Yours Wallet；后端只解析、验证、同步和投影。

业务约束统一引用核心认知；目标状态见[当前版本基线](../versions/v1.0.0.yaml)。
