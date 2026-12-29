# 当前进展

## 当前状态：实施与验证完成，待胡先生复核（needs-review）

- 前端 worktree：`_task/fronted-worktree/prototype-parity-v1.0.0/ownword-web`，分支 `feature/prototype-parity-v1.0.0`。
- 基线：`feature/frontend-dry-yagni-v1.0.0 @ 1282bec`；保留既有优化提交 `22687ee`（Tailwind 债务治理合入 dev）、`8fdcc10`、`1282bec`（DRY/YAGNI）。
- 最新原型参照：`_task/prototype-worktree/prototype-review-fixes-20261229/ownword-prototype`（`fix/prototype-review-fixes @ c0afec9`，`v1.0.0-r19` + 54 条整改已提交）。
- 改动：前端已提交 `2a467b1`（96 files changed，基线 `1282bec`，保留 `22687ee`/`8fdcc10`/`1282bec`）；原型已提交 `c0afec9`（37 files changed）；均未 push/打 tag。

## 54 条评审发现闭环

- **Identity（IDN-01..08）**：Welcome display 字阶（1440 52px / 390 36px / 320 30px）+ main flex 居中，首屏 scrollHeight 等于视口；姓名统一 `--ownword-font-name` 28/600 sans（公开/私有/Review/Ready/Security/Find），My Identity h1 降为 20px muted；流程主轴 864（280+1fr、gap 32、pt 24）；Identity 记录行 `150/1fr/auto/auto/44`、复制列 44、BAP ≤650 用 `8…7` 且保留完整 title/复制值；Edit 侧栏短标识单行；Security review 删重复 impact、公钥双列 + hint/flow 合并、Identifier flush，1440×900 `scrollHeight=900`、授权按钮底 746；Resolving 去 Skeleton、居中、阶段字 12px，resolve-error role=alert。
- **System（SYS-01..08）**：Welcome 页脚回到 900 内；工作区触发器固定 Identity/Artifacts/Content/Find identity 且 `aria-label="Switch workspace"`，320 控件右缘 ≤ 304；document.title 所有路由（含 `/button-matrix`、read/share/tag/u/content/artifacts/media/identity/not-found）经延后监听器防 Next metadata 覆盖；新增 `/button-matrix` 全壳层页（15 按钮、min 44px、1440/390/320 响应式 padding 16/48 与 960 内容轴）；Dialog context 移入内容首行，标题独占行；排版角色 token（display/title/name/heading/body/meta/label/code + tracking/weight）及全仓多处替换/清理；按钮文案 sentence case（Connect wallet / Edit profile / Save changes / Create identity / View artifact / Try again 等）。
- **Content（CNT-01..08）**：Media 页签单一 Media library 标题、单一 Upload media、作者卡无重复文案；Published 筛选 All tags 移入页签行（h60 同轴，Filter by tag + All tags）；Media Review 明列 Local label/Local note（仅本地）与 What will be public（公开标题 Images · TxID、Author BAP、类型、MIME、Size、Tags），发布后 Tags 修改抛 `mediaPublicTagsLocked`；Review publication 在 ≥701 也固定底栏并压缩间距，Sign & publish 首屏可见；Media 详情 Proof 移到左列 facts 下；发布钱包统一 Authorize publication / Sign & publish / 新文案；结果页唯一状态 `Published · Awaiting block confirmation/Confirmed`、Content signature + Chain confirmation 独立状态色、未确认解释句；页签 Media 计数（已发布数，失败显示 —）。
- **Reading（RD-01..08）**：公开阅读标题/小标题不再被 homepage 覆盖；TOC 改普通 anchor、14px、透明底、左对齐、当前项 600 + 2px 左线、390 移到署名之后；阅读统一 `--reader-measure: 720px`、aside 200px、paper/proof/comments 同缘（1440 x=360/w=720，390 w=358）；Proof 移到正文后、评论前；评论列 `max-w-full` 与 720 栏对齐；Version history 记录用 ChainRecord disclosure + TxID 8 位分组、Read 在标题行右、统一 `formatPublishedDateTime`（长月、hour numeric、无秒）；`/share` 非就绪态与缺失页补最小 ownword 品牌栏、缺失页隐藏 TxID/版本历史并用 task-title；Tag 返回文案 Back、en 计数 `Public items with this tag: {count}`、结果行 meta（类型/日期/作者）+ 两行摘要 + TagChips；坏链接走品牌化 `app/not-found.tsx`。
- **Artifact（ART-01..08）**：Find 找到但无关联用中性身份块（无头像/空 BAP/复制，双列稳定）、无效输入仅一次错误且按钮不跳；Find 复用 `PublicIdentitySummary` find 变体（72 头像、28/600 sans、BAP 开放行、`#165` + Stable/Accepted）；未找到给可复制 BAP + 检查提示 + Clear 并聚焦（样例身份入口因无真实样例数据未造假路由）；Action/Transfer Review 960 + 0.8/1.2、Identifier stacked、NumberStatus pending 不重复且 card 22px 行高/detail 单列；Composer/Review 960 版式、440 名称、caption 含类型、移除 Use this name 门槛并默认 `${name} Artifact`、Review 顶部返回 + summary card + Transaction details；Inventory Picker M/隐藏 label/无 160 宽、工具栏 60px 对齐、小屏 Help 同行、卡片 16px 轴/CTA 贴底/outpoint 中段省略 `_0`；Detail 来源行移 overview 后、Proof 220px 标签列、公开 origin anchor + 复制、Origin/Outpoint 复制、Ownership 动作提前到 outpoint/owner 前 1440 首屏可见；Transfer 回执去重（Recipient/New owner 合并、开放行）；chain-record accepted 改正向色并同步 Identity/Public/Media。
- **Explorer（EXP-01..06）**：转发行显示 `North Studio reposted <原作者链接 /u/…>`、无作者显示 Original author unavailable；公开 BAP 行/复制列 44px 与 ≤650 `8…7` 短标识（同 MyIdentity）；公开姓名统一 28/600 sans；Find 无效输入去重/对齐、共享身份摘要、未找到下一步；见上。
- **Relationship（REL-01..08）**：REL-01 复核已对齐（无动态连字符键/Target 重复）；顶部 Reply 改跳 `#comments` 根级 composer（replyLanding/onReplyRequest/replySignal，提交后滚动/高亮/live 播报），byline 删除 N replies，320/390 单行，comments 720 对齐；关系弹窗加 Action 行与 Follow/Unfollow/Request/Accept 专属影响文案（无 Wallet 阶段 mock 重复）；名单页访客连接提示 + 始终显示 RelationshipActions + Followers 分享用 `/u/<bap>`；已赞心形用 S2 `HeartFilled`；成功文案按 Like/Unlike/Reply/Repost 区分并 5s 自动清除；回复行 H3 优先真实标题、meta 保 Reply。

## 最终验证证据

- 命令：`_task/develop-spaces/frontend-prototype-parity-v1.0.0/init.sh baseline` exit 0；`design-check` exit 0；`init.sh frontend` exit 0。
- 门禁：typecheck 0；lint 0 error / 2 基线 warning；`verify:tailwind` 全项 0 warning（check-tailwind strict、css-budget、css-debt、layer、editor-boundary）；Next build 成功（含 `/button-matrix` 与新 not-found 路由）；`NODE_ENV=test npm test` **654 tests / 636 pass / 0 fail / 18 skipped（真实后端用例）**。
- 浏览器实测（生产构建 `next start -p 5111`，mock API 18181 + simulated yours-core 钱包 5050，1440/390/320）：
  - Welcome：1440 h1 52px scrollHeight 900 footer 900；390 h1 36px sh 844；320 h1 30px sh 640。
  - Button matrix：header/footer/skip 全在、15 按钮 minH 44；1440 main px 48 内容 960；390/320 px 16、按钮右缘 374/304 无溢出。
  - My Identity：h1 20px muted；姓名 28/600 sans；操作右缘 1152；390 BAP 显示 `2vYSVYfR…M7NJPvA`（title 完整、高 26、复制右缘 374 无重叠）。
  - Edit：864 双列 280+1fr；侧栏标识 `2vYSVYfR…M7NJPvA` 单行高 17、title 完整、Published 状态；无溢出。
  - Security：security/review/complete 标题正确；Review 1440 scrollHeight 900、授权按钮底 746、公钥双列 420/420；390/320 无横向溢出；320 顶栏 3 个 44px 控件右缘 304。
  - Content：title `My content · OwnWord`；tabs `Drafts 0 / Published 20 / Media 0`；Published 筛选行 h60 含 Filter by tag + All tags；Media 单一 Media library 标题 + 1 个 Upload media；390 无溢出。
  - Content Review：1440 footer `fixed`、Sign & publish 底 888、桌面底部返回隐藏；390 footer fixed、Sign 底 832、返回可见；无溢出。
  - Artifact：发行列表 title `My Artifacts · OwnWord`；Find 900000 neutral 块（copyBtn=0、h384）、390 无溢出；Detail Proof dt 全部 220px/h25 单行，Ownership Transfer 767–811 首屏可见。
  - Media：library 390 无溢出；Media Publication Review 公开字段 dl 显示 Local label · Local only、Public title/Author/Type/MIME/Size/Tags 与说明。
  - Public：`/u` title Public Identity · OwnWord，姓名 28/600 sans、copy 右缘 1152；390 BAP `8…7`（title 完整）无重叠；320 页头 maxBtnRight 304。
  - Reader/Share/History/Tag/404：`/read/<txid>` paper 720 x360、Proof 720、comments 720、DOM order proof 先 comments；390 三者 358 无溢出；share 1440 仅 ownword 品牌栏无 footer、paper 720；tag title/Back/count 正确 390 无溢出；坏链接品牌化 404 标题 `Content not found · OwnWord`。
  - 全部路由 title 回归：`My content · OwnWord`、`My Artifacts · OwnWord`、`Tag results #writing · OwnWord`、`Public reading · OwnWord`、`Public Identity · OwnWord`、`E2E Wallet · My Identity`、`Identity security · OwnWord`、`Review key rotation · OwnWord`。
- 证据：`evidence/final-frontend-init.log`、`evidence/final-diffstat.txt`、36 张截图 `evidence/01..36-*.png`。

## 已知边界 / 限制

- 18 项真实后端 API 用例未执行（需 `OWNWORD_API_TEST_URL`），按跳过处理，未计通过。
- EXP-06 的 Explore a sample profile：前端无真实样例身份路由/数据，不伪造；按方向提供可复制 BAP、完整检查提示与 `Clear and search again` 并聚焦输入。
- Media 详情弹窗证明位置/发布 Review 布局由组件测试与 DOM 结构断言验证；Media 详情完整视觉需有已发布媒体（mock 账户无媒体数据）。
- 旧任务附带的非门禁脚本（verify-official/check-browser 等）含旧文案假设，未纳入本任务门禁。
- 代码已提交：原型 `fix/prototype-review-fixes @ c0afec9`（37 files），前端 `feature/prototype-parity-v1.0.0 @ 2a467b1`（96 files）；未 push/打 tag；未改后端、原型代码之外内容或共享设计文档。
