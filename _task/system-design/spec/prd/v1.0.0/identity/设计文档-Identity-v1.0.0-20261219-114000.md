# OwnWord v1.0.0 · Identity 视觉与无快照设计

> 状态：**needs-review**。本文定义 Identity 在 v1.0.0 的页面视觉、交互与 Review 当前值收口；产品事实见[Identity 核心认知](../../../domain/identity/核心认知-Identity.md)。
> 原型基线：`4eb07d8 / v1.0.0-r17`；设计系统：Spectrum S2 `1.6.0`。

## 1. 目标

- My Identity、公开身份、Review/Ready、Security 按 r12/r15/r17 开放档案布局高保真还原，并保留 Review 无快照规则。
- 创建、编辑、轮换统一为 Review 当前值；前端不保存快照、Journal、恢复材料或 unknown 操作状态。
- 钱包切换清空未提交输入；已提交交易保留原身份。
- 保存实现前后截图，覆盖 1440/390/320、中英、深浅主题。

## 2. 页面规格

### 2.1 My Identity

- 页面标题 `My Identity` 为页面 `h1.task-title`：桌面 28px Sans/600/1.3、字距 0，≤700px 为 20px；不再使用 15px eyebrow。
- 姓名链接：头像桌面 72×72、≤650px 为 56×56；姓名桌面 20px Sans/500、行高 1.3、字距 0；≤650px 为 18px。
- 姓名不使用衬线字体，不加粗到 600；长姓名可换行。
- 类型 12px；Published 状态灯与类型同一行。
- 页头右侧：44×44 公开主页图标按钮、44×44 Security 图标按钮、 quiet Edit 按钮；图标按钮圆角 20px。
- 公开主页入口不再使用姓名行内 chevron；姓名整体仍是打开公开主页的链接，右侧图标提供第二个可达入口。
- BAP ID 与 Current 摘要使用开放 ChainRecord 行；Stable 状态紧邻 Inscription Number 值，Edit Profile 是唯一强调动作。
- 桌面内容轴 864px；资料区使用开放间距，不用卡片容器。≤650px 单列，页头动作右对齐。

### 2.2 公开身份

- 头像桌面 72×72、≤650px 为 56×56。
- 姓名 20px Sans/500、行高 1.3、字距 0；≤650px 为 18px；类型 12px。
- 简介最大 60ch、15px、行高 1.5。
- BAP ID 与数字 ID 使用开放 ChainRecord 行，Stable 紧邻编号；Details 保留为次要动作，窄屏允许换行。
- 不显示 Relationship details 与 Proof 长块；保留 Details 弹层。
- 关系操作使用 quiet 按钮，关注/好友与人数右对齐。

### 2.3 Review / Ready

- Review 卡片头像 48px；姓名 18px Sans/500、行高 1.3、字距 0。
- 简介行高 1.5；卡片 padding、边框、圆角沿用当前 S2 封装。
- Review 只读当前草稿/当前身份；不冻结、不比较 profile txid、不显示过期或失效。
- Ready 姓名与 Review 一致，18px Sans/500；确认状态、资料卡与 CTA 沿用当前 S2 封装。

### 2.4 Security / Rotation

- Security 页头、地址卡、密钥历史与 Review/Complete 布局沿用当前 S2 封装。
- Review 展示当前 BAP ID、当前地址、轮换影响与钱包授权入口；不保存轮换快照。
- 不显示 `Review expired`、`OUTCOME_UNKNOWN`、恢复、继续或原操作查询。
- 钱包拒绝/后端失败直接显示错误；用户重新发起。

## 3. 交互与状态

| 状态 | 行为 |
| --- | --- |
| 创建/编辑输入 | 当前页面内存；刷新或切换钱包清空 |
| Review | 展示当前输入；点击提交时读取当前值 |
| 提交中 | 单次提交锁；旧响应按会话代次丢弃 |
| 成功 | 显示后端/钱包真实回执；Ready 后进入 My Identity |
| 取消/失败 | 显示真实错误；不保存恢复材料，不自动重发 |
| 轮换 | BAP ID 不变；历史按签名时有效路径验证 |

## 4. 验收编号

- `ID-V01`：My Identity 标题层级与方案 C 字号。
- `ID-V02`：44px 公开主页入口、无裸 chevron、键盘可达。
- `ID-V03`：390px 长姓名换行、BAP ID/Artifact 双列改单列、无横向溢出。
- `ID-V04`：Review/Ready 姓名 18px/500。
- `ID-V05`：1440px 标识区两列标签/值同基线，BAP ID 完整值可复制。
- `ID-R01`：Review 当前值、无快照/失效。
- `ID-R02`：轮换 Review 当前值、无 Journal/恢复/unknown。
- `ID-R03`：钱包切换清空未提交输入，已提交交易保留原身份。
- `ID-A11Y`：焦点顺序、图标按钮名称、状态不只靠颜色。

原型评论整改映射：`A01 → ID-V02`、`A02 → ID-V01`、`A03 → ID-V03 + ID-V05`。

## 5. 非目标

- 不改变 Identity 协议、资料字段或密钥历史规则。
- 不新增可用性/销毁管理界面。
- 不引入第二套设计系统。

## 6. 参考

- [Identity 核心认知](../../../domain/identity/核心认知-Identity.md)
- [ADR：Review 无快照](../../../decisions/ADR-Review无快照-20261218-170000.md)
- [原型 r17](../../../../../prototype-worktree/ownword-v0.1.0/ownword-prototype/version.json)
- [评论修复方案](../../../../../prototype-worktree/ownword-v0.1.0/ownword-prototype/design-proposal-comment-fixes-20261214-192619.html)
