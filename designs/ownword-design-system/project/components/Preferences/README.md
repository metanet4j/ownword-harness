# Preferences

语言与主题偏好面板：`English` / `中文`、`Light` / `Dark`；只改变界面。

## 何时使用

- 顶栏的偏好入口，或 Welcome / 页脚的辅助控制。语言与主题是全局偏好，不放进内容页正文。
- 默认值：`locale=en`、`theme=light`；没有保存偏好时**不**根据浏览器语言自动切换。

## 规则

- 面板宽 296px，24px 内边距、16px 圆角、1px `s2-gray-200` 边框与 `s2-overlay-shadow`；窄屏用固定定位并限制为 `min(296px, calc(100vw - 32px))`。
- 选项使用两列分段按钮；选中态 `s2-blue-100` 底 + `s2-blue-1100` 文字（S2 原型 `aria-pressed="true"` 样式），同时暴露 `aria-pressed`，不能只靠颜色表示选中。
- 语言与主题切换立即生效并保存在本设备；切换不得改变内容、协议字段、签名或交易，也不得引起布局位移。
- 面板打开时焦点进入面板，`Escape` 与点击外部关闭并把焦点还给触发按钮；关闭按钮用 `quiet`。
- 不要用国旗图标表示语言；`中文` 与 `English` 直接写文字。不要用 `follow system` 选项（v0.1 未提供）。
- 文案：`Preferences` / `偏好设置`、`Language` / `语言`、`Theme` / `主题`、`Light` / `浅色`、`Dark` / `深色`、`Language and appearance stay on this device.` / `语言与主题偏好保存在此设备。`

## 消费者提供

`locale`、`theme`、`onLocaleChange`、`onThemeChange`、`onClose`，以及触发按钮的引用用于焦点返回。偏好持久化由调用方处理；持久化失败要单独提示。
