# TextField

S2 Field 的 OwnWord 用法：标签、必填、帮助文本与字段级错误。

## 何时使用

- Identity Setup / Edit Profile 的名称与简介；任何需要字段级说明的输入。
- 错误必须紧邻字段，不用全局弹窗或 toast 替代；在提交 Review 时校验，不在每次按键后打断输入。

## 规则

- 标签 14/20、`s2-neutral-subdued-content-color-default`；必填星号用 `s2-negative-color-900`。
- 输入框：32px 高、2px `s2-gray-300` 边框、8px 圆角、`s2-gray-25` 底；聚焦边框 `s2-gray-900`，焦点环 `s2-focus-indicator-color`。
- 无效字段：边框 `s2-negative-color-900`，字段下显示 12px 错误文案并带图标；错误说明“哪里错、怎么改”。
- 简介是多行输入（最少 112px），右下角用等宽字显示 `0 / 1000` 字符计数；不把计数做成进度条。
- 帮助文本 12px；不要在输入框内放占位符当标签。
- 移动端宽度 100%，不固定 320px。

## 消费者提供

`label`、`value`、`onChange`、`required`、`help`、`error`、`maxLength`、`multiline`。错误文案由产品文案提供，输入组件只负责展示与关联 `aria-describedby`。
