# 当前交接

当前事项 `identity-attribution-v040` 已交付，状态 needs-review，无其他 in-progress 项。范围和证据见[feature_list.json](feature_list.json)及[progress.md](progress.md)。

用户要求：Identity 域提供所有链上数据的身份确定能力；所有链上数据必须具备 identityKey 身份属性（协议显式字段或数据签名），并归属到 identity 身份；写入核心认知。

已落地：核心认知 §6.6 全链业务数据归属与 identityKey 身份属性（显式字段或签名，二者一致）、IdentityAttribution、目标 10、不变量 20/21、V-ID-06（identityAttribute）、ID-15、§10.6 责任、验收 25/26、§12.11；跨端契约与后端领域设计新增 `AttributeChainData`、D-BE-13、§7.6 四种归属结果与 `IdentityAttributionReader`；支撑域和上下文映射要求其他上下文只消费归属；OpenAPI 增 `attributionStatus`/`attributionBapId`；BDD 38 个场景；PRD 与前端领域设计要求未归属不显示作者。

代码现状：`AipHelper.verifySign`、`IdentityProtocol`（ID/ALIAS）、`PostProtocol`（Post AIP）、`ContentAuthors`（按 ID 链解析作者、歧义返回 null）已存在；Follow/Friend 的 MAP `bapID` 尚未与签名比对，Post 无显式字段；`ContentApi` 仅在 simulated 模式标 verified，live 为 `history-coverage-unknown`；Follow/Friend 与 Artifact/Binding 未接入；`metanet4j-component-bap.verifySig` 只按 root 地址验签。统一能力与主网历史覆盖待 §12.11 关闭。

已通过：文档相对链接/锚点可解析；OpenAPI YAML 可解析；feature_list.json 可解析且 31 个 id 唯一；表格列数检查通过。未运行真实交易向量、主网历史、浏览器或 Java/TS 运行时验证。

后端 Identity 领域设计已收敛为一份：删除 `spec/backend/领域设计-Identity-v0.1.0-20261117-165000.md`（`backend-identity-ddd-design-v010` 归档），只保留[后端领域设计](spec/domain/identity/领域设计-Identity-后端-v0.4.0-20261120-114539.md)；独有内容经核对已由核心认知、BDD、支撑域设计与实现设计覆盖，原文在 Git 历史。事项见 `spec-identity-backend-doc-dedup`。

后端 Identity 领域设计已按七维模版重写（事项 `backend-identity-domain-restructure`）：节序为七维，新增聚合清单说明、编号缺口、稳定内核、20 条迁移责任、事件分类与 32 条验收映射；补 `EV-ID-10` 与 `D-BE-14`。前端领域设计与跨端契约仍是旧节序。

新增 [子域与上下文清单](spec/domain/子域清单.md)（`subdomain-registry-v040`）：SD-01~12 索引、12 个上下文落点、5 项文档缺口与 OQ-SD-01~03；Content/Artifact/Relationship/Reading 尚无独立领域设计与实现设计。

唯一下一步：人工复核全链归属规则与 Identity 能力边界，再以各协议真实交易向量关闭 §12.11（`all-chain-data-attribution-and-history` 门禁）。人工复核前维持 needs-review，`approvedForRelease=false`、`specSnapshot=null` 保持原值。
