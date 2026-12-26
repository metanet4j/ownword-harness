# 实现设计：Artifact v1.0.0 高保真与无快照

> 状态：**needs-review（r13/r14/r15/r17 对齐修订）**。本文是 Artifact 前端实现设计，基线为 r17 原型 `4eb07d8` 与 Review 无快照 ADR；接口以 [Contracts v0.3.0](../../contracts/artifact/Contracts-Artifact-v0.3.0-20261217.md) 为准。
> 代码基线：前端 `feature/v1.0.0 @ 50f4947`。

## 1. 范围

- Artifact 工作台、选择、详情、编号、查找、创建、Review、结果、关联/移除、Transfer 的 r13/r14/r15/r17 高保真对齐。
- Review 当前值、无快照、无 Journal、无恢复、钱包切换清空。
- 库存三组计数与已接收未 BIND 入口。
- BAP 地址历史与旧密钥可花费性提示。
- 实现前后截图与 E2E。

## 2. 页面与路由

| 路由 | v1.0.0 行为 |
| --- | --- |
| `/artifacts` | Current 摘要、OwnWord 已记录持有 / Previously linked、状态筛选；held 含已接收未 BIND |
| `/artifacts/new` | 创建当前输入；不自动 BIND；刷新/切换钱包清空 |
| `/artifacts/new/review` | 展示当前内容、名称、BAP ID 与公开影响；不冻结、不判断失效 |
| `/artifacts/select` | 仅展示 ownerBapId 匹配的钱包可控制资产；卡片直接进入 BIND Review |
| `/artifacts/{id}` | 编号、名称、ownerBapId、当前 outpoint、Current、四标签详情；地址仅作链上控制 |
| `/artifacts/{id}/bind`、`/remove` | Review 当前值；后端判定资格；失败显示真实错误 |
| `/artifacts/{id}/transfer` | 只选择接收 BAP，显示解析地址；不输入地址、不使用 root |
| `/artifacts/operations/{txid}` | 只读回执；刷新按 txid 读取；无 pending/unknown/恢复 |
| `/find` | r6 A08：960px 内容轴，姓名 20px/500，与身份详情布局一致 |

## 3. 状态与本地数据

- Artifact 表单、Review、图片与操作材料只存内存；刷新或钱包切换后清空重填。
- 不持久化 ReviewSnapshot、Journal、rawTx、Action reference、pending target 或恢复入口。
- 提交中锁只防双击；旧响应按会话代次丢弃。
- 后端结果是唯一业务状态来源；失败直接展示钱包或后端错误。

## 4. 库存

- `current`、`held`、`associationHistory` 三组分别计数。
- `current ⊆ held`；其他持有 = `held − current`。
- 已接收未 BIND：显示“已接收，未设为 Current”，提供 BIND 入口。
- 转出资产不再作为 Current；旧 ACTIVE 但 ownerBapId 不匹配时进入历史。
- 读取失败显示错误与重试，不显示空库存。

## 5. Transfer

1. 从详情或持有卡进入，只选择接收 BAP。
2. 调用 `GET /identities/{bapId}/artifact-address` 显示当前 signing address。
3. 若当前输出地址与当前签名地址不同，提示“该输出仍由历史签名地址控制，Wallet 需证明可花费”；TRANSFER 输出只选择接收 BAP 当前地址，不向历史地址转出。
4. Review 展示当前资产、origin、outpoint、接收 BAP、地址与双签名要求。
5. Wallet 按 ADR-002 构造 `OWB2|` canonical JSON、BAP 身份签名与 owner 花费签名，并广播。
6. 广播成功后调用 `/artifact-transfers/sync`；成功显示新 ownerBapId 与 txid。
7. 非 200 显示错误；不保存 rawTx、不提供同 TxID 重试或恢复，不重新广播。

## 6. 高保真规格

- 工作台 Current 与资产项使用开放行，去掉卡片外框；详情概览去掉容器与竖线；Proof 的静态事实与交易记录统一为开放 `ChainRecord`，长标识可换行，技术证明可展开。
- Artifact 状态筛选使用 S2 Picker（r6 A04），触发器 160×50，与视图切换同高。
- 详情保留编号大字、复制/刷新、名称、Associated identity、Proof 与 Association history 分层，使用 r17 的开放证据行。
- 320px Tabs 收拢为选择器，无横向溢出。
- 中英、深浅主题使用既有 S2 Token；状态不只靠颜色。

## 7. 截图与验收

每个受影响页面保存实现前、实现后同条件截图：1440×1000、390×844，受影响状态补 320px、中文、深色。

验收编号：

- r7 A1–A7：CREATE/BIND/TRANSFER/地址错误/签名错误/库存。
- r13–r15/r17 A8：工作台与详情去卡片、Proof 开放证据行、ChainRecord 统一与长标识换行。
- r6 A04：Artifact 状态筛选。
- 核心验收 49–51：迁移、库存、轮换。
- Review 无快照 E2E：当前值、刷新清空、钱包切换、无恢复入口。

## 8. 验证

- `npm run typecheck`、`npm run lint`、`npm test`、`npm run build`。
- 真实 API 用例显式启用 `OWNWORD_API_TEST_URL`；跳过不计通过。
- `agent-browser` 走通 CREATE、BIND、TRANSFER、接收方重新 BIND、错误态与响应式。
- 对照 r17 原型截图，核对布局、字级、间距、组件与交互。
