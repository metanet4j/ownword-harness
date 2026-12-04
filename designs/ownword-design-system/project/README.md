OwnWord 是以区块链 Identity 为中心的个人或组织身份、关系与内容平台。品牌的核心不是“又一个钱包应用”，而是**一个人或组织自有的坐标**：身份由钱包掌控，话语由自己的身份发出。视觉因此安静、克制、可信，给内容留出位置，不替用户表演。

**品牌语**：`Own your identity. Own your words.` / `拥有你的身份。拥有你的话语。`
**标志**：穹印（Dome & Horizon）——一道厚弧与一条等宽地平线，两者之间留出呼吸的空隙。

## 使用这套系统

- 这是 OwnWord 的**品牌与设计资料层**，不是第二套组件库。产品实现继续使用项目绑定的 **Spectrum S2 1.6.0**（Token 版本 14.15.0）；组件状态、键盘交互与无障碍基线以官方 S2 为准。
- 所有颜色、字号、间距、圆角都写成 Token 名称（`s2-*`、`ownword-*`）。新增页面时先选 Token，再选 S2 组件，最后才做品牌构图。
- 主题：`light` 为默认主题，`dark` 必须同样成立；品牌 SVG 是固定色资产，不随主题改变。语言：默认 `en`，可切换 `中文`，协议值不翻译。
- 组件指南在各 `components/<Comp>/README.md`；预览是**静态视觉复刻**，用于核对 Token 与构图，不是可运行的 React 实现。

## 语气与文案

- 短句，陈述事实；第一人称用 “you / 你”，所有权明确。不喊口号、不用感叹号、不用 emoji。
- 标题用句首大写（sentence case），品牌名与字标固定小写 `ownword`；动作名用动词开头：`Connect Wallet`、`Create Identity`、`Save Changes`、`Copy full BAP ID`。
- 真实文案示例：`A place to stand. A voice that belongs to you.` / `立于自己的坐标，发出自己的声音。`；`Your wallet controls this identity.` / `你的钱包掌控此身份。`；`已经发布的资料将公开发布，BAP ID 保持不变。`
- 状态文案必须说明**发生了什么、影响什么、下一步做什么**。例如失败：`Couldn't create identity` + `The operation did not complete. Your values are kept. Try again.`；取消：`Creation cancelled` + `Your draft is kept.`
- 协议标识值（BAP ID、TxID、Inscription Number、outpoint）原样展示，不翻译、不加千位分隔符。展示可以缩略，但 `Copy` 必须复制完整值；复制反馈固定位置，不推动布局。
- 非目标语气：营销式夸张、技术炫技、把 Wallet Connection 说成“注册 / 登录账号”。

## 视觉基础

### 颜色

颜色全部来自绑定的 S2 语义 Token；OwnWord 不新增界面色。主规则：

- 页面与正文：`s2-background-base-color` + `s2-neutral-content-color-default`；次级区块用 `s2-background-layer-1-color`，卡片与弹层用 `s2-background-layer-2-color`。
- 唯一强调蓝：操作与链接用 `s2-accent-content-color-default`；实心按钮用 `s2-accent-background-color-default`，文字用 `s2-white`。选中态（`aria-pressed="true"`）用 `s2-blue-100` 底 + `s2-blue-1100` 文字。
- 状态：成功 `s2-positive-color-900`、错误/危险 `s2-negative-color-900`、提醒/处理中 `s2-notice-color-900`；状态块背景用对应的 `*-subtle-background-color-default`，块内文字始终用 `s2-neutral-content-color-default`，颜色只给图标。
- 分隔与边界：普通分隔 `s2-gray-200`；输入框默认边框 `s2-gray-300`；需要 3:1 的控件边界用 `s2-gray-500`；键盘焦点用 `s2-focus-indicator-color`。
- 禁用：`s2-disabled-content-color` / `s2-disabled-background-color` / `s2-disabled-border-color`，只表示不可用，不承载信息。
- 品牌固定色：`ownword-blue-900`（#3b63fb）、`ownword-ink-900`（#131313）、`ownword-paper`（#ffffff），只用于标志与品牌物料，不参与主题切换。
- 文本颜色均在 note 中写明可读表面；浅色与深色主题都要按 4.5:1 检查，24px 以上或粗体 19px 以上按 3:1。

### 字体

- 品牌标题、宣言、欢迎页主标题：`display-sm` / `brand-title` / `brand-display`，衬线，字重 500，负字距；每屏只用一次。
- 产品标题：`heading-1`、`heading-2`；正文：`body`；辅助说明：`body-small`；字段与元信息：`label`、`hint`。
- 按钮文本 `button`（14/20，700）；眉标 `eyebrow`（12/16，650）。
- BAP ID、TxID、outpoint 用 `identifier`（等宽），可缩略展示，完整值复制。
- 中文正文用 `body-zh`（行高 1.85），中文标题用 `heading-zh`（行高 1.3、字距归零）。
- 字体族来自 S2：`adobe-clean-spectrum-vf`（sans）、`adobe-clean-spectrum-srf-vf`（serif）、`source-code-pro`（mono）、`adobe-clean-han-simplified-c`（简体中文）。本机未获得 Typekit 字体文件，预览会回退到系统字体；正式实现使用项目字体加载链。

### 间距与圆角

- 间距取自 S2 4px 基准：`s2-spacing-100`（8px）控件之间，`200`（12px）按钮内边距，`300`（16px）卡片内边距，`400`（24px）区块与移动端页面边距，`700`（48px）桌面页面边距，`1000`（96px）首屏留白上限。
- 圆角：`s2-corner-radius-small-default`（4px）小标签；`medium-default`（8px）输入框；`large-default`（10px）弹层内卡片；`extra-large-default`（16px）身份卡与弹窗；`pill`（9999px）按钮、状态标签与钱包胶囊。
- 页面宽度：内容区 1120px，任务流 720px；窄屏 320px 仍保证不重叠、不横向溢出。

### 层次、边框与动效

- 优先用层色与 1px 边框表达层次；阴影只用于真正浮起的层：`s2-overlay-shadow`（`0 12px 48px rgba(0,0,0,0.14)`，来自偏好面板）。深色主题不靠阴影加亮。
- 动效基线：150ms、`cubic-bezier(0.45, 0, 0.4, 1)`；加载使用品牌标志的呼吸光晕；`prefers-reduced-motion` 时全部改为静态。
- 键盘焦点：2px 实线 `s2-focus-indicator-color`，offset 2px；不得用 `outline: none` 取消。

### 状态与主题

- 状态不能只靠颜色表达：`Cancelled`、`Failed`、`Processing`、`Saved` 等同时用文字（必要时加图标）表达；两套主题下都要可读。
- 主题切换不得改变内容、协议字段、签名或交易；Light / Dark 都要检查同一页面，布局不位移。
- 语言与主题偏好只保存在本设备，不进入签名输入，也不改变 Identity 或链上事实。

## 标志与图标

- 主标：`assets/Logos/ownword-mark.svg`（64×64，`ownword-blue-900`）；16px 光学校正版 `ownword-small.svg`；单色 `ownword-mono.svg`；反白 `ownword-reverse.svg`。四周留白至少为图标宽度的 1/4。
- 品牌文件是固定色资产：不要在 SVG 内做主题换色，也不要重绘、拉伸或改变弧线与地平线的比例。深色底用反白版，浅色底用蓝色或单色版。
- 字标始终小写 `ownword`，与标志横向组合时间距 `s2-spacing-100`；产品顶栏使用 32px 标志 + 25px 字标。
- UI 图标统一使用 Spectrum S2 workflow icons（20px、单色、`currentColor` 语义）；不另建图标体系，也不混用第三方图标。图标按钮必须有可访问名称。

## 组件

- **BrandMark**：品牌标志与字标组合，固定色、留白与最小尺寸。
- **Button**：S2 胶囊按钮；`accent` 每屏最多一个主要动作，`secondary` 为常规动作，`quiet` 用于导航与关闭，`negative` 只用于不可逆动作。
- **TextField**：标签、必填标记、帮助文本与字段级错误；错误紧邻字段，不用全局弹窗代替。
- **Avatar**：身份头像；只支持本地上传（PNG / JPEG / WebP），不提供 URL 输入；无图时用衬线首字母。
- **Identifier**：BAP ID / TxID 展示与复制；固定高度反馈区，`Copied` 不推动布局。
- **StatusMessage**：`Processing`、`Success`、`Error`、`Cancelled` 四类状态块与 toast；文字给结论，图标给语义。
- **WalletControl**：`Connect Wallet`、`Connected`、`Switch account`、`Disconnect`；连接状态始终可见，账户切换会取消未提交操作。
- **Preferences**：语言（`English` / `中文`）与主题（`Light` / `Dark`）的偏好面板；选中态用 `s2-blue-100` + `s2-blue-1100`。
- **IdentityCard**：My Identity / Public Identity 的信息卡：Avatar、Name、Type、Bio、BAP ID 与所有权说明；BAP ID 在首屏主信息层级。

## 产品约束（v0.1）

- 流程：Connect Wallet → Resolve Identity → Create or Open Identity → View / Maintain Identity。
- Wallet 授权取消显示 `Cancelled`，系统异常显示 `Failed`；`Account Switch` 终止当前敏感操作并重新解析。
- 创建与保存遵循 Review → Wallet Confirmation → Processing → Result；过程中不得把外部钱包授权界面画成应用内页面。
- 本版本：Avatar 仅本地上传；默认 Light；Disconnect 只断开当前应用会话；Public Identity 不提供分享 URL；Rotate Key 下放到 v0.1.1。
- 语言与主题切换只改变界面；所有链上标识与内容保持不变。

## 无障碍

- 两套主题均满足 WCAG AA；正文 4.5:1，大字与控件边界/图标 3:1。
- 320px 视口下文字与控件不重叠、不溢出，主操作仍可用。
- 所有交互控件有可见焦点；图标按钮有可访问名称；复制结果通过 `role="status"` 宣告。
- 状态语义同时由文字/图标承担，颜色不是唯一通道。

## 待核实

- **输入框默认边框对比度**：S2 1.6.0 使用 `s2-gray-300`（2px），在浅色底约 1.40:1、深色底约 1.38:1，低于控件边界 3:1。这里保留绑定值不擅自改；实现层如需满足非文本对比，可评估 `s2-gray-500`（3.2:1 / 3.7:1），但会偏离绑定 Token，需先确认。
- **字体加载**：Adobe Clean Spectrum 与 Source Code Pro 经 Typekit 授权加载，本机未取得字体文件；预览回退系统字体，字形宽度仅供近似。
- **组件预览**：为静态 HTML 视觉复刻，交互（按下、焦点、加载、toast 消失）以 S2 组件行为为准，不以预览脚本作为行为验收。
- **Key Rotation**：本版本下放到 v0.1.1，组件与页面清单中不提供入口。

## 未同步

本系统从 OwnWord 原型工程与 S2 1.6.0 绑定资料整理：

- 字体未下载：Typekit 授权字体不在仓库内，`type.fonts` 为空，预览按回退字体渲染。
- 组件未构建：`components/` 是静态预览与指南，未打包 React bundle；实际实现直接使用 `@react-spectrum/s2`。
- 图标未复制：UI 图标沿用 S2 workflow icons，未作为独立资源同步；品牌标志已按原文件上传。
- S2 的 1,000+ 图标与完整组件清单不在本系统重复维护；符合性以项目绑定版本的官方实现为准。
