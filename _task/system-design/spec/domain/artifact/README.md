# Artifact 领域入口

> 状态：needs-review。Artifact 是 `SD-03` 核心域，产品目标为 `v0.1.0`；属于当前 `v0.1.0` 设计范围，当前无业务实现。本入口不把原型或实现设计当成生产契约。

## 当前设计

- [Artifact 核心认知](核心认知-Artifact.md)：术语、功能 `F-AR-01..08`、实体/属性 `E-AR`/`AR-A`/`AR-B`、值对象与查询 `V-AR`/`Q-AR`、关系 `REL-06/07/08`、状态 §9.4、界限 `AR-01..22`、验收 §11 与待确认 §12 的唯一事实来源。
- [Artifact 领域设计（v0.1.0，needs-review）](领域设计-Artifact-v0.1.0-20261205-145354.md)：七维领域设计；本域没有可写业务聚合，OwnWord Binding 由链上协议验证后写入投影；含 `D-AR-01..16`、端口、三层状态、A01–A09 验收映射与 `OQ-AR-01..12`。
- [决策记录（2026-12-05）](决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)：OwnWord Binding 上链、独立 OP_RETURN、双签、转移失效、编号不阻塞、v0.1.0 不含 Transfer、图片预览。
- [后端实现设计（v0.1.0，needs-review）](实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md)：读写与投影行为、同步/观测/查找流程、4 张 active 表、幂等/错误映射、验收矩阵；当前无 Artifact 业务代码。
- [后端代码结构设计（v0.1.0，needs-review）](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md)：目标包结构、能力类、端口、4 张 active 表、7 条 proposed API、测试 seam；当前无 Artifact 业务代码。
- [前端实现设计（v0.1.0，needs-review）](../../frontend/artifact/实现设计-Artifact-v0.1.0-20261205-145354.md)：路由、页面状态、端口、HTTP 消费、本地草稿/图片、后端操作状态恢复、A01–A09 流程与验收映射；当前无 Artifact 前端代码。
- [设计评审报告（2026-12-05）](评审报告-Artifact设计-20261205-163449.md)：两路复核的 P0/P1 修复记录、后端实现设计的补充说明、2026-12-05 Binding 决策更新与仍开放的边界。

产品与行为依据：

- [Artifact 历史 PRD（原 v0.3.0 命名）](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md)：A01–A09、BDD 与生产依赖。
- 原型 `designs/own-word-prototype-pick`（`dev` @ `7e093a0`）：`artifact-model.js`、`artifact*.jsx` 与 `copy.js` 的产品行为与视觉事实；原型使用确定性模拟，不证明生产链上能力。
- [共有核心认知](../核心认知-共有.md)、[Identity 核心认知](../identity/核心认知-Identity.md)、[支撑域设计](../supporting/领域设计-支撑域-20261118-141904.md) §7、[上下文映射](../上下文映射-20261117-175100.md)、[子域清单](../子域清单.md)。

## 范围与实现缺口

- 原型与 PRD 覆盖创建、编号、Current/Binding、详情/Proof、转移、无效关联恢复与数字 ID 查找；**当前最新 `dev` 分支没有 Artifact 业务代码**（后端无 `artifact` 包，前端无 `/artifacts` 路由）。
- 编号查询（`SUP-10`）与普通转移身份签名未闭环；OwnWord Binding 协议已裁决、编码/验证器待冻结，按[核心认知 §12](核心认知-Artifact.md#12-待确认)与[领域设计 OQ](领域设计-Artifact-v0.1.0-20261205-145354.md#待确认oq-ar)保持待核实，不虚构端点、字段或生产契约。
- 后端 7 条 API、4 张 active 表与前端路由均为 proposed/设计级；实现前不得把设计文档写成已实现、已通过或已验收。
- 人工复核前保持 needs-review；发布与验收状态以[版本清单](../../versions/v0.1.0.yaml)和 `feature_list.json` 为准。
