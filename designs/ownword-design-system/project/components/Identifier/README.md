# Identifier

BAP ID / TxID 的展示与复制：可以缩略，`Copy` 始终复制完整值，反馈不推动布局。

## 何时使用

- Identity 页首屏、Identity Review、Ready 结果、Public Identity 卡与链上记录。
- 任何需要用户读取、复制协议标识值的位置；它是主信息层级，不要放进普通正文里当行内文本。

## 规则

- 标签用 `ow-eyebrow`（BAP ID / Publication TxID），值用等宽字体 `identifier`；展示可省略号缩略，`title` 保留完整值。
- `Copy` 按钮的 `aria-label` 写明复制目标（`Copy full BAP ID`）；复制反馈通过 `role="status"` 宣告，反馈区固定最小高度 18px，出现 `Copied` 时布局不位移。
- 复制失败保留完整值可见，显示 `Couldn't copy` 并允许手动选中复制；不要把失败显示成成功。
- 协议值不翻译、不加千位分隔符；完整值从数据层取，不从缩略显示反推。
- `Review` 与公开页允许完整换行展示（`ow-identifier--full`），不以截断隐藏信息。

## 消费者提供

`label`、`value`、`shortened`（仅展示层）、`onCopy`、成功/失败反馈文案。复制动作由调用方实现（`navigator.clipboard`），组件只负责状态与无障碍语义。
