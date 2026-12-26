# 实现设计：Identity v1.0.0 高保真与无快照

> 状态：**needs-review（r12/r15/r17 对齐修订）**。本文是 Identity 前端实现设计；产品事实见[Identity 核心认知](../../domain/identity/核心认知-Identity.md)，视觉规格见[Identity v1.0.0 设计](../../prd/v1.0.0/identity/设计文档-Identity-v1.0.0-20261219-114000.md)。
> 基线：前端 `feature/v1.0.0 @ 50f4947`；原型 `4eb07d8 / v1.0.0-r17`。

## 1. 改造文件

| 文件 | 改造 |
| --- | --- |
| `app/identity/_components/MyIdentityScreen.tsx` | 页面 h1、方案 C 姓名/头像、公开入口图标、双列标识 |
| `app/u/_components/PublicIdentitySummary.tsx` | 桌面 72px/移动 56px 头像、20px Sans 姓名、开放 ChainRecord、Stable 与 Details |
| `app/u/public-homepage.css` | 公开姓名字号、头像、简介与标识宽度 |
| `app/identity/_components/IdentityReviewScreen.tsx` | Review 姓名 18px/500 |
| `app/identity/_components/IdentityResultScreen.tsx` | Ready 姓名 18px/500 |
| `lib/identity/rotation.ts` | 轮换上下文去冻结字段，保留 BAP/账户/epoch 与新鲜 signer 准入 |
| `app/identity-state.tsx`、`app/identity-app.tsx` | 删除 expectedProfileTxid 传递、旧 Review 提示与命名残留 |
| `app/identity/_components/IdentitySecurityScreen.tsx` | 删除 rotationReviewInvalid 与冻结地址/序号比较 |
| `lib/domain/types.ts`、`lib/domain/publish.ts`、`lib/domain/copy.ts` | 删除本地 profile txid 预检与失效文案，保留后端错误映射 |
| `tests/identity-rotation.test.mts`、`tests/api.test.mts`、`tests/yours-core.test.mts`、`tests/identity-security-r22.test.tsx` | 当前值、刷新/切换、无快照/无恢复、视觉几何 |

## 2. My Identity

- `h1.task-title` 显示 My Identity（桌面 28px/600，≤700px 20px）；姓名改为链接内 `span`，不再使用 h1。
- 姓名链接保留整体点击公开主页；右侧新增 44×44 `OpenIn` 图标按钮，去掉 `ChevronRight`。
- 头像 `size="xl"`，桌面 72px、≤650px 56px；姓名 `font-ownword-sans`、20px/500、行高 1.3、字距 0；≤650px 18px；类型 12px、间距 8px。
- 类型 12px；Edit 使用 quiet/soft 按钮，Security 与公开入口图标按钮 44px、圆角 20。
- BAP ID 与 Current 摘要使用开放 `ChainRecord`；Stable 紧邻 Inscription Number，Edit Profile 为唯一强调动作；保留完整值复制。

## 3. 公开身份

- 头像桌面 72px、≤650px 56px，姓名 20px Sans/500，类型 12px，简介 15px/1.5、60ch。
- BAP ID 与数字 ID 使用开放 `ChainRecord`；Stable 紧邻编号，Details 为次要动作；≤650px 单列。
- 关系按钮 quiet，人数 14px；Details 弹层保留，页头不直接渲染 Proof/Relationship details 长块。

## 4. Review / Ready

- 头像 48px；姓名 18px Sans/500、行高 1.3、字距 0。
- Review 从当前 draft/当前身份读取；点击提交时再次读取当前值。
- Ready 显示本次已提交资料或重新解析的当前资料；不读取 ReviewSnapshot。

## 5. 轮换无快照

Review 只展示当前值；实现已删除 `expectedProfileTxid` 比较、轮换冻结地址/序号比较与 `rotationReviewInvalid` 提示，并遵循以下规则：

1. Review 只展示当前 BAP ID、当前地址与轮换影响。
2. 删除 `expectedProfileTxid` 与本地 `PROFILE_CHANGED` 预检，保留后端真实冲突错误码；同时删除 `ReviewSnapshot`、`rotationReviewSnapshot`、`reviewIsValid`、`REVIEW_EXPIRED` 及等价字段。
3. 轮换提交上下文只保留 `bapId/accountPublicKey/epoch`；`preview` 仅用于展示当前地址/下一地址/序号，不作为冻结比较基准。删除 `IdentityRotationReview` 中的地址/序号字段、签名后与预览值比较及 `rotationReviewInvalid` 文案。
4. 删除轮换 Journal、rawTx、Action reference、pending target、恢复/继续/unknown 分支；`signed` 只保留 `{txid,nextAddress,sequence}` 展示字段。
5. 保留 `sessionEpoch`/请求代次，仅用于丢弃迟到响应；保留单次提交锁。
6. 保留提交前的身份可用性/销毁门禁与钱包密钥/后端签名地址一致性检查；它们是准入校验，不是 Review 快照。轮换签名前重新读取钱包 preview 与后端 history，使用 `identityRotationSignerMatches(preview.currentAddress, backend.address)` 的新鲜值做准入，禁止使用 Review 捕获地址。
7. 钱包切换清空轮换 Review 与未提交输入；已提交交易保留原身份。
8. 失败显示钱包或后端真实错误，用户重新发起。
9. 编辑资料冲突由后端返回；前端不显示本地“资料已变化/Review 过期”。

## 6. 状态与本地数据

| 数据 | 位置 | 生命周期 |
| --- | --- | --- |
| 当前资料/轮换输入 | 内存 | 刷新或钱包切换清空 |
| Review 当前值 | 内存派生 | 不持久化 |
| 提交中锁/会话代次 | 内存 | 本次页面会话 |
| 已提交交易回执 | 后端 | 按 TxID 只读 |
| Journal/恢复材料 | 不存在 | 删除 |

## 7. 截图与验收

- 实现前：D0 已保存 production 首页/Identity 1440/390；D2 开补 My Identity、公开身份、Review/Ready、Security 原型与 production 同条件截图。
- 实现后：1440×1000、390×844；补 320、中文、深色。
- 核对布局、字级、间距、组件、状态、焦点与键盘；不只做像素 diff。
- E2E 编号：`ID-V01`～`ID-V05`、`ID-R01`～`ID-R03`、`ID-A11Y`。

## 8. 验证

- `npm run typecheck`、`npm run lint`、`npm test`、`npm run build`。
- `agent-browser` 走通创建/编辑/轮换、取消/失败、钱包切换、公开入口。
- 真实 API 用例显式启用；跳过不计通过。
