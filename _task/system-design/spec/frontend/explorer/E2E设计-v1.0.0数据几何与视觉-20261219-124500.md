# E2E 设计：v1.0.0 数据、几何与视觉基线

> 状态：**needs-review（r17 对齐修订）**。本文定义 OwnWord E2E 的数据、几何、视觉与真实受控栈验证；业务验收见 `contracts/acceptance/*.feature`。
> 基线：原型 `4eb07d8 / v1.0.0-r17`；前端 `50f4947`；后端 `b336fa5`；E2E 本轮改动随任务提交。

## 1. 当前结构

- 权威 BDD 共 129 条，`acceptance/cases.json` 按场景所在文件与行号生成稳定 Case ID。
- Playwright 共 212 条用例，覆盖 Identity、Content、Media、Artifact、Explorer、Social、Tags、Supporting 与视觉几何。
- `tests/acceptance/*.spec.ts` 记录每条 BDD 的导航、数据库观测、截图与问题；`scripts/acceptance/aggregate.mjs` 只汇总当前权威 Case ID。
- 全量运行使用真实 PostgreSQL、Wallet、Backend 和前端 production build；只 mock 或注入链投影、主网广播、外部资源与显式网络故障。

## 2. 数据模块

| 模块 | 覆盖 | 依赖 |
| --- | --- | --- |
| identity | BAP、资料、可用性、销毁、轮换与传输错误 | 无 |
| content | 草稿、发布、修订、媒体引用与公开阅读 | identity |
| artifact | 创建、BIND、TRANSFER、库存、迁移与轮换 | identity |
| relationship | Following、Followers、Friend 与返回导航 | identity/content |
| media | 已发布图片、视频、音频；内存队列与服务端归档 | identity/content |
| security | 当前/历史签名地址、轮换与错误态 | identity |
| tags | 文章/媒体 Tags、标签结果与 Revision | identity/content |
| social | Like/Unlike、Repost、作者合并流 | identity/content |
| comments | 根/二级/三级、三级回复展平、分页与覆盖不足 | identity/content |

种子与重置沿用单文件串行流程。待发布媒体只存在浏览器内存，不作为持久化种子；已发布媒体及其服务端归档由真实发布链路产生。

## 3. 几何断言

`tests/geometry/` 使用生产 DOM 的 `data-*` 契约，不复制原型属性名：

- Find：1440 内容轴 960px，390/320 满宽无溢出；结果头像 48px，姓名 20px/500。
- My Identity：桌面头像 72px、移动 56px；h1 28/20、姓名 20/18、44px 操作区。
- 公开身份：桌面头像 72px、移动 56px；BAP ID 与编号使用开放 ChainRecord，Stable 紧邻编号。
- Content、Media、Artifact：作者头像进入对应公开主页；媒体库、详情与 Proof 使用 r17 开放布局。
- 评论树：根、二级、三级均可回复；对三级回复展平为同二级下的兄弟节点并显示回复对象。
- 所有新增页面：`documentElement.scrollWidth <= innerWidth`。

## 4. 视觉与无障碍

- 1440/390 必截；受影响状态补 320、中文、深色。
- 对照页核对改前原型与改后生产实现，图片尺寸、标签、版本和原图链接一致。
-  axe 检查受影响页面；violations 必须为 0，incomplete 单独登记，不写成通过。
- 键盘检查 Tab/Shift+Tab、Enter/Space、Escape、焦点返回和可见焦点；图标按钮具有可访问名称。
- 真实读屏播报未执行，保留为未验证项。

## 5. 场景文件

| 文件 | 范围 |
| --- | --- |
| `tests/acceptance/identity-*.spec.ts` | Identity 创建、编辑、可用性、销毁、轮换与协议 |
| `tests/acceptance/content-core.spec.ts`、`content-revisions.spec.ts` | Content 发布、修订、Proof 与公开阅读 |
| `tests/acceptance/media-acceptance.spec.ts` | 内存队列、一步发布、归档、幂等与 503 重试 |
| `tests/acceptance/tags-acceptance.spec.ts` | Tags 编辑、Review、查询、Proof 与 Revision |
| `tests/acceptance/social-acceptance.spec.ts`、`social-reads.spec.ts` | Social 写侧、评论树、三级回复与作者流 |
| `tests/acceptance/artifact-*.spec.ts` | Artifact 创建、库存、转移、迁移与轮换 |
| `tests/acceptance/explorer-acceptance.spec.ts` | 公开详情、返回导航与综合读侧 |
| `tests/geometry/`、`tests/identity/visual.spec.ts` | 几何、视觉与头像尺度 |
| `tests/content/media-tags.spec.ts`、`tests/social/actions.spec.ts` | 媒体文章引用与 Social 交互 |

## 6. 结果记录

- 每条验收 Case 使用 `recordCase` 写入 `acceptance/results/`，失败问题包含复现、修复和回归 Case。
- 汇总命令：

```bash
node scripts/acceptance/generate-cases.mjs
node scripts/acceptance/aggregate.mjs
```

- Playwright 的 JSON、HTML、trace、截图和视频写入 `reports/`；任务证据复制到 `_task/develop-spaces/v1.0.0-r17-alignment/evidence/t7-e2e/`。
- Identity 可用性用例在文件级清理中恢复共享身份，避免禁用状态污染后续 Identity 写侧场景。

## 7. 真实与模拟边界

- 业务链路走真实 API、数据库与钱包；成功路径不 mock 业务响应。
- 允许 mock 1sat 链投影、主网广播、外部字体/CDN，以及显式白名单内的网络故障。
- IndexedDB 白名单包含 `ownword-content-drafts`、`ownword-media` 与 Reply draft 键；断言 Review、操作日志、rawTx 和恢复材料不落盘。
- 受控栈结果不替代生产主网、第三方 Indexer、编号源、真实读屏和浏览器扩展兼容性门禁。

## 8. 验证命令

```bash
npm run typecheck
npm run test:protocol
npm run e2e:reset
npx playwright test --reporter=line --global-timeout=7200000
node scripts/acceptance/aggregate.mjs
```

未执行、跳过、阻塞和设计级断言分别登记，不计通过。最终执行计数、失败项与证据以任务验收报告为准。
