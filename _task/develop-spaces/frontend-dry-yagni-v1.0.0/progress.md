# 当前进展

## 当前状态

- 整改清单 52 项全部完成，`activeFeature` 为 `needs-review`，等待胡先生人工复核。
- 前端改动已提交到 `feature/frontend-dry-yagni-v1.0.0`：`1282bec78d31a61d0d18b4e87d4bc4ce6163c151`，未 push、未打 tag。
- D1 统一为「跳至正文」；D2 前端 BAP ID 预过滤统一为 20–28 字符；OUTPOINT 按后端可执行契约拒绝前导零。

## 已完成

- 6 个子代理按互斥文件范围并行完成 Artifact、内容、媒体、身份/公开页与领域库整改，主代理负责共享模块、公共文案、契约边界与最终复核。
- 重复组件已收敛：NumberStatus、ArtifactFailureNotice、ArtifactThumbnail、BackButton、分享/复制状态机、AppDialog、ContentButton/ActionButton/ToolbarButton、Toast、SkipLink、ContentRow。
- 重复知识已收敛：标识符正则、MIME 清单、日期/时间、标识截断、公开身份读取、Profile 类型文案、默认 Profile、公开筛选值、发布与交易同步流程。
- 已删除 InventoryNumberStatus、MediaButton、PublicIdentityScreen、本地 format/useIdentityName、relationship/model 及仅测试引用实现。
- 五份双语文案表清理后为 332/363/48/199/113 个键，中英键集一致，静态死键为 0；动态键保留。
- 三个 layout 文件单次使用 utility 常量已写回 JSX；media-shared 导出 65→12，public-homepage-layout 导出 70→9。

## 验证

- 基线 `./init.sh baseline`：前端分支与提交登记一致；根仓库为登记基线的后代，存在无关既有改动。
- `./init.sh design-check`：JSON、Markdown fence、本地链接与空白检查通过。
- 最终 `./init.sh frontend`：exit 0。
  - `typecheck`：通过。
  - `lint`：通过，0 error；仅保留基线 2 个 warning。
  - `verify:tailwind`：通过，0 warning；CSS budget/debt/layer/editor boundary 均通过。
  - `test`：622 项，604 通过、0 失败、18 项真实后端用例因未配置 `OWNWORD_API_TEST_URL` 跳过。
  - `build`：Next.js 生产构建通过。
- 新增/修改行为等价与边界测试覆盖 B01/B06/B09/B10/B11/B12/B15/B16/B24/B25/B26/D01/D02/D03 等条目。

## 风险与边界

- 18 项真实后端集成用例未执行，需要 `OWNWORD_API_TEST_URL`。
- 未执行真实浏览器 `navigator.share`/clipboard E2E，也未做人工视觉复核；分享与组件行为由共享 hook 和 SSR/React 行为测试覆盖。
- Contracts v0.1 的 OUTPOINT 正则允许前导零，与后端 `InscriptionId`/`Origin` 严格规则不一致；前端按后端可执行契约收敛，文档偏差已登记。
- 根仓库无关既有改动（`_task/develop-spaces/v1.0.0/evidence/i1-received-unbound-*.png` 与未跟踪 `evidence/`）未纳入本任务提交。

## 下一步

- 请胡先生人工复核前端提交 `1282bec` 与整改清单证据。
- 如需真实后端验证，配置 `OWNWORD_API_TEST_URL` 后重跑 `./init.sh frontend`。
