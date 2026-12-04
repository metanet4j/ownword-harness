# WalletControl

钱包连接状态：`Connect Wallet`、`Connected`、`Switch account`、`Disconnect`。

## 何时使用

- Welcome 页的主要动作、顶栏的钱包状态、以及 Account Switch / Disconnect 的入口。
- 钱包连接不是“注册”或“登录账号”；文案只描述“连接钱包、查看钱包身份、发布时另行确认”。

## 规则

- 未连接：`Connect Wallet` 用 `accent`；下方说明 `Yours Wallet` 与“你的钱包掌控你的身份”。
- 已连接：状态必须始终可见（绿点 + `Connected`），同时提供 `Disconnect`；`Switch account` 可放在账户菜单里。
- 连接被用户取消显示 `Connection cancelled`，钱包不可用或系统异常显示 `Connection failed`；失败提供 `Try Again`，取消回到 Welcome。
- Account Switch 会终止当前未提交操作并重新解析身份；界面不得把旧身份残留在页面上。Disconnect 只断开当前应用会话，不触发钱包 sign out。
- 外部钱包授权弹窗属于钱包，不用应用内页面模拟；应用内只展示 Review 与等待状态。
- `Disconnect` 是次要动作，不用 negative；不要把它放进 destructive 红色按钮。

## 消费者提供

`status`（disconnected / connecting / connected / failed）、`account`（BAP ID 或地址）、`onConnect`、`onRetry`、`onSwitchAccount`、`onDisconnect`。状态机由页面提供，组件不自行推断身份。
