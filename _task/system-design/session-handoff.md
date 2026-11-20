# 当前交接

当前事项 `identity-domain-frontend-backend-v040` 已交付，状态 needs-review，无其他 in-progress 项。本次只拆分 Identity：前端、后端各一份领域设计，原跨端共享文档收缩为契约；范围和证据见[feature_list.json](feature_list.json)及[progress.md](progress.md)。

从 [Identity 领域入口](spec/domain/identity/README.md) 进入。前端领域设计定义 IdentitySession、IdentityIntent、ReviewSnapshot、OperationJournal、ProfileDraft、四个端口和意图状态机；后端领域设计定义 BapIdentity 聚合、TransactionEvidence、SignatureAttribution、Identity/Profile 投影、六个端口和同步/投影状态；跨端契约只保留 F-ID 端归属、共享规则、集成事件、端口归属和验收映射。

已通过：`feature_list.json` 可解析且 25 个事项 id 唯一；修改文档相对链接与锚点 0 缺失、围栏成对；`git diff --check` 通过。未运行产品代码、原型、真实钱包、Java/TS 运行时或主网验证。

唯一下一步：人工复核前后端 Identity 领域设计的聚合、状态和端口切分；通过后再评估 Content、Artifact、Relationship、Explorer。人工复核前维持 needs-review，`approvedForRelease=false`、`specSnapshot=null` 保持原值。
