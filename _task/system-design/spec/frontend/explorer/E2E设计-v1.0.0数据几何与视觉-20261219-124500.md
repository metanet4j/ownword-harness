# E2E 设计：v1.0.0 数据、几何与视觉基线

> 状态：**needs-review**。本文是 D5 的 E2E 实施设计；业务验收见 `contracts/acceptance/*.feature`。
> 基线：`frontend/ownword-e2e @ affe467`；原型 `cafdbfd / v1.0.0-r7`。

## 1. 现状

- `DATA_MODULES` 声明 6 个模块，但 `src/data/index.ts` 只注册 identity/content；artifact/relationship/media/security seed 脚本当前会抛错。
- `tests/geometry/` 不存在；视觉只有 welcome/public-author/reader 的 1440/390 六张基线。
- 前端尚未实现媒体库、Tags、Social/Comment；对应 E2E 在页面实现前只能登记 `@backend-gap` 或保持未执行，不得 mock 成功。

## 2. 数据模块

| 模块 | 新增 seed | 依赖 |
| --- | --- | --- |
| artifact | assigned/stable/held 编号、库存、BIND、OWB2 Transfer、迁移夹具 | identity |
| relationship | following/followers/friend 方向记录 | identity/content |
| media | 本地/已发布图片、视频、音频；标题/备注/尺寸/时长/使用情况 | identity/content |
| security | 当前/历史签名地址、轮换记录 | identity |
| tags | 文章/媒体 Tags、标签结果集 | identity/content |
| social | Like/Unlike、Repost、作者合并流 | identity/content |
| comments | 根/二级/三级、三级回复展平、分页/覆盖不足 | identity/content |

实施：

- 在 `src/config/modules.ts` 增加 tags/social/comments，并将所有模块注册到 `src/data/index.ts`。
- `SeedJson` 与 `emptyFixtures` 已有 artifact/relationship/media/security 键，只需补 tags/social/comments 类型与顶层键。
- 保持现有单文件串行 seed/合并，不引入按模块文件并行合并。
- `support/fixtures.ts` 增加类型化读取器。

## 3. 几何断言

新增 `tests/geometry/` 与 `support/geometry.ts`：

- Find：1440 内容轴 960px，390/320 满宽无溢出；姓名 20px/500；头像 48px；BAP ID/Artifact 桌面双列、390/320 单列。
- My Identity：h1 28/20、姓名 20/18、44px 操作区。
- 评论树、媒体网格与 Tags 几何直接引用 [Social 前端设计](../content/实现设计-Social与评论-v1.0.0-20261219-123000.md) 与 [Content 前端设计](../content/实现设计-Content-v1.0.0-20261219-121500.md)，不重复定义。
- 所有新增页面：`documentElement.scrollWidth <= innerWidth`。

几何用例以生产 DOM 的 `data-*` 契约为准，不直接复制原型属性名。

## 4. 视觉基线

在现有 `tests/visual/pages.spec.ts` 增加：

- 1440/390：My Identity、公开身份、Review/Ready、Security、Find、媒体库、标签结果、公开详情社交/评论。
- 320 不新增截图基线，使用几何断言覆盖 Find、媒体库、评论树与 Social 操作区。
- 中文 1440、深色 390按受影响页面补图。
- 固定字体、媒体字节、时间与随机源；`animations:"disabled"`，沿用 `maxDiffPixelRatio:0.01`。`fullPage` 仅用于内容高度稳定的页面；首轮人工确认后更新基线，不自动接受差异。

## 5. 场景文件

- `tests/public/social.spec.ts`：Like/Unlike、Repost、失败/切换。
- `tests/public/comments.spec.ts`：3 层树、分页、三级展平、旧数据。
- `tests/content/reply.spec.ts`：回复发布、草稿隔离/清理。
- `tests/tags/tag-results.spec.ts`：Tags 发布、结果、Revision。
- `tests/media/media-library.spec.ts`：上传、筛选、详情、删除保护。
- 扩展 `tests/artifact/find.spec.ts`：命中、前导零、BAP ID、未核实、320。
- 扩展 `tests/a11y/axe.spec.ts` 与 `tests/shell/responsive.spec.ts`。

## 6. 真实与模拟边界

- 业务链路走真实 API/DB/钱包；只允许 mock 1sat 链投影、主网广播、真实网络故障，以及显式白名单内的 1sat/RPC 测试域。现有 fixture 会 abort 其他外部 host。
- 后端未就绪的 `/social-actions/*`、`/comments`、`/authors/{bapId}/stream` 等用例标 `@backend-gap` 并使用 `test.fixme`；`e2e:ci` 增加 `--grep-invert @backend-gap`。0 fail 只允许 `@backend-gap`/`@live-chain` skip。
- IndexedDB 白名单增加 `ownword-media` 与 Reply draft 键；断言 Review/Journal 不落盘。
- 精确计数断言改为“至少 N 条 + 唯一标记”，避免新增 Repost/媒体种子破坏旧用例。

## 7. 验证命令

```bash
npm run typecheck
npm run test:protocol
npm run e2e:seed:artifact
npm run e2e:seed:relationship
npm run e2e:seed:media
npm run e2e:seed:security
npm run e2e:seed:tags      # 待新增脚本
npm run e2e:seed:social    # 待新增脚本
npm run e2e:seed:comments  # 待新增脚本
npm run e2e:run:public
npm run e2e:run:artifact
npm run e2e:run:tags       # 待新增脚本
npm run e2e:visual
npm run e2e:ci
```

未执行、跳过、`@backend-gap` 与设计级断言分别登记，不计通过。
