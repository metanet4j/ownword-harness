# 实现设计：Identity v1.0.0 高保真与无快照

> 状态：**needs-review（原型 v1.0.0-r18 对齐修订）**。本文是 Identity 前端实现设计；产品事实见[Identity 核心认知](../../domain/identity/核心认知-Identity.md)，视觉与交互规格以原型 v1.0.0-r18（`_task/prototype-worktree/ownword-v0.1.0/ownword-prototype`）为准。
> 基线：前端 `feature/v1.0.0`；原型 `4ae7e88 / v1.0.0-r18`。

## 1. 改造文件

| 文件 | 改造 |
| --- | --- |
| `app/identity/_components/MyIdentityScreen.tsx` | 页面 h1、原型开放档案姓名/类型/状态、公开入口与 Security 按钮、开放式标识行 |
| `app/identity.css` | Identity 页面原型样式：864px 内容轴、开放档案头、5 列 ChainRecord、900/650 断点 |
| `app/u/_components/PublicIdentitySummary.tsx` | 桌面 72px/移动 56px 头像、原型 28px 衬线姓名、开放 ChainRecord、Stable 与 Details |
| `app/u/public-homepage.css` | 公开姓名、头像、简介、标识行与移动端间距 |
| `app/chain-record.tsx`、`app/chain-record.css` | 开放证据行复制图标、状态图标与操作按钮图标尺寸 |
| `app/globals.css`、`app/layout.tsx` | 全局字体映射为原型 Adobe Clean / Source Code Pro；移除自托管 Inter/Noto |
| `app/identity/_components/IdentityReviewScreen.tsx` | Review 姓名 18px/500 |
| `app/identity/_components/IdentityResultScreen.tsx` | Ready 姓名 18px/500 |
| `lib/identity/rotation.ts` | 轮换上下文去冻结字段，保留 BAP/账户/epoch 与新鲜 signer 准入 |
| `app/identity-state.tsx`、`app/identity-app.tsx` | 删除 expectedProfileTxid 传递、旧 Review 提示与命名残留 |
| `app/identity/_components/IdentitySecurityScreen.tsx` | 删除 rotationReviewInvalid 与冻结地址/序号比较 |
| `lib/domain/types.ts`、`lib/domain/publish.ts`、`lib/domain/copy.ts` | 删除本地 profile txid 预检与失效文案，保留后端错误映射 |
| `tests/identity-rotation.test.mts`、`tests/api.test.mts`、`tests/yours-core.test.mts`、`tests/identity-security-r22.test.tsx` | 当前值、刷新/切换、无快照/无恢复、视觉几何 |

## 2. My Identity

- 内容轴 864px，页顶 16px；`h1.task-title.identity-title`：桌面 28px/600/1.3、字距 0，≤650px 20px，下边距 16px（≤650px 8px）。
- 页头 `identity-profile-head`：72px / minmax(0,1fr) / auto 三列 grid，align start，gap 16px 12px；≤900px 两列且动作换行（私有身份右对齐）；≤650px 头像 56px、姓名 21px。
- 姓名 `identity-summary-name`：26px/600/1.2/字距 -0.02em；类型 12px、Published 状态与姓名/类型同一行（flex baseline，gap 2px 8px）。
- 动作区 gap 8px：公开主页与 Security 图标按钮 44×44、圆角 20px；Edit Profile 15px/500、1px `gray-500` 边框（原型 `btn-soft`）。
- BAP ID 与 Current 摘要使用开放式 `ChainRecord` 行：父级 5 列 grid（`150px minmax(0,1fr) auto auto auto`），行 `display:contents`，`min-height:76px`、`padding:24px 0`；标签 13px，BAP ID 值 17px Source Code Pro，编号 22px/600；复制、状态与操作同一行对齐；≤650px 改两列四行。
- 简介 `identity-profile-bio`：15px/1.7、`--s2d-text`、max-width 62ch、上边距 16px。

## 3. 公开身份

- 头像桌面 72px、≤650px 56px；姓名 28px 衬线（`--font-ownword-serif`）/600/1.3/字距 -0.02em（全宽度保持原型值），类型 12px。
- 简介 15px/1.7、max-width 62ch、上边距 16px；摘要紧跟内容流，不额外增加下边距。
- BAP ID 与数字 ID 使用开放式 `ChainRecord` 行（与 My Identity 共用 5 列规则），主记录保留顶部细线；Stable 紧邻编号，Details 为次要动作；≤650px 改两列。
- 关系按钮按原型 quiet/btn-soft，动作列 300px，≤900px 取消最大宽度；Details 弹层保留，页头不直接渲染 Proof/Relationship details 长块。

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
