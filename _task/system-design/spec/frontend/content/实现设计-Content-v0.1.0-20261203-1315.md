# Frontend Content v0.1.0 实现设计（工作台 / 发布 / 阅读 / 修订）

> 状态：needs-review（2026-12-03）。Content 不属于 v0.1.0 Identity-only 产品交付范围；本文不声称内容功能已实现或已通过产品验收。
>
> 本轮范围：按 2026-12-03 用户已确认的修订单线与签名前检查决定，前后端同轮修改。前端要实现一条版本线、编辑页打开检查与签名前检查、409/422 结果处理、正文页与版本历史的展示规则，并对齐当前后端同步与读取契约。本文写目标行为与现有代码差距，实施与验证证据在实现后补。
>
> 产品事实（Content/ContentRevision 字段、关系、产品状态、协议边界）以[核心认知 · Content](../../domain/content/核心认知-Content.md)与[共有核心认知](../../domain/核心认知-共有.md)为准，本文不重定义，也不复制字段表。已确认决定集中在 §1.3。
>
> 基线：`ownword-web` 分支 `feature/ownword-v0.2.0`，提交 `6f9bcca`（本地 checkout `/home/haodev/ownword/frontend/ownword-web`）。这是本轮修改前的代码基线；§10 与 §11 列出本轮要改的内容，不能把基线行为当作本轮结果。

## 1. 目标与范围

### 1.1 本期描述对象

本轮把内容闭环收紧为一条可验证的版本线：

```text
连接身份并满足写作资格
  → 内容工作台（草稿 / 已发布）
  → 新建草稿，或从唯一最新版创建修订草稿
  → 编辑（打开修订草稿时检查一次版本线）
  → Review（冻结正文与作者）
  → 点击“签名并发布”时再检查一次版本线
  → Wallet 签名与准备 → 广播 → 同步 → 回读
  → 发布结果（含冲突、无变化、取消、失败、未知、待同步）
  → 正文页（显示最新版；无唯一最新时显示最近同步的一版）
  → 版本历史（版本号、服务端同步时间、并行标记）
  → 作者基于唯一最新版创建下一版
```

术语按本文使用：

- **版本线**：从根版本开始，每个版本最多一个直接后继的链。
- **前版 / 后继**：修订交易声明的直接上一版，以及以它为前版的下一版。
- **并行版本**：同一前版存在多个后继时，各后继互为并行版本；它们是历史数据或异常结果，不作为新发布的模板。
- **最新版**：修订关系结论为 `valid` 且只有一个叶子时，该叶子就是唯一最新版。
- **当前已知最新版**：读取覆盖不完整时，服务端 `revision.latestKnownTxid` 给出的唯一叶子；界面注明覆盖不完整，发布时由后端复核。

本文用于：记录这些行为落在哪些路由、模块和端口；哪些行为已被单元测试覆盖；哪些行为与当前后端契约、核心认知约束不一致；本轮前端要改哪些文件、按什么顺序验证。

### 1.2 非目标

| 项 | 处理 | 依据 |
| --- | --- | --- |
| 媒体发布（图片、视频、音频） | 不提供编辑器入口；阅读端把媒体节点还原为源码文本 | [核心认知 · Content §10.3](../../domain/content/核心认知-Content.md#103-content) |
| 公开主页、Reply、Repost、Follow | 不进入内容工作区 | 共有核心认知 §6.5、§5.1 |
| 服务端草稿、云同步、跨设备续写 | 只有浏览器 IndexedDB，草稿按 BAP ID 隔离 | 本文 §6.1 |
| 跨设备发布锁、自动合并、并发冲突解决界面 | 本轮不做；极端并发作为已知边界 | §1.3、§12 |
| 历史并行版本的裁决、合并或删除 | 只冻结修订并保留各版本可读 | §7.7、§12 |
| 内容搜索、标签、导入导出以外的资产管理 | 不提供 | — |
| `ownword.*` Revision MAP 字段扩展 | 明确 legacy，不扩展；公开协议迁移未关闭 | 共有核心认知 §5.5、Content §7.5、§12 |
| 主网发布验收、确认数验收 | 不声称 | 共有核心认知 §10.8 |
| 公开媒体读取 | 未实现，依赖待确认项 | Content §12 第 6 项 |
| 真实链上 proof、`blockTime`、原交易查询页 | 本轮不补后端接口；阅读端不得把缺失证据写成已确认 | §5.1、§10.3 |

### 1.3 本轮已确认决定

| 决定 | 内容 | 落点 |
| --- | --- | --- |
| 修改范围 | 本轮前后端一起改，前端实现修订单线与签名前检查 | §10、§11 |
| 版本线 | 同一篇文章只允许一条版本线；一个前版最多一个后继，不允许 v2a/v2b | §5.2、§7.2、§7.7 |
| 旧版发布 | 顺序场景下，后到设备基于旧版发布必须被拒绝 | §5.3、§7.5 |
| 草稿处理 | 被拒绝时原草稿原样保留；打开最新版供对照；用户手动重新应用；不自动合并 | §6.1、§7.5 |
| 并发边界 | 不考虑两个设备几乎同时发布；前端不做跨设备锁；极端并发作为已知边界 | §12 |
| 检查时点 | 打开编辑页检查一次；点击“签名并发布”前再检查一次；两次都属于编辑流程 | §7.1、§7.4 |
| 检查失败 | 断网、502/503、超时等无法确认最新版时停止签名，保留草稿，不调用钱包、不付费 | §5.2、§7.4 |
| 过期修订 | 后端返回 409 `REVISION_CONFLICT`；前端提示“已有更新版本，请刷新后继续” | §5.3、§5.4、§7.5 |
| 正文未变化 | 后端返回 422 `REVISION_UNCHANGED`；前端提示“内容没有变化” | §5.3、§5.4、§7.6 |
| 历史并行 | 历史并行版本的文章冻结修订；旧版本继续可读 | §7.7 |
| 覆盖不完整 | 历史覆盖不完整时按“当前已知最新版”放行，界面注明；后端发现后继时兜底 | §5.2、§7.2 |
| 版本号 | 版本号只在版本历史展示；正文页显示最新版、不显示版本数字 | §7.8、§7.9 |
| 历史时间 | 历史条目使用服务端同步时间；按版本号倒序，同版本号按同步时间倒序 | §7.9 |
| 无唯一最新 | 正文页显示最近同步的一版，并提示“存在多个版本”；其他版本从历史进入 | §7.8 |
| 并行标记 | 历史里显示“第 N 版（并行）”，两条都保留 | §7.9 |
| 契约对齐 | 同步请求只发 `bapId/txid/rawTx`；移除旧恢复路由依赖；移除 `broadcastMode/profile/profileDigest` 响应依赖；修正写作门禁对 `resolution.kind` 的判断 | §5、§8、§10、§11 |

### 1.4 延期的依赖

| 依赖 | 现状 | 对本文的影响 |
| --- | --- | --- |
| Revision 公开协议迁移 | `ownword.revision`、`ownword.rootTxid`、`ownword.previousTxid` 已标记 legacy；目标协议未定 | 本轮不改协议字段，也不新增私有字段；单线、检查、历史展示只依赖读取侧 `rootTxid`/`previousTxid` 关系。迁移关闭前，协议合规与第三方互通验收不能声称通过（§12） |
| 内容查询覆盖 `historyComplete` | 后端当前固定返回 `incomplete` | 本轮不再用覆盖标志阻止修订；按当前已知最新版放行，界面注明，后端发布时兜底（§5.2、§7.2） |
| 交易 proof（只读）与 `blockTime` | 后端 `blockTime` 恒为 `null`；无本地链服务时单条读取依赖上游证据 | 阅读页只能显示“待确认/未知”；正文时间使用服务端同步时间，不用 `blockTime` 冒充（§7.8） |
| 通用操作读接口 | `/api/v1/identity-operations/{id}` 与 `/api/v1/transactions/{txid}` 在后端不存在 | 前端删除恢复依赖；内容恢复只使用 Journal、原交易与同一 txid 同步（§8.3） |
| 公开媒体读取 | 未实现 | 文本编辑与阅读不受影响；媒体节点按源码文本展示（§10.3） |

## 2. 事实来源与冲突处理

### 2.1 依据

| 来源 | 本文使用部分 |
| --- | --- |
| [核心认知 · Content](../../domain/content/核心认知-Content.md) | 发布、修订、单线与并行边界、legacy 边界、§11 第 7/8/9 项、§12 |
| [共有核心认知](../../domain/核心认知-共有.md) | §5.5 协议互通、§6.3 高影响操作流、§10.1、§10.5 |
| 2026-12-03 用户已确认的 Content 修订决定 | 修订单线、两次检查、409/422、正文与历史展示、契约对齐（§1.3） |
| [Content BDD 场景](../../contracts/acceptance/content.feature) | 本轮验收映射引用的场景标签；场景仍为 needs-review，不是可执行测试 |
| [Frontend Identity v0.1.0 实现设计](../identity/实现设计-Identity-v0.1.0-20261202-165946.md) | 章节粒度、会话 epoch、Journal、结果分类、恢复约束、写作门禁的写法 |
| v0.2.0 内容设计与集成核心认知 | 已过时并于 2026-12-03 清理；历史内容追溯 Git commit |
| [后端 Content 代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md) | 三条内容 GET、同步三字段、状态码与错误码、投影字段 |
| [Content 读取与投影实现设计](../../domain/content/实现设计-Content-读取与投影-v0.1.0-20261203-1315.md) | 后端当前写侧投影、修订图、读侧字段与覆盖语义 |
| [Content 重构计划 §6](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md) | 三条内容 GET 的状态码、字段顺序、写侧结果、游标 |
| [评审报告 P0-01](../../domain/content/评审报告-Content-v0.1.0-20261203-1328.md) | 前端旧同步契约与旧恢复路由的差距来源 |
| 前端代码 `6f9bcca` | 路由白名单、页面分流、端口、IndexedDB、协议编码、错误映射 |
| 前端测试 `tests/content*.test.mts` | 已覆盖的本地行为与真实 API 断言；本轮随契约修正 |

### 2.2 冲突处置

v0.2.0 设计与当前代码/契约冲突时按本表执行；旧条款不写成当前事实：

| 旧条款 | 现行口径 |
| --- | --- |
| `broadcast-mock` / `simulated` 运行模式 | 后端只有 `mainnet`；前端内容路径本轮移除模拟分支，旧模拟 Journal 记录不作为可继续操作（§10.1） |
| 同步请求四字段（含 `operationId`） | 后端只接受 `bapId`、`txid`、`rawTx`，`Idempotency-Key` 等于 `txid`（§5.3） |
| 同步响应含 `broadcastMode`、`profile`、`profileDigest` | 后端响应 `data` 只有 `bapId`、`txid`、`status`；发布结果以内容回读为准（§5.3） |
| 恢复时调 `/api/v1/identity-operations/{id}` 或 `/api/v1/transactions/{txid}` | 两个读路由在当前后端不存在；恢复只使用 Journal、原交易、钱包准备记录和同一 txid 同步（§8.3） |
| 修订关系用 `ownword.*` MAP 字段声明 | 三个字段名与语义作为已登记兼容例外继续使用，不新增、不扩展；迁移关闭后失效（§1.4、§12） |
| 阅读端加载 `allowMedia` | 固定 text-only，不加载正文媒体 |
| 历史覆盖不完整即禁止修订 | 覆盖不完整按当前已知最新版放行并注明，后端发现后继时兜底（§5.2） |
| 同一前版出现多个后继时保留并可继续追加 | 新发布只允许一条版本线；历史并行版本冻结修订，旧版本继续可读（§7.7） |
| 正文页展示版本号；历史只按版本号排序 | 版本号只在版本历史展示；正文页不显示版本数字；历史按版本号倒序、同版本号按服务端同步时间倒序（§7.8、§7.9） |

## 3. 路由与页面状态

### 3.1 路由

| 路由 | 页面 | 进入条件 |
| --- | --- | --- |
| `/content` | 内容工作台（草稿 / 已发布 Tabs） | 已连接、身份解析存在且非 `unknown`、资料完整、签名有效、写作器就绪 |
| `/content/drafts/{uuid}` | 编辑 | 同上，且草稿属于当前 BAP ID |
| `/content/drafts/{uuid}/review` | 发布确认 | 同上，且内存 Review 快照与草稿、作者、epoch 一致；修订草稿的版本线检查未阻止发布 |
| `/content/operations/{uuid}` | 发布进度与结果 | 操作属于当前 BAP 且为内容操作；否则从 Journal 读历史记录 |
| `/content/revisions/{txid}` | 创建修订草稿 | 同工作台条件，且版本线检查通过、存在唯一最新版且 `txid` 就是该最新版 |
| `/read/{txid}` | 正文页 | 任意访客，无需钱包；默认解析并展示该文章的唯一最新版；无唯一最新时展示最近同步的一版 |
| `/read/{txid}?version={versionTxid}` | 历史版本阅读态 | 任意访客；`versionTxid` 必须是同一文章根下的已知版本；页面标注“历史版本”，提供“查看最新版” |
| `/read/{txid}/history` | 版本历史 | 任意访客，无需钱包；列表是唯一显示版本号的位置 |

路由白名单在 `app/content/[[...screen]]/page.tsx`：仅接受 `revisions/{64 位 hex}`、`operations/{36 位 uuid 形式}`、`drafts/{uuid}` 与 `drafts/{uuid}/review`，其余 `notFound()`。`/read` 两页各自校验 64 位小写 hex；`version` 查询参数也必须是 64 位小写 hex，且属于同一文章根，否则按不存在或不可用处理。

工作区页面分流顺序固定在 `app/content-app.tsx`：`operations` → 身份门禁 → 写作器门禁 → `revisions` → 编辑 → Review → 工作台。门禁先于内容页，因此未满足写作资格时，任何内容子路由都显示同一身份提示。

### 3.2 页面状态

| 页面 | 状态 | 触发与表现 |
| --- | --- | --- |
| 身份门禁 | 未连接 / 已连接但不可写 / 身份读取错误 | 未连接给 Connect Wallet；已连接但资料不完整或身份未知给“去身份页”；读取错误追加 `role="alert"` |
| 写作器门禁 | `checking`、`busy`、`unavailable`、`storage-error` | 分别显示“正在确认写入页面”“其他标签占用”“当前只读”“发布记录无法读取”，均可重试 |
| 工作台 | 加载 / 就绪 / 失败 / 空 | 已发布 Tab 三态分离；失败给重试，不用空列表冒充无内容 |
| 工作台提示 | 有待处理操作 / 草稿读取失败 / 恢复副本 / 基线已过期 | 待处理操作给“打开未完成操作”，与发布按钮互斥；过期基线草稿保留并标注 |
| 编辑：版本线检查 | `checking`、`current`、`stale`、`parallel`、`incomplete`、`unavailable`、`failed` | `current` 正常编辑；`stale` 显示“已有更新版本”与最新版入口，保留草稿；`parallel` 显示“存在多个版本”，冻结修订；`incomplete`/`unavailable` 说明无法核实；`failed` 提示暂时无法确认，允许继续编辑并给重试，发布前会再检查 |
| 编辑模式 | `visual`、`edit`、`split`、`preview` | 窄屏取消 `split`；可视化不可用时给“打开源码” |
| 编辑预览 | 只读渲染当前原文 | 与 Review、阅读共用同一解析入口；预览不写回正文 |
| 编辑反馈 | `dirty`、`saving`、`saved`、`error` | 保存失败停留原页并提供重试，正文保留 |
| Review | 有效 / 过期 / 签名前检查中 | 过期只给“返回编辑”，不显示“签名并发布”；检查中按钮 pending，不重复触发 |
| 发布结果 | `signing`、`broadcasting`、`syncing`、`prepared`、`published`、`failed`、`cancelled`、`unknown`、`revision-conflict`、`revision-unchanged` | 由操作状态与 `errorCode` 推导；`prepared` 展开冻结原文并给“继续此交易”；冲突与无变化不能显示为已发布 |
| 正文页 | 加载 / 最新版 / 历史版本 / 存在多个版本 / 无法确认最新 / 失败 / 不存在 / 验证失败 | 最新版不显示版本数字；并行只提示“存在多个版本”，不选胜者；历史版本单独标注；失败不写成“未发布” |
| 历史 | 加载 / 失败 / 不存在 / 已加载 / 存在多个版本 / 覆盖不完整 | 修订结论非 `valid` 或覆盖不足时显式提示；并行条目逐条保留并标注；分页失败不清空已加载条目 |

## 4. 端口与模块

### 4.1 端口

| 端口 | 实现位置 | 职责 | 失败语义 |
| --- | --- | --- | --- |
| `ContentReadPort` | `lib/content/api.ts` | 单条内容、作者列表、修订版本、修订线检查 | 单条：仅 5xx 抛错，其余作为结果返回；列表与版本：非 2xx 全部抛错；检查区分业务结论与网络失败 |
| `DraftStorePort` | `lib/content/drafts.ts` | IndexedDB 草稿读写、代数校验、恢复副本 | 事务未完成不算保存；冲突返回 `DRAFT_CONFLICT` |
| `DraftWorkspace` | `lib/content/workspace.ts` | 内存草稿表、保存状态、Review 快照、修订检查结果、修订草稿复用 | 只读时拒绝写入；保存失败置 `error`；检查结果随草稿或账户变化失效 |
| `ContentPublicationPort` | `lib/content/publish.ts` | 签名前检查、发布编排、回读核对、查询/继续/放弃 | 拒绝、冲突、无变化、取消、未知分开；未知不重建交易 |
| `ContentProtocolPort` | `lib/content/protocol.ts` | Post 脚本编码与解码、AIP 校验 | 载荷、编码、大小、修订引用非法时明确报错 |
| `WalletExecutionPort` | `lib/domain/publish.ts`、`lib/wallet/*` | 签名、准备、广播、恢复准备 | 未提交与未知分开，未知保留原交易 |
| `OperationJournalPort` | `lib/domain/journal.ts` | 操作与账户入口原子写入、互斥判定 | 本地写入失败阻止进入钱包流程 |
| `IdentitySessionPort` | `app/identity-state.tsx` | 会话、epoch、解析结果、当前操作 | 账户变化使旧授权失效 |
| `ApiProxyPort` | `app/api/[...path]/route.ts` | 同源转发、路径白名单、查询键校验 | 非法路径/键/方法直接拒绝；旧恢复路径不再放行 |

### 4.2 模块

| 文件 | 职责 |
| --- | --- |
| `app/content-app.tsx` | 工作台、编辑器容器、Review、打开编辑检查、离开守卫、导入导出、草稿操作 |
| `app/content-state.tsx` | Provider：写作器锁、写作门禁、草稿上下文、修订检查、发布/查询/继续/放弃编排 |
| `app/content-publication.tsx` | 发布分期、错误码到文案的映射、冲突与无变化状态、恢复入口 |
| `app/content-revision.tsx` | 修订前置校验、唯一最新版判断、修订草稿创建、并行冻结提示 |
| `app/content-reader.tsx` | 正文页最新版解析、历史版本阅读态、目录、Proof、作者、复制与下载 |
| `app/content-history.tsx` | 版本列表、版本号、服务端同步时间、并行标记、覆盖说明、分页 |
| `app/content-editor.jsx` | 四模式编辑器、格式工具、模式切换与预览 |
| `lib/content/api.ts` | 内容读 DTO、修订关系判定、修订线检查、覆盖提示 |
| `lib/content/publish.ts` | 签名前检查、发布、回读、恢复、继续、放弃 |
| `lib/content/drafts.ts` / `workspace.ts` | 本地草稿、工作区状态、检查结果与失效 |
| `lib/content/protocol.ts` | 标准 Post 组合与解码 |
| `lib/domain/publish.ts` | 共享同步三字段、钱包编排、恢复准备 |
| `lib/content/markdown-tools.mjs` | 唯一 Markdown 解析、净化、标题摘要派生 |

### 4.3 依赖方向

```text
页面容器（app/content-*） → lib/content（应用逻辑）
                         → lib/domain（会话、日志、交易编排）→ lib/wallet 适配器
                         → 同源 /api 代理 → 后端
```

页面不直接调用钱包 CWI，也不读后端数据库；钱包一律经 `identity-state` 的 `getWallet()` 取得。Markdown 只有 `lib/content/markdown-tools.mjs` 一个解析入口，编辑预览、Review 与阅读共用。修订线检查只调用内容 GET，不写本地 Journal，也不触发钱包。

## 5. HTTP 契约

### 5.1 三条内容 GET

后端为权威定义，本文只记录前端实际依赖的字段与状态处理。状态码、字段顺序与游标语义见[后端 Content 代码结构设计 §8](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)与[重构计划 §6.1–§6.3](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md)。

| 接口 | 前端调用 | 前端使用字段 | 状态处理 |
| --- | --- | --- | --- |
| `GET /api/v1/contents/{txid}` | `readContent` | `markdown`、`txid`、`authorBapId`、`contentDigest`、`firstObservedAt`、`proof`、`revision`、`authorDisplay`、`meta.scope`、`meta.observedAt`、`meta.coverage` | 只有 `>=500` 抛错；200/202/404/422 都返回响应体与 `status` |
| `GET /api/v1/contents?authorBapId=&cursor=&limit=` | `api()` 直接调用 | `data.items[]`、`data.nextCursor` | 非 2xx 统一抛 `ServiceError`，页面进入失败态 |
| `GET /api/v1/contents/{txid}/versions?cursor=` | `readVersions` | `data.items[]`、`data.nextCursor`、`data.revision`、`meta.coverage` | 任何非 2xx 抛错；404 也归失败 |

前端判定规则：

- 单条读取是否“可展示”只看 `data.markdown` 是否为字符串；`422`、`202` 不改写为“不存在”。
- 作者资格与修订资格由 `revisionProblem` 统一判定：要求 `status === 200`、`meta.scope === "mainnet"`、`authorBapId` 等于当前 BAP、`proof.signatureStatus === "valid"`，再按 `revision.status` 分流：
  - `conflict`：存在并行版本，返回 `REVISION_CONFLICT`，冻结修订；
  - `incomplete`、`unverified`、`invalid`：返回 `REVISION_UNVERIFIED`，不声称最新；
  - `valid` 且 `latestKnownTxid === txid`：通过；
  - `valid` 但 `latestKnownTxid` 为其他值或 `null`：返回 `REVISION_CONFLICT`，按过期基线处理。
- 覆盖标志 `coverage.historyComplete` 与 `coverage.recentWindowComplete` 不参与 `revisionProblem` 的通过/失败；两者任一为 `false` 时只设置 `coverageIncomplete` 提示。界面注明“历史覆盖不完整，按当前已知最新版继续；发布时由服务端复核”。
- 列表只按服务返回顺序展示，不用本地排序推断“最新”；分页去重按 `txid`。
- 版本集合用于历史展示与无唯一最新时的选择；不得用发布时间、交易 ID 或本地排序覆盖后端 `revision` 结论。
- `proof.blockTime` 当前恒为 `null`；正文与历史时间使用 `firstObservedAt`（服务端同步时间），不把 `blockTime` 当作可用时间。

### 5.2 修订线检查

修订线检查是编辑流程的一部分，不新增独立路由或写接口。检查只调用内容 GET，返回业务结论；检查期间不调用 `prepareTransaction`、`signHash` 或 `broadcastTransaction`。

检查输入：`baseTxid`、当前作者 BAP ID。签名前另比较当前正文与 `baseMarkdown`，判定是否 `REVISION_UNCHANGED`。

调用顺序：

```text
GET /api/v1/contents/{baseTxid}          # 基版本正文、作者、签名、revision
GET /api/v1/contents/{baseTxid}/versions # 当前关系结论、叶子、已知版本集合、同步时间
```

以 `versions.data.revision` 作为版本线关系结论；`readContent` 用于确认基版本可读、作者与签名有效。两处 `rootTxid` 不一致、`versions` 缺少 `revision`、或基版本 `status` 不是 200 时，按不可核实处理，不签名。检查不使用作者列表排序、发布时间或交易 ID 猜测最新版。

| 检查结论 | 判定 | 前端行为 |
| --- | --- | --- |
| `current` | 关系 `valid`，`latestKnownTxid === baseTxid`，基版本作者与签名有效 | 允许继续；若覆盖不完整，仅显示提示，不阻止 |
| `stale` | 关系 `valid`，`latestKnownTxid` 是另一个版本 | 阻止发布；保留原草稿；提示“已有更新版本，请刷新后继续”；提供最新版入口 |
| `parallel` | 关系 `conflict`，存在多个叶子 | 冻结修订；保留各版本可读；提示“存在多个版本” |
| `incomplete` | 关系 `incomplete`、`unverified` 或 `invalid`，或缺少唯一最新版 | 阻止发布；说明关系未核实；不猜测最新 |
| `unavailable` | 基版本 404、202、422，或版本集合 404 | 阻止发布；说明基版本不可用；保留草稿 |
| `failed` | 断网、请求异常、超时、502/503 等 5xx | 阻止签名；保留草稿；提示检查失败并可重试；不调用钱包 |

`unchanged` 不是版本线检查结论，而是签名前（以及 Review 前的 `publicationIssue`）对当前正文与 `baseMarkdown` 的本地比较：两者完全相同即返回 `REVISION_UNCHANGED`。打开编辑页不因正文尚未修改而阻止编辑；签名前必须先过这一判定。

检查要求：

- 两次检查使用同一函数与同一判定，避免打开时与签名时结论口径不同。检查请求使用统一超时（与代理 25 秒一致），超时、断网与 5xx 都归 `failed`。
- 打开编辑页时检查失败不阻止编辑，只提示“暂时无法确认最新版本，发布前会再次检查”；点击“签名并发布”时必须重新检查，失败即停止签名。
- 检查结果不跨草稿复用；作者、epoch、基版本或草稿身份变化后失效。正文变化不改变版本线结论，但 `unchanged` 必须在签名前按当前正文重新判定。
- 覆盖不完整不构成检查失败；只有关系无法核实或请求失败才阻止。
- 检查不写 Journal，不产生钱包请求；因此检查失败不产生费用。

### 5.3 写侧同步

`POST /api/v1/transactions/sync`，幂等键等于 `txid`。请求体必须恰好是三个键：

```ts
type SyncRequest = { bapId: string; txid: string; rawTx: string };
```

多一个或少一个键返回 400 `INVALID_REQUEST`；`Idempotency-Key` 必须等于 `txid`。后端为权威实现：内容路由未归属返回 202 且不落库，新写入返回 201，同 txid 重放返回 200，txid 已属其他 BAP 返回 409 `OPERATION_CONFLICT`；解析与验签错误沿用既有错误码集合，前端不新增协议错误码。状态码、字段与错误码的完整定义见[重构计划 §6.4](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md)与[后端代码结构设计 §8](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)。

本轮新增两个修订业务结果码（不是协议解析错误码），按用户 2026-12-03 决定执行；前端只读取 `error.code`，不解析错误文案：

| 状态 | 错误码 | 触发 | 前端行为 |
| --- | --- | --- | --- |
| 409 | `REVISION_CONFLICT` | 修订的前版已有后继，或版本线已不是唯一最新 | 停止发布流程；保留原草稿与原交易；提示“已有更新版本，请刷新后继续”；不自动重签、不自动合并 |
| 422 | `REVISION_UNCHANGED` | 修订正文与前版相同 | 停止发布流程；保留草稿；提示“内容没有变化”；不显示已发布 |

同步响应 `data` 只读取 `bapId`、`txid`、`status`；不再读取或校验 `broadcastMode`、`profile`、`profileDigest`。同步成功只表示业务记录已写入；响应 `status` 只作记录，不替代本地结果判定，是否发布成功以内容回读为准。

前端对同步结果的判断：

| 情况 | 前端行为 |
| --- | --- |
| 200 / 201 | 视为业务记录已写入，继续内容回读 |
| 202 | 不视为发布成功；保留原交易，显示待核实 |
| 400 | 停止，保留操作与原文，展示原因；不重发同一错误体 |
| 409 `OPERATION_CONFLICT` | 停止，保留本地证据，提示交易归属冲突 |
| 409 `REVISION_CONFLICT` | 停止发布结果；保留原交易与草稿；显示修订冲突；原交易可能已广播，不能声称未付费或已发布 |
| 422 `REVISION_UNCHANGED` | 停止发布结果；保留原交易与草稿；显示“内容没有变化” |
| 422 其他错误 | 停止，保留操作与原文，展示原因 |
| 503 | 可按同一 txid 重试 |
| 回读不一致 | 标为 `sync-pending`，不显示已发布 |

### 5.4 代理、门禁与错误码

`app/api/[...path]/route.ts` 只放行 `identities/{bapId}`、`transactions/sync`、`assets/{txid}`、`contents`、`contents/{txid}`、`contents/{txid}/versions`；删除 `identity-operations`、`operations/{uuid}` 与 `transactions/{txid}` 的放行，旧恢复路径统一 404 `NOT_FOUND`。`contents` 只接受 `authorBapId`、`cursor`、`limit`，`versions` 只接受 `cursor`、`limit`；重复键、未知键、超长查询串返回 400 `INVALID_REQUEST`。`transactions/sync` 之外的写方法返回 405；跨源 POST 返回 403 `ORIGIN_MISMATCH`；未配置上游返回 503 `SERVICE_UNAVAILABLE`；上游超时 25 秒。

写作门禁读取 `GET /api/v1/identities/{bapId}` 的 `kind`：`kind` 缺失或不是 `unknown` 时，再要求资料完整、签名有效即可进入内容工作区；只有 `unknown` 表示未查到，进入身份设置。`incomplete` 等值仍受资料完整度约束，不单独放行。门禁不再要求 `kind = published`，也不再按 `broadcast-mock` scope 分支。`publishContent` 的签名前身份校验使用同一规则，不再只接受 `published`/`stored`；`unknown`、BAP 不匹配、签名无效或资料不完整都阻止签名。

页面错误映射（`contentError`）覆盖：

| 错误码 | 页面分类 | 文案或处理 |
| --- | --- | --- |
| `REVISION_CONFLICT` | 修订冲突 | “已有更新版本，请刷新后继续”；保留草稿；提供最新版与版本历史入口 |
| `REVISION_UNCHANGED` | 内容无变化 | “内容没有变化”；保留草稿；返回编辑 |
| `REVISION_CHECK_FAILED` | 检查失败 | “暂时无法确认最新版本，尚未签名。请检查网络后重试。”；保留草稿；不调用钱包 |
| `REVISION_UNVERIFIED` | 修订不可核实 | 说明作者、签名或关系未通过；保留草稿；不创建修订 |
| `REVISION_COVERAGE_INCOMPLETE` | 覆盖提示 | 旧响应兼容；新检查不再产生该错误，改为界面覆盖提示，不阻止发布 |
| `REVIEW_EXPIRED` | Review 过期 | 返回编辑重新检查 |
| `CONTENT_TOO_LARGE` / `CONTENT_EMPTY` | 提交前校验 | 保留正文，提示修改 |
| `ACCOUNT_CHANGED` | 账户变化 | 旧 Review 与继续入口失效 |
| `OPERATION_CONFLICT` | 操作互斥 | 提示先处理未完成操作 |
| `LOCAL_STORAGE_REQUIRED` | 本地存储失败 | 阻止签名/广播，保留页面 |
| `SIGNATURE_INVALID` / `BROADCAST_REJECTED` | 签名或广播失败 | 保留草稿与原交易，说明失败步骤 |
| `CONTENT_NOT_SYNCED` | 待同步 | 保留原文，显示待核实 |
| `PREPARATION_UNSUPPORTED` / `PREPARATION_UNKNOWN` / `BROADCAST_UNKNOWN` | 钱包不可用或未知 | 不显示成功；未知只查询，不新建交易 |

未列入的错误落到通用失败文案。未知错误不得显示为成功、已取消或“未发布”；`simulated`、`BROADCAST_MODE_MISMATCH` 等模拟模式文案从内容路径移除。

## 6. 本地对象与状态

Content 与 ContentRevision 的字段、关系与产品状态见[核心认知 §7.4、§7.5、§9.3](../../domain/content/核心认知-Content.md#74-content)，本节只列前端本地对象。

### 6.1 草稿

`Draft`：`id`、`authorBapId`、`markdown`、`savedRevision`、`updatedAt`、`baseTxid`、`baseMarkdown`、`recoveredFrom`。存储为 IndexedDB `ownword-content-drafts` v1，`drafts` 以 `id` 为主键，索引 `authorBapId` 与唯一 `revisionKey`；`revisionKey = authorBapId:baseTxid` 只在修订草稿且非恢复副本时写入，因此同一基线的活动修订草稿在单浏览器内最多一个。

正文上限 102400 UTF-8 字节，是应用限制，不表示链上或钱包限制。`baseMarkdown` 用于判断“未改动修订”，`recoveredFrom` 标记恢复副本；恢复副本必须有新 `id`。

修订草稿的 `baseTxid` 与 `baseMarkdown` 在草稿生命周期内不自动改写。发现新版本时，原草稿保留原基线；需要换基线时创建新草稿，不由旧草稿静默改写，也不把旧正文自动合并到最新版。工作台对这类草稿显示“基线已过期”，直到用户删除或另建草稿。

### 6.2 Review 快照

`ReviewSnapshot`：`draftId`、`markdown`、`authorBapId`、`epoch`、`author`、`baseTxid`、`baseMarkdown`、`savedRevision`、`reviewedAt`，以及打开检查得到的 `revisionCheck`（可为 `null`）。快照只存在内存，不写入草稿库，也不写入 Journal；发布时以快照正文、而非当前编辑器内容为签名输入。

任一条件变化即令快照失效：正文改动、草稿 `savedRevision` 变化、作者或 epoch 变化、草稿被替换或删除、版本线检查结论变为 `stale`/`parallel`/`incomplete`/`unavailable`。快照失效后 Review 页只保留“返回编辑”。

签名前检查不修改 Review 快照；检查结果只决定本次发布是否继续。检查通过后若正文、作者或 epoch 变化，仍按快照失效处理。

### 6.3 修订检查、冲突与无变化结果

`RevisionCheck`（内存，按 `draftId` 保存）：

| 字段 | 含义 |
| --- | --- |
| `draftId` | 对应草稿 |
| `baseTxid` | 被检查的前版 |
| `status` | `current`、`stale`、`parallel`、`incomplete`、`unavailable`、`failed` |
| `latestKnownTxid` | 关系结论给出的唯一叶子；并行或不可核实时为 `null` |
| `branches` | 关系为 `conflict` 时的叶子 TxID；其他情况为空 |
| `coverageIncomplete` | 历史覆盖不完整；只提示，不阻止 |
| `checkedAt` | 本次检查时间 |

检查结果随作者、epoch、基版本或草稿身份变化失效；正文变化不使版本线结论失效，但 `unchanged` 需在签名前重新判定。检查结果不写入 IndexedDB，不跨会话恢复。打开编辑页的结果只用于提示与禁用明显不可发布的入口；签名前必须重新检查，不能复用旧结果。

`RevisionConflict`：由本地检查的 `stale`/`parallel` 或后端 409 `REVISION_CONFLICT` 产生。至少包含 `code`、`baseTxid`、`latestKnownTxid`（未知为 `null`）、`branches`、`checkedAt`。前端不解析错误体中的非契约字段；需要最新版入口时重新读取 `versions`，读取失败则只给版本历史入口。

`RevisionUnchanged`：由本地 `markdown === baseMarkdown` 或后端 422 `REVISION_UNCHANGED` 产生。只更新提示，不改草稿、不改基线、不清除正文。

`RevisionCheckFailure`：由断网、请求异常、超时、502/503 等产生，映射为本地 `REVISION_CHECK_FAILED`；不产生操作记录，不调用钱包，草稿保持可编辑。

### 6.4 发布操作与 Journal

内容操作是 `Operation` 的 `content-post` / `content-revision` 变体，`schemaVersion = 2`，`content` 含 `draftId`、`savedRevision`、`markdown`、`contentDigest`、可选 `revision`、`reviewedAt`；另带 `readbackVerified` 与 `draftCleanup`（`pending` / `removed` / `retained`）。

内容路径不再产生 `simulated` 状态；同步响应不回填 `profile`、`profileDigest`、`broadcastMode`。`Operation` 中这些字段的彻底收敛与 Identity 单模式改造同轮处理，内容页面不得再依赖它们判断发布结果。

Journal 为 IndexedDB `ownword-wallet-receipts` v1，`operations` 按 `operationId`、`accounts` 按 `bapId`；`saveOperation` 在同一事务内写操作与账户入口，发现其他未终结操作时中止并返回 `OPERATION_CONFLICT`。写入失败不进入签名或广播。

`blocksNewOperation` 判定暂停新操作：待处理状态集合，或内容操作已 `published` 但未完成回读与草稿清理，或身份/头像子交易未完成。`simulated` 不再作为内容操作的完成状态；旧模拟记录按不可继续处理，保留供查看。

内容操作的意图状态与页面含义：

| 状态 | 页面含义 |
| --- | --- |
| `reviewed` / `awaiting-wallet` | 快照已冻结，等待钱包授权与准备 |
| `signed` | 已取得原交易，尚未广播 |
| `broadcasting` | 已登记提交，广播中 |
| `submitted` / `sync-pending` | 已接收，待同步或待回读 |
| `published` | 回读完成 |
| `failed` / `cancelled` / `abandoned` | 失败或取消，可基于保留草稿重新 Review；携带 `REVISION_CONFLICT`/`REVISION_UNCHANGED` 的 `failed` 可能已取得或广播原交易，重新发布前必须显示 TxID 并提示先核对，避免重复支付 |
| `preparation-unknown` / `broadcast-unknown` / `outcome-unknown` | 结果未知，只可查询，不新建交易 |

### 6.5 草稿保存状态

`dirty` → `saving` → `saved` / `error`，由 `DraftWorkspace` 维护；写入前比较内存代数，写入成功才更新 `savedRevision`；写入期间的新改动保持 `dirty`，不被旧回执覆盖。读取失败时保留内存副本并置 `readFailure`，重试成功后为不同正文分配新恢复草稿，磁盘原稿保留。

### 6.6 结果分类

| 类别 | 判定 | 用户可见 |
| --- | --- | --- |
| 完成 | 回执 accepted、同步成功、回读逐字段一致 | 已发布 + 确认待定；不声称已挖矿 |
| 取消 | `cancelled` / `abandoned`，且确认未提交 | 签名已取消，草稿保留 |
| 失败 | `failed` 且有明确 `errorCode` | 失败原因与重新 Review |
| 已接收待同步 | `submitted` / `sync-pending` | 已接收，正在同步；保留原文 |
| 未知 | `preparation-unknown` / `broadcast-unknown` / `outcome-unknown` | 需要核实；显示 TxID，不显示成功，不新建交易 |
| 修订冲突 | 本地 `REVISION_CONFLICT` 或同步 409 `REVISION_CONFLICT` | 显示“已有更新版本，请刷新后继续”；草稿保留；不自动合并；原交易可能已广播 |
| 内容无变化 | 本地判定或同步 422 `REVISION_UNCHANGED` | 显示“内容没有变化”；草稿保留；不显示成功 |
| 检查失败 | `REVISION_CHECK_FAILED` | 显示暂时无法确认最新版；未签名；草稿保留；可重试 |
| 不可用 | 本轮不产生 | 不显示 |

### 6.7 正文与历史派生状态

`ArticleResolution`（正文页内存）：

| 字段 | 含义 |
| --- | --- |
| `mode` | `latest`、`historical`、`parallel`、`unknown` |
| `requestedTxid` | URL 路径中的 TxID |
| `displayTxid` | 当前实际展示的 TxID |
| `latestTxid` | 唯一最新版；无唯一最新时为 `null` |
| `branches` | 并行叶子；无并行时为空 |
| `notice` | 展示给用户的提示类型，如最新版、历史版本、存在多个版本、无法确认最新 |

`VersionRow`（历史页派生）：

| 字段 | 含义 |
| --- | --- |
| `txid` | 版本 TxID |
| `revisionNo` | 版本号；未知为 `null` |
| `parallel` | 该版本是否属于并行叶子 |
| `syncedAt` | 服务端同步时间 `firstObservedAt`；未知为 `null` |
| `latest` | 是否为唯一最新版；并行或关系非 `valid` 时为 `false` |
| `selected` | 是否为当前正文展示的版本 |

## 7. 流程

### 7.1 创建与编辑

1. 工作台“新建”调用 `workspace.create()`，生成空草稿并立即落盘，随后进入 `/content/drafts/{id}`。首版没有前版，不发起远程修订线检查。
2. 打开修订草稿（`baseTxid` 非空）时，编辑器在草稿可用且作者、epoch 匹配后调用一次修订线检查（§5.2）。从 `/content/revisions/{txid}` 刚创建的草稿，创建前的同一检查结果可直接作为打开检查结果，不立即重复请求；重新进入编辑页或结果缺失时再检查。检查期间显示 `checking`；结果按 `current`、`stale`、`parallel`、`incomplete`、`unavailable`、`failed` 展示（§3.2）。
3. `current` 允许编辑与 Review；`stale` 显示“已有更新版本”横幅，保留草稿，给“打开最新版”“以最新版为基线新建修订草稿”“保留草稿”三个动作；`parallel` 显示“存在多个版本”，不提供 Review 与修订入口；`incomplete`/`unavailable` 说明关系或基版本无法核实，也不提供 Review。
4. `failed` 只提示“暂时无法确认最新版本，发布前会再次检查”并给重试，不阻止继续编辑；Review 可进入，但点击“签名并发布”时必须重新检查并可能被阻止。
5. 编辑输入经 `workspace.edit()` 更新内存，停止输入 800ms 后保存；保存失败置 `error` 并保留正文。
6. 导入只接受 `.md`，先校验大小与 fatal UTF-8 解码，再经过“替换/离开”确认；失败不触碰现稿。导出使用原文 UTF-8。
7. 页面内导航、后退与断开都经过同一离开守卫：保存并离开 / 放弃并离开 / 继续编辑；硬刷新与关闭用 `beforeunload`。
8. 草稿只按当前 `authorBapId` 展示；切换账户后旧草稿不显示，也不会改属主。基线已过期的修订草稿仍显示，并标注“基线已过期”。

### 7.2 修订线检查的两次触发

| 触发 | 目的 | 失败或异常时的行为 |
| --- | --- | --- |
| 打开编辑页 | 尽早发现旧基线、并行版本或关系不可核实 | `stale`/`parallel`/`incomplete`/`unavailable` 阻止 Review；`failed` 只提示，允许继续编辑 |
| 点击“签名并发布” | 在签名前确认仍是唯一最新版，并确认正文有变化 | 版本线非 `current` 或正文未变化都停止签名；保留草稿；不调用钱包 |
| 继续已签名交易（广播前） | 防止签名后、广播前出现新版本 | 重新检查；非 `current` 停止广播，保留原交易，提示冲突；不自动重签 |

编辑流程的两次检查是打开编辑页与点击“签名并发布”；Review 入口不新增第三次远程检查。第一次检查服务于编辑提示，第二次检查是签名前的权威检查；不能因为第一次通过就跳过第二次。继续已签名交易的广播前检查属于恢复路径的附加保护，复用同一判定，不计入编辑流程的两次检查。

首版发布没有前版，不做远程修订线检查；仍执行正文非空、大小限制、Review 快照、账户与身份校验。首版签名前的身份读取失败同样停止签名并保留草稿。

### 7.3 Review

1. 点击 Review 先做 `publicationIssue` 检查：非空正文、≤102400 字节、修订必须有改动。
2. 保存草稿；修订草稿使用打开编辑页得到的 `RevisionCheck`，不在 Review 入口新增远程检查。检查结论为 `stale`/`parallel`/`incomplete`/`unavailable` 时停留在编辑页并显示原因；`failed` 允许进入 Review，由签名前检查最终决定。
3. 保存后复核草稿未被改动、作者未变、epoch 未变，才把快照写入内存并跳转 Review。
4. Review 页展示作者头像与名称、完整 BAP ID、按 Markdown 渲染的正文、“身份签名”说明与公开影响；不足条件时发布按钮禁用。
5. Review 页如果显示覆盖不完整，只显示提示，不阻止发布；如果显示基线过期或并行，返回编辑处理。
6. 点击“签名并发布”后按钮进入 pending，先执行签名前检查（§7.4），通过后才进入钱包流程；不能重复触发。

### 7.4 签名前检查与发布

`publishContent` 在调用钱包前依次核对：

1. 快照 epoch、作者、正文与 Review 一致；
2. 正文非空、未超限；修订正文与 `baseMarkdown` 不完全相同；
3. 修订草稿执行修订线检查，结论必须是 `current`；覆盖不完整只记录提示；
4. 当前会话 BAP 与快照作者一致；身份解析非 `unknown`、签名有效且资料完整；钱包支持 `prepareWithoutBroadcast`。

任一条件不满足直接抛错，不降级为“无签名发布”。第 3 步的检查在 `runTransaction` 之前完成；检查失败不登记操作、不调用 `prepareTransaction`、不签名、不广播。

随后：

1. 计算 `contentDigest`，组合 `bapId`、当前地址、`kind = content` 的业务快照。
2. `runTransaction` 先登记 `reviewed`，再 `awaiting-wallet` 并记录 `preparationAttempt`，然后请求钱包准备；准备结果核对 TxID、账户与原交易输出后才标 `signed`。
3. 广播前登记 `submissionAttempt` 与 `broadcasting`；回执 accepted 转 `submitted`，rejected 转 `failed`，无回执转 `broadcast-unknown`。
4. `submitted` 后同步原交易；网络或 5xx 同步失败转 `sync-pending` 并保留原交易，不显示发布失败；409 `REVISION_CONFLICT` 与 422 `REVISION_UNCHANGED` 按下段置 `failed` 与对应 `errorCode`。
5. 同步成功后 `verifyContentReadback` 逐项比较 `txid`、`authorBapId`、`markdown`、`contentDigest`、修订根与前版、`proof.signatureStatus`；一致才 `readbackVerified`。
6. 回读通过再清理草稿（§7.11）。

同步返回 409 `REVISION_CONFLICT` 或 422 `REVISION_UNCHANGED` 时，停止发布成功展示，保留原交易与草稿，把操作置为 `failed` 并写入对应 `errorCode`；结果页优先显示修订冲突/内容无变化，不显示“已发布”。这两种结果可能发生在广播之后，界面不能声称未付费或未广播。

内容协议编码为 `OP_FALSE OP_RETURN + B(text/markdown, utf-8) + MAP(SET, app=ownword, type=post) + AIP`，修订时追加 `ownword.*` 三元组。该修订扩展已 legacy；本轮不扩展、不新增私有字段，公开协议迁移见 §12。

### 7.5 发现新版本

按发现时点分三种情况：

| 时点 | 表现 | 行为 |
| --- | --- | --- |
| 打开编辑页 | 检查结论 `stale` 或 `parallel` | 保留原草稿；显示“已有更新版本，请刷新后继续”或“存在多个版本”；给最新版/历史入口；不自动改写草稿 |
| 点击“签名并发布” | 检查结论 `stale` | 停止签名，不调用钱包；保留草稿；显示同一提示；可重新检查或基于最新版另建草稿 |
| 同步阶段 | 后端 409 `REVISION_CONFLICT` | 停止发布结果；保留原交易与草稿；显示冲突并给最新版/历史入口；不自动重签、不自动合并；原交易可能已广播 |

`stale` 时用户可执行的动作：

1. **打开最新版对照**：进入 `/read/{latestKnownTxid}`，正文页显示最新版；原草稿仍在工作台。
2. **以最新版为基线新建修订草稿**：读取最新版正文，创建 `baseTxid = latestKnownTxid`、`baseMarkdown = 最新版正文` 的新草稿；旧草稿保留，不合并、不覆盖、不自动搬运旧正文。用户手动把需要保留的修改重新应用到新草稿。读取最新版或本地写入失败时不创建草稿，保留原草稿并提示重试；同一最新版基线已有活动草稿时直接打开该草稿，不重复创建。
3. **保留草稿**：关闭提示，继续查看或编辑旧草稿；在旧基线上仍不能发布。

`parallel` 时不提供“以最新版为基线新建”动作，因为不存在唯一最新版；只提供版本历史与旧版本阅读。并行文章冻结修订，直到产品与协议给出解决流程（§12）。

### 7.6 内容没有变化

1. 修订草稿正文与 `baseMarkdown` 完全相同时，Review/签名前本地判定为 `unchanged`，提示“内容没有变化”，保留草稿，允许继续编辑；不调用钱包。
2. 后端同步返回 422 `REVISION_UNCHANGED` 时，按同一文案显示；保留草稿与原交易；不显示已发布。
3. 空白、超限、未改动分别使用既有校验文案；“内容没有变化”只表示修订正文与前版相同，不表示发布成功或草稿被删除。

### 7.7 历史并行与冻结

1. `revision.status === "conflict"` 时，文章存在多个并行叶子，没有唯一最新版；正文页显示最近同步的一版并提示“存在多个版本”（§7.8）。
2. 作者不能创建修订：阅读页不显示“创建修订”，`/content/revisions/{txid}` 直接显示冻结原因；即使构造入口，前端检查也会以 `parallel` 阻止。
3. 旧版本继续可读：每个版本保留自己的固定阅读入口；历史列表保留所有条目，不选胜者、不删除、不合并。
4. 历史列表对并行叶子显示“第 N 版（并行）”；两条或多条都保留，不按发布时间或 TxID 选主（§7.9）。
5. 后端发布时若发现前版已有后继，返回 409 `REVISION_CONFLICT`；前端按 §7.5 处理。前端不实现跨设备锁，极端并发见 §12。

### 7.8 正文页最新版与无唯一最新

正文页默认以文章为单位解析版本，始终展示唯一最新版，不以 URL 中的 TxID 直接作为展示版本；从版本历史进入的 `?version` 阅读态是唯一例外，用于阅读固定旧版本：

1. 读取路径 TxID 的单条内容，确认可展示（`data.markdown` 为字符串）；否则进入不存在/失败/验证失败状态。
2. 若 URL 带 `?version={versionTxid}`：读取该版本，校验它属于同一文章根（在 `versions` 条目中）；展示该固定版本，提供“查看最新版”；若该版本不是唯一最新版，标注“历史版本”；若文章存在并行版本，同时提示“存在多个版本”；不显示版本号。
3. 若 `revision.status === "valid"` 且 `latestKnownTxid` 非空：
   - 若 `latestKnownTxid === txid`，展示当前内容；
   - 若不同，读取并展示 `latestKnownTxid` 的内容；页头提示“此链接指向历史版本，正文已显示最新版”，并提供“阅读此历史版本”链接（`?version={txid}`）；
   - 不显示版本号。
4. 若 `revision.status === "conflict"`：读取 `versions`（含续页），在 `revision.branches` 的叶子中选择最近同步的版本作为展示版本；`branches` 为空时回退到全部条目。选择规则：优先 `firstObservedAt` 最大者；相同则 `revisionNo` 较大者；仍相同则按 `txid` 升序仅保证渲染稳定，不表示版本先后。页头提示“存在多个版本”，给版本历史入口；其他版本从历史进入；不提供修订入口。若分页未完成或全部时间缺失，展示当前可读版本并提示“无法确定最近同步版本”，不声称最新。
5. 若 `revision.status` 为 `incomplete`/`unverified`/`invalid`：展示当前可读版本，提示无法确认最新版；不提供修订入口；旧版本仍可读。
6. 读取最新版内容失败（5xx/超时）时显示加载失败与重试，不静默回退到旧版本冒充最新版；可提供“阅读此历史版本”入口。
7. 正文页的展示时间使用展示版本的 `firstObservedAt`（服务端同步时间）；`blockTime` 当前为 `null`，不作为时间来源。正文署名行、历史版本提示和版本切换控件都不显示 `revisionNo`；版本号只在版本历史列表出现。

`?version` 只接受 64 位小写 hex；不属于同一文章根的版本按不存在处理，不能借查询参数读取其他文章。

作者在正文页看到修订入口时，若 `coverageIncomplete` 为 `true`，入口旁注明“历史覆盖不完整，按当前已知最新版继续；发布时由服务端复核”。该提示不阻止进入修订流程；并行或关系不可核实时不显示修订入口。修订入口以 `displayTxid` 为基线；`?version` 历史版本阅读态不提供修订入口。

### 7.9 版本历史

1. 以 `GET /contents/{txid}/versions` 为列表来源，读取全部页并合并；按 `txid` 去重，保留服务端字段。
2. 排序：`revisionNo` 非空者按降序在前；`revisionNo` 相同按 `firstObservedAt` 降序；`revisionNo` 为空者排在已编号条目之后，再按 `firstObservedAt` 降序；仍相同按 `txid` 升序仅保证稳定。不得用发布时间、本地时间或交易 ID 覆盖 `revision` 结论。
3. 条目文案：版本号非空显示“第 N 版”；`revision.status === "conflict"` 且 `txid` 属于 `branches` 时显示“第 N 版（并行）”；版本号为空显示“版本号待核实”，同一情况下并行叶子显示“版本号待核实（并行）”。版本号只在历史列表显示。
4. 时间：每条显示该版本的 `firstObservedAt`（服务端同步时间）；为空显示“时间未知”。页头的“本次查询时间”使用 `meta.observedAt`，与版本时间分开标注。
5. 最新标记：只有 `revision.status === "valid"` 且 `latestKnownTxid === txid` 的条目显示“最新已知版本”；并行、`incomplete`、`unverified`、`invalid` 时不显示最新标记。
6. 选中标记：当前正文实际展示的 TxID 标记为“当前选择的版本”；从正文页进入历史时传入展示 TxID，不能只传 URL 原 TxID。
7. 并行：`branches` 中每个叶子都保留并标注“（并行）”；不再另设“阅读分支 1/2”按钮，也不提供选主、合并或删除动作。历史条目的阅读动作使用 `/read/{item.txid}?version={item.txid}`；最新版条目可不带参数。
8. 覆盖：`meta.coverage.historyComplete` 或 `recentWindowComplete` 为 `false` 时，显示“历史覆盖不完整，列表可能缺少版本”；不影响已返回条目的阅读。
9. 分页失败不清空已加载条目；显示重试，不把失败写成“没有更多版本”。

### 7.10 取消、失败与未知

| 情况 | 处理 |
| --- | --- |
| 钱包拒绝签名 | 转 `cancelled`，草稿与 Review 保留，可重新 Review |
| 签名后用户取消 | 不广播；已准备交易只能经钱包中止，确认中止后才 `abandoned` |
| 广播超时或回执丢失 | `broadcast-unknown`；只允许查询，不允许重新准备 |
| 同步 202 或网络失败 | `sync-pending`；按同一 txid 重试，不重签 |
| 同步 409 `REVISION_CONFLICT` | `failed` + `errorCode`；保留原交易与草稿；显示冲突；不显示已发布；不自动重签 |
| 同步 422 `REVISION_UNCHANGED` | `failed` + `errorCode`；保留原交易与草稿；显示“内容没有变化” |
| 修订线检查失败 | `REVISION_CHECK_FAILED`；未签名；草稿保留；可重试 |
| 查询仍无法确认 | 保持 `broadcast-unknown` 或 `preparation-unknown`；只可继续查询，不自动允许重新 Review |
| 账户已变化 | `ACCOUNT_CHANGED`，旧 Review 与继续入口失效 |
| 本地存储失败 | 阻止签名与广播，保留当前页与原文 |

`recover("query")` 只读恢复，使用 Journal、原交易与同一 txid 同步（§8.3），不再读取后端操作记录或交易证据路由。`recover("continue")` 只在 `signed` 且从未尝试提交、准备结果仍是同一原交易时允许广播；修订操作在广播前重新检查版本线，非 `current` 则停止。`recover("abandon")` 只在没有提交尝试、且钱包确认中止后结束操作。

### 7.11 草稿清理

回读通过后先把 `draftCleanup` 置 `pending`，再调用 `workspace.removePublished()`：仅当草稿仍有同一 `draftId`、正文与快照一致、`savedRevision` 未变且不脏时删除，否则保留为 `retained`。清理未完成前，新操作继续被互斥阻塞。

修订冲突、内容无变化、检查失败均不触发草稿清理；原草稿必须保留到用户明确删除或另建草稿。

## 8. 账户切换、断开与恢复

### 8.1 账户切换

`ContentApp` 以 `state.epoch` 作为 `ContentWorkspace` 的 key：epoch 变化使页面状态（对话框、错误、列表、修订检查）重挂载清空，`workspace.setContext()` 切换作者并重载该作者草稿。旧身份的未保存草稿仍在内存草稿表中但不展示，刷新后丢失。旧 Review 仍留在 workspace，但因 `authorBapId` 与 `epoch` 不匹配而不可用，发布前还会再次比对 epoch。异步回调在写回前比较捕获的 epoch，旧账户的迟到响应被丢弃。Journal 中的操作保留原 `bapId`，不改为新账户，也不作为新账户数据展示。

修订检查结果按 `draftId` 与 epoch 作用；账户切换后旧检查结果失效，不能用于新账户的发布判断。

### 8.2 断开

断开走离开守卫，确认后结束当前会话；内容页回到身份门禁并提示重新连接，公开阅读页仍可访问。草稿与 Journal 留在本机，重新连接同一 BAP 时继续可见。

### 8.3 恢复

恢复只使用本地 Journal、原交易、钱包准备记录和同一 txid 同步；不再调用 `/api/v1/identity-operations/{id}` 或 `/api/v1/transactions/{txid}`。

进入 `/content` 时：

- 请求 origin 级 Web Lock `ownword-content-writer`：取得写锁者先重载草稿与该作者最新操作，其他标签只读并提示关闭占用页；
- 浏览器不支持 Web Locks 或非安全上下文时保持只读，不用其他方式伪造互斥；
- 存在未终结操作时，工作台与 Review 都显示恢复入口，并禁止开始第二笔内容发布；
- 刷新结果页只从 Journal 恢复记录，不自动弹钱包；已 `published` 且回读完成的操作不再重复提交。

`recover("query")` 的顺序：

1. 校验当前会话 BAP、账户公钥与 Journal 操作一致；不一致返回 `ACCOUNT_CHANGED`。
2. Journal 已有 `broadcastReceipt.status = accepted` 且有 `rawTx`：按同一 txid 调用同步；200/201 后回读，202 保留待核实，409/422 按 §5.3 分类，网络或 5xx 失败保留 `sync-pending`，不重新准备。
3. 有 `rawTx` 与原 txid、但没有 accepted 回执：按同一 txid 调用同步（幂等）；201/200 后回读；202/409/422 按 §5.3 分类；网络失败保留原交易，不新建交易。
4. 没有 `rawTx`：调用钱包 `recoverPreparation`；返回已准备且 `broadcastState = accepted` 时按同一 txid 同步；返回未广播的 `prepared` 时为 `signed`，不自动广播；没有记录时保持 `preparation-unknown`。
5. 内容回读只在同步成功后进行；`GET /contents/{txid}` 的 404、202 或 422 不能证明交易未被网络接收，不能据此释放未知操作。
6. 已 `published` 且回读完成的操作只展示，不重复同步或广播。

`recover("continue")` 只在 `signed` 且没有提交尝试时允许；先核对钱包原交易与 Journal 一致，修订操作再执行一次修订线检查，结论为 `current` 才广播同一原交易。检查失败、过期或并行时停止广播，保留原交易与草稿，提示冲突或检查失败；不自动重签。

`recover("abandon")` 只在没有提交尝试、且钱包确认中止后结束；已提交或已有 accepted 回执的操作不能放弃，只能查询。

## 9. 验收映射

核心认知 §11 第 7/8/9 项与本轮实现检查的对应关系（目标行为，不是当前通过记录）：

| 验收项 | 实现检查 |
| --- | --- |
| 7 Wallet 拒绝发布 → Cancelled，Draft 不变 | 钱包拒绝转 `cancelled`；草稿保留同一 `id` 与正文；不产生新交易，可重新 Review |
| 8 已广播并被网络接收、未挖矿 → Published + Confirmation pending | 回执 accepted、同步 200/201、回读一致才显示已发布；确认状态独立显示，`confirmations` 为空时显示待确认；不声称已挖矿 |
| 9 已发布内容修改 → 新 Revision 与新 Transaction，旧版本可访问 | 只有在唯一最新版上创建修订；新交易产生新版本；旧版本通过历史条目的 `?version={txid}` 固定入口阅读，原始 `/read/{oldTxid}` 默认展示最新版并提示旧链接；历史保留各版本 |

[Content BDD 场景](../../contracts/acceptance/content.feature)仍为 needs-review、设计级断言，不是可执行测试。本轮映射如下，不声称任何场景已通过：

| 场景标签 | 场景 | 本轮对应 |
| --- | --- | --- |
| `@ACC-07` | 钱包拒绝保留草稿并取消发布 | §6.6、§7.10；草稿不变、无 TxID |
| `@ACC-08` | 网络接收但未挖矿显示 Published + pending | §7.4、§9 第 8 项；以同步与回读为准 |
| `@ACC-09` | 修改已发布内容产生新版本，旧版本可读 | §7.2、§7.7、§7.9；新修订按已登记的 legacy 例外发布 |
| `@REL-04` | 缺失前版不能成为唯一最新版 | §5.1、§5.2；关系 `incomplete` 不提供修订 |
| `@REL-04` | 竞争后继保留为分支 | §7.7、§7.9；并行冻结、两条都保留、标注“（并行）” |
| `@REL-03` | 未归属内容不作为身份作品 | §5.1、§5.3；202 不显示为作者作品 |
| `@REL-04` | legacy 私有字段作为已登记兼容例外，继续授权新修订 | §1.4、§12；不新增、不扩展，迁移关闭后失效 |

本轮检查项（设计检查，不是 BDD 场景编号）：

| 编号 | 检查 | 期望 |
| --- | --- | --- |
| REV-01 | 打开修订草稿的版本线检查 | `current` 正常；`stale`/`parallel`/`incomplete`/`unavailable` 阻止 Review；`failed` 只提示 |
| REV-02 | 签名前检查通过 | 只在唯一最新版上允许签名；覆盖不完整仅提示 |
| REV-03 | 检查失败 | 断网/502/503/超时不调用 `prepareTransaction`、`signHash`、`broadcastTransaction`；草稿保留 |
| REV-04 | 旧版发布被拒绝 | 409 `REVISION_CONFLICT` 显示“已有更新版本，请刷新后继续”；草稿原文与基线不变；不自动合并 |
| REV-05 | 内容未变化 | 本地判定或 422 `REVISION_UNCHANGED` 显示“内容没有变化”；草稿保留；不显示成功 |
| REV-06 | 历史并行 | 多个叶子都保留并显示“第 N 版（并行）”；修订冻结；旧版本可读 |
| REV-07 | 覆盖不完整 | 按当前已知最新版允许修订并显示提示；后端发现后继时 409 兜底 |
| REV-08 | 正文页最新版 | 不显示版本号；旧链接提示已显示最新版；历史版本从 `?version` 进入并标注 |
| REV-09 | 无唯一最新 | 正文页显示最近同步的一版并提示“存在多个版本”；其他版本从历史进入 |
| REV-10 | 版本历史 | 版本号只在历史；按版本号倒序、同版本号按服务端同步时间倒序；并行标记保留两条 |
| REV-11 | 契约对齐 | 同步只发三字段；不再调用旧恢复路由；写作门禁不再要求 `kind = published` |
| REV-12 | 写作门禁与签名前身份校验 | `resolution.kind` 缺失或非 `unknown` 且资料完整即可进入；`unknown` 才表示未查到；两处判定一致 |

`content.feature` 目前没有 409/422、签名前检查失败、覆盖不完整放行的独立场景；本轮用 REV 检查项记录，待验收文档补场景后再建立一一映射。场景与检查项的记录要求：没有真实 API 地址时，`tests/content-api.test.mts` 与 `tests/content-publish.test.mts` 会跳过；跳过必须记为“未执行”，不能写成通过。主网发布、确认数、真实链上 proof 不在本轮验收范围。

## 10. 与现有实现的差距

### 10.1 本轮必须修复：P0-01 旧契约与同轮行为

以下差异已在 `6f9bcca` 代码、当前后端与[评审报告 P0-01](../../domain/content/评审报告-Content-v0.1.0-20261203-1328.md)核实。修复前，live 发布会在请求校验阶段失败，恢复路径不可用，内容写作在真实后端不可用；不能把当前行为当作本轮结果。

| 项 | 基线行为 | 本轮目标 |
| --- | --- | --- |
| 同步请求 | `syncOperation` 发送 `{operationId, bapId, txid, rawTx}` | 只发 `{bapId, txid, rawTx}`；`Idempotency-Key` 等于 `txid` |
| 同步响应 | 校验 `broadcastMode`、`profile`、`profileDigest` 并回填 | 只读取 `bapId`、`txid`、`status`；发布结果以内容回读为准 |
| 恢复路由 | 内容恢复调用 `/api/v1/identity-operations/{id}` 与 `/api/v1/transactions/{txid}` | 删除调用；改用 Journal、原交易、钱包准备记录与同一 txid 同步（§8.3） |
| 代理白名单 | 放行 `identity-operations`、`operations/{uuid}` 与 `transactions/{txid}` | 删除旧路径；旧路径 404；保留 `identities`、`transactions/sync`、`assets`、`contents`；Identity 调用方同轮切换，避免代理删除后残留 404 |
| 写作门禁与发布前身份校验 | 工作台要求 `resolution.kind = published`，模拟模式才接受 `stored`；`publishContent` 只接受 `stored`/`published` | 两处统一：`kind` 缺失或非 `unknown` 且资料完整、签名有效即可；只有 `unknown` 表示未查到 |
| 运行模式 | `live` / `simulated` 双分支与 `broadcast-mock` scope | 内容路径单一 `mainnet`；移除模拟分支与相关文案；旧模拟 Journal 不作为可继续操作 |
| 测试断言 | `tests/content*.test.mts` 断言四字段同步、`/operations/{id}`、`broadcast-mock`、`identityTxids` 等旧形状 | 随三字段、单一模式、新错误码与 Journal 恢复修正；真实 API 用例必须显式提供地址 |

### 10.2 本轮要新增但尚未实现的修订行为

| 项 | 基线行为 | 本轮目标 |
| --- | --- | --- |
| 打开编辑检查 | 没有打开检查；Review 入口和发布编排内各读取一次基线 | 修订草稿打开时检查一次版本线，显示 `stale`/`parallel`/`failed` 状态；Review 入口复用该结果 |
| 签名前检查 | 发布编排内读取基线，没有面向用户的签名前检查状态 | 点击“签名并发布”后、任何钱包调用前重新检查并展示结果；失败停止签名 |
| 冲突结果 | 只有 `REVISION_CHANGED` 等旧文案；没有 409 `REVISION_CONFLICT` 映射 | 409 与本地 `stale` 统一映射；显示“已有更新版本，请刷新后继续”；保留草稿 |
| 无变化结果 | 已有 `REVISION_UNCHANGED` 文案，但显示“暂无修改”，且未区分检查时点与结果页 | 本地与 422 `REVISION_UNCHANGED` 统一显示“内容没有变化”；不显示成功 |
| 并行冻结 | 历史页对 `conflict` 只给分支按钮；阅读页修订按钮条件不完整 | 并行文章冻结修订；历史两条都保留并标注“（并行）”；不选胜者 |
| 覆盖门禁 | `revisionProblem` 要求 `historyComplete && recentWindowComplete`，后端固定 `incomplete` 时无法修订 | 覆盖不完整只提示；关系为 `valid` 且 `latestKnownTxid === txid` 时放行；后端兜底 |
| 正文页 | 显示 `revisionNo`；读取固定 TxID；冲突时不选择最近同步版 | 正文页显示最新版、不显示版本号；无唯一最新显示最近同步版并提示“存在多个版本” |
| 历史排序与时间 | 只按 `revisionNo` 降序；时间用 `firstObservedAt` 但缺少同号排序与并行标记 | 版本号降序，同号按服务端同步时间降序；并行标记；旧版本保留 |
| 旧链接 | `/read/{oldTxid}` 直接展示旧版本，不提示最新版 | 默认解析并展示最新版；提示旧链接，提供 `?version` 历史阅读态 |

### 10.3 保留缺口（未纳入本轮）

| 项 | 现状 | 处理 |
| --- | --- | --- |
| 公开媒体 | 阅读端把图片、HTML、脚注还原为源码文本 | 待[Content §12 第 6 项](../../domain/content/核心认知-Content.md#12-待确认)关闭后接入 |
| 真实链上 proof 与 `blockTime` | 无链服务时单条读取依赖上游证据；`blockTime` 恒为 `null`；`/api/v1/transactions/{txid}` 链接当前 404 | 阅读页只显示待确认/未知；外链与真实确认证据另立任务 |
| 单条 422 错误码 | 后端 422 返回 `{data, meta}`，页面读 `response.error?.code` 拿不到 `CONTENT_UNSUPPORTED`/`SIGNATURE_INVALID` | 按 `proof`/`status` 分支表达验证失败；不把 422 写成不存在 |
| Revision 公开协议迁移 | 编码/解码仍依赖 `ownword.*`；新修订按已登记 legacy 例外继续发布 | 不扩展、不新增私有字段；协议合规与第三方互通验收待迁移（§12） |
| 跨浏览器草稿恢复 | 只在 Chromium 验证；跨浏览器行为未验证 | 明确支持范围，不把单浏览器结果外推 |
| 旧模拟 Journal | 本机可能残留 `broadcastMode = simulated` 的操作 | 不作为可继续操作；保留查看，不重新广播 |
| 极端并发 | 两个设备几乎同时发布时，检查不是原子操作；同步 409 时交易可能已广播 | 作为已知边界；不做跨设备锁，不声称可完全避免（§12） |

## 11. 实施顺序与验证

### 11.1 实施顺序

1. 契约与类型：`Resolution`/内容 DTO、同步三字段、同步响应三字段、代理白名单、写作门禁。
2. 修订线检查：`lib/content/api.ts` 的检查函数与结论类型；`workspace` 保存检查结果与失效。
3. 打开编辑检查：编辑器入口、`stale`/`parallel`/`failed` 状态与最新版入口。
4. 签名前检查：Review 按钮、发布编排、检查失败停止钱包；继续广播前复用检查。
5. 结果处理：409 `REVISION_CONFLICT`、422 `REVISION_UNCHANGED`、`REVISION_CHECK_FAILED` 的映射与页面状态。
6. 正文页与历史：最新版解析、`?version` 历史阅读态、无唯一最新、版本号/时间/并行标记。
7. 恢复：删除旧路由依赖，改为 Journal + 原交易 + 同一 txid 同步。
8. 测试与联调：更新 `tests/content*.test.mts`，补检查失败/冲突/无变化/并行/历史排序用例，执行 §11.3 与 §11.4。

### 11.2 前端变更清单

| 文件/模块 | 变更 | 验证重点 |
| --- | --- | --- |
| `lib/domain/types.ts` | `Resolution.scope` 收敛为 `mainnet`；`kind` 缺失按已存处理；内容操作不再依赖模拟状态 | 门禁对 `published`/`stored`/`incomplete`/缺失 `kind` 的判定 |
| `lib/domain/publish.ts` | `syncOperation` 请求三字段；响应只校验 `bapId`/`txid`/`status`；删除 `profileDigest` 回填；共享恢复中的旧路由一并删除，Identity 调用方同轮切换 | 请求体逐键断言；响应字段缺失不导致误判 |
| `lib/domain/journal.ts` | 内容操作不再写 `simulated`；`blocksNewOperation` 与 `draftCleanup` 按当前状态收敛 | 旧模拟记录不可继续；`published` 未回读仍阻塞 |
| `lib/content/api.ts` | 更新 `ContentCoverage`/`ContentVersion`/`ContentResponse`；新增 `RevisionCheck` 与 `checkRevisionLine`；改写 `revisionProblem` 的关系与覆盖判定；检查函数分类 404/202/422/5xx | 关系 `valid`/`conflict`/`incomplete`；覆盖不阻止；网络失败分类 |
| `lib/content/publish.ts` | 用 `checkRevisionLine` 替换 `revisionReference`；发布前身份校验与写作门禁同口径；`publishContent` 在任何钱包调用前执行签名前检查；`recoverContent` 删除旧路由；`continueContent` 广播前复查；`verifyContentReadback` 只按 mainnet 与三字段回读 | 检查失败零钱包调用；409/422 结果分类；继续广播前过期停止 |
| `lib/content/workspace.ts` | 保存 `RevisionCheck`；作者/epoch/基版本/草稿身份变化时失效；不自动改写草稿基线 | 打开检查结果不复用于签名；正文变化不改变版本线结论；旧结果不跨账户 |
| `lib/content/drafts.ts` | 保持 `Draft` schema；`baseTxid`/`baseMarkdown` 生命周期内不被静默改写；`revisionKey` 与恢复副本规则不变 | 旧草稿保留；新基线通过新草稿实现 |
| `app/content-state.tsx` | 写作门禁改为 `kind` 缺失或非 `unknown` + 资料完整 + 签名有效；移除模拟分支；接入检查、发布、恢复结果 | `stored`/`incomplete`/缺失 `kind` 可进入；`unknown` 阻止；单模式 |
| `app/content-app.tsx` | 修订草稿打开检查、`stale`/`parallel`/`failed` 横幅、最新版入口、基于最新版新建草稿、Review 禁用/ pending、草稿“基线已过期”标记；Review 入口复用打开检查结果，不再调用 `revisionReference` | 打开检查一次；签名前再检查；草稿不被改写；无自动合并 |
| `app/content-publication.tsx` | 映射 409/422/检查失败；移除 `simulated` phase；冲突/无变化优先于通用失败 | 文案精确；不显示已发布；保留原交易 |
| `app/content-revision.tsx` | 创建前检查唯一最新版；并行/过期/不可核实冻结；覆盖不完整仅提示；检查结果交给新建草稿作为打开检查结果 | 不再对旧版或并行版创建草稿；不立即重复请求 |
| `app/content-reader.tsx` | 解析最新版；`?version` 历史阅读态；并行选择最近同步版；正文不显示版本号；时间用 `firstObservedAt` | 旧链接显示最新版；历史版本可读；冲突不选胜者 |
| `app/content-history.tsx` | 版本号只在历史；文案改为“第 N 版”；排序按版本号+同步时间；并行标记；移除分支替代按钮；保留分页条目；旧版本阅读链接带 `?version` | 同版本号两条都保留；时间与排序正确；旧版本固定可读 |
| `app/read/[txid]/page.tsx` | 解析并传递 `version` 查询参数（校验 64 位 hex） | `?version` 只读同根版本；非法值按不存在 |
| `app/content/[[...screen]]/page.tsx` | 路由白名单保持；不新增旧恢复路由 | 未知子路由 `notFound()` |
| `app/api/[...path]/route.ts` | 删除 `identity-operations`、`operations/{uuid}` 与 `transactions/{txid}` 白名单 | 旧路径 404；三条内容 GET 与 sync 正常 |
| `app/content-ui.tsx` / `lib/content/copy.ts` | 移除模拟提示；新增 409/422/检查失败/并行/无唯一最新/历史版本文案 | 中英文一致；文案不把未知写成成功 |
| `tests/content.test.mts` | 补草稿保留、检查结果失效、未变化判定的纯函数用例 | 不依赖真实 API |
| `tests/content-api.test.mts` | 同步三字段、无旧 `/operations` 读取；补 409/422/并行/覆盖不完整断言 | 真实 API 地址存在才执行；跳过不算通过 |
| `tests/content-publish.test.mts` | 改用 live 测试钱包；补检查失败零钱包调用、过期停止、继续广播前复查、409/422 分类 | 断言不调用钱包；保留原交易 |

### 11.3 验证命令

在 `frontend/ownword-web` 执行：

```bash
npm run typecheck
npm run lint
npm run build
npm test
```

`npm test` 在没有 `OWNWORD_API_TEST_URL` 时会跳过真实 API 用例并可能以 0 退出；必须逐条记录 skipped，不能把跳过当作通过。

有可用后端时，显式提供地址并运行内容用例：

```bash
OWNWORD_API_TEST_URL=http://127.0.0.1:8080 \
  node --import tsx --test --test-isolation=none \
  tests/content-api.test.mts tests/content-publish.test.mts
```

地址按实际环境替换。缺地址时，真实 API 联调记为“未执行”，不能记为“通过”。发布门禁要求：typecheck、lint、build 通过；单元测试 0 失败；真实 API 用例 0 失败且 0 跳过；任何跳过都要在交付报告中列出原因。

### 11.4 与后端联调的检查点

| 检查点 | 操作 | 期望 |
| --- | --- | --- |
| 同步请求形状 | 发布首版/修订，抓取请求体 | 只有 `bapId`、`txid`、`rawTx`；`Idempotency-Key` 等于 `txid` |
| 同步幂等 | 同一 txid 重放 | 首次 201，重放 200；不产生重复内容 |
| 未归属 | 未归属作者的内容同步 | 202；不显示已发布；保留原交易 |
| 归属冲突 | 同一 txid 换 BAP ID | 409 `OPERATION_CONFLICT`；保留本地证据 |
| 过期修订 | 设备 A 基于根发布 v2；设备 B 基于根签名前检查 | B 读到 `latestKnownTxid = v2`，停止签名；若强制同步旧交易，返回 409 `REVISION_CONFLICT` |
| 内容无变化 | 修订正文与前版相同 | 本地阻止签名；后端同步返回 422 `REVISION_UNCHANGED` 时显示“内容没有变化” |
| 并行历史 | 用测试数据构造同一前版两个后继 | `versions.revision.status = conflict`、`latestKnownTxid = null`；历史两条“（并行）”；无修订入口 |
| 覆盖不完整 | 读取 `coverage.historyComplete = false` | 允许基于当前已知最新版修订；界面提示；后端发现后继时 409 |
| 最新版正文 | 打开历史 TxID 的 `/read/{txid}` | 显示最新版并不显示版本号；提示旧链接；`?version=` 显示历史版本 |
| 历史排序 | 版本号相同、同步时间不同的条目 | 版本号降序；同号按 `firstObservedAt` 降序；时间用服务端同步时间 |
| 旧恢复路由 | 检查代理与代码调用 | 旧路径 404；代码不再请求 `/identity-operations/{id}` 或 `/transactions/{txid}` |
| 写作门禁 | `resolution.kind` 为 `stored`/`incomplete`/缺失/`unknown` | 前三种且资料完整可进入；`unknown` 显示身份门禁 |

### 11.5 浏览器检查

- 桌面与 390px 视口；中英文；浅色与深色。
- 编辑页：打开检查 `checking`、`stale`、`parallel`、`failed` 四种状态；Review 禁用与 pending。
- Review：签名前检查失败时停留原页，草稿可见，按钮可重试；无钱包弹窗。
- 正文页：旧链接显示最新版、历史版本提示、无唯一最新“存在多个版本”、正文无版本号。
- 历史：版本号、并行标记、时间、排序、分页失败保留已加载条目。
- 无障碍：状态不只靠颜色；错误 `role="alert"`；按钮 pending 不重复触发。

## 12. 未决事项

| 事项 | 状态 | 处理 |
| --- | --- | --- |
| 极端并发 | 未解决。两个设备几乎同时发布时，签名前检查不是原子操作；检查通过后另一设备仍可能先发布。后端 409 `REVISION_CONFLICT` 是兜底，但此时交易可能已广播。 | 前端不做跨设备锁，不声称可完全避免；保留 Journal、原交易与冲突提示，不自动重签、不自动合并；作为已知边界，不阻塞本轮单线与检查。 |
| 历史冲突解决流程 | 未解决。当前只冻结并行文章并保留各版本可读，没有合并、选主或删除分支的界面与规则。 | 由 Content 与 Contracts 给出产品与协议方案后再设计；本轮不提供解决动作，不阻塞单线实现。 |
| Revision 公开协议迁移 | 未关闭，见 Content §12。目标协议、字段映射、第三方解析与测试向量未定。 | 本轮不改协议字段、不新增私有字段；三个 legacy 字段按已登记例外继续使用。迁移关闭前不能声称协议合规或第三方互通；不阻塞本轮实现与联调。 |
| 409 `REVISION_CONFLICT` 响应细节 | 未定。响应是否携带最新版 TxID 或分支列表尚未约定。 | 前端只依赖 `error.code`；需要最新版入口时重新读取 `versions`；读取失败只给版本历史入口，不解析非契约字段。不阻塞本轮。 |

## 13. 依据

- [核心认知 · Content](../../domain/content/核心认知-Content.md)
- [共有核心认知](../../domain/核心认知-共有.md)
- [Content BDD 场景](../../contracts/acceptance/content.feature)
- [Frontend Identity v0.1.0 实现设计](../identity/实现设计-Identity-v0.1.0-20261202-165946.md)
- v0.2.0 内容设计与集成核心认知：已过时清理，历史追溯 Git commit
- [后端 Content 代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)
- [Content 读取与投影实现设计](../../domain/content/实现设计-Content-读取与投影-v0.1.0-20261203-1315.md)
- [Content 重构计划](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md)
- [评审报告 P0-01](../../domain/content/评审报告-Content-v0.1.0-20261203-1328.md)
- [v0.1.0 版本清单](../../versions/v0.1.0.yaml)
- 前端代码 `ownword-web` `feature/ownword-v0.2.0` @ `6f9bcca`：`app/content*`、`lib/content/*`、`lib/domain/{publish,journal,types}.ts`、`app/api/[...path]/route.ts`、`tests/content*.test.mts`
