# Avatar

身份头像：本地图片或衬线首字母，不提供 URL 输入。

## 何时使用

- Identity Setup / Edit Profile 的 Avatar 字段、My Identity 与 Public Identity 的身份头部。
- 头像只表达“这是谁”，不承载状态；发布状态用 StatusLight / StatusMessage。

## 规则

- v0.1 只支持本地上传 PNG、JPEG、WebP；不提供 URL 输入。选图后立即预览，允许 `Remove image`。
- 尺寸：76px（默认）、100px（身份页大图）、52px（编辑字段）、48px（紧凑头部）。不要用 72/80 等非源尺寸。
- 无图时用名称首字母（1–2 个字符）配衬线字；保持中性底色 `s2-gray-100`，不要生成彩色渐变或随机几何头像。
- 圆形裁切，`object-fit: cover`；图片必须有 `alt`（身份名称），装饰性首字母容器用 `role="img"` 与名称。
- 内描边使用 `s2-blue-500` 45% 混合，深色主题同样成立；不要加投影。

## 消费者提供

`src`、`name`、`size`、可选的 `onRemove`。上传校验与失败文案由表单层提供（`Choose a valid PNG, JPEG or WebP image.`）。
