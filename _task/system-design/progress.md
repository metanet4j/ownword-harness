# 当前进展

当前事项为 `identity-availability-v040`，状态 needs-review。已按用户裁决新增平台侧本地身份可用性：停用后该身份在 OwnWord 内不能使用任何身份相关功能，公开读取显式表达不可用；不改变链上事实、BAP ID 或 `IdentityStatus`。任务范围和证据见[feature_list.json](feature_list.json)。

## 当前产出

- [核心认知](spec/核心认知.md)：新增 `IdentityAvailability` 术语、ID-A09、F-ID-06、§9.2.5、EV-ID-09、ID-13、不变量 16/17 与 §11.21/22；§12.9 登记管理端鉴权待确认。
- [Identity 跨端契约](spec/domain/identity/领域设计-Identity-v0.4.0-20261117-175100.md)：分配 F-ID-06/ID-13 端责任，登记可用性状态、EV-ID-09 与验收映射。
- [Identity 后端领域设计](spec/domain/identity/领域设计-Identity-后端-v0.4.0-20261120-114539.md)：把可用性记录定为唯一可写本地记录，新增 D-BE-09/10、门禁用例、端口、§7.4 状态、边界与 OQ-BE-05。
- [Identity 前端领域设计](spec/domain/identity/领域设计-Identity-前端-v0.4.0-20261120-114539.md)：新增 AvailabilityView、GateIdentityOperation、`REJECTED` 意图状态、可用性快照与数据一致性；不提供运营入口。
- [支撑域](spec/domain/supporting/领域设计-支撑域-v0.4.0-20261118-141904.md)、[上下文映射](spec/domain/上下文映射-v0.4.0-20261117-175100.md)：Transaction 新 `operationId` 须经 `IdentityAvailabilityReader` 准入。
- [OpenAPI](spec/contracts/openapi/ownword.yaml) 与 [Identity BDD](spec/contracts/acceptance/identity.feature)：`availability` 字段、三条候选运营端接口、401/403 响应与 6 个停用/启用场景。
- [后端实现设计](spec/backend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)、[前端实现设计](spec/frontend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)：门禁顺序、运营端接口、公开组合与验证项。
- [PRD v0.4.0](spec/prd/v0.4.0/设计文档v0.4.0-个人主页-20260918.md)：§3.2 停用身份公开访问表与 P01-D/E。

## 解决的问题

此前 Identity 只有链上派生的生命周期与公共查询状态，平台无法在不改链上事实的前提下停用一个身份。现在把“可用性”表达为独立本地维度：停用拒绝新操作与新增同步、阻止公开展示，但保留证据、BAP ID 与历史；启用后原事实恢复。历史草案 `backend/领域设计-Identity-v0.1.0` 仍只作迁移输入，未追加第二份状态定义。

## 验证范围

- 修改文档相对链接与锚点可解析；OpenAPI YAML 可解析（8 条路径、27 个 schema、`OperatorBearerAuth`）；`feature_list.json` 可解析且 29 个事项 id 唯一；Markdown 表格列数检查通过。
- 未运行浏览器、原型、真实钱包、Java/TS 运行时、管理端鉴权或主网验证；本次仅文档。

## 实施限制与下一步

停用/启用仅作用于 OwnWord 本地，其他客户端与协议层不受影响；管理端身份、鉴权、凭据保管与权限矩阵属核心认知 §12.9，未关闭前运营端接口不得部署在公共无鉴权路径。用户可见文案、申诉引导和是否补运营端原型仍待确认。

唯一下一步：人工复核可用性状态语义、公开不可用表现与管理端鉴权边界。
