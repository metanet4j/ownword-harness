# 前端样式契约（Tailwind-first）

本文件是 OwnWord 工作区的前端样式实施规范，适用于 `frontend/ownword-web`，前端实现必须遵守。文中 `app/...`、`scripts/verify/...` 路径相对前端仓库根目录。原型仓库仍按原型源码与构建方式维护；本规范约束前端应用代码。

## 1. 基本边界

- OwnWord 自写的页面布局、间距、网格、响应式和焦点样式使用 Tailwind CSS 4 utility。
- Spectrum S2 组件保留官方实现，使用官方 props；需要业务布局时在外层 wrapper 写 utility。
- 不新增组件级 CSS 文件，不在 `app/**/*.css` 中新增类、ID 或属性选择器。
- 复杂且无法逐元素表达的共享排版使用登记过的 `@utility`，并受数量与声明预算限制。
- 第三方编辑器内部样式只放在 `app/editor-overrides.css`。

## 2. 允许的 CSS 文件

| 文件                       | 允许内容                                                                                |
| -------------------------- | --------------------------------------------------------------------------------------- |
| `app/globals.css`          | `@import`、`@theme`、`@custom-variant`、登记过的 `@utility`、元素级 `@layer base` reset |
| `app/spectrum-tokens.css`  | Spectrum S2 Token 绑定，按生成流程维护                                                  |
| `app/editor-overrides.css` | 第三方编辑器内部样式例外                                                                |

其余 `app/**/*.css` 均为历史债务：只允许删除或减少规则，不得新增规则、声明或 `!important`。债务基线见 `scripts/verify/css-debt-baseline.json`，门禁见 `scripts/verify/check-css-debt.mjs`。

## 3. Tailwind 与 S2 的使用方式

### OwnWord 布局

直接写在 JSX 的 `className` 中，使用项目已有的 Token utility 或 arbitrary value：

```tsx
<div className="mb-2 flex min-w-0 items-center gap-2 text-[13px] leading-1.5 text-s2-gray-700">
  <span
    aria-hidden="true"
    className="grid size-4 shrink-0 place-items-center [&_svg]:size-4"
  >
    <Refresh />
  </span>
  <span className="min-w-0 [overflow-wrap:anywhere]">{actorName} reposted</span>
</div>
```

### S2 组件

优先使用官方 props，例如 `variant`、`fillStyle`、`size`、`isDisabled`。不要给 S2 组件直接传普通 `className`，也不要 Tailwind 覆盖组件内部的 hover、pressed、disabled 状态。

需要额外布局时使用外层 wrapper：

```tsx
<div className="flex items-center gap-2">
  <Button variant="accent">Follow</Button>
  <Button variant="secondary" fillStyle="outline">
    Add friend
  </Button>
</div>
```

确实无法通过 wrapper 表达时，使用项目登记的 `UNSAFE_className` hook，并在 `scripts/verify/vendor-hooks.json` 说明原因。

### 状态与主题

- 使用 `hover:`、`focus-visible:`、`data-[state=...]:`、`aria-[...]:` 等 Tailwind 变体。
- 颜色、字体、间距优先使用 `--s2-*`、`--ownword-*` 对应的 utility，不硬编码 hex 或 px。
- 不新增全局 `!important`，不用全局 CSS 选择 S2 内部类。

## 4. `@utility` 规则

只有复杂共享排版才使用 `@utility`，例如 Markdown 正文。新增前必须：

1. 在 `scripts/verify/tailwind-utilities.json` 登记名称、用途、声明数与使用位置。
2. 满足数量、单条声明和总声明预算。
3. 在 `npm run verify:tailwind` 中通过 AST 与预算检查。

`@utility` 不是绕过组件 CSS 限制的入口。

## 5. 历史 CSS 迁移

- 每次修改一个组件，只迁移该组件涉及的样式，并在同一提交删除对应旧规则。
- 不允许先加 utility、后删旧规则；旧规则未删除时可能因层序继续覆盖 utility。
- 迁移后运行 `npm run verify:tailwind`，确认债务计数没有增长。
- 债务文件清空后，从基线文件和 `check-css-budget.mjs` 的例外列表中移除。

## 6. 提交前检查

```bash
npm run typecheck
npm run lint
npm run verify:tailwind
npm test
npm run build
```

Review 时逐项确认：

- [ ] 新样式都是 Tailwind utility 或登记的 `@utility`。
- [ ] 没有新增组件 CSS 文件、语义类名或全局选择器。
- [ ] 没有硬编码颜色、字体、间距，没有新增 `!important`。
- [ ] 没有覆盖 S2 组件内部状态。
- [ ] 受影响页面在 1440/390/320 下无横向溢出，键盘焦点可见。
- [ ] `verify:tailwind` strict 通过，CSS 债务没有增长。
