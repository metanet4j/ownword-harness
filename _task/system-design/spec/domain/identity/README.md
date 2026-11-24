# Identity 领域入口

- **技术 Review 依据**：[Identity 跨端设计评审报告](评审报告-Identity-v0.4.0-20261118-103500.md)记录前轮问题；其中自建初始化资格的方案已按 Yours Wallet 管理边界修订，以当前领域文档为准。历史验签、真实钱包集成和主网门禁尚未通过运行验证。
- **跨端契约（v0.4.0 目标，needs-review）**：[Identity 跨端领域契约](领域设计-Identity-v0.4.0-20261117-175100.md)。只保留上下文边界、F-ID 端归属、共享规则、状态/事件/端口索引和验收映射。
- **前端领域设计（v0.4.0 目标，needs-review）**：[Identity 前端领域设计](领域设计-Identity-前端-v0.4.0-20261120-114539.md)。会话、意图、Review、Journal、Draft、恢复和前端端口。
- **后端领域设计（v0.4.0 目标，needs-review）**：[Identity 后端领域设计](领域设计-Identity-后端-v0.4.0-20261120-114539.md)。验签、历史归属、签名路径、投影和后端端口。
- **唯一产品事实**：[核心认知](../../核心认知.md)集中 Identity 术语、功能编号、实体/属性、关系、业务状态、身份可用性、跨上下文集成事件与规则索引；内部领域事件、聚合归属和端口由两端领域设计定义。不从 TypeScript DTO 或 Java 表结构反推业务规则。
- **身份可用性（停用/启用）**：定义为平台在 OwnWord 内的本地控制状态，见[核心认知 §9.2.5](../../核心认知.md#925-身份可用性)；本期只保留状态与记录入口、通过受控数据维护生效，不实现后台管理功能；不改变链上事实或 `IdentityStatus`。
- **身份销毁（DESTROYED）**：BAP root 签名 `ID ... 0` 交易证明的链上终态，见[核心认知 §9.2.6](../../核心认知.md#926-身份销毁)；与本地停用严格区分，销毁证明待[§12.10](../../核心认知.md#12-待确认)关闭。
- **全链业务数据归属**：所有进入业务模型的链上数据必须经身份签名归属到唯一 BAP ID，由 Identity 统一判定，其他上下文只消费，见[核心认知 §6.6](../../核心认知.md#66-全部链上业务数据的身份归属)；协议覆盖与主网历史证据待[§12.11](../../核心认知.md#12-待确认)关闭。
- **前端实现入口**：[Frontend / Identity](../../frontend/identity/README.md)。
- **后端实现入口**：[Backend / Identity](../../backend/identity/README.md)。
- **共享契约**：[Contracts](../../contracts/README.md)。
- **支撑边界**：[Frontend Wallet、Backend Transaction、Backend Chain Query](../supporting/README.md)。本人身份管理委托钱包，公共身份核验与业务验收由 OwnWord 组合完成。
- **历史草案**：[后端 Identity DDD 草案 v0.1.0](../../backend/领域设计-Identity-v0.1.0-20261117-165000.md)，保留供评审追溯；当前模型以前后端领域设计为准，历史草案中的 Artifact/Content/Explorer 边界不进入 Identity 领域。

## 编号登记

- `D-FE-*`：Identity 前端上下文本地对象，只由前端领域设计维护。
- `D-BE-*`：Identity 后端上下文本地对象，只由后端领域设计维护。
- `EV-ID-01~03`：Frontend Identity 内部领域事件，由前端领域设计定义；`EV-ID-04~10` 见[核心认知 §7.11](../../核心认知.md#711-identity-相关集成事件)。

领域文件、API 合同及实现文件均待人工评审；本目录不是产品发布凭据。
