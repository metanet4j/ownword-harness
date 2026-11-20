# 当前交接

当前事项 `identity-domain-review-remediation-v040` 已交付，状态 needs-review，无其他 in-progress 项。已按评审意见整改 Identity 的核心表述、前端/后端领域设计、跨端契约和 skill/模板；范围和证据见[feature_list.json](feature_list.json)及[progress.md](progress.md)。

关键变化：签名路径字段由 Backend Identity 承接；原交易接收/幂等/原始证据归 Backend Transaction，Identity 只消费已同步证据；IdentityStatus 由前端结合钱包状态与意图派生，后端只产出 IdentityResolution；前端只保留意图状态并映射支撑域执行状态；端口只在所属端定义；跨端契约收缩为索引与端分工。core-principle/domain-design 已补前后端拆分、只读投影型上下文和 E-/EV-/D-* 编号规则。

已通过：修改文档相对链接/锚点 0 缺失、围栏成对；`feature_list.json` 可解析且 26 个事项 id 唯一；`versions/v0.4.0.yaml` 可解析；`git diff --check`（CRLF-aware）通过。未运行产品代码、原型、真实钱包、Java/TS 运行时或主网验证。

唯一下一步：人工复核整改后的核心、前后端领域设计和跨端契约，重点确认 Transaction/Identity 分工与 IdentityStatus/IdentityResolution 派生边界。人工复核前维持 needs-review，`approvedForRelease=false`、`specSnapshot=null` 保持原值。
