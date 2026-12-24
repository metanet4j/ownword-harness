# Identity 领域入口

- **技术 Review 依据**：[Identity 跨端设计评审报告](评审报告-Identity-v0.4.0-20261118-103500.md)记录前轮问题；其中自建初始化资格的方案已按 Yours Wallet 管理边界修订，以当前领域文档为准。历史验签、真实钱包集成和主网门禁尚未通过运行验证。
- **唯一领域设计（needs-review）**：[Identity 领域设计](领域设计-Identity-v0.1.0-20261126-150643.md)。服务当前 v0.1.0 目标，覆盖目的、结构、功能、关系、属性、状态、边界与验收映射。
- **存储与简化设计（v0.1.0 目标，needs-review）**：[实现设计-单一模式与简化存储](实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md)。按用户 2026-12-01 确认删除 simulated 模式与本地同步记录，只按 txid 幂等，proof/观测实时查链并新增只读 `GET /transactions/{txid}/proof`，作者按 `bap_signer.address` 唯一命中；存储引擎 2026-12-02 按用户裁决切平台 PostgreSQL 18.7 一套表（库 `bap_user`），Mongo 不再默认；v0.4.0 存储与分流设计中冲突的条款已失效，历史文档保留供追溯。库表、访问层与运维见[平台 PostgreSQL 存储实现设计](../../backend/存储-PostgreSQL平台-v0.6.0-20261202-0055.md)。
- **唯一产品事实**：[Identity 核心认知](核心认知-Identity.md)与[共有核心认知](../核心认知-共有.md)集中 Identity 术语、功能编号、实体/属性、关系、业务状态、身份可用性、跨上下文集成事件与规则索引；内部领域事件、聚合归属和端口由本领域设计定义。不从 TypeScript DTO 或 Java 表结构反推业务规则。
- **身份可用性（停用/启用）**：定义为平台在 OwnWord 内的本地控制状态，见[核心认知 §9.2.5](核心认知-Identity.md#925-身份可用性)；本期只保留状态与记录入口、通过受控数据维护生效，不实现后台管理功能；不改变链上事实或 `IdentityStatus`。
- **身份销毁（DESTROYED）**：BAP root 签名 `ID ... 0` 交易证明的链上终态，见[核心认知 §9.2.6](核心认知-Identity.md#926-身份销毁)；与本地停用严格区分，销毁证明待[§12.10](核心认知-Identity.md#12-待确认)关闭。
- **全链业务数据归属**：所有进入业务模型的链上数据必须经身份签名归属到唯一 BAP ID，由 Identity 统一判定，其他上下文只消费，见[核心认知 §6.6](核心认知-Identity.md#66-全部链上业务数据的身份归属)；协议覆盖与主网历史证据待[§12.11](核心认知-Identity.md#12-待确认)关闭。
- **前端实现入口**：[Frontend / Identity](../../frontend/identity/README.md)。
- **后端实现入口**：[Backend / Identity](../../backend/identity/README.md)。
- **共享契约**：[Contracts](../../contracts/README.md)。
- **支撑边界**：[Wallet、Transaction、Chain Query](../supporting/README.md)。本人身份管理委托钱包，公共身份核验与业务验收由 OwnWord 组合完成。
- **完整时序图（现状）**：[Identity 完整时序图](<时序图-Identity-完整流程/README.md>)。按 `F-ID-01`～`F-ID-06` 与 `ID-14`/`ID-15`/`ID-10` 梳理当前真实代码的调用时序，附现状观察与待裁决项。

## 编号登记

- `D-ID-*`：Identity 上下文本地对象，由本领域设计维护；`D-FE-*`/`D-BE-*` 的迁移表见新领域设计文末。
- `EV-ID-01~03`：由本领域设计定义；`EV-ID-04~10` 见[核心认知 §7.11](核心认知-Identity.md#711-identity-相关集成事件)。
- `OQ-ID-*`：本领域设计自建的待确认项编号，只在本文内唯一。

领域文件、API 合同及实现文件均待人工评审；本目录不是产品发布凭据。
