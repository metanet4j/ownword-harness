# 跨端验收（Acceptance）

BDD 文件是将已批准 PRD 行为转换为可执行验收的**派生资产**；**PRD 和[核心认知分册](../../domain/README.md)仍是规则权威**。

- [identity.feature](identity.feature)：38 个 Identity 设计级场景（Outline 含 8 行映射样例），覆盖钱包委托、公共状态、DTO/Profile、密钥轮换、同步与恢复、全链数据身份归属、身份可用性与停用门禁、销毁证明与终态边界。
- [content.feature](content.feature)：10 个 Content 设计级场景，覆盖发布取消、已接收未挖矿、修订新建与旧版可读、缺失前版、历史竞争分支、未归属展示、legacy 字段作为兼容例外继续接受、旧版后继拒绝、正文未变化与历史冲突冻结；`@requires-revision-protocol` 依赖 Content 核心认知 §12 迁移关闭，不代表当前通过。Content 不属于 v0.1.0 Identity-only 交付范围。
- [Content 修订单线与签名前检查验收清单](验收清单-Content修订单线与签名前检查-20261203-1813.md)：后端单线/后继拒绝/无变化/历史冻结、前端两次检查与版本历史展示的 BE/FE 执行清单、10 个 BDD 场景映射、验证命令与放行条件；设计阶段文档，尚无通过结果。
- [supporting.feature](supporting.feature)：18 个支撑域场景，覆盖 SUP-01~10 的授权、签名、执行/恢复、链状态、Ordinal 输出/历史和编号缺口。
- [artifact.feature](artifact.feature)：编号待确认与 Current Binding 的产品行为草案，**不代表公开 Binding 协议已经落地**。
- 验收 27（协议互通性）尚无对应的可执行 BDD 场景；实现阶段须补充独立解析器或上游 test vector 的互操作场景与证据，在此之前只作为设计级断言。
- 需求来源：[Identity v0.1.0 PRD](../../prd/v0.1/设计文档v0.1.md)、[Artifact v0.3.0 PRD](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md)、[Identity 领域设计](../../domain/identity/README.md)、[支撑域设计](../../domain/supporting/README.md)和[Content 领域设计](../../domain/content/README.md)。Content 场景直接派生自[Content 核心认知](../../domain/content/核心认知-Content.md) §11 第 7/8/9 项与 §7.5，未新建 PRD。所有场景 needs-review，尚未接入自动测试运行器。

测试职责：前端验证操作流程、会话切换、持久化恢复与交互；后端验证原交易、协议、BAP 签名/历史归属、查询覆盖、投影和幂等；跨端集成验证同一 BAP ID/TxID/Proof 与错误语义。模拟钱包测试、真实浏览器钱包扩展与主网分别记录结果，禁止混写为“全部通过”。

待补的 Step Definition 和测试执行配置由实施任务完成；`@requires-indexer`、`@requires-mainnet` 等标签表示外部证据门禁，不表示测试已通过。现有 Gherkin 文件属于设计级验收草案。
