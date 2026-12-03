# Frontend Content v0.1.0 实现设计（工作台 / 发布 / 阅读 / 修订）

> 状态：needs-review。Content 不属于 v0.1.0 Identity-only 产品交付范围；本文不声称内容功能已通过产品验收。
>
> 本文只描述当前前端代码可核实的实现方式与缺口。产品事实（Content/ContentRevision 字段、关系、产品状态、协议边界）以[核心认知 · Content](../../domain/content/核心认知-Content.md)与[共有核心认知](../../domain/核心认知-共有.md)为准，本文不重定义，也不复制字段表。
>
> 基线：`ownword-web` 分支 `feature/ownword-v0.2.0`，提交 `6f9bcca`（本地 checkout `/home/haodev/ownword/frontend/ownword-web`）。`feature/identity-v0.1.0-parity` 的 `lib/content` 未改动，`app/content-*` 有文案与结构改动，但写作门禁与 `syncOperation` 四字段发送一致（`git show` 已核对）；本文以 `6f9bcca` 为准，分支差异见 §10。

## 1. 目标与范围

### 1.1 本期描述对象

当前代码已存在的内容前端闭环，按可核实顺序：

```text
连接身份并满足写作资格
  → 内容工作台（草稿 / 已发布）
  → 新建或继续草稿 → 编辑（可视化、源码、分栏、预览）
  → Review（冻结正文与作者）
  → Wallet 签名与准备 → 广播 → 同步 → 回读
  → 发布结果（含取消、失败、未知、待同步）
  → 固定版本阅读 / 版本历史
  → 原文作者创建修订 → 新版本发布
```

本文用于：记录这些行为落在哪些路由、模块和端口；哪些行为已被单元测试覆盖；哪些行为与当前后端契约、核心认知约束不一致。

### 1.2 非目标

| 项 | 处理 | 依据 |
| --- | --- | --- |
| 媒体发布（图片、视频、音频） | 不提供编辑器入口；阅读端把媒体节点还原为源码文本 | [核心认知 · Content §10.3](../../domain/content/核心认知-Content.md#103-content) |
| 公开主页、Reply、Repost、Follow | 不进入内容工作区 | 共有核心认知 §6.5、§5.1 |
| 服务端草稿、云同步、跨设备续写 | 只有浏览器 IndexedDB，草稿按 BAP ID 隔离 | 本文 §6.1 |
| 内容搜索、标签、导入导出以外的资产管理 | 不提供 | — |
| `ownword.*` Revision MAP 字段扩展 | 明确 legacy，不扩展 | 共有核心认知 §5.5、Content §7.5、§12 |
| 主网发布验收、确认数验收 | 不声称 | 共有核心认知 §10.8 |
| 公开媒体读取 | 未实现，依赖待确认项 | Content §12 第 6 项 |

### 1.3 延期的依赖

| 依赖 | 现状 | 对本文的影响 |
| --- | --- | --- |
| Revision 公开协议迁移 | `ownword.revision`、`ownword.rootTxid`、`ownword.previousTxid` 已标记 legacy；目标协议未定 | 修订可读可编辑，但不得据 legacy 字段设计新发布链路；新增修订发布以 §10 为缺口 |
| 内容查询覆盖 `historyComplete` | 后端当前固定返回 `incomplete` | `revisionProblem` 的覆盖门禁当前不通过，修订入口与基线读取被阻塞 |
| 交易 proof（只读）与 `blockTime` | 后端 `blockTime` 恒为 `null`；无本地链服务时单条读取依赖上游证据 | 阅读页确认状态只能显示“待确认/未知” |
| 通用操作读接口 | 前端仍调用 `/api/v1/identity-operations/{id}`；后端只剩内容与身份读路由 | 恢复路径的只读核验不可用（§10） |

## 2. 事实来源与冲突处理

### 2.1 依据

| 来源 | 本文使用部分 |
| --- | --- |
| [核心认知 · Content](../../domain/content/核心认知-Content.md) | 发布、修订、legacy 边界、§11 第 7/8/9 项、§12 |
| [共有核心认知](../../domain/核心认知-共有.md) | §4 不变量、§5.5 协议互通、§6.3 高影响操作流、§10.1、§10.5 |
| [Frontend Identity v0.1.0 实现设计](../identity/实现设计-Identity-v0.1.0-20261202-165946.md) | 章节粒度、会话 epoch、Journal、结果分类、恢复约束的写法 |
| [v0.2.0 真实集成设计](设计文档v0.2.0-内容真实集成-20261014-215514.md) | 历史页面、草稿、恢复与验证依据；`ownword.*` 与 `broadcast-mock` 部分已失效 |
| [v0.2.0 集成核心认知](集成核心认知v0.2.0-20261014-215514.md) | 历史实现边界（含 legacy 提示） |
| [后端 Content 代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md) | 现状分层、查询模型、不变项 |
| [Content 重构计划 §6](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md) | 三条内容 GET 的状态码、字段顺序、写侧结果、游标 |
| 前端代码 `6f9bcca` | 路由白名单、页面分流、端口、IndexedDB、协议编码、错误映射 |
| 前端测试 `tests/content*.test.mts` | 已覆盖的本地行为与真实 API 断言 |

### 2.2 冲突处置

v0.2.0 设计与当前代码/契约冲突时按本表执行；旧条款不写成当前事实：

| 旧条款 | 现行口径 |
| --- | --- |
| `broadcast-mock` / `simulated` 运行模式 | 后端只有 `mainnet`；前端代码仍保留 `state.mode` 双分支，属待收敛差异（§10） |
| 同步请求四字段（含 `operationId`） | 后端只接受 `bapId`、`txid`、`rawTx`，`Idempotency-Key` 等于 `txid` |
| 同步响应含 `broadcastMode`、`profile` | 后端响应 `data` 只有 `bapId`、`txid`、`status` |
| 恢复时调 `/api/v1/identity-operations/{id}` 或 `/api/v1/transactions/{txid}` | 两个读路由在当前后端不存在；恢复应以本地 Journal 与原交易为准 |
| 修订关系用 `ownword.*` MAP 字段声明 | legacy，不得扩展；新修订发布待公开协议迁移 |
| 阅读端加载 `allowMedia` | 固定 text-only，不加载正文媒体 |

## 3. 路由与页面状态

### 3.1 路由

| 路由 | 页面 | 进入条件 |
| --- | --- | --- |
| `/content` | 内容工作台（草稿 / 已发布 Tabs） | 已连接、资料完整、签名有效、`kind = published`（模拟模式允许 `stored` + `broadcast-mock`）、写作器就绪 |
| `/content/drafts/{uuid}` | 编辑 | 同上，且草稿属于当前 BAP ID |
| `/content/drafts/{uuid}/review` | 发布确认 | 同上，且内存 Review 快照与草稿、作者、epoch 一致 |
| `/content/operations/{uuid}` | 发布进度与结果 | 操作属于当前 BAP 且为内容操作；否则从 Journal 读历史记录 |
| `/content/revisions/{txid}` | 创建修订草稿 | 同工作台条件，且基线读取通过 |
| `/read/{txid}` | 固定版本阅读 | 任意访客，无需钱包 |
| `/read/{txid}/history` | 版本历史 | 任意访客，无需钱包 |

路由白名单在 `app/content/[[...screen]]/page.tsx`：仅接受 `revisions/{64 位 hex}`、`operations/{36 位 uuid 形式}`、`drafts/{uuid}` 与 `drafts/{uuid}/review`，其余 `notFound()`。`/read` 两页各自校验 64 位小写 hex。

工作区页面分流顺序固定在 `app/content-app.tsx`：`operations` → 身份门禁 → 写作器门禁 → `revisions` → 编辑 → Review → 工作台。门禁先于内容页，因此未满足写作资格时，任何内容子路由都显示同一身份提示。

### 3.2 页面状态

| 页面 | 状态 | 触发与表现 |
| --- | --- | --- |
| 身份门禁 | 未连接 / 已连接但不可写 / 身份读取错误 | 未连接给 Connect Wallet；已连接但资料不完整或未发布给“去身份页”；读取错误追加 `role="alert"` |
| 写作器门禁 | `checking`、`busy`、`unavailable`、`storage-error` | 分别显示“正在确认写入页面”“其他标签占用”“当前只读”“发布记录无法读取”，均可重试 |
| 工作台 | 加载 / 就绪 / 失败 / 空 | 已发布 Tab 三态分离；失败给重试，不用空列表冒充无内容 |
| 工作台提示 | 有待处理操作 / 草稿读取失败 / 恢复副本 | 待处理操作给“打开未完成操作”，与发布按钮互斥 |
| 编辑 | `visual`、`edit`、`split`、`preview` | 窄屏取消 `split`；可视化不可用时给“打开源码” |
| 编辑预览 | 只读渲染当前原文 | 与 Review、阅读共用同一解析入口；预览不写回正文 |
| 编辑反馈 | `dirty`、`saving`、`saved`、`error` | 保存失败停留原页并提供重试，正文保留 |
| Review | 有效 / 过期 | 过期只给“返回编辑”，不显示“签名并发布” |
| 发布结果 | `signing`、`broadcasting`、`syncing`、`prepared`、`published`、`simulated`、`failed`、`cancelled`、`unknown` | 由操作状态推导；`prepared` 展开冻结原文并给“继续此交易” |
| 阅读 | 加载 / 失败 / 不存在 / 验证失败 / 已加载 | 上游证据缺失时显示失败与重试；不用失败冒充不存在（“不支持 MIME”分支当前不生效，§7.4） |
| 历史 | 加载 / 失败 / 不存在 / 已加载 | 修订结论非 `valid` 或覆盖不足时显式提示，分支给逐条入口 |

## 4. 端口与模块

### 4.1 端口

| 端口 | 实现位置 | 职责 | 失败语义 |
| --- | --- | --- | --- |
| `ContentReadPort` | `lib/content/api.ts` | 单条内容、作者列表、修订版本 | 单条：仅 5xx 抛错，其余作为结果返回；列表与版本：非 2xx 全部抛错 |
| `DraftStorePort` | `lib/content/drafts.ts` | IndexedDB 草稿读写、代数校验、恢复副本 | 事务未完成不算保存；冲突返回 `DRAFT_CONFLICT` |
| `DraftWorkspace` | `lib/content/workspace.ts` | 内存草稿表、保存状态、Review 快照、修订草稿复用 | 只读时拒绝写入；保存失败置 `error` |
| `ContentPublicationPort` | `lib/content/publish.ts` | 发布编排、回读核对、查询/继续/放弃 | 拒绝、取消、未知分开；未知不重建交易 |
| `ContentProtocolPort` | `lib/content/protocol.ts` | Post 脚本编码与解码、AIP 校验 | 载荷、编码、大小、修订引用非法时明确报错 |
| `WalletExecutionPort` | `lib/domain/publish.ts`、`lib/wallet/*` | 签名、准备、广播、恢复准备 | 未提交与未知分开，未知保留原交易 |
| `OperationJournalPort` | `lib/domain/journal.ts` | 操作与账户入口原子写入、互斥判定 | 本地写入失败阻止进入钱包流程 |
| `IdentitySessionPort` | `app/identity-state.tsx` | 会话、epoch、解析结果、当前操作 | 账户变化使旧授权失效 |
| `ApiProxyPort` | `app/api/[...path]/route.ts` | 同源转发、路径白名单、查询键校验 | 非法路径/键/方法直接拒绝 |

### 4.2 模块

| 文件 | 职责 |
| --- | --- |
| `app/content-app.tsx` | 工作台、编辑器容器、Review、离开守卫、导入导出、草稿操作 |
| `app/content-state.tsx` | Provider：写作器锁、草稿上下文、发布/查询/继续/放弃编排 |
| `app/content-publication.tsx` | 发布分期、错误码到文案的映射、恢复入口 |
| `app/content-revision.tsx` | 修订前置校验与修订草稿创建 |
| `app/content-reader.tsx` | 固定版本阅读、目录、Proof、作者、复制与下载 |
| `app/content-history.tsx` | 版本列表、分支、覆盖说明、分页 |
| `app/content-editor.jsx` | 四模式编辑器、格式工具、模式切换与预览 |
| `lib/content/drafts.ts` / `workspace.ts` | 本地草稿与工作区状态 |
| `lib/content/publish.ts` | 发布、回读、恢复、继续、放弃 |
| `lib/content/protocol.ts` | 标准 Post 组合与解码 |
| `lib/content/api.ts` | 内容读 DTO 与修订结论判定 |
| `lib/content/markdown-tools.mjs` | 唯一 Markdown 解析、净化、标题摘要派生 |

### 4.3 依赖方向

```text
页面容器（app/content-*） → lib/content（应用逻辑）
                         → lib/domain（会话、日志、交易编排）→ lib/wallet 适配器
                         → 同源 /api 代理 → 后端
```

页面不直接调用钱包 CWI，也不读后端数据库；钱包一律经 `identity-state` 的 `getWallet()` 取得。Markdown 只有 `lib/content/markdown-tools.mjs` 一个解析入口，编辑预览、Review 与阅读共用。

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
- 作者资格与修订门禁由 `revisionProblem` 统一判定：要求 `status === 200`、`scope` 与运行模式匹配、`authorBapId` 等于当前 BAP、`proof.signatureStatus === "valid"`、`revision.status === "valid"` 且 `latestKnownTxid === txid`、以及 `coverage.historyComplete && coverage.recentWindowComplete`。
- 列表只按服务返回顺序展示，不用本地排序推断“最新”；分页去重按 `txid`。

### 5.2 写侧同步

`POST /api/v1/transactions/sync`，幂等键等于 `txid`。当前前端代码发送 `{operationId, bapId, txid, rawTx}`，并读取响应中的 `bapId`、`txid`、`status`、`broadcastMode`、`profile`、`profileDigest`（`lib/domain/publish.ts`）；该形状与当前后端不一致，见 §10。

后端为权威实现：请求只接受 `bapId`、`txid`、`rawTx` 三键，`Idempotency-Key` 必须等于 `txid`；内容路由未归属返回 202 且不落库，新写入返回 201，同 txid 重放返回 200，txid 已属其他 BAP 返回 409 `OPERATION_CONFLICT`；解析与验签错误沿用既有错误码集合，前端不新增。状态码、字段与错误码的完整定义见[重构计划 §6.4](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md)与[后端代码结构设计 §8](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)。

前端对同步结果的既有判断：

| 情况 | 前端行为 |
| --- | --- |
| 200 / 201 | 视为业务记录已写入，继续内容回读 |
| 202 | 不视为发布成功；保留原交易，显示待核实 |
| 400 / 409 / 422 | 停止，保留操作与原文，展示原因；不重发同一错误体 |
| 503 | 可按同一 txid 重试 |
| 回读不一致 | 标为 `sync-pending`，不显示已发布 |

### 5.3 代理与错误码

`app/api/[...path]/route.ts` 只放行 `identities/{bapId}`、`identity-operations|operations/{uuid}`、`transactions/sync`、`transactions/{txid}`、`assets/{txid}`、`contents`、`contents/{txid}`、`contents/{txid}/versions`；`contents` 只接受 `authorBapId`、`cursor`、`limit`，`versions` 只接受 `cursor`、`limit`，重复键、未知键、超长查询串返回 400 `INVALID_REQUEST`。`transactions/sync` 之外的写方法返回 405；跨源 POST 返回 403 `ORIGIN_MISMATCH`；未配置上游返回 503 `SERVICE_UNAVAILABLE`；上游超时 25 秒。

页面错误映射（`contentError`）覆盖：`REVIEW_EXPIRED`、`CONTENT_TOO_LARGE`、`CONTENT_EMPTY`、`REVISION_UNCHANGED`、`ACCOUNT_CHANGED`、`OPERATION_CONFLICT`、`LOCAL_STORAGE_REQUIRED`、`SIGNATURE_INVALID`、`BROADCAST_REJECTED`、`CONTENT_NOT_SYNCED`、`BROADCAST_MODE_MISMATCH`、`PREPARATION_UNSUPPORTED`、`PREPARATION_UNKNOWN`、`BROADCAST_UNKNOWN`、`REVISION_CHANGED`、`REVISION_UNVERIFIED`、`REVISION_COVERAGE_INCOMPLETE`；其余落到通用失败文案。未知错误不得显示为成功或已取消。

## 6. 本地对象与状态

Content 与 ContentRevision 的字段、关系与产品状态见[核心认知 §7.4、§7.5、§9.3](../../domain/content/核心认知-Content.md#74-content)，本节只列前端本地对象。

### 6.1 草稿

`Draft`：`id`、`authorBapId`、`markdown`、`savedRevision`、`updatedAt`、`baseTxid`、`baseMarkdown`、`recoveredFrom`。存储为 IndexedDB `ownword-content-drafts` v1，`drafts` 以 `id` 为主键，索引 `authorBapId` 与唯一 `revisionKey`；`revisionKey = authorBapId:baseTxid` 只在修订草稿且非恢复副本时写入，因此同一基线的活动修订草稿在单浏览器内最多一个。

正文上限 102400 UTF-8 字节，是应用限制，不表示链上或钱包限制。`baseMarkdown` 用于判断“未改动修订”，`recoveredFrom` 标记恢复副本；恢复副本必须有新 `id`。

### 6.2 Review 快照

`ReviewSnapshot`：`draftId`、`markdown`、`authorBapId`、`epoch`、`author`、`baseTxid`、`baseMarkdown`、`savedRevision`、`reviewedAt`。快照只存在内存，不写入草稿库，也不写入 Journal；发布时以快照正文、而非当前编辑器内容为签名输入。

任一条件变化即令快照失效：正文改动、草稿 `savedRevision` 变化、作者或 epoch 变化、草稿被替换或删除。快照失效后 Review 页只保留“返回编辑”。

### 6.3 发布操作与 Journal

内容操作是 `Operation` 的 `content-post` / `content-revision` 变体，`schemaVersion = 2`，`content` 含 `draftId`、`savedRevision`、`markdown`、`contentDigest`、可选 `revision`、`reviewedAt`；另带 `readbackVerified` 与 `draftCleanup`（`pending` / `removed` / `retained`）。

Journal 为 IndexedDB `ownword-wallet-receipts` v1，`operations` 按 `operationId`、`accounts` 按 `bapId`；`saveOperation` 在同一事务内写操作与账户入口，发现其他未终结操作时中止并返回 `OPERATION_CONFLICT`。写入失败不进入签名或广播。

`blocksNewOperation` 判定暂停新操作：待处理状态集合，或内容操作已 `published`/`simulated` 但未完成回读与草稿清理，或身份/头像子交易未完成。

内容操作的意图状态与页面含义：

| 状态 | 页面含义 |
| --- | --- |
| `reviewed` / `awaiting-wallet` | 快照已冻结，等待钱包授权与准备 |
| `signed` | 已取得原交易，尚未广播 |
| `broadcasting` | 已登记提交，广播中 |
| `submitted` / `sync-pending` | 已接收，待同步或待回读 |
| `published` / `simulated` | 回读完成 |
| `failed` / `cancelled` / `abandoned` | 失败或取消，可基于保留草稿重新 Review |
| `preparation-unknown` / `broadcast-unknown` / `outcome-unknown` | 结果未知，只可查询，不新建交易 |

### 6.4 草稿保存状态

`dirty` → `saving` → `saved` / `error`，由 `DraftWorkspace` 维护；写入前比较内存代数，写入成功才更新 `savedRevision`；写入期间的新改动保持 `dirty`，不被旧回执覆盖。读取失败时保留内存副本并置 `readFailure`，重试成功后为不同正文分配新恢复草稿，磁盘原稿保留。

### 6.5 结果分类

| 类别 | 判定 | 用户可见 |
| --- | --- | --- |
| 完成 | 回执 accepted、同步成功、回读逐字段一致 | 已发布 + 确认待定；模拟模式显示模拟完成 |
| 取消 | `cancelled` / `abandoned`，且确认未提交 | 签名已取消，草稿保留 |
| 失败 | `failed` 且有明确 `errorCode` | 失败原因与重新 Review |
| 已接收待同步 | `submitted` / `sync-pending` | 已接收，正在同步；保留原文 |
| 未知 | `preparation-unknown` / `broadcast-unknown` / `outcome-unknown` | 需要核实；显示 TxID，不显示成功，不新建交易 |
| 不可用 | 本期不产生 | 不显示 |

## 7. 流程

### 7.1 创建与编辑

1. 工作台“新建”调用 `workspace.create()`，生成空草稿并立即落盘，随后进入 `/content/drafts/{id}`。
2. 编辑输入经 `workspace.edit()` 更新内存，停止输入 800ms 后保存；保存失败置 `error` 并保留正文。
3. 导入只接受 `.md`，先校验大小与 fatal UTF-8 解码，再经过“替换/离开”确认；失败不触碰现稿。导出使用原文 UTF-8。
4. 页面内导航、后退与断开都经过同一离开守卫：保存并离开 / 放弃并离开 / 继续编辑；硬刷新与关闭用 `beforeunload`。
5. 草稿只按当前 `authorBapId` 展示；切换账户后旧草稿不显示，也不会改属主。

### 7.2 Review

1. 点击 Review 先做 `publicationIssue` 检查：非空正文、≤102400 字节、修订必须有改动。
2. 保存草稿；修订草稿再读取基线并执行 `revisionProblem`，失败则停留在编辑页并显示原因。
3. 保存后复核草稿未被改动、作者未变、epoch 未变，才把快照写入内存并跳转 Review。
4. Review 页展示作者头像与名称、完整 BAP ID、按 Markdown 渲染的正文、“身份签名”说明与公开影响；不足条件时发布按钮禁用。

### 7.3 发布

`publishContent` 在调用钱包前依次核对：快照 epoch 与当前一致、正文非空且未超限、修订有改动、当前会话 BAP 等于快照作者、钱包支持 `prepareWithoutBroadcast`、身份解析为可发布且资料完整、修订基线仍有效。任一不满足直接抛错，不降级为“无签名发布”。

随后：

1. 计算 `contentDigest`，组合 `bapId`、当前地址、`kind = content` 的业务快照。
2. `runTransaction` 先登记 `reviewed`，再 `awaiting-wallet` 并记录 `preparationAttempt`，然后请求钱包准备；准备结果核对 TxID、账户与原交易输出后才标 `signed`。
3. 广播前登记 `submissionAttempt` 与 `broadcasting`；回执 accepted 转 `submitted`，rejected 转 `failed`，无回执转 `broadcast-unknown`。
4. `submitted` 后同步原交易；同步失败转 `sync-pending` 并保留原交易，不显示发布失败。
5. 同步成功后 `verifyContentReadback` 逐项比较 `txid`、`authorBapId`、`markdown`、`contentDigest`、修订根与前版、`proof.signatureStatus`；一致才 `readbackVerified`。
6. 回读通过再清理草稿（§7.7）。

内容协议编码为 `OP_FALSE OP_RETURN + B(text/markdown, utf-8) + MAP(SET, app=ownword, type=post) + AIP`，修订时追加 `ownword.*` 三元组。该修订扩展已 legacy，新的编码不得再依赖它。

### 7.4 读取

- `/read/{txid}` 直接读取单条内容；无钱包、无本地草稿也可访问，链接固定到该 TxID。
- 加载中、失败、不存在、验证失败分别表达；失败不写成“未发布”。“不支持 MIME”的判定依赖 422 的 `CONTENT_UNSUPPORTED` 错误码，该分支当前不生效（§10）。
- 已加载时展示作者、时间、版本号、目录、正文与折叠的 Proof；复制链接与导出原文都基于该版本。
- 作者本人且修订门禁通过时可进入修订；历史版本提示“已知最新版本”并提供跳转。

### 7.5 修订

1. 阅读页由 `revisionProblem` 判定作者、版本与覆盖；只有作者且已是已知最新版时显示修订按钮，门禁不通过时按钮禁用并给出原因。
2. `/content/revisions/{txid}` 重新读取并校验，然后 `workspace.createRevision()`：同一 `baseTxid` 的非恢复草稿复用，否则新建带 `baseTxid`/`baseMarkdown` 的草稿并落盘，成功后替换到编辑路由。
3. 编辑与 Review 同首次发布，差别是携带 `revision` 引用并在 Review 前再次读取基线。
4. 发布产生新交易；旧版本链接不变，历史由后端按根与前版重建。

### 7.6 取消、失败与未知

| 情况 | 处理 |
| --- | --- |
| 钱包拒绝签名 | 转 `cancelled`，草稿与 Review 保留，可重新 Review |
| 签名后用户取消 | 不广播；已准备交易只能经钱包中止，确认中止后才 `abandoned` |
| 广播超时或回执丢失 | `broadcast-unknown`；只允许查询，不允许重新准备 |
| 同步 202 或失败 | `sync-pending`；按同一 txid 重试，不重签 |
| 查询仍无法确认 | 保持 `broadcast-unknown` 或 `preparation-unknown`；只可继续查询，不自动允许重新 Review |
| 账户已变化 | `ACCOUNT_CHANGED`，旧 Review 与继续入口失效 |
| 本地存储失败 | 阻止签名与广播，保留当前页与原文 |

`recover("query")` 只读恢复：读后端操作记录（当前不可用，见 §10）→ 钱包 `recoverPreparation` → 网络证据；三处都无法确认时保持未知并给重试。`recover("continue")` 只在 `signed` 且从未尝试提交、准备结果仍是同一原交易时允许广播。`recover("abandon")` 只在没有提交尝试、且钱包确认中止后结束操作。

### 7.7 草稿清理

回读通过后先把 `draftCleanup` 置 `pending`，再调用 `workspace.removePublished()`：仅当草稿仍有同一 `draftId`、正文与快照一致、`savedRevision` 未变且不脏时删除，否则保留为 `retained`。清理未完成前，新操作继续被互斥阻塞。

## 8. 账户切换、断开与恢复

### 8.1 账户切换

`ContentApp` 以 `state.epoch` 作为 `ContentWorkspace` 的 key：epoch 变化使页面状态（对话框、错误、列表）重挂载清空，`workspace.setContext()` 切换作者并重载该作者草稿。旧身份的未保存草稿仍在内存草稿表中但不展示，刷新后丢失。旧 Review 仍留在 workspace，但因 `authorBapId` 与 `epoch` 不匹配而不可用，发布前还会再次比对 epoch。异步回调在写回前比较捕获的 epoch，旧账户的迟到响应被丢弃。Journal 中的操作保留原 `bapId`，不改为新账户，也不作为新账户数据展示。

### 8.2 断开

断开走离开守卫，确认后结束当前会话；内容页回到身份门禁并提示重新连接，公开阅读页仍可访问。草稿与 Journal 留在本机，重新连接同一 BAP 时继续可见。

### 8.3 恢复

- 进入 `/content` 时请求 origin 级 Web Lock `ownword-content-writer`：取得写锁者先重载草稿与该作者最新操作，其他标签只读并提示关闭占用页。
- 浏览器不支持 Web Locks 或非安全上下文时保持只读，不用其他方式伪造互斥。
- 存在未终结操作时，工作台与 Review 都显示恢复入口，并禁止开始第二笔内容发布。
- 刷新结果页只从 Journal 恢复记录，不自动弹钱包；已 `published` 且回读完成的操作不再重复提交。

## 9. 验收映射

核心认知 §11 第 7/8/9 项与本实现的对应检查：

| 验收项 | 实现检查 |
| --- | --- |
| 7 Wallet 拒绝发布 → Cancelled，Draft 不变 | 钱包拒绝转 `cancelled`；草稿保留同一 `id` 与正文；不产生新交易，可重新 Review |
| 8 已广播并被网络接收、未挖矿 → Published + Confirmation pending | 回执 accepted、同步 200/201、回读一致才显示已发布；确认状态独立显示，`confirmations` 为空时显示待确认 |
| 9 已发布内容修改 → 新 Revision 与新 Transaction，旧版本可访问 | 阅读页创建修订草稿并发布新交易；`revisionProblem` 阻止对旧版追加；历史按根与前版展示旧版本 |

补充检查（由当前契约与领域约束决定，不属于核心认知 §11 条目）：

| 检查 | 期望 |
| --- | --- |
| 同步请求形状 | 只含 `bapId`、`txid`、`rawTx`，幂等键等于 txid |
| 未归属内容同步 202 | 不显示已发布，保留原交易并可重试 |
| 同一草稿重复点击发布 | 只产生一次钱包调用与一笔交易 |
| 回读前后 | 同步成功但回读未完成时显示处理中，不显示已发布 |
| 账户切换 | 旧 Review 失效，旧操作归属不变 |
| 标识复制 | 缩略展示时复制完整 TxID / BAP ID |

Content 的 BDD 场景**未登记**：`spec/contracts/acceptance/` 当前只有 `identity.feature`、`artifact.feature`、`supporting.feature`。v0.2.0 的 33 条场景属于历史 PRD，不作为当前验收编号引用；本文不据此声称任何场景已通过。

## 10. 与现有实现的差距

以下均已在 `6f9bcca` 代码或当前后端核实，属待修项而非现状正确性声明：

| 项 | 现状 | 目标 |
| --- | --- | --- |
| 写作资格门禁 | 要求 `resolution.kind = published`（模拟模式才接受 `stored`）；当前后端返回 `unknown`/`stored`/`incomplete`/`empty` | 按核心认知口径：只有 `unknown` 表示未查到，已存且资料完整即可进入 |
| 同步请求 | 发送 `operationId` 四字段 | 只发三字段，幂等键等于 txid |
| 同步响应 | 校验 `broadcastMode`、`profile`、`profileDigest`；后端 `data` 只有 `bapId`、`txid`、`status` | 只按 txid 与状态判定，随后以内容回读为准 |
| 运行模式 | `live` / `simulated` 双分支与 `broadcast-mock` scope | 单一 `mainnet`；模拟投影不进入生产 |
| 恢复读路径 | 调 `/api/v1/identity-operations/{id}` 与 `/api/v1/transactions/{txid}`；两路由当前不存在 | 只用 Journal 与原交易；读接口落地后再接 |
| 修订门禁 | 要求 `historyComplete && recentWindowComplete`；后端覆盖固定 `incomplete` | 覆盖不足时保持显式不确定，不声称最新；是否放宽待裁决 |
| 修订协议 | 编码/解码 `ownword.*`；新增修订发布依赖 legacy 字段 | 迁移到公开协议前不新增；新修订发布等待迁移 |
| 422 处理 | 后端 422 返回 `{data, meta}`，页面读 `response.error?.code`，拿不到 `SIGNATURE_INVALID` 等 | 按 `proof`/`status` 分支表达具体验证失败 |
| Proof 与外链 | 单条读取需上游交易证据，无链服务时后端返回 502 `UPSTREAM_UNAVAILABLE`，前端归为加载失败；Proof 中的 `/api/v1/transactions/{txid}` 链接当前 404 | 读取失败与内容不存在分开表达；外链随接口恢复或移除 |
| 公开媒体 | 阅读端把图片、HTML、脚注还原为源码文本 | 待[Content §12 第 6 项](../../domain/content/核心认知-Content.md#12-待确认)关闭后接入 |
| 集成测试 | `tests/content*.test.mts` 断言四字段同步、`ownword.*` 与 `/operations/{id}`，且默认因缺 `OWNWORD_API_TEST_URL` 跳过 | 随契约修正断言；真实 API 验证需显式提供地址 |
| 草稿读取失败 | 保留内存副本并给恢复入口；跨浏览器行为未验证 | 明确支持范围，不把 Chromium 结果外推 |

## 11. 实施顺序与验证

1. 对齐读侧：写作资格门禁、单条/列表/版本的错误分支、Proof 外链。
2. 对齐写侧：同步三字段、响应判定、202/409/422 分支与错误文案。
3. 收敛运行模式：删除 `simulated`/`broadcast-mock` 分支与相关文案。
4. 恢复路径：改为 Journal + 原交易；仅保留可核实的查询动作。
5. 修订：按已关闭的公开协议迁移设计重写编码与门禁；迁移前只保留读取与草稿能力。
6. 清理与验收：补 Content BDD 场景后再登记验收；补齐媒体读取另立事项。

验证范围（命令与当前脚本一致）：

- `npm run typecheck`、`npm run lint`、`npm run build`；
- `npm test`（本地草稿、发布编排、协议与渲染用例），确认哪些用例因缺少 `OWNWORD_API_TEST_URL` 被跳过；
- 显式配置 `OWNWORD_API_TEST_URL` 后运行 `tests/content-api.test.mts` 与 `tests/content-publish.test.mts`，逐条记录通过/失败，不把跳过当通过；
- 与当前后端联调三条内容 GET 与 `POST /transactions/sync`，核对状态码与响应字段；
- 浏览器检查桌面与 390px、中英文、浅色与深色；主网发布与确认不在本期验收范围。

## 12. 未决事项

| 事项 | 状态 | 处理 |
| --- | --- | --- |
| Revision 公开协议迁移 | 未关闭，见 Content §12 | 由 Content 与 Contracts 给出目标协议、字段映射与测试向量；关闭前不新增私有字段 |
| 内容 BDD 场景 | 未登记 | 需在 `spec/contracts/acceptance/` 新增内容场景后再做验收映射 |
| 查询覆盖 `historyComplete` | 后端固定 `incomplete` | 由后端确定覆盖信号与实现时点；前端在此之前保持“不确定”表达 |
| 通用操作读接口 | 前端调用路径不存在 | 是否恢复 `/operations/{id}` 或改用纯 Journal 恢复，待后端与前端共同确认 |
| 公开媒体读取 | Content §12 第 6 项 | 另立任务验证 MIME、编码、载荷与作者归属 |
| Content 是否进入当前目标版本 | 当前目标为 v0.1.0 Identity-only | 需用户裁决后再把本文状态推进到评审通过 |

## 13. 依据

- [核心认知 · Content](../../domain/content/核心认知-Content.md)
- [共有核心认知](../../domain/核心认知-共有.md)
- [Frontend Identity v0.1.0 实现设计](../identity/实现设计-Identity-v0.1.0-20261202-165946.md)
- [v0.2.0 真实集成设计](设计文档v0.2.0-内容真实集成-20261014-215514.md)
- [v0.2.0 集成核心认知](集成核心认知v0.2.0-20261014-215514.md)
- [后端 Content 代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)
- [Content 重构计划](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md)
- [v0.1.0 版本清单](../../versions/v0.1.0.yaml)
- 前端代码 `ownword-web` `feature/ownword-v0.2.0` @ `6f9bcca`：`app/content*`、`lib/content/*`、`lib/domain/{publish,journal,types}.ts`、`app/api/[...path]/route.ts`、`tests/content*.test.mts`
