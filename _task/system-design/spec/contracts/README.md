# 跨端契约（Contracts）

本目录保存前后端对接、可自动检查的契约资产。**产品领域事实由[核心认知分册](../domain/README.md)定义**；契约给出 API/数据/错误/验收的具体接口形状，不独立定义另一套领域规则。

| 目录 | 当前入口 | 状态 |
| --- | --- | --- |
| OpenAPI | [Artifact v0.1.0 快照](openapi/ownword-generated-v0.1.0-artifact-20261205.yaml) | **needs-review**：代码注解生成的 14 条路由（Artifact 7 条），见[生成说明](openapi/ownword-generated-v0.1.0-artifact-README.md)；[v0.4.0 历史快照](openapi/ownword-generated-v0.4.0-20261126-1800.yaml) 保留为 10 条路由对照 |
| Acceptance | [BDD 入口](acceptance/README.md) | **needs-review**：Identity 38 个场景（Outline 含 8 行映射）、支撑域 18 个、Artifact 3 个（含 OwnWord Binding 与转移失效设计场景）；均尚未接入执行框架。Artifact 的实施验收见[验收清单](acceptance/验收清单-Artifact-v0.1.0-20261205.md)，场景扩充属后续工作 |
| Artifact | [Artifact 契约入口](artifact/README.md) | **frozen v1（2026-12-05）**：7 条 API、错误码/`fid`、OwnWord Binding v1、4 表持久化契约与内容读取；实施中 |
| Content | [Content 契约 v0.2.0](content/Contracts-Content-v0.2.0-20261217.md) | **frozen v2（2026-12-17）**：新增 `F-API-10` 内容同步（200/4xx、`CONTENT_SYNC` 幂等、未归属 422），`transactions/sync` 内容路由迁出；读侧 `F-API-06`~`F-API-09` 与 golden 不变 |
| Upstream | [Yours 与 1sat 接入依据](upstream/接入依据-Yours与1sat-20261118-164032.md) | **needs-review**：外部接口、鉴权与固定版本源码证据；不等同于 OwnWord 已批准 HTTP 契约 |

开发规则：

1. 业务结果以[核心认知分册](../domain/README.md)为准，用例协作见 [Domain](../domain/README.md)；API 请求响应以确认后的 OpenAPI 为准；生成的 DTO 必须映射为各端领域结果模型。
2. 对 API 新增字段、错误、状态变化先检查现有前端 `lib/domain/types.ts`、Java `IdentityApi.java / TransactionSyncApi.java` 和相关测试样本，不按猜测填入正式 Schema。
3. `identitySignature=valid`、`networkAccepted`、`indexCoverage` 必须保留各自证据语义，不能合并为成功布尔值。
4. 用户授权、签名、广播、同步、公共链上可发现性是不同阶段；测试和合同不把模拟成功当成主网事实。
5. 本人身份动作与授权委托 Wallet/SDK；公共 `IdentityResolution=unknown` 不单独否决钱包已有动作。已知冲突、钱包能力不明和原执行未决先恢复；不新增 OwnWord Root 控制型初始化许可 API。
6. OwnWord Binding 是用户 2026-12-05 裁决的 OwnWord 独有链上协议（[决策记录](../domain/artifact/决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)），不是公开标准；字节编码、版本、验证器与 7 条 Artifact API 已由[Artifact 契约冻结稿](artifact/Contracts-Artifact-v0.1.0-20261205.md)冻结为 v1。Transfer 不在 v0.1.0 范围。
7. 公开身份、内容与关系读取必须应用[Identity 核心认知 §9.2.5](../domain/identity/核心认知-Identity.md#925-身份可用性)的可用性与[§9.2.6](../domain/identity/核心认知-Identity.md#926-身份销毁)的销毁结论：停用或未知时返回显式不可用，销毁时返回已验证销毁结果，均不得返回 404、空列表或未发布；本期可用性通过受控数据维护生效，不定义管理端路由，用户端不得持有维护凭据。
8. 所有进入业务模型的链上数据必须按[Identity 核心认知 §6.6](../domain/identity/核心认知-Identity.md#66-全部链上业务数据的身份归属)归属到唯一 BAP ID；契约只返回归属结果与证据，不以付款地址、owner、creator、Binding 或自报 `bapId` 代替身份签名。

业务约束统一引用[核心认知分册](../domain/README.md)；用例与责任映射见 [Identity 领域设计](../domain/identity/README.md)、[支撑域设计](../domain/supporting/README.md)，目标状态见[当前版本基线](../versions/v0.1.0.yaml)。链/Ordinal 逻辑端口需经实际 fixtures 确认后再定义 HTTP 契约。
