# Button

OwnWord 的 S2 胶囊按钮：用动作层级表达主次，而不是用更多颜色。

## 何时使用

- `accent`：每屏最多一个主要动作（`Connect Wallet`、`Create Identity`、`Save Changes`、`Review`）。
- `primary`：中性深色的主要动作；只在不使用蓝色强调的流程里替代 accent。
- `secondary`：常规动作（`Copy`、`Try Again`、`Public Identity`、`Switch account`）。
- `quiet`：导航、关闭、展开偏好、返回。
- `negative`：不可逆或破坏性动作（`Discard changes`）。
- 不要用按钮颜色表示状态；状态交给 StatusMessage。

## 规则

- 文案用动词开头、sentence case：`Connect Wallet`、`Try Again`、`Copy full BAP ID`；中文用“连接钱包”“重试”“复制完整 BAP ID”。
- 处理中使用文字表达（`Creating identity...` / `Saving...`），不要只放 spinner。
- 图标按钮必须有可访问名称（`aria-label`），图标 20px。
- 焦点：2px `s2-focus-indicator-color`，offset 2px。禁用态使用 S2 禁用 Token，不用降低透明度模拟。
- 尺寸：默认 32px 高；主要流程可用 40px；宽度随内容，不拉伸。

## 消费者提供

`children`（文案）、`variant`、`size`、可选图标、`onPress`、`isDisabled`；动作结果由调用方状态驱动。
