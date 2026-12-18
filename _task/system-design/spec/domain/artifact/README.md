# Artifact 领域入口

> 状态：needs-review。Artifact 是 `SD-03` 核心域，产品目标为 `v0.1.0`；创建/读取/幂等/结果页已实现，BAP 归属与转移待实施。本入口不把原型或实现设计当成生产契约。

## 当前设计

- [Artifact 核心认知](核心认知-Artifact.md)：术语、功能 `F-AR-01..08`、实体/属性 `E-AR`/`AR-A`/`AR-B`、值对象与查询 `V-AR`/`Q-AR`、关系 `REL-06/07/08`、状态 §9.4、界限 `AR-01..22`、验收 §11 与待确认 §12 的唯一事实来源。
- [Artifact 领域设计（v0.1.0，needs-review）](领域设计-Artifact-v0.1.0-20261205-145354.md)：七维领域设计；本域没有可写业务聚合，OwnWord Binding 由链上协议验证后写入投影；含 `D-AR-01..17`、端口、三层状态、A01–A09 验收映射与 `OQ-AR-01..15`。
- [BAP 归属与转移改造方案（2026-12-17，needs-review）](../../backend/artifact/改造方案-Artifact-BAP转移与归属-20261217-171608.md)：归属改为 `ownerBapId`，CREATE 创建者 BAP 为初始 owner，TRANSFER 为 BAP→BAP 并复用 MAP `toBapId`，BIND 只选 Current；广播即生效，实时事件确认，重组待办。
- [决策记录（2026-12-05）](决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)：OwnWord Binding 上链、独立 OP_RETURN、双签、转移失效、编号不阻塞、v0.1.0 不含 Transfer、图片预览。
- [后端实现设计（v0.1.0，needs-review）](实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md)：读写与投影行为、同步/观测/查找流程、4 张 active 表、幂等/错误映射、验收矩阵；当前无 Artifact 业务代码。
- [后端代码结构设计（v0.1.0，needs-review）](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md)：目标包结构、能力类、端口、4 张 active 表、7 条 proposed API、测试 seam；当前无 Artifact 业务代码。
- [前端实现设计（v0.1.0，needs-review）](../../frontend/artifact/实现设计-Artifact-v0.1.0-20261205-145354.md)：路由、页面状态、端口、HTTP 消费、图片、A01–A09 流程与验收映射；Review、表单与本地状态以 [Review 无快照改造说明](../../frontend/artifact/改造说明-Review无快照-20261218-170000.md) 为准；当前无 Artifact 前端代码。
- [设计评审报告（2026-12-05）](评审报告-Artifact设计-20261205-163449.md)：两路复核的 P0/P1 修复记录、后端实现设计的补充说明、2026-12-05 Binding 决策更新与仍开放的边界。

产品与行为依据：

- [Artifact 历史 PRD（原 v0.3.0 命名）](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md)：A01–A09、BDD 与生产依赖。
- 原型 `designs/own-word-prototype-pick`（`dev` @ `7e093a0`）：`artifact-model.js`、`artifact*.jsx` 与 `copy.js` 的产品行为与视觉事实；原型使用确定性模拟，不证明生产链上能力。
- [共有核心认知](../核心认知-共有.md)、[Identity 核心认知](../identity/核心认知-Identity.md)、[支撑域设计](../supporting/领域设计-支撑域-20261118-141904.md) §7、[上下文映射](../上下文映射-20261117-175100.md)、[子域清单](../子域清单.md)。

## 范围与实现缺口

- 原型与 PRD 覆盖创建、编号、Current/Binding、详情/Proof、转移、无效关联恢复与数字 ID 查找；创建/读取/幂等/结果页已实现，BAP 归属与转移方案待实施。
- 编号查询（`SUP-10`）、BAP Artifact 地址 可花费性、转移 BAP 签名与协议待闭环；按[核心认知 §12](核心认知-Artifact.md#12-待确认)与[领域设计 OQ](领域设计-Artifact-v0.1.0-20261205-145354.md#待确认oq-ar)保持待核实，不虚构端点、字段或生产契约。
- 后端 7 条 API、4 张 active 表与前端路由均为 proposed/设计级；实现前不得把设计文档写成已实现、已通过或已验收。
- 人工复核前保持 needs-review；发布与验收状态以[版本清单](../../versions/v0.1.0.yaml)和 `feature_list.json` 为准。
