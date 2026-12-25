# Relationship 领域入口

> Relationship 属于当前 v1.0.0 目标。**独立领域设计尚未完成/评审**，本 README 仅是导航和缺口说明，不把产品原型当成正式后端契约。

## 当前依据

- [Relationship 核心认知](核心认知-Relationship.md)与[共有核心认知](../核心认知-共有.md)：产品事实与领域术语的唯一来源；跨领域规则见共有分册。
- [Relationship 完整时序图](时序图-Relationship-完整流程/README.md)：当前实现的 Follow/Unfollow、Friend 申请/接受、关系读取、名单、通信公钥与同步投影；含现状观察与待确认。
- [Review 无快照改造说明](../../frontend/relationship/改造说明-Review无快照-20261218-170000.md)：Follow/Unfollow/Friend 的当前值 Review，以及删除 Journal、已签材料持久化、pending targets、恢复选择与 OUTCOME_UNKNOWN 的前端结论。
- [v0.4.0 历史 PRD](../../prd/v0.4.0/设计文档v0.4.0-个人主页-20260918.md)：页面与关系范围的来源；其中 §4.9、P09 的 Review 冻结、旧授权失效与结果未知恢复已由 [2026-12-18 裁决](../../decisions/ADR-Review无快照-20261218-170000.md)取代，不再作为实现依据。
- [Context Map](../上下文映射-20261117-175100.md)：上下文协作关系。
- [当前版本清单](../../versions/v1.0.0.yaml)：当前目标进度与未关闭门禁。

## 已核实的范围与实现缺口

v0.4.0 原型已包含 Follow、好友申请/接受、公开关注与粉丝；尚没有经生产验证的完整 Friend 授权契约。关系状态与操作状态由后端统一维护，前端不保存 Journal 或恢复材料。

**实现前必须核实**：Relationship 端点使用 BAP ID；单方 Friend 不能认定双方已成立，拒绝/撤销等未确定的协议功能保持待验证。

当前不可凭空生成新的领域字段、API 或正式验收结果；后续新增带时间戳的领域设计文件并在本入口引用。审批前保持 needs-review。
