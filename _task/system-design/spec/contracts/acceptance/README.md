# 跨端验收（Acceptance）

BDD 文件是将已批准 PRD 行为转换为可执行验收的**派生资产**；**PRD 和[核心认知分册](../../domain/README.md)仍是规则权威**。

- [identity.feature](identity.feature)：38 个 Identity 设计级场景（Outline 含 8 行映射样例），覆盖钱包委托、公共状态、DTO/Profile、密钥轮换、同步与恢复、全链数据身份归属、身份可用性与停用门禁、销毁证明与终态边界。
- [content.feature](content.feature)：15 个 Content 设计级场景，覆盖发布取消、钱包广播成功即已发布、同步失败仍显示已发布并重试、Bitails 外链、TxID 幂等与并发、修订新建与旧版可读、缺失前版、历史竞争分支、未归属展示、legacy 字段作为已登记例外继续接受、旧版后继拒绝、正文未变化与历史冲突冻结。`ACC-08` 以钱包广播成功 + OwnWord 写入 + 本地可读为准，不依赖 indexer/pending；仅 `@ACC-09` 带 `@requires-revision-protocol`，表示第三方公开协议互通迁移后单独验收，不阻塞本轮；`@ACC-10`、`@ACC-11`、缺失前版、历史并行与 legacy 字段场景带 `@requires-legacy-revision-exception`，在 §7.5 与共有 §5.5 登记的临时例外有效期内可按既有三字段执行，迁移关闭后失效；不再使用 `@requires-indexer`。Content 不属于 v0.1.0 Identity-only 交付范围。本轮实现已落地（后端 `b9aa262`、前端 `0506ad2`），部分断言由后端单测/合同测试、E2E 81/81 与前端测试覆盖；并行/同步失败/取消浏览器场景与主网未执行，场景未标记通过。
- [Content 修订单线与签名前检查验收清单](验收清单-Content修订单线与签名前检查-20261203-1813.md)：后端 `BE-01`～`BE-17`、前端 `FE-01`～`FE-22` 的执行清单，含可观察判据、执行入口、证据与状态列（通过层级/部分验证/未执行/跳过）、16 行覆盖矩阵、15 个 BDD 场景映射、固定基线（后端设计 `ee7c690`、实现 `b9aa262`；前端设计 `6f9bcca`、实现 `0506ad2`；E2E 执行 SHA `cd756e9`/`34583e4`）、19 个前端既有失败修复结果、E2E 命令与 case ID、OpenAPI 验证、放行条件与回滚。本轮已记录后端单测/合同测试、E2E 11 批 81/81、前端 61/61 与部分浏览器证据；主网、OpenAPI 持久化生成、不同作者并发固定 201+409 与部分浏览器场景未执行。
- [supporting.feature](supporting.feature)：18 个支撑域场景，覆盖 SUP-01~10 的授权、签名、执行/恢复、链状态、Ordinal 输出/历史和编号缺口。
- [artifact.feature](artifact.feature)：编号待确认与 Current Binding 的产品行为草案，**不代表公开 Binding 协议已经落地**。
- [Artifact v0.1.0 验收报告](验收报告-Artifact-v0.1.0-20261205.md)：2026-12-05 实施的自动化门禁、HTTP/DB E2E、前端测试与浏览器证据；实现待人工复核。
- 验收 27（协议互通性）尚无对应的可执行 BDD 场景；实现阶段须补充独立解析器或上游 test vector 的互操作场景与证据，在此之前只作为设计级断言。
- 需求来源：[Identity v0.1.0 PRD](../../prd/v0.1/设计文档v0.1.md)、[Artifact v0.3.0 PRD](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md)、[Identity 领域设计](../../domain/identity/README.md)、[支撑域设计](../../domain/supporting/README.md)和[Content 领域设计](../../domain/content/README.md)。Content 场景直接派生自[Content 核心认知](../../domain/content/核心认知-Content.md) §11 第 7～11 项（`ACC-07`～`ACC-11`）与 §7.5，未新建 PRD。所有场景 needs-review，尚未接入自动测试运行器。

测试职责：前端验证操作流程、会话切换、持久化恢复与交互；后端验证原交易、协议、BAP 签名/历史归属、查询覆盖、投影和幂等；跨端集成验证同一 BAP ID/TxID/Proof 与错误语义。模拟钱包测试、真实浏览器钱包扩展与主网分别记录结果，禁止混写为“全部通过”。

待补的 Step Definition 和测试执行配置由实施任务完成；`@requires-revision-protocol`、`@requires-wallet-broadcast`、`@requires-chain-link` 等标签表示执行前置，不表示测试已通过。现有 Gherkin 文件属于设计级验收草案，执行状态与证据只写入验收报告；场景文件只保留状态/来源注释，不写通过标记。
