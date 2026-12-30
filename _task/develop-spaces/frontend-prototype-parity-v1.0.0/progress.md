# 当前进展

## 当前状态：两轮整改与前端对齐完成，待胡先生复核（needs-review）

- 前端 worktree：`_task/fronted-worktree/prototype-parity-v1.0.0/ownword-web`，分支 `feature/prototype-parity-v1.0.0`。
- 基线：`feature/frontend-dry-yagni-v1.0.0 @ 1282bec`；保留既有优化提交 `22687ee`、`8fdcc10`、`1282bec` 与首轮对齐提交 `2a467b1`。
- 最新原型参照：`_task/prototype-worktree/prototype-review-fixes-20261229/ownword-prototype`（`fix/prototype-review-fixes @ f12fc34`，`v1.0.0-r19`；代码整改 `6b42985`，评审档案归档 `a37fed3` + `f12fc34`）。
- 提交：前端 `4896399`（64 files changed）；原型 `6b42985`（33 files，第二轮）/ `c0afec9`（37 files，首轮）/ `a37fed3` + `f12fc34`（`review/` 归档：评分标准、首轮报告、第二轮报告、两轮对照）；均未 push/打 tag。
- 评审与对照统一入口：`_task/prototype-worktree/prototype-review-fixes-20261229/ownword-prototype/review/README.md`（评分标准、首轮/第二轮评审页、结论/修后记录、两轮 38 组前后对照；本地预览 `http://127.0.0.1:4322/`）。
- 第一轮评审页：`review/round1/report.html`（7 版块、54 条发现、整体 6.6 Studio；原 design-review-grammy-20261229-172111.html）。
- 两轮原型前后对照页：`review/two-round-comparison.html`（38 组、76 张成对截图；预览 `http://127.0.0.1:4322/two-round-comparison.html`）。
- 第二轮评审页：`review/round2/report.html`（7 版块、54 条发现、整体 7.1 Nominee）。

## 第二轮原型评审与整改

- 评审：延续格莱美最高奖项级六维尺子，7 个版块子代理独立重审当前 `c0afec9`，共 54 条（Identity 6 / Content 8 / Artifact 8 / Reading 8 / Explorer 8 / Relationship 8 / System 8），平均 7.1 Nominee；原始结论/截图/修后记录归档在原型 `review/round2/{sections,shots,fix-reports}/`，评分标准在 `review/rubric-20261229-172111.md`。
- 原型整改（`6b42985`）：Identity/System（复制失败跨列、rotation processing/320 底栏、Edit/Ready、错误 Toast 持久化、偏好焦点列宽、boot 语言与品牌、Find/Button matrix 当前态、标题品牌后缀）；Content/Media（媒体 Review 滚动与字段、Detail Proof、公开标题诚实占位与单数类型、本地标题文案、底部安全区）；Reading（公开/媒体阅读 H1 前置、首屏焦点、canonical Share、MediaStage 单一错误、空版本栏、Proof TxID 8 位分组、按正文脚本统计、Tag 重试）；Artifact/Find（List 列轨、Transfer 单列/回执、筛选 URL 空态、320 工具栏、记录面板节距、pending Ordinal、空库存单 CTA、未核实结果、样例身份索引、Find 返回入口）；Relationship/Explorer（回复树与计数同源、回复上下文、错误态/composer、焦点归还、self 行、转发状态与原作者 44px、公开页签右对齐、顶栏 Share 44px/间距）。
- 原型验证：`npm run build`、`npm run check` exit 0（1077 copy keys、146 model assertions、全套模型/文本/媒体/Artifact/Homepage/Social/Component 检查）；1440/390/320、en/zh、light/dark、失败/空态实测；两轮独立冒烟确认公开路由无溢出、在隐藏状态旧发现的回归已修复。

## 第二轮前端对齐（54 条闭环）

- 状态统计：**40 fixed / 9 already-fixed / 5 not-applicable**，逐条见 `evidence/grammy-review-round2/frontend-fix-reports/*.json`。
- **Identity / System（shell）**：`chain-record.tsx`/`identity-layout.ts` 复制失败跨列并保留 44px；rotation processing 双列与 900px、320 底栏伸缩；Edit 页脚顺序；Ready 状态对齐；Toast 错误持久化；偏好等宽/焦点/Escape；Button matrix 与 Find 当前态；我的身份标题补 `· OwnWord`；公开顶栏 8px 间距与 Find 按钮隐藏/`onFindReset`；无 primary 的 Inscription Number 字段名行。N/A：IDN-02/SYS-02（无原型确认弹窗，内联 Review/Rotation 已验证）、SYS-01（无 s2-adapter/scenario，Share 已 44）、SYS-08（Next 无 index.html boot，metadata/not-found 已本地化）；SYS-04 为 already-fixed。
- **Content / Media / Reading（content）**：媒体 Review 压缩与滚动、Detail Proof 位置/预览高度、Review 诚实 Public title/单数 Type、媒体钱包上下文、Review 底栏预留；阅读页级 H1 前置、Markdown 去重首个 H1/TOC H2+、firstPaint 守卫、MediaReader 顺序、canonical Share、MediaStage 单一错误、formatTxId 统一分组、正文脚本统计；Tag 错误重试/媒体计数/Local note 已具备。验证覆盖测试与生产 1440/390/320 阅读/分享页；媒体详情在 mock 无已发布媒体下由 DOM/源码断言与组件测试验证。
- **Artifact / Find（artifact）**：List 明确列轨、Transfer 960/560 单列与标识符、筛选 URL/零匹配空态、320 工具栏两行、记录面板 gap-4、空库存唯一 accent、Find 未核实复用 ChainRecord、`from` 安全校验与 Back to profile、同路径 resetLookup；ART-03/07 已具备（真实 DTO 无 confirmations；pending Ordinal 已显示 Not resolved）；EXP-07 N/A（无 4444–7777 样例，/u 与 Find 共用 20–28 位校验）。
- **Public / Relationship（public）**：评论单数/计数同源/错误态去 composer、顶部 Reply 焦点归还（与 content 交接）、self 行标记与回执、compact active Reposted 非颜色状态、原作者 Link 44px（同时关闭 EXP-02）、公开页签右对齐、公开无编号行、`from` 返回链接、PublicSiteHeader/PublicShareButton canonical shareUrl、公开卡片单数类型；REL-02/06 已具备。
- 跨 owner 重叠项（IDN-01/EXP-01、IDN-03、EXP-03、EXP-05、EXP-08、RD-03、CNT-03）均联合验证；Find `onFindReset` 接线已补齐。

## 最终验证证据

- 命令：`./init.sh frontend` exit 0；`./init.sh baseline` exit 0；`./init.sh design-check` exit 0。
- 门禁：typecheck 0；lint 0 error / 2 既有 warning；`verify:tailwind` strict 0 warning；Next production build 成功；`NODE_ENV=test npm test` **692 tests / 674 pass / 0 fail / 18 skipped（真实后端用例）**。
- 生产浏览器实测（`localhost:5111` production + mock API 18181 + simulated yours-core wallet 5050，1440/390/320）：
  - `/identity`：title `E2E Wallet · My Identity · OwnWord`，无溢出；BAP/Inscription 记录与 44px 复制。
  - `/artifacts`、`/artifacts/find?from=/u/<bap>`：无溢出，Back to profile 存在并点击返回 `/u/<bap>`；`from=https://evil.example` 无返回；`findTop=0`（顶栏无死按钮）。
  - `/u/<bap>` 与 `/followers`：1440 页签右缘 1152，390/320 无溢出；Share 44×44。
  - `/read/<txid>?x=sharecmp`、`/share/<txid>`：标题 bottom 188/172 在作者 top 204/188 前，首次直开 outline none；两个 Share 均 44×44；无溢出。
  - `/button-matrix`、`/tag/writing`：无溢出；偏好弹层打开焦点在 `role=dialog`、四按钮 120/120/120/120、首次 Escape 关闭并归还外观按钮。
  - 路由烟测 TSV：`evidence/grammy-review-round2/frontend-production-smoke.tsv`。
- 证据：评审与对照统一在原型 worktree `review/`（`README.md` 索引、`rubric-20261229-172111.md`、`brief-20261230.md`、`round2/report.html` + 115 图 + sections + fix-reports、`two-round-comparison.html` + 76 图）；任务验收证据在 `evidence/grammy-review-round2/`（`fix-verify/` 原型修后截图、`frontend-fix-reports/`、`frontend-fix-verify/` 81 张、`frontend-production-smoke.tsv`、`final-frontend-init.log`、`frontend-*.log`、`proto-final-build-check.log`）；首轮 36 张截图仍在 `evidence/01..36-*.png`。

## 已知边界 / 限制

- 18 项真实后端 API 用例未设置 `OWNWORD_API_TEST_URL`，按跳过，不计通过。
- R2-CNT-02 媒体详情受 mock 账户无已发布媒体数据限制，以源码/DOM 断言与组件测试验证，未取得真实浏览器媒体详情截图；CNT-08 同属既有已具备能力。
- R2-EXP-07 前端无样例身份 fixtures，/u 与 Find 校验一致；未造假样例。
- R2-REL-01 后端 mock 对回复 txid 的 /social 返回 0，前端以已渲染树校准，不出现 Comments N + No comments yet，口径限制已记录。
- R2-ART-02 无图分支在 mock 全为 image/png 数据下由组件测试覆盖；R2-ART-03 按真实 DTO 不伪造 confirmations。
- 未修改后端、原型第二轮之外内容或共享设计文档；未 push/打 tag。
