# 当前进展

当前事项为 `identity-availability-v040`，状态 needs-review。已按用户裁决落成两类身份状态：平台本地可停用/启用的可用性（只留状态与记录入口，通过受控数据维护生效，后台管理功能暂不处理），以及 BAP root 签名销毁交易证明的 `DESTROYED` 终态。两者在数据、门禁、公开展示与验收中严格区分。任务范围和证据见[feature_list.json](feature_list.json)。

## 当前产出

- [核心认知](spec/核心认知.md)：新增 `IdentityAvailability`、`IdentityDestruction`、ID-A09/A10、F-ID-06、§9.2.5、§9.2.6、V-ID-05、EV-ID-09/10、ID-13/14、不变量 16~19 与 §11.21~24；§12.9 登记数据维护审计，§12.10 登记销毁证明缺口。
- [Identity 跨端契约](spec/domain/identity/领域设计-Identity-v0.4.0-20261117-175100.md)：F-ID-06、ID-13/14 端责任，DESTROYED 优先且不可恢复，EV-ID-09/10。
- [Identity 后端领域设计](spec/domain/identity/领域设计-Identity-后端-v0.4.0-20261120-114539.md)：VerifyIdentityDestruction、D-BE-11/12、§7.5 终态、销毁/可用性读取端口与 OQ-BE-06；可用性唯一可写记录。
- [Identity 前端领域设计](spec/domain/identity/领域设计-Identity-前端-v0.4.0-20261120-114539.md)：DestructionView、销毁快照、GateIdentityOperation；不提供停用/启用/销毁入口。
- [支撑域](spec/domain/supporting/领域设计-支撑域-v0.4.0-20261118-141904.md)、[上下文映射](spec/domain/上下文映射-v0.4.0-20261117-175100.md)：新 `operationId` 先查销毁再查可用性。
- [OpenAPI](spec/contracts/openapi/ownword.yaml) 与 [Identity BDD](spec/contracts/acceptance/identity.feature)：移除管理端候选路由；新增 `kind=destroyed`、`destroyedTxid`、403/503 语义与 29 个场景。
- [后端实现设计](spec/backend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)、[前端实现设计](spec/frontend/identity/实现设计-Identity-v0.4.0-20261117-175100.md)：数据维护写入约束、销毁验证流水线与公开组合。
- [PRD v0.4.0](spec/prd/v0.4.0/设计文档v0.4.0-个人主页-20260918.md)：§3.2 区分停用与销毁，新增 P01-F/G。

## 解决的问题

此前设计把停用当作唯一状态，且假设了管理端接口；本轮改为“状态入口 + 数据维护生效”，并补上协议销毁：停用是本地可逆状态，销毁是链上终态。只靠停用记录、`REVOKE` 交易、索引缺失或地址 `0` 解析失败都不能推断销毁。

## 参考实现核查

BAP `PROTOCOL.md` 定义 root 签名 `ID ... 0` 交易销毁身份；`REVOKE` 只撤销 attestation。`bsv-bap` 0.3.4 源码无销毁实现；1sat-stack 的 BAP lookup 对地址 `0` 解析失败并忽略；Yours Wallet 与 `@1sat/actions` 无销毁 Action。因此销毁证明登记为 §12.10 待确认，未关闭前保持 ACTIVE/UNKNOWN。

## 验证范围

- 修改文档相对链接与锚点可解析；OpenAPI YAML 可解析（5 条路径、24 个 schema，无管理端路由）；`feature_list.json` 可解析且 29 个事项 id 唯一；Markdown 表格列数检查通过。
- 未运行浏览器、原型、真实钱包、Java/TS 运行时、受控数据维护或主网验证；本次仅文档。

## 实施限制与下一步

停用/启用仅作用于 OwnWord 本地，其他客户端与协议层不受影响；数据维护必须经同一领域校验，只追加、必填原因与操作方、已销毁拒绝。销毁不可由平台发起、不删除历史内容，也不提供恢复入口。

唯一下一步：人工复核停用与销毁的状态边界、销毁证据门槛与公开页面表现。
