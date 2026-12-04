# IdentityCard

My Identity / Public Identity 的信息卡：Avatar、Name、Type、Bio、BAP ID 与所有权说明。

## 何时使用

- 已解析并发布的 Identity：My Identity 摘要、Public Identity 公开展示、Review 的最后确认。
- 未解析、未发布或资料不完整时不要用这张卡假装已完成；对应页面显示 Setup / Resolve 状态。

## 规则

- 信息顺序：Avatar 与 Type → Name → 发布状态 → Bio → BAP ID → 所有权说明下方。BAP ID 必须在首屏或卡片第一视区内出现，用 `Identifier` 的复制能力。
- 所有权说明固定为 `Controlled by your connected wallet` / `由当前连接的钱包控制`；不要写成“平台拥有”或“账号”。
- 状态用文字 + 点/图标表达（`Published`），不能只用颜色。取消/失败不进入卡片，用 StatusMessage。
- 公开页的读取不以 Wallet 连接为条件；v0.1 不提供分享 URL，不要造 `Share` 按钮。
- Bio 为空时显示 `No bio yet.` / `尚未填写简介。`，不要留空块；不补造统计数字、关注数或作品数。
- 卡片用 `s2-background-layer-2-color` + 1px `s2-gray-200` 边框 + 16px 圆角；不要给身份卡加渐变、玻璃拟态或彩色左边框。
- 地平线只作为分隔母题：`s2-gray-600` 的 1px 线，不要做成装饰性图案。

## 消费者提供

`profile`（name / type / bio / image）、`bapId`、`status`、`onCopy`、可选操作（`Edit Profile`、`Public Identity`）。数据来自已核实的 Identity 读取结果；读取失败时不要渲染空卡。
