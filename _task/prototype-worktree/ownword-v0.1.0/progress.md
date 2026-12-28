# 当前进展

2026-12-28 完成 R38：胡先生选择方案 B，公开主页转发动态改为轻量开放行。移除卡片背景、边框、圆角与专属内边距，上下文图标改为 16px；保留标题、媒体、Tags 与社交操作，收起原文摘要和评论入口；原文不可用时保留上下文与明确提示。提交 `9c03f90`（`v1.0.0-r19`），`npm run build/check` 通过；1440/390/320 无横向溢出，正常与原文不可用状态均通过浏览器验证。方案页 `design-proposal-repost-row-20261228-1340.html`，对照页 `visual-review-repost-row-20261228-1400.html`（提交 `bfbc9de`），证据 `ownword-prototype/evidence/repost-redesign-20261228-1340/`；前端提交 `3dcfedf`，状态 needs-review。

2026-12-26 完成 R37 今日评论调整：Content 工作台头像接入 IdentityHomeLink；Artifact 工作台 Current 与资产项改为无外框开放布局；My Identity 的 Stable 状态移到 Inscription Number 值后；修正 ChainRecord 定义列表语义。提交 `4eb07d8`（`v1.0.0-r17`），`npm run build/check` 通过。1552/390 改前后截图与 390/320 溢出检查完成；三个受影响页面 390px axe 0 violations，incomplete 项已记录。方案页 `design-proposal-comment-fixes-20261226-112341.html`，对照页 `visual-review-comment-fixes-20261226-112341.html`，证据在 `ownword-prototype/evidence/comment-fixes-20261226/`。三条评论已回复并保持 open，状态 needs-review。

用户 2026-12-09 已确认按 R17 → R18 → R19 → R20 串行执行，并确认 R17 包含 Key Rotation 两页 8 项。四项均已实现、验证并提交，当前统一为 `needs-review`，等待用户视觉验收。

2026-12-11 新增 R22：OwnWord 1.0.0 Content 多媒体文件管理设计方案。已交付设计文档与高保真方案页，业务原型尚未修改；状态 `needs-review`，等待胡先生确认范围、发布顺序、公开元数据与格式上限。

2026-12-11 新增 R23：BitcoinSchema Content Tags 原型设计。已补充标签协议边界、编辑器/Review/公开阅读/标签结果方案与 T01–T05 验收，状态 `needs-review`；业务原型尚未修改。

2026-12-11 新增 R24：公开主页 Like/Unlike、Reply、Repost 高保真实现。已提交 `a5b9e33`（`v1.0.0-r1`），状态 `needs-review`，等待胡先生视觉验收。

2026-12-12 完成 R25：胡先生选择方案 C，Identity 姓名收敛为桌面 20px Sans/500、手机 18px，头像 48px；已提交 `764eeff`（`v1.0.0-r2`），状态 `needs-review`。

2026-12-12 完成 R26：Content 媒体库与标签高保真实现。已提交 `8d95976`（`v1.0.0-r3`），状态 `needs-review`，等待胡先生视觉验收。

2026-12-12 完成 R27：按后端 BsocialReply 兼容模型实现公开主页与详情三层评论列表。已提交 `50ea111`（`v1.0.0-r4`），复核证据提交 `66784f8`，状态 `needs-review`。

2026-12-12 完成 R28：Content 与评论 Review 缺陷修复。已提交 `5985f61`（`v1.0.0-r5`），状态 `needs-review`。

2026-12-17 完成 Artifact BAP 归属与转移原型（开发队列 `artifact-bap-prototype`）：提交 `cafdbfd`（`v1.0.0-r7`），状态 `needs-review`。方案页 `design-proposal-artifact-bap-20261217-183000.html`，对照页 `visual-review-artifact-bap-20261217-185000.html`。

原型分支 `codex/prototype-v0.1.0` 当前 HEAD 为 `9e50f90`（`v1.0.0-r9`，内容版本 `v0.1` / `v0.4.0` / `v1.0.0`）。2026-12-23 完成 R31：Identity 详情与媒体库布局重设计，并修复复测发现的媒体删除重复关闭问题，状态 `needs-review`。

| 事项 | 提交 | 对照页 | 状态 |
| --- | --- | --- | --- |
| R17 Identity 11 页 42 项 | `fcc8f50` | `visual-review-identity-review-20261209-190500.html` | needs-review |
| R18 Content 6 页 17 项 | `dde0dc9` | `visual-review-content-review-20261209-193000.html` | needs-review |
| R19 Artifact 10 页 61 项 | `1c9c778` | `visual-review-artifact-review-20261209-195500.html` | needs-review |
| R20 评论跟进 C01–C10 | `64801b4` | `visual-review-comment-followup-20261209-201500.html` | needs-review |
| R21 公开分享内容页与目录修复 | `bd9bef2` | `visual-review-content-share-20261209-230000.html` | needs-review |
| R22 Content 多媒体管理 1.0.0 方案 | `8d95976` | `visual-review-content-media-tags-v1.0.0-20261212-160100.html` | needs-review |
| R23 Content Tags 1.0.0 方案 | `8d95976` | `visual-review-content-media-tags-v1.0.0-20261212-160100.html` | needs-review |
| R24 公开主页社交动作 | `a5b9e33` | `visual-review-social-actions-v1.0.0-20261211-140200.html` | needs-review |
| R25 Identity 姓名字号方案 | `764eeff` | `visual-review-identity-name-c-v1.0.0-20261212-150500.html` | needs-review |
| R26 Content 媒体库与标签 | `8d95976` | `visual-review-content-media-tags-v1.0.0-20261212-160100.html` | needs-review |
| R27 三层评论列表 | `50ea111` | `visual-review-comment-list-v1.0.0-20261212-213500.html` | needs-review |
| R28 Content 与评论 Review 修复 | `5985f61` | `visual-review-content-fixes-v1.0.0-20261212-230634.html` | needs-review |
| R29 评论修复 A01–A08 与 B01–B02 | `10201c5` | `visual-review-comment-fixes-20261214-194940.html` | needs-review |
| Artifact BAP 归属与转移 | `cafdbfd` | `visual-review-artifact-bap-20261217-185000.html` | needs-review |
| R31 Identity/媒体库布局重设计 | `8db6ce8` + `9e50f90` | `visual-review-identity-media-layout-20261223-015000.html` | needs-review |

共同验证：每项 `npm run build` 与 `npm run check` 通过；146 条通用模型断言、13 个 Artifact 模型组及 Content/Homepage 检查通过。浏览器走通身份创建/编辑/复制/轮换、Content 空态/失败恢复/四视图/发布/阅读/历史、Artifact 创建到关联/转移/查找/公开身份、评论跟进分享/名单/关系过时/签名复制。受影响页面 axe 无 violations；320px 无横向溢出。

已知边界：`./init.sh` 仍被仓库自带 `copy.js` 的 `window is not defined` 阻断，继续使用 `npm run check` 作为现行门禁。R19 的真实 BEEF 与链上 readback 属生产接入范围，原型使用明确标记的样例证据。Welcome 有 3 项渐变背景对比度待人工复核，未计为 violations。

用户反馈公开个人主页被改乱后，已定位为 R17 全局 compact 标识换行规则导致 BAP ID 竖排，并由 `8bbaa97` 修复；主页恢复单行标识，首屏移除额外观测元信息。内容编辑器导入导出按钮排版问题由 `e5fe439` 修复。阅读目录桌面/手机排版与免登录公开分享页由 `bd9bef2` 完成；所有分享入口统一支持复制链接与系统分享菜单由 `fbe812f` 完成。

R22 验证：方案页 HTTP 200；1440/390/320 无横向溢出；搜索筛选、详情与上传弹层操作通过；样例视频 5.055s、音频 6s 实际播放；浅深色媒体网格 axe 均 0 violations，图片背景相关对比度保留人工复核。证据见 `evidence/media-design-20261211/`。

R23 验证：方案页 HTTP 200；1440/390/320 无横向溢出；标签添加、重复拦截、5 个上限与 Review 协议预览联动通过；浅深色 Tags 编辑区 axe 均 0 violations、0 incomplete。证据见 `evidence/content-tags-design-20261211/`。

R24 验证：`npm run build/check` 通过；146 模型断言、社交动作生命周期与组件边界通过。浏览器实际走通 Unlike、Reply、Repost、重复转发拦截和连接后意图恢复；1440/390/320 无横向溢出；浅深色主页 axe 均 0 violations、0 incomplete。证据见 `evidence/social-actions-design-20261211/`。

R25 验证：桌面姓名 20px Sans/500、手机 18px、头像 48px；build/check 通过；1440/390/320 无横向溢出；浅深色公开主页与 My Identity axe 均 0 violations、0 incomplete。证据见 `evidence/identity-type-design-20261211/`。

R26 验证：`npm run build/check` 通过；146 模型断言与 Content/Media/Social/Homepage/组件边界检查通过。浏览器走通三类上传、媒体发布、公开详情、文章插入、标签添加与标签结果；1440/390/320 无横向溢出；媒体库空态 axe 0 violations，标签区 0 violations、1 人工复核项。证据见 `evidence/content-implementation-20261212/`。

R27 验证：`npm run build/check` 通过；三层评论树、旧数据迁移、三级展平、损坏数据防御与计数检查通过。UI 实际发布二级/三级评论，三级 `readonly=true` 且 Reply 按钮为 0；390/320 无横向溢出；评论列表 axe 0 violations、0 incomplete。证据见 `evidence/comment-list-20261212/`。

R28 验证：`npm run build/check` 通过；146 模型断言、Content/Media/Social/Homepage/组件边界与 986 key copy 契约通过。浏览器 13 项回归通过，blob 预览、私有阅读、Media axe 三项失败复测通过；390/320 无横向溢出；Media tab 与深链 axe 0 violations。证据见 `evidence/review-fixes-20261212/` 与 `evidence/comment-review-fix-20261212/`。

R29 验证：`npm run build` 与 `npm run check` 通过（模型、Content、Media、copy 契约、Artifact、Homepage、社交、组件边界）。实际走通点赞（Like → Review → 签名）与关注（Follow → Review → 签名 → 批准）流程；公开身份页、内容详情页、Find 页在 1366/390/320 下无横向溢出。My Identity 页头主区宽度由 190px 恢复为 712px，姓名单行；标识区两列顶部对齐；Artifacts 筛选改为官方 S2 Picker（160×50，与视图切换同高）；草稿行改为行尾 44px 图标按钮；社交动作三个按钮统一 50×44、背景透明，已按态图标与计数为强调色；评论列表与正文同轴（x=303、宽 760）；Find 页内容轴 960px。未验证：B01 两条新短句未实机触发，深色与中文未逐页复核，axe 未重跑。

原型分支 `codex/prototype-v0.1.0` 当前 HEAD 为 `9e50f90`（`v1.0.0-r9`，内容版本 `v0.1` / `v0.4.0` / `v1.0.0`）。

R31 验证：`npm run build/check` 通过；公开身份、My Identity、媒体库、详情/上传/发布弹窗 1440/900/768/390/320 无横向溢出；受影响页面 axe 0 violations；媒体详情 Escape/浏览器后退关闭并返回卡片焦点；公开页、阅读署名、评论、关系名单、My Identity 五处头像导航走通；中文深色截图与 axe 完成。证据见 `evidence/identity-media-redesign-20261222/`。

2026-12-23 在任务规定的 4311 端口复测 R31：发现并修复媒体详情删除后重复关闭、可能退过媒体列表的问题；删除后回到 `#/content` 并聚焦 Media library。键盘 Enter 打开、Escape 与浏览器后退关闭及焦点返回通过；发布 Review → 钱包授权通过；390px 详情底栏主操作可见；320px 公开身份无横向溢出；My Identity 头像进入公开页、同页回顶聚焦姓名通过。公开身份 axe 0 violations / 1 incomplete（标签背景重叠，待人工复核），媒体详情 0 violations / 0 incomplete。`./init.sh` 仍有 4 个既有自定义 Token 引用未解析，构建门禁以 `npm run build` 与 `npm run check` 为准。

2026-12-23 新增 R32：重新设计 My Identity 详情与个人图像信息区域，并统一 BAP ID、TxID、铭文编号、签名、确认数与观测时间等链上信息组件。已交付 `design-proposal-identity-profile-layout-20261223-094400.html`，包含方案 A / B、ChainRecord 组件与 B1–B7 验收项；业务原型未修改，等待胡先生选择方向并确认统一范围。

2026-12-23 补充 ChainRecord 专案 `chain-record-design-proposal-20261223-100245.html`：按格莱美级设计标准提出 Evidence Passport、Archive Ledger、Proof Capsule 三种组织形式，推荐 Evidence Passport，统一记录头、主事实、证据网格与技术 Proof；业务原型未修改。

2026-12-23 实施 R32 并提交 `26ff1b0`（`v1.0.0-r10`）：My Identity 与公开身份页改为 Profile Card（72px / 56px 头像、BAP ID 先于简介、Edit Profile 主操作）；新增 ChainRecord Evidence Passport，迁移 Identity、Content、Media、Artifact 的链上记录；多媒体改为内存暂存、先签名上链、后上传服务端，服务端失败只重试上传且 TxID 不变。`npm run build/check` 通过；身份页、Content Proof、Artifact Proof axe 0 violations；媒体详情 0 violations / 1 个背景重叠 incomplete；中文深色与 390px 布局已验证。

2026-12-23 根据胡先生“上链和上传服务端对用户而言是一步操作”的反馈，移除媒体库暂存卡片：选择文件后直接进入发布 Review，一次确认完成签名、上链与服务端上传；多文件按队列依次发布。提交 `1590d2d`（`v1.0.0-r11`），构建与浏览器流程验证通过。

2026-12-23 新增 R33：胡先生不喜欢 My Identity 的卡片感。已交付无卡片方案 `design-proposal-my-identity-open-20261223-132000.html`，包含方向 A 开放档案与方向 B 编辑式双栏；业务原型未修改，等待选择。

2026-12-23 胡先生选择 R33 方向 A：My Identity 与公开身份页个人图像信息区改为开放档案，移除卡片背景、圆角与阴影；BAP ID 在姓名后优先展示，移动端缩略但复制完整值。提交 `fd4e0eb`（`v1.0.0-r12`），构建与检查通过；1440/390/320、中文深色、头像导航与 axe 验证通过。

2026-12-23 新增 R34：胡先生反馈 Artifact 详情页线条过多。已移除顶部卡片外框、左右竖线和内容卡片，只保留头部分隔线与 Tab 指示线；字段改用间距组织。提交 `6444dde`（`v1.0.0-r13`），构建通过，1440/390 无横向溢出，Artifact 详情 axe 0 violations、0 incomplete。

2026-12-23 完成 R35：胡先生确认 Proof 线条收敛方案后，移除 Artifact Proof 内部卡片外框、证据格竖线和交易记录外框，移除重复标题，并修复手机端 Inscription ID 宽度为 0 导致的逐字符换行。提交 `2cab510`（`v1.0.0-r14`）；`npm run build/check` 通过，1440/390 无横向溢出，复制、Tab 方向键与交易展开通过，Proof axe 0 violations。手机端保留 1 个既有 compact Identifier ARIA 待人工复核项。方案页 `design-proposal-artifact-proof-open-20261223-170500.html`，对照页 `visual-review-artifact-proof-open-20261223-172505.html`，证据在 `ownword-prototype/evidence/artifact-proof-open-20261223/`。

2026-12-25 新增 R36：胡先生要求链上信息不再用卡片形式。已交付方案页 `design-proposal-chain-info-open-rows-20261225-142511.html`，推荐方案 A 开放证据行（标题行 + 标签/值行 + 可折叠技术 Proof，无外框、圆角、底色），覆盖 ChainRecord 三个变体的全部实例并删除 `artifact.css` 的去卡片覆盖；备选 B 时间线、C 表格已说明不选原因。基准截图在 `evidence/chain-layout-20261225/`（1440×900 与 390×844，en，light）；方案页在 1440 与 390 下无横向溢出，图片与链接可达。

2026-12-25 胡先生确认 R36 三项：Q1 全部实例并清理 Artifact 去卡片覆盖；Q2 状态去掉胶囊边框，只留图标 + 文字；Q3 主事实值统一显示完整原值。已交付修改方案页 `change-plan-chain-info-open-rows-20261225-143538.html`（文件级修改清单、组件结构改前改后、逐实例验证点、实施顺序、门禁、版本与回滚、改前预览入口），1440 与 390 下无横向溢出。业务原型未修改，状态 `plan-pending`，等待胡先生预览后实施。

2026-12-25 实施 R36 并提交 `62be38f`（`v1.0.0-r15`）：ChainRecord 三个变体统一为开放行（无外框、圆角、底色），状态去掉胶囊边框并按胡先生要求收敛语义色（与 muted 混色），主事实值统一显示完整原值，复制按钮改 44×44 图标按钮；删除 `artifact.css` 20 条去卡片覆盖，身份摘要覆盖对齐新结构，移除窄屏 BAP ID 缩略；阅读页整组被页面级 `[data-proof-state]` 染绿的问题在组件内恢复中性色。`npm run build` 与 `npm run check` 通过；1440/390/320 无横向溢出；复制成功行高不变、复制失败显示可执行提示；深色主题与 Artifact Proof 无回归。对照页 `visual-review-chain-info-open-rows-20261225-145718.html`（提交 `43b5123`），证据在 `evidence/chain-info-open-rows-20261225/`。未验证：媒体库 Proof、发布结果、Artifact 操作/转移/历史未实机取证，键盘逐键操作、中文逐页复核与 axe 未重跑。状态 needs-review。

下一步：胡先生按 R36 对照页验收；R35 对照页及 R34、R33、R32、R31、R24–R30 继续等待对应功能验收。
