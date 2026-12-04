# StatusMessage

状态块与 toast：结论由文字给出，语义由图标承载，颜色只是第三通道。

## 何时使用

- Wallet 连接、Identity 解析、创建/保存、Key Rotation 的 `Processing`、`Success`、`Error`、`Cancelled`。
- 页面内的持续状态用内联状态块；一次性结果用 toast。不要用 toast 承载用户必须阅读的字段错误。

## 规则

- 四种语义：`positive`（`Your identity is ready` / `Saved`）、`negative`（`Couldn't create identity` / `Couldn't save profile`）、`notice`（`Creating identity...` / `Saving...`）、`neutral`（`Creation cancelled` / `Saving cancelled`）。取消不是错误，不要用红色。
- 文案给三件事：发生了什么、影响什么、下一步做什么。例如失败：`The operation did not complete. Your values are kept. Try again.`；取消：`Your draft is kept.`
- 图标：成功 CheckmarkCircle、错误 AlertTriangle、处理中 ClockPending、中性 InfoCircle；图标 20px，颜色用对应状态色，文字始终用正文色。
- toast 自动消失 6 秒；鼠标悬停或键盘聚焦时暂停；不要为同一事件叠加多个 toast。
- 无障碍：处理中与成功用 `role="status"`，错误用 `role="alert"`；不自动聚焦，除非错误阻止继续。
- 不要只用颜色条、背景色或小红点表达状态；两种主题下文字与图标都必须可读。

## 消费者提供

`variant`、`message`（结论）、`body`（影响与下一步）、可选 `actions`（`Try Again` / `Disconnect`）、`onDismiss`。撤销与重试动作由页面状态机提供。
