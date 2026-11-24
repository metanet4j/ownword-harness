# 当前交接

当前事项 `identity-availability-v040` 已交付，状态 needs-review，无其他 in-progress 项。范围和证据见[feature_list.json](feature_list.json)及[progress.md](progress.md)。

用户裁决：停用/启用仅由平台管理侧发起、无需钱包签名；只作为 OwnWord 本地状态，不改链上事实或其他客户端；公开读取隐藏或标记不可用；可随时启用并保留操作方、原因、时点审计。

已落地：核心认知 §9.2.5（ENABLED/DISABLED、无记录为启用、读取失败为未知）、ID-A09、F-ID-06、EV-ID-09、ID-13、不变量 16/17、§11.21/22、§12.9；后端领域设计把可用性记录定为唯一可写本地记录（D-BE-09/10、门禁用例、§7.4、OQ-BE-05），前端新增 AvailabilityView、REJECTED 意图状态与门禁；Transaction 在接收新 operationId 前经 `IdentityAvailabilityReader` 准入；OpenAPI 增 `availability` 与三条候选运营端接口，Identity BDD 增 6 个场景（24 个）；PRD 增 §3.2 与 P01-D/E。

已通过：相对链接/锚点可解析；OpenAPI YAML 可解析（8 路径、27 schema）；feature_list.json 可解析且 29 个 id 唯一；表格列数检查通过。未运行浏览器、原型、真实钱包、Java/TS 运行时、管理端鉴权或主网验证。

唯一下一步：人工复核可用性语义、停用身份公开不可用表现与管理端鉴权边界（核心认知 §12.9）。人工复核前维持 needs-review，`approvedForRelease=false`、`specSnapshot=null` 保持原值。
