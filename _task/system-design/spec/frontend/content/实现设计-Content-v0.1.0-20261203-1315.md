# Frontend Content v0.1.0 实现设计（工作台 / 发布 / 阅读 / 修订）

> 状态：needs-review（2026-12-03）。实现未开始，本文只记录前端设计结论，不声称任何功能已实现或已通过验收。
> 范围：前端 Content 的实现设计，覆盖内容工作台、修订、发布、公开阅读与版本历史。后端写侧单线校验、投影、错误信封与三条读侧路径以后端实现设计为权威，本文只写前端职责。
> 产品事实：`Content`、`ContentRevision` 的字段、关系、状态、协议边界与验收以[核心认知 · Content](../../domain/content/核心认知-Content.md)与[共有核心认知](../../domain/核心认知-共有.md)为准，本文不重定义。
> 基线：`frontend/ownword-web`，分支 `feature/ownword-v0.2.0`，提交 `6f9bcca`（checkout `/home/haodev/ownword/frontend/ownword-web`）。基线行为只在 §1.4 用于差距判定，不作为本文目标。

## 1. 总体设计

### 1.1 目标与成功判据

前端把内容修订收敛为一条可判定的版本线：签名前能因版本线不可核实而停止，不产生钱包调用；发布结果能区分落库、待核实与拒绝；读侧始终展示最新版，版本号只在历史出现。

| 目标 | 成功判据 | 依据 |
| --- | --- | --- |
| 发布前阻断过期修订 | 版本线检查失败或结论非 `current` 时，`prepareTransaction`、`signHash`、`broadcastTransaction` 调用次数均为 0；草稿正文、`baseTxid`、`baseMarkdown`、`savedRevision` 不变 | 用户 2026-12-03 决定第 1、5、6 条；验收清单 `FE-01`～`FE-03` |
| 单线修订 | 只有 `revision.status = valid` 且 `latestKnownTxid` 等于基线 TxID 时才进入钱包流程；其他结论一律停止；后端 409 作为兜底 | 决定第 2、3 条；核心认知 §7.5；验收清单 `FE-02` |
| 结果可区分 | 409 `REVISION_CONFLICT` 显示“已有更新版本，请刷新后继续”，422 `REVISION_UNCHANGED` 显示“内容没有变化”；两者都不显示已发布 | 决定第 7 条；验收清单 `FE-07`、`FE-08` |
| 读侧唯一版本展示 | 正文页 DOM 不出现 `revisionNo`；版本历史是唯一显示版本号的位置；历史时间取 `firstObservedAt` | 决定第 10 条；验收清单 `FE-09`～`FE-11` |
| 契约对齐 | 同步请求键集合恰为 `{bapId, txid, rawTx}`，`Idempotency-Key` 等于 `txid`；旧恢复路由返回 404 且客户端不再请求 | 决定第 11 条；验收清单 `FE-12` |
| 门禁一致 | 写作门禁与签名前身份校验使用同一判定：`kind` 缺失或不为 `unknown`、资料完整、签名有效 | 决定第 11 条；验收清单 `FE-12` |

### 1.2 范围

| 范围内 | 说明 |
| --- | --- |
| 内容工作台、草稿编辑与导入导出、草稿存储 | 草稿按 BAP ID 隔离；浏览器本地存储 |
| 修订草稿创建、打开编辑检查、Review | 检查结论区分 `current`、`stale`、`parallel`、不可核实、检查失败 |
| 签名前检查、发布编排、同步、回读、草稿清理 | 钱包准备与广播前完成全部检查；回读一致才算发布成功 |
| 409/422、取消、失败、未知与恢复 | 保留原交易与草稿，不自动重签、不自动合并 |
| 正文页、历史版本阅读态、版本历史 | 最新版展示、`?version` 固定历史版本、排序与并行标记 |
| 写作门禁、同源代理白名单、同步与身份契约对齐 | 与后端单线规则同批发布 |

| 范围外 | 处理 | 依据 |
| --- | --- | --- |
| 媒体发布编辑器与公开媒体读取 | 不提供发布入口；阅读端把媒体节点还原为源码文本 | [核心认知 §10.3](../../domain/content/核心认知-Content.md#103-content)、§12 第 6 项 |
| 公开主页、Reply、Repost、Follow | 不进入内容工作区 | 共有核心认知 §5.1、§6.5 |
| 服务端草稿、云同步、跨设备续写 | 只有浏览器 IndexedDB，草稿按 BAP ID 隔离 | 领域设计 §7.4、§7.6 |
| 跨设备发布锁、自动合并、并发冲突解决界面 | 不提供；极端并发是已知边界 | 用户 2026-12-03 决定第 4 条；验收清单 §8 |
| 历史并行版本的选主、合并、删除 | 只冻结修订并保留各版本可读 | 决定第 8 条；领域设计 §7.5 |
| Revision 公开协议迁移与新增私有字段 | 不改协议，不新增、不扩展 `ownword.*` | [核心认知 §7.5](../../domain/content/核心认知-Content.md#75-contentrevision)、§12 |
| 主网发布验收、确认数验收、真实链上 proof、`blockTime` | 不声称；阅读页只表达待确认或未知 | 共有核心认知 §10.8 |
| 后端投影、同步写侧校验、DDL 与事务 | 由后端实现设计承载；本文只写前端消费 | [后端读取与投影实现设计](../../domain/content/实现设计-Content-读取与投影-v0.1.0-20261203-1315.md) |

### 1.3 读侧结论的前端映射

前端把 `GET /contents/{txid}` 与 `GET /contents/{txid}/versions` 返回的 `revision.status` 映射为界面允许的动作。四种结论的业务含义见[领域设计 §6.5](../../domain/content/领域设计-Content-v0.1.0-20261203-1315.md)，判定规则由[读取与投影实现设计 §5.3.5](../../domain/content/实现设计-Content-读取与投影-v0.1.0-20261203-1315.md)给出；前端不重算关系，也不新增取值。

| `revision.status` | 前端结论 | 允许创建或继续修订 | 正文页展示 |
| --- | --- | --- | --- |
| `valid` 且 `latestKnownTxid = txid` | 当前已知最新版 | 是 | 该版本，标注最新版，不显示版本号 |
| `valid` 且 `latestKnownTxid ≠ txid` | 过期基线 | 否；先对照最新版或新建基于最新版的草稿 | 读取并展示最新版，提示当前链接指向历史版本 |
| `conflict` | 历史并行，无唯一最新版 | 否，冻结 | 展示最近同步的一版，提示“存在多个版本” |
| `incomplete`、`unverified`、`invalid` | 关系不可核实 | 否 | 展示当前可读版本，不声称最新 |
| 单条 `status = 202`（作者未归属或关系不完整） | 不作为作者作品展示 | 否 | 标注未验证，不进入作者列表，不展示作者资料 |

### 1.4 当前代码基线与目标差距

以下差距在 `6f9bcca` 代码与当前后端（含[验收清单](../../contracts/acceptance/验收清单-Content修订单线与签名前检查-20261203-1813.md)的 BE 清单）上核实。`G-01`～`G-07` 是契约与门禁差距，前端不修则发布与恢复不可用；`G-08`～`G-15` 是修订行为差距。

| 编号 | 差距项 | 基线行为（代码位置） | 目标行为 |
| --- | --- | --- | --- |
| G-01 | 同步请求 | `syncOperation` 发送 `{operationId, bapId, txid, rawTx}`（`lib/domain/publish.ts`） | 只发 `{bapId, txid, rawTx}`，`Idempotency-Key` 等于 `txid` |
| G-02 | 同步响应 | 校验 `broadcastMode`、`profile`、`profileDigest` 并回填（`lib/domain/publish.ts`） | 只读取 `bapId`、`txid`、`status`；是否发布成功以内容回读为准 |
| G-03 | 恢复路由 | `recoverContent` 与共享恢复调用 `/api/v1/identity-operations/{id}`、`/api/v1/transactions/{txid}`（`lib/content/publish.ts`、`lib/domain/publish.ts`） | 删除调用；恢复只用 Journal、原交易、钱包准备记录与同一 txid 同步 |
| G-04 | 代理白名单 | 放行 `identity-operations`、`operations/{uuid}`、`transactions/{64hex}`（`app/api/[...path]/route.ts`） | 删除旧路径并返回 404；保留 `identities`、`transactions/sync`、`assets`、`contents` |
| G-05 | 写作门禁 | 要求 `resolution.kind === "published"`，模拟模式才接受 `stored`（`app/content-state.tsx`） | `kind` 缺失或不为 `unknown`、资料完整、签名有效即可进入 |
| G-06 | 签名前身份校验 | 只接受 `stored`/`published`，按运行模式校验 `scope`（`lib/content/publish.ts`） | 与写作门禁同口径；内容路径只认 `mainnet` |
| G-07 | 运行模式 | `live`/`simulated` 双分支与 `broadcast-mock` scope（`lib/domain/types.ts`、`lib/content/api.ts`、`app/content-publication.tsx`） | 内容路径单一 `mainnet`；旧的模拟 Journal 记录只读，不可继续操作 |
| G-08 | 检查时点 | 只在 Review 入口调用 `revisionReference`，发布编排内再读一次基线；打开编辑页不检查（`app/content-app.tsx`、`lib/content/publish.ts`） | 打开编辑页检查一次，点击“签名并发布”前再检查一次，两次使用同一判定 |
| G-09 | 覆盖门禁 | `revisionProblem` 要求 `historyComplete && recentWindowComplete`，否则以 `REVISION_COVERAGE_INCOMPLETE` 阻止（`lib/content/api.ts`） | 覆盖不完整只提示，按当前已知最新版放行 |
| G-10 | 过期修订 | 只有 `REVISION_CHANGED` 文案，没有 409 `REVISION_CONFLICT` 映射（`lib/content/api.ts`、`app/content-publication.tsx`） | 本地 `stale` 与 409 统一为修订冲突，使用固定文案 |
| G-11 | 正文未变化 | 文案为“暂无修改”，只做发布前校验（`lib/content/copy.ts`、`lib/content/publish.ts`） | 本地判定与 422 `REVISION_UNCHANGED` 统一显示“内容没有变化” |
| G-12 | 历史并行 | 历史页给分支阅读按钮，阅读页仍提供修订入口（`app/content-history.tsx`、`app/content-reader.tsx`） | 冻结修订；历史保留全部条目并标注并行；不选主 |
| G-13 | 正文页 | 显示 `revisionNo`，时间优先取 `blockTime`，按 URL 中的 TxID 直接展示（`app/content-reader.tsx`） | 始终展示最新版，不显示版本号；时间取 `firstObservedAt`；`?version` 固定历史版本；移除指向 `/api/v1/transactions/{txid}` 的原始交易链接，保留 TxID 文本与复制 |
| G-14 | 历史排序 | 只按 `revisionNo` 降序（`app/content-history.tsx`） | 版本号降序，同号按服务端同步时间降序；并行条目加标记 |
| G-15 | 测试断言 | 断言四字段同步、`broadcast-mock`、`isolated-complete`、旧路由（`tests/content-api.test.mts`、`tests/content-publish.test.mts`） | 改为三字段、单一模式、新错误码与 Journal 恢复；真实 API 用例必须显式提供 `OWNWORD_API_TEST_URL` |

15 项差距中，7 项属于契约或门禁，必须与后端同批修复；8 项属于修订与展示行为，按 §5 流程实现。

### 1.5 核心决策摘要

| 决策组 | 编号 | 摘要 |
| --- | --- | --- |
| 范围与边界 | D-01～D-04 | 前后端同轮修改；只允许一条版本线；后到设备被拒绝且草稿保留；不做跨设备锁，极端并发是已知边界 |
| 检查与发布 | D-05～D-08 | 打开编辑与签名前各检查一次；检查失败停止签名且不付费；409 与 422 各有固定文案和处理 |
| 历史与展示 | D-09～D-13 | 历史并行冻结修订、旧版可读；覆盖不完整放行并注明；版本号只在历史；正文页始终最新版；历史按版本号和服务端同步时间排序 |
| 契约、门禁与恢复 | D-14～D-20 | 三字段同步、移除旧恢复路由与响应字段依赖；门禁按 `kind` 缺失或非 `unknown` 判断；恢复只依赖 Journal 与原交易；legacy 三字段按既有实现携带、不扩展；单浏览器单写者；阅读时间用服务端同步时间 |

全部决策的依据与影响见 §8。

## 2. 模块拆分

### 2.1 路由与页面

| 路由 | 页面 | 进入条件 | 实现位置 |
| --- | --- | --- | --- |
| `/content` | 内容工作台（草稿 / 已发布） | 已连接且满足写作门禁；写作器就绪 | `app/content-app.tsx` |
| `/content/drafts/{uuid}` | 编辑 | 同工作台条件，草稿属于当前 BAP ID | `app/content-app.tsx` |
| `/content/drafts/{uuid}/review` | 发布确认 | 同工作台条件，Review 快照有效；修订草稿的打开检查未阻止 | `app/content-app.tsx` |
| `/content/operations/{uuid}` | 发布进度与结果 | 操作属于当前 BAP 且是内容操作；否则只从 Journal 读历史记录 | `app/content-publication.tsx` |
| `/content/revisions/{txid}` | 创建修订草稿 | 同工作台条件；版本线检查通过且存在唯一最新版，`txid` 就是该最新版 | `app/content-revision.tsx` |
| `/read/{txid}` | 正文页 | 任意访客，无需钱包；默认展示该文章唯一最新版，无唯一最新时展示最近同步的一版 | `app/content-reader.tsx` |
| `/read/{txid}?version={versionTxid}` | 历史版本阅读态 | 任意访客；`versionTxid` 必须是同一文章根下的已知版本 | `app/content-reader.tsx`、`app/read/[txid]/page.tsx` |
| `/read/{txid}/history` | 版本历史 | 任意访客，无需钱包；唯一显示版本号的位置 | `app/content-history.tsx`、`app/read/[txid]/history/page.tsx` |

路由白名单在 `app/content/[[...screen]]/page.tsx`：只接受 `revisions/{64 位 hex}`、`operations/{36 位 uuid 形式}`、`drafts/{uuid}`、`drafts/{uuid}/review`，其余 `notFound()`。`/read` 两页与 `version`、`current` 查询参数都要求 64 位小写 hex；`version` 还必须属于同一文章根，否则按不存在处理。

### 2.2 门禁与页面状态

页面分流顺序固定在 `app/content-app.tsx`：`operations` → 身份门禁 → 写作器门禁 → `revisions` → 编辑 → Review → 工作台。门禁先于内容页，未满足写作资格时任何内容子路由都显示同一身份提示。

写作条件（工作台与签名前身份校验共用）：

```text
可写 = 已连接
      且 resolution.signatureStatus = "valid"
      且 profile 通过校验（名称、类型、简介、头像地址）
      且 (resolution.kind 缺失 或 resolution.kind ≠ "unknown")
```

`kind` 为 `unknown` 表示未查到，进入身份设置；其他取值不再单独区分 `published`、`stored`、`incomplete`。资料不完整时即使 `kind` 非 `unknown` 也不可写。

| 页面 | 状态 | 触发与表现 |
| --- | --- | --- |
| 身份门禁 | 未连接 / 已连接但不可写 / 身份读取错误 | 未连接给 Connect Wallet；资料不完整或身份未知给“去身份页”；读取错误追加 `role="alert"` |
| 写作器门禁 | `checking`、`ready`、`busy`、`unavailable`、`storage-error` | 分别显示“正在确认写入页面”“其他标签占用”“当前只读”“发布记录无法读取”，均可重试 |
| 工作台 | 加载 / 就绪 / 失败 / 空 | 已发布 Tab 三态分离；失败给重试，不用空列表冒充无内容 |
| 工作台提示 | 有待处理操作 / 草稿读取失败 / 恢复副本 / 基线已过期 | 待处理操作给“打开未完成操作”，与发布按钮互斥；过期基线草稿保留并标注 |
| 编辑检查 | `checking`、`current`、`stale`、`parallel`、`unavailable`、`failed` | 按 §5.1 表格展示；检查期间编辑可用但 Review 或签名入口受限 |
| 编辑反馈 | `dirty`、`saving`、`saved`、`error` | 保存失败停留原页并提供重试，正文保留 |
| Review | 有效 / 过期 / 签名前检查中 | 过期只给“返回编辑”，不显示“签名并发布”；检查中按钮 pending，不重复触发 |
| 发布结果 | `signing`、`broadcasting`、`syncing`、`prepared`、`published`、`failed`、`cancelled`、`unknown`、`revision-conflict`、`revision-unchanged` | 由操作状态与 `errorCode` 推导；冲突与无变化不能显示为已发布 |
| 正文页 | 加载 / 最新版 / 历史版本 / 存在多个版本 / 无法确认最新 / 失败 / 不存在 / 验证失败 | 最新版不显示版本数字；并行只提示“存在多个版本”，不选胜者 |
| 版本历史 | 加载 / 失败 / 不存在 / 已加载 / 存在多个版本 / 覆盖不完整 | 并行条目逐条保留并标注；分页失败不清空已加载条目 |

### 2.3 端口

| 端口 | 实现位置 | 职责 | 失败语义 |
| --- | --- | --- | --- |
| `ContentReadPort` | `lib/content/api.ts` | 单条内容、作者列表、修订版本、版本线检查 | 单条：仅 5xx 抛错，其余作为结果返回；列表与版本：非 2xx 全部抛错；检查区分业务结论与网络失败 |
| `DraftStorePort` | `lib/content/drafts.ts` | 草稿读写、保存代数校验、恢复副本、未变化判定 | 事务未完成不算保存；冲突返回 `DRAFT_CONFLICT` |
| `DraftWorkspace` | `lib/content/workspace.ts` | 内存草稿表、保存状态、Review 快照、检查结果、修订草稿复用 | 只读时拒绝写入；保存失败置 `error`；检查结果随草稿或账户变化失效 |
| `ContentPublicationPort` | `lib/content/publish.ts` | 签名前检查、发布编排、回读核对、查询/继续/放弃 | 拒绝、冲突、无变化、取消、未知分开；未知不重建交易 |
| `ContentProtocolPort` | `lib/content/protocol.ts` | Post 脚本编码与解码、AIP 校验、legacy 修订字段写入 | 载荷、编码、大小、修订引用非法时明确报错 |
| `WalletExecutionPort` | `lib/domain/publish.ts`、`lib/wallet/*` | 签名、准备、广播、恢复准备 | 未提交与未知分开，未知保留原交易 |
| `OperationJournalPort` | `lib/domain/journal.ts` | 操作与账户入口原子写入、互斥判定 | 本地写入失败阻止进入钱包流程 |
| `IdentitySessionPort` | `app/identity-state.tsx` | 会话、epoch、解析结果、当前操作 | 账户变化使旧授权失效 |
| `ApiProxyPort` | `app/api/[...path]/route.ts` | 同源转发、路径白名单、查询键校验 | 非法路径/键/方法直接拒绝；旧恢复路径不再放行 |

### 2.4 模块与 Provider

| 文件 | 职责 |
| --- | --- |
| `app/content-app.tsx` | 工作台、编辑器容器、Review、打开检查发起、离开守卫、导入导出、草稿操作 |
| `app/content-state.tsx` | Provider：写作器锁、写作门禁、草稿上下文、检查结果、发布/查询/继续/放弃编排 |
| `app/content-publication.tsx` | 发布分期、错误码到文案的映射、冲突与无变化状态、恢复入口 |
| `app/content-revision.tsx` | 修订前置校验、唯一最新版判断、修订草稿创建、并行冻结提示 |
| `app/content-reader.tsx` | 正文页最新版解析、历史版本阅读态、目录、Proof、作者、复制与下载 |
| `app/content-history.tsx` | 版本列表、版本号、服务端同步时间、并行标记、覆盖说明、分页 |
| `app/content-editor.jsx` | 四模式编辑器、格式工具、模式切换与预览 |
| `app/content-ui.tsx`、`lib/content/copy.ts` | 内容区组件与中英文文案；错误码到文案的键表 |
| `lib/content/api.ts` | 内容读 DTO、修订关系判定、版本线检查、覆盖提示 |
| `lib/content/publish.ts` | 签名前检查、发布、回读、恢复、继续、放弃 |
| `lib/content/drafts.ts`、`lib/content/workspace.ts` | 本地草稿、工作区状态、检查结果与失效 |
| `lib/content/protocol.ts` | 标准 Post 组合与解码 |
| `lib/domain/publish.ts` | 共享同步三字段、钱包编排、恢复准备 |
| `lib/domain/journal.ts`、`lib/domain/types.ts` | Journal 原子写入、操作类型与互斥判定、身份解析类型 |
| `lib/content/markdown-tools.mjs` | 唯一 Markdown 解析、净化、标题摘要派生 |

`ContentProvider` 持有唯一的 `DraftWorkspace` 实例，负责写锁申请、门禁计算、发布与恢复编排以及最近一次错误码；页面通过 `useSyncExternalStore` 订阅工作区版本号。身份会话由 `IdentitySessionPort` 提供，页面不直接读取钱包扩展。

### 2.5 依赖方向

```text
页面容器（app/content-*） → lib/content（应用逻辑）
                         → lib/domain（会话、Journal、交易编排）→ lib/wallet 适配器
                         → 同源 /api 代理 → 后端
```

- 页面不直接调用钱包 CWI；钱包一律经 `identity-state` 的 `getWallet()` 取得。
- Markdown 只有 `lib/content/markdown-tools.mjs` 一个解析入口，编辑预览、Review 与阅读共用。
- 版本线检查只调用内容 GET，不写 Journal、不触发钱包；因此检查失败不产生费用。

## 3. 功能清单

| 编号 | 功能简介 | 功能概要 | 当前状态 |
| --- | --- | --- | --- |
| C-01 | 工作台与草稿 | 草稿列表、新建、删除、导入、导出、800ms 去抖保存、离开守卫 | 基线已有（旧契约）；目标行为未实现 |
| C-02 | 打开编辑检查 | 打开修订草稿时检查版本线，显示 `current`/`stale`/`parallel`/不可核实/失败 | 基线没有；目标行为未实现 |
| C-03 | Review | 冻结正文、作者、基线与 epoch；过期快照不可发布 | 基线部分（Review 入口读一次基线，不是打开检查）；目标行为未实现 |
| C-04 | 签名前检查与发布 | 钱包调用前重做版本线与身份检查；准备、广播、同步、回读、草稿清理 | 基线部分（编排内读基线，无用户可见检查结论）；目标行为未实现 |
| C-05 | 冲突与无变化 | 409 `REVISION_CONFLICT` 与 422 `REVISION_UNCHANGED` 的页面结果 | 基线没有；目标行为未实现 |
| C-06 | 正文页 | 始终展示最新版；无唯一最新时展示最近同步版并提示 | 基线部分（固定 TxID、显示版本号、无 `?version`）；目标行为未实现 |
| C-07 | 版本历史 | 版本号、服务端同步时间、并行标记、排序、覆盖说明、分页 | 基线部分（只按版本号排序、无并行标记）；目标行为未实现 |
| C-08 | 历史版本阅读 | `?version` 固定旧版本阅读，标注历史版本，提供查看最新版 | 基线没有；目标行为未实现 |
| C-09 | 取消、失败、未知与恢复 | Journal + 原交易 + 同一 txid 同步；查询、继续、放弃 | 基线部分（恢复依赖已删除的旧路由，不可用）；目标行为未实现 |
| C-10 | 门禁与契约对齐 | 写作门禁、签名前身份校验、三字段同步、旧路由移除 | 基线没有（四字段、旧路由、`kind = published`）；目标行为未实现 |
| C-11 | 账户切换与断开 | epoch 变化重挂载并清空页面状态；草稿按身份隔离；断开回身份门禁 | 基线已有（旧契约）；行为不变 |

## 4. 本地数据与状态设计

本章替代数据库设计。前端不拥有服务端数据，也不定义 IndexedDB schema 细节；对象字段与存储键以现有实现为准，本节只记录职责、生命周期与失效规则。

### 4.1 数据与存储总览

| 数据 | 存储位置 | 键或索引 | 生命周期 | 失效与清理 |
| --- | --- | --- | --- | --- |
| `Draft` | IndexedDB `ownword-content-drafts` v1，`drafts` | 主键 `id`；索引 `authorBapId`、唯一 `revisionKey` | 用户删除或回读成功后清理 | 账户切换只影响可见性；正文写入不改基线 |
| `ReviewSnapshot` | 内存（`DraftWorkspace.review`） | 单实例 | 一次 Review 到发布或失效 | 正文、作者、epoch、草稿身份、检查结论变化即失效 |
| `RevisionCheck` | 内存（`DraftWorkspace`，按 `draftId`） | `draftId` | 一次编辑会话 | 作者、epoch、基线或草稿身份变化失效；不写 IndexedDB |
| `Operation` | IndexedDB `ownword-wallet-receipts` v1，`operations` | 主键 `operationId` | 到回读完成并清理草稿 | 未知只查询；`published` 且回读完成后归档展示 |
| 账户入口 | 同库 `accounts` | 主键 `bapId`，值 `operationId` | 每次保存操作时原子更新 | 账户切换不改写属主 |
| 旧模拟操作记录 | 同库 `operations` | 同 `Operation` | 保留查看 | 内容路径不认作可继续操作，不重新广播 |
| 读侧派生对象 | 页面内存 | — | 单次渲染 | 每次读取重新计算，不落盘 |

### 4.2 Draft 与草稿工作区

| 字段 | 约束 | 说明 |
| --- | --- | --- |
| `id` | UUID，创建后不可变 | 本地草稿标识 |
| `authorBapId` | 创建后不可变 | 草稿只对该作者可见 |
| `markdown` | UTF-8，≤102400 字节 | 编辑期可改；超限按应用限制提示，不表示链上限制 |
| `savedRevision` | 单调递增 | 保存代数，用于并发与回读核对 |
| `updatedAt` | ISO 时间 | 工作台排序 |
| `baseTxid` | 修订草稿必填；生命周期内不改写 | 修订基线 TxID；首版为 `null` |
| `baseMarkdown` | 与 `baseTxid` 同时写入；生命周期内不改写 | 判定“未改动修订”与草稿清理条件 |
| `recoveredFrom` | 恢复副本必填 | 恢复副本使用新 `id`，不覆盖原草稿 |

- 修订草稿的 `revisionKey = authorBapId:baseTxid` 在单浏览器内唯一，同一基线最多一个活动修订草稿；恢复副本不写该键。
- 发现新版本时原草稿的 `baseTxid`、`baseMarkdown` 不被静默改写；换基线必须新建草稿，旧正文不自动搬运、不自动合并。
- 输入停止 800ms 后保存；只有事务完成才更新 `savedRevision`，保存失败置 `error` 并保留正文。
- 草稿读取失败时保留内存副本；重试成功后，与磁盘不同的正文生成新的恢复草稿，磁盘原稿保留。
- 导入只接受 `.md`，先校验 102400 字节上限与 fatal UTF-8 解码，失败不触碰现稿；导出使用原文 UTF-8。

### 4.3 ReviewSnapshot

| 字段 | 含义 |
| --- | --- |
| `draftId`、`savedRevision` | 快照对应的草稿与保存代数 |
| `markdown` | 冻结正文；签名输入以它为准，不读当前编辑器内容 |
| `authorBapId`、`author` | 冻结作者；`author` 为 Review 展示资料 |
| `epoch` | 会话 epoch，用于账户切换失效 |
| `baseTxid`、`baseMarkdown` | 冻结的修订基线 |
| `reviewedAt` | 冻结时间，写入操作快照 |
| `revisionCheck` | 打开检查的结论，可为 `null` |

快照只存在内存，不写入草稿库，也不写入 Journal。以下任一条件成立即失效，Review 页只保留“返回编辑”：正文改动；`savedRevision` 变化；作者或 epoch 变化；草稿被替换或删除；打开检查结论变为 `stale`、`parallel`、`unavailable`；签名前检查结论不是 `current`。

### 4.4 RevisionCheck

| 字段 | 含义 |
| --- | --- |
| `draftId` | 对应草稿 |
| `baseTxid` | 被检查的前版 |
| `status` | `current`、`stale`、`parallel`、`unavailable`、`failed` |
| `latestKnownTxid` | 关系结论给出的唯一叶子；并行或不可核实时为 `null` |
| `branches` | 关系为 `conflict` 时的叶子 TxID；其他情况为空 |
| `coverageIncomplete` | 历史覆盖不完整；只提示，不阻止 |
| `checkedAt` | 本次检查时间 |

| `status` | 判定 | 界面允许的动作 |
| --- | --- | --- |
| `current` | 关系 `valid` 且 `latestKnownTxid === baseTxid`，基版本作者与签名有效 | 编辑、Review |
| `stale` | 关系 `valid` 且 `latestKnownTxid` 是其他版本 | 编辑；Review 阻止；提供最新版对照与基于最新版新建草稿 |
| `parallel` | 关系 `conflict` | 编辑；Review 阻止；冻结修订，只提供历史与旧版本阅读 |
| `unavailable` | 基版本 404/202/422、版本集合 404、作者或签名不匹配、两处 `rootTxid` 不一致、缺少 `revision` | 编辑；Review 阻止；保留草稿 |
| `failed` | 断网、请求异常、超时、5xx（含 502/503） | 编辑、Review；签名前必须重新检查并可能被阻止 |

检查结果只存内存，不跨会话恢复；正文变化不使版本线结论失效，但“未改动修订”必须在 Review 与签名前按当前正文重新判定；第二次检查不复用第一次的结论。

### 4.5 操作与 Journal

内容操作是 `Operation` 的 `content-post` / `content-revision` 变体，`schemaVersion = 2`，`content` 含 `draftId`、`savedRevision`、`markdown`、`contentDigest`、可选 `revision` 引用与 `reviewedAt`；另带 `readbackVerified`、`draftCleanup`、`txid`、`rawTx`、`preparationAttempt`、`submissionAttempt`、`broadcastReceipt`、`errorCode`。内容路径不再读取或回填 `broadcastMode`、`profile`、`profileDigest`，这些字段的收敛与 Identity 单模式改造同批处理。

| 状态 | 页面含义 |
| --- | --- |
| `reviewed` / `awaiting-wallet` | 快照已冻结，等待钱包授权与准备 |
| `signed` | 已取得原交易，尚未广播 |
| `broadcasting` | 已登记提交，广播中 |
| `submitted` / `sync-pending` | 已接收，待同步或待回读 |
| `published` | 回读完成 |
| `failed` / `cancelled` / `abandoned` | 失败或取消，可基于保留草稿重新 Review；携带 `REVISION_CONFLICT`/`REVISION_UNCHANGED` 的 `failed` 可能已取得或广播原交易，重新发布前必须显示 TxID 并提示先核对 |
| `preparation-unknown` / `broadcast-unknown` / `outcome-unknown` | 结果未知，只可查询，不新建交易 |

`saveOperation` 在同一事务内写操作与账户入口；发现其他未终结操作时中止并返回 `OPERATION_CONFLICT`。写入失败不进入签名或广播。`blocksNewOperation` 在新操作登记时阻止待处理状态集合、内容操作已 `published` 但未完成回读与草稿清理、身份或头像子交易未完成这三种情况。

### 4.6 结果分类

| 类别 | 判定 | 用户可见 |
| --- | --- | --- |
| 完成 | 广播回执 accepted、同步 200/201、回读逐字段一致 | 已发布 + 确认待定；不声称已挖矿 |
| 取消 | `cancelled` / `abandoned`，且确认未提交 | 签名已取消，草稿保留 |
| 失败 | `failed` 且有明确 `errorCode` | 失败原因与重新 Review |
| 已接收待同步 | `submitted` / `sync-pending` | 已接收，正在同步；保留原文 |
| 未知 | `preparation-unknown` / `broadcast-unknown` / `outcome-unknown` | 需要核实；显示 TxID，不显示成功，不新建交易 |
| 修订冲突 | 本地 `REVISION_CONFLICT` 或同步 409 `REVISION_CONFLICT` | “已有更新版本，请刷新后继续”；草稿保留；不自动合并；原交易可能已广播 |
| 内容无变化 | 本地判定或同步 422 `REVISION_UNCHANGED` | “内容没有变化”；草稿保留；不显示成功 |
| 检查失败 | `REVISION_CHECK_FAILED` | 暂时无法确认最新版；未签名；草稿保留；可重试 |

### 4.7 正文与历史派生对象

`ArticleResolution`（正文页内存）：

| 字段 | 含义 |
| --- | --- |
| `mode` | `latest`、`historical`、`parallel`、`unknown` |
| `requestedTxid` | URL 路径中的 TxID |
| `displayTxid` | 当前实际展示的 TxID |
| `latestTxid` | 唯一最新版；无唯一最新时为 `null` |
| `branches` | 并行叶子；无并行时为空 |
| `notice` | 展示给用户的提示类型：最新版、历史版本、存在多个版本、无法确认最新 |

`VersionRow`（历史页派生）：

| 字段 | 含义 |
| --- | --- |
| `txid` | 版本 TxID，版本入口与去重的唯一键 |
| `revisionNo` | 版本号；未知为 `null`；只用于展示与排序 |
| `parallel` | 该版本是否属于并行叶子 |
| `syncedAt` | 服务端同步时间 `firstObservedAt`；未知为 `null` |
| `latest` | 是否为唯一最新版；并行或关系非 `valid` 时为 `false` |
| `selected` | 是否为当前正文展示的版本 |

## 5. 核心流程设计

### 5.1 打开编辑检查

**触发与前置**：打开 `/content/drafts/{id}`，草稿存在、`baseTxid` 非空、写作器为 `ready`、当前 BAP 与草稿作者一致、epoch 匹配。首版草稿没有前版，不发起远程检查。

**实现步骤**：

1. 读取该 `draftId` 的内存 `RevisionCheck`。若存在且 `baseTxid`、`authorBapId`、`epoch` 未变，且来自 `/content/revisions/{txid}` 创建前的同一检查，则直接作为打开检查结果，不重复请求；否则进入 `checking`。
2. `readContent(baseTxid)`：确认基版本可读（`data.markdown` 为字符串）、`authorBapId` 等于当前 BAP、`proof.signatureStatus === "valid"`；不满足归为 `unavailable`。
3. `readVersions(baseTxid)`：取首页并读取 `data.revision`；两处 `rootTxid` 不一致、`revision` 缺失、基版本状态不是 200，归为 `unavailable`。
4. 按 §1.3 结论表判定 `current`、`stale`、`parallel`，或 `incomplete`/`unverified`/`invalid` 对应的不可核实；`coverageIncomplete` 由 `meta.coverage` 任一覆盖位为 `false` 得出，只作提示，不改变结论。
5. 写入 `RevisionCheck` 并按 §4.4 更新页面；请求异常、超时（与代理一致的 25 秒）、5xx 归为 `failed`。

**数据流**：只调用两条内容 GET；不写 Journal、不调用钱包、不修改草稿。检查结论按 `draftId` 存在内存，进入签名前检查时重新计算。

**结论与界面**：

| 结论 | 页面表现 | Review | 草稿 |
| --- | --- | --- | --- |
| `current` | 正常编辑；覆盖不完整时显示“历史覆盖不完整，按当前已知最新版继续；发布时由服务端复核” | 允许 | 保留 |
| `stale` | “已有更新版本，请刷新后继续”，提供“打开最新版”“以最新版为基线新建草稿”“保留草稿” | 阻止 | 保留原基线 |
| `parallel` | “存在多个版本”，提供版本历史与旧版本阅读 | 阻止 | 保留 |
| 不可核实 | 说明作者、签名或关系未通过 | 阻止 | 保留 |
| `failed` | “暂时无法确认最新版本，发布前会再次检查”，提供重试 | 允许进入，签名前必再检查 | 保留 |

**草稿保留与重新应用**：

1. `stale` 时用户可打开最新版对照；原草稿继续留在工作台，标注“基线已过期”。
2. “以最新版为基线新建草稿”读取 `latestKnownTxid` 的正文，创建 `baseTxid` 与 `baseMarkdown` 为新值的新草稿；旧草稿不合并、不覆盖、不自动搬运正文。读取或写入失败时不创建草稿，保留原草稿并提示重试；同一基线已有活动草稿时直接打开该草稿。
3. `parallel`、不可核实与 `failed` 不提供“以最新版为基线新建”；并行文章冻结修订，直到产品与协议给出解决流程（§11）。

**异常与补偿**：检查期间编辑可用；检查失败不阻止编辑，只阻止签名；检查本身不产生费用；检查结果不跨草稿、不跨账户复用。

**验收**：`FE-01`、`FE-04`、`FE-05`；BDD `@ACC-09`、`@ACC-10`、`@REL-04`（旧版后继拒绝、缺失前版、竞争后继保留）。

### 5.2 签名前检查与发布

**前置**：Review 页已展示冻结正文；用户点击“签名并发布”。按钮进入 pending 后不重复触发。

**实现步骤**：

1. 核对快照：`epoch === state.epoch`、`authorBapId === state.bapId`、`savedRevision` 与草稿一致、`markdown` 与草稿一致；否则 `REVIEW_EXPIRED`。
2. 本地校验：正文非空、≤102400 UTF-8 字节；修订正文与 `baseMarkdown` 不完全相同，否则 `CONTENT_EMPTY`、`CONTENT_TOO_LARGE` 或本地 `REVISION_UNCHANGED`。
3. 身份校验：读取 `GET /identities/{bapId}`，要求 BAP ID 匹配、签名有效、资料完整、`kind` 缺失或不为 `unknown`；否则 `PUBLIC_IDENTITY_UNVERIFIED` 或 `ACCOUNT_CHANGED`。
4. 版本线检查：按 §5.1 同一判定重新执行；只有 `current` 继续，`stale`、`parallel`、不可核实停止，请求失败为 `REVISION_CHECK_FAILED`；覆盖不完整只记录提示。
5. 计算 `contentDigest`，登记 `reviewed` 与 `awaiting-wallet`，记录 `preparationAttempt`，请求钱包准备；核对 TxID、账户与输出后置 `signed`。
6. 广播：登记 `submissionAttempt` 与 `broadcasting`；回执 accepted 转 `submitted`，rejected 转 `failed`，无回执转 `broadcast-unknown`。
7. 同步：`POST /transactions/sync`；200/201 继续回读；202 保留待核实；网络或 5xx 转 `sync-pending`；409/422 按下表处理。
8. 回读：`GET /contents/{txid}` 逐项核对 `txid`、`authorBapId`、`markdown`、`contentDigest`、`revision.rootTxid`、`revision.previousTxid`、`proof.signatureStatus`；全部一致才置 `readbackVerified`。
9. 草稿清理：`draftCleanup` 置 `pending`，调用 `removePublished`；仅当草稿 id、正文、`savedRevision` 与快照一致且不脏时删除，否则保留并置 `retained`。

钱包调用边界：步骤 1～4 完成前不调用 `prepareTransaction`、`signHash` 或 `broadcastTransaction`；检查失败不登记操作、不进入钱包，因此不产生费用。

修订交易沿用标准 Post + AIP 脚本；修订时按既有实现携带 `ownword.revision`、`ownword.rootTxid`、`ownword.previousTxid` 三个 MAP 字段。前端只写这三个既有字段，不改名、不改位置、不新增或扩展私有字段。该兼容是[核心认知 §7.5](../../domain/content/核心认知-Content.md#75-contentrevision)登记的临时例外，迁移关闭后失效；迁移未关闭前不能声称协议合规或第三方互通（§11）。

**同步结果处理**：

| 情况 | 前端行为 |
| --- | --- |
| 200 / 201 | 视为业务记录已写入，继续内容回读 |
| 202 | 不视为发布成功；保留原交易，显示待核实 |
| 400 | 停止，保留操作与原文，展示原因；不重发同一错误体 |
| 409 `OPERATION_CONFLICT` | 停止，保留本地证据，提示交易归属冲突 |
| 409 `REVISION_CONFLICT` | 置 `failed` 并写入 `errorCode`；保留原交易与草稿；显示“已有更新版本，请刷新后继续”；不自动重签、不自动合并 |
| 422 `REVISION_UNCHANGED` | 置 `failed` 并写入 `errorCode`；保留原交易与草稿；显示“内容没有变化” |
| 422 其他错误 | 停止，保留操作与原文，展示原因 |
| 503、网络错误 | 可按同一 txid 重试，转 `sync-pending` |
| 回读不一致 | 标为 `sync-pending`，不显示已发布 |

409 与 422 可能发生在广播之后，结果页按修订冲突或内容无变化优先展示，不显示“已发布”，也不能声称未付费或未广播；两种结果都保留草稿与基线，不自动改写。

**异常与补偿**：钱包拒绝转 `cancelled`，草稿与 Review 保留；签名后取消不广播，已准备交易需钱包确认中止后才 `abandoned`；结果未知只查询、不新建交易；任何失败都不清理草稿。

**验收**：`FE-02`、`FE-03`、`FE-07`、`FE-08`；BDD `@ACC-07`、`@ACC-08`、`@ACC-10`、`@ACC-11`、`@REL-04`。

### 5.3 正文读取与版本历史

#### 5.3.1 正文页

**实现步骤**：

1. 校验路径 TxID 为 64 位小写 hex；否则按不存在处理。
2. 不带 `?version` 时读取该 TxID 的单条内容，确认 `data.markdown` 为字符串；不可读时进入不存在、失败或验证失败状态，不写成“未发布”。
3. 读取 `versions` 首页取得 `revision` 结论；分页只在需要选择最近同步版本或展示完整历史时继续。
4. 若 URL 带 `?version={versionTxid}`：校验为 64 位小写 hex 且出现在同根 `versions` 条目中；展示该固定版本，标注“历史版本”，提供“查看最新版”；不属于同根按不存在处理。
5. 若关系为 `valid` 且 `latestKnownTxid` 非空：展示该最新版；当 URL TxID 不是最新版时，提示“此链接指向历史版本，正文已显示最新版”，并提供 `?version={路径 TxID}` 的阅读入口。
6. 若关系为 `conflict`：从 `revision.branches` 的叶子中选择最近同步的一版展示；`branches` 为空时回退到全部已加载条目。选择规则：`firstObservedAt` 最大者优先；相同则 `revisionNo` 较大者；仍相同按 `txid` 升序仅保证渲染稳定。提示“存在多个版本”，给版本历史入口，不提供修订入口；分页未完成或时间全部缺失时展示当前可读版本并提示“无法确定最近同步版本”，不声称最新。
7. 若关系为 `incomplete`、`unverified`、`invalid`：展示当前可读版本，提示无法确认最新版，不提供修订入口；旧版本仍可读。

**展示规则**：

| 场景 | 展示版本 | 提示 | 修订入口 |
| --- | --- | --- | --- |
| 路径 TxID 是最新版本 | 最新版 | 无 | 作者且关系可核实 |
| 路径 TxID 是旧版本 | 最新版 | 已显示最新版，可阅读历史版本 | 作者且关系可核实 |
| `?version` 历史版本 | 指定旧版本 | 历史版本；并行时同时提示“存在多个版本” | 不提供 |
| 历史并行 | 最近同步的一版 | 存在多个版本 | 不提供 |
| 关系不可核实 | 当前可读版本 | 无法确认最新版本 | 不提供 |

**时间与版本号**：展示时间取展示版本的 `firstObservedAt`（服务端同步时间）；`proof.blockTime` 当前恒为 `null`，不作为时间来源。正文页的署名行、历史版本提示与切换控件都不显示 `revisionNo`。

**Proof 区域**：保留 TxID、签名地址与正文摘要；指向 `/api/v1/transactions/{txid}` 的原始交易链接随代理白名单移除而删除，不新增替代读接口（真实链上 proof 读取未关闭，§11）。

**作者入口**：作者在正文页看到修订入口的前提是关系可核实且 `displayTxid` 对应唯一最新版或可确定的最新版；`coverageIncomplete` 为 `true` 时入口旁注明覆盖不完整且发布时由服务端复核；`?version` 历史阅读态不提供修订入口。

**异常与补偿**：读取最新版失败（5xx、超时）显示加载失败与重试，不静默回退到旧版本冒充最新版，可提供历史版本入口；404、202、422 按各自状态展示，不合并为“不存在”。

#### 5.3.2 版本历史

**实现步骤**：

1. 以 `GET /contents/{txid}/versions` 为唯一来源，读取全部页并合并；按 `txid` 去重，保留服务端字段。
2. 排序：`revisionNo` 非空者按降序在前；同号按 `firstObservedAt` 降序；无版本号者排在已编号条目之后，再按 `firstObservedAt` 降序；仍相同按 `txid` 升序仅保证稳定。不得用本地时间、发布时间或交易 ID 覆盖 `revision` 结论。
3. 条目文案：版本号非空显示“第 N 版”；属于 `branches` 的条目显示“第 N 版（并行）”；版本号为空显示“版本号待核实”，并行叶子显示“版本号待核实（并行）”。
4. 时间：每条显示该版本的 `firstObservedAt`；为空显示“时间未知”。页头的查询时间使用 `meta.observedAt`，与版本时间分开标注。
5. 最新标记：只有 `revision.status === "valid"` 且 `latestKnownTxid === txid` 的条目显示“最新已知版本”；并行、不可核实时不显示。
6. 选中标记：当前正文实际展示的 TxID 标为“当前选择的版本”。正文页进入历史时通过前端内部参数 `?current={displayTxid}` 传递展示版本，不能只传 URL 原 TxID；该参数不进入后端契约，校验为 64 位小写 hex。
7. 并行：`branches` 中每个叶子都保留并标注“（并行）”；不提供“阅读分支 1/2”替代按钮，不提供选主、合并或删除。条目阅读动作使用 `/read/{item.txid}?version={item.txid}`。
8. 覆盖与分页：`meta.coverage` 任一覆盖位为 `false` 时显示“历史覆盖不完整，列表可能缺少版本”，不影响已返回条目的阅读；分页失败不清空已加载条目，显示重试，不写成“没有更多版本”。

**验收**：`FE-06`、`FE-09`、`FE-10`、`FE-11`；BDD `@ACC-09`、`@REL-03`、`@REL-04`。

### 5.4 取消、失败、未知与恢复

| 情况 | 处理 |
| --- | --- |
| 钱包拒绝签名 | 转 `cancelled`；草稿与 Review 保留，可重新 Review；不记录 TxID |
| 签名后用户取消 | 不广播；已准备交易只能经钱包中止，确认中止后才 `abandoned` |
| 广播超时或回执丢失 | `broadcast-unknown`；只允许查询，不允许重新准备 |
| 同步 202 或网络失败 | `sync-pending`；按同一 txid 重试，不重签 |
| 同步 409 `REVISION_CONFLICT` | `failed` + `errorCode`；保留原交易与草稿；显示冲突；不显示已发布；不自动重签 |
| 同步 422 `REVISION_UNCHANGED` | `failed` + `errorCode`；保留原交易与草稿；显示“内容没有变化” |
| 版本线检查失败 | `REVISION_CHECK_FAILED`；未签名；草稿保留；可重试 |
| 查询仍无法确认 | 保持 `broadcast-unknown` 或 `preparation-unknown`；只可继续查询，不自动允许重新 Review |
| 账户已变化 | `ACCOUNT_CHANGED`，旧 Review 与继续入口失效 |
| 本地存储失败 | 阻止签名与广播，保留当前页与原文 |

**恢复入口**：只使用本地 Journal、原交易、钱包准备记录与同一 txid 同步；不调用 `/api/v1/identity-operations/{id}` 或 `/api/v1/transactions/{txid}`。进入 `/content` 时：请求 origin 级 Web Lock `ownword-content-writer`，取得写锁者重载草稿与该作者最新操作，其他标签只读；浏览器不支持 Web Locks 或非安全上下文时保持只读；存在未终结操作时工作台与 Review 都显示恢复入口并禁止开始第二笔内容发布；刷新结果页只从 Journal 恢复，不自动弹钱包。

**`recover("query")` 顺序**：

1. 校验当前会话 BAP、账户公钥与 Journal 操作一致；不一致返回 `ACCOUNT_CHANGED`。
2. 已有 `broadcastReceipt.status = accepted` 且有 `rawTx`：按同一 txid 同步；200/201 后回读，202 保留待核实，409/422 按 §5.2 分类，网络或 5xx 保留 `sync-pending`。
3. 有 `rawTx` 与原 txid 但没有 accepted 回执：按同一 txid 同步（幂等）；201/200 后回读；202/409/422 按 §5.2 分类；网络失败保留原交易，不新建交易。
4. 没有 `rawTx`：调用钱包 `recoverPreparation`；返回已准备且 `broadcastState = accepted` 时按同一 txid 同步；返回未广播的 `prepared` 时置 `signed`，不自动广播；没有记录时保持 `preparation-unknown`。
5. 内容回读只在同步成功后进行；`GET /contents/{txid}` 的 404、202、422 不能证明交易未被网络接收，不能据此释放未知操作。
6. 已 `published` 且回读完成的操作只展示，不重复同步或广播；旧的模拟 Journal 记录只读，不作为可继续操作。

**`recover("continue")`**：只在 `signed` 且没有提交尝试时允许。先核对钱包原交易与 Journal 一致；修订操作再执行一次版本线检查，`current` 才广播同一原交易；检查失败、过期或并行时停止广播，保留原交易与草稿，不自动重签。

**`recover("abandon")`**：只在没有提交尝试、且钱包确认中止后结束；已提交或已有 accepted 回执的操作不能放弃，只能查询。

**账户切换与断开**：`ContentApp` 以 `state.epoch` 作为 `ContentWorkspace` 的 key，epoch 变化使页面状态（对话框、错误、列表、检查结果）重挂载清空，`workspace.setContext()` 切换作者并重载该作者草稿；旧身份未保存草稿仍在内存但不展示，刷新后丢失；旧 Review 因作者与 epoch 不匹配不可用；异步回调在写回前比较捕获的 epoch，旧账户的迟到响应被丢弃；Journal 中的操作保留原 `bapId`。断开走离开守卫，确认后结束会话并回到身份门禁，草稿与 Journal 保留在本机。

**验收**：`FE-03`、`FE-08`、`FE-12`；BDD `@ACC-07`、`@ACC-10`。

## 6. 接口设计

### 6.1 API 全景清单

前端只调用以下接口；请求与响应字段定义以后端实现设计为准，本节只记录前端用途、错误处理与契约边界。三条读侧 GET 的字段顺序、状态码与游标语义见[读取与投影实现设计 §5.3](../../domain/content/实现设计-Content-读取与投影-v0.1.0-20261203-1315.md)，错误码与错误信封见该文 §6.2。

| 编号 | 调用端 | 功能点 | Method | Path | 前端用途 | 错误处理 | 幂等 | 兼容说明 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| API-C1 | 写作门禁、签名前校验 | 读取身份解析 | GET | `/api/v1/identities/{bapId}` | 取 `kind`、`profile`、`signatureStatus` 判定可写 | 非 2xx 或读取失败按不可写处理，不进入钱包 | 只读 | `kind` 缺失或不为 `unknown` 即视为已查到；不再要求 `published`，不再按运行模式分支 |
| API-C2 | 编辑检查、Review、回读 | 单条内容 | GET | `/api/v1/contents/{txid}` | 基版本正文、作者、签名、修订结论、展示时间 | 仅 ≥500 抛错；200/202/404/422 返回响应体由页面分支处理 | 只读 | 字段与状态码不变；`proof.blockTime` 恒为 `null`，不作为时间来源 |
| API-C3 | 工作台已发布列表 | 作者内容列表 | GET | `/api/v1/contents?authorBapId=&cursor=&limit=` | 已发布 Tab 分页 | 非 2xx 统一抛 `ServiceError`，页面进入失败态 | 只读 | `limit` 取 1～50；游标由服务端给出；不按本地排序推断最新 |
| API-C4 | 编辑检查、正文页、版本历史 | 修订版本集合 | GET | `/api/v1/contents/{txid}/versions?cursor=&limit=` | 关系结论、叶子、版本条目、覆盖 | 任何非 2xx 抛错；404 也归失败 | 只读 | `revision` 是关系结论；`revisionNo` 只用于展示与排序，不作为版本入口 |
| API-C5 | 发布编排、恢复 | 同步原交易 | POST | `/api/v1/transactions/sync` | 登记已广播的内容交易 | 200/201 继续回读；202 待核实；409/422 按 §5.2；400/503 按 §5.2 | `Idempotency-Key = txid`；同 txid 重放返回 200 | 请求键恰为 `bapId`、`txid`、`rawTx`；响应只读 `bapId`、`txid`、`status`；新增 409 `REVISION_CONFLICT`、422 `REVISION_UNCHANGED` 两个错误码 |
| API-C6 | 阅读端、Review、工作台 | 作者头像资源 | GET | `/api/v1/assets/{txid}` | 头像 `b://` 地址渲染 | 非 2xx 降级为无头像，不影响正文 | 只读 | 契约不变，不属于本设计修改 |

### 6.2 同源代理与门禁

- 代理白名单只放行 `v1/identities/{bapId}`、`v1/transactions/sync`、`v1/assets/{txid}`、`v1/contents`、`v1/contents/{txid}`、`v1/contents/{txid}/versions`；删除后端读路由 `identity-operations/{id}`、`operations/{uuid}`、`transactions/{txid}` 的放行，旧路径返回 404 `NOT_FOUND`（`/content/operations/{uuid}` 是前端页面路由，不受影响）。
- 查询键：`contents` 只接受 `authorBapId`、`cursor`、`limit`，`versions` 只接受 `cursor`、`limit`；重复键、未知键、超过 2048 字符返回 400 `INVALID_REQUEST`。
- 方法：只有 `transactions/sync` 接受 POST 且只有它必须是 POST，其余 GET；不符返回 405。跨源 POST 返回 403 `ORIGIN_MISMATCH`；未配置上游返回 503 `SERVICE_UNAVAILABLE`；上游超时 25 秒，超时按检查失败处理。
- Identity 调用方使用同一代理；删除旧路径前先切换 Identity 恢复调用，避免发布窗口内残留 404（§9）。

### 6.3 错误码与文案映射

`contentError(code)` 只按 `error.code` 映射，不解析错误文案或非契约字段。带 `*` 的是前端本地类别，不是后端错误码。

| 错误码 | 页面分类 | 文案或处理 |
| --- | --- | --- |
| `REVISION_CONFLICT` | 修订冲突 | “已有更新版本，请刷新后继续”；保留草稿；提供最新版与版本历史入口 |
| `REVISION_UNCHANGED` | 内容无变化 | “内容没有变化”；保留草稿；返回编辑 |
| `REVISION_CHECK_FAILED`* | 检查失败 | “暂时无法确认最新版本，尚未签名。请检查网络后重试。”；保留草稿；不调用钱包 |
| `REVISION_UNVERIFIED`* | 修订不可核实 | 说明作者、签名或关系未通过；保留草稿；不创建修订 |
| `PUBLIC_IDENTITY_UNVERIFIED`* | 身份不可写 | “身份资料未就绪或签名未通过，请到身份页处理”；保留草稿；不调用钱包 |
| `REVIEW_EXPIRED`* | Review 过期 | 返回编辑重新检查 |
| `CONTENT_TOO_LARGE`、`CONTENT_EMPTY` | 提交前校验 | 保留正文，提示修改 |
| `ACCOUNT_CHANGED`* | 账户变化 | 旧 Review 与继续入口失效 |
| `OPERATION_CONFLICT` | 操作互斥 | 提示先处理未完成操作 |
| `LOCAL_STORAGE_REQUIRED`* | 本地存储失败 | 阻止签名与广播，保留页面 |
| `SIGNATURE_INVALID`、`BROADCAST_REJECTED` | 签名或广播失败 | 保留草稿与原交易，说明失败步骤 |
| `CONTENT_NOT_SYNCED`* | 待同步 | 保留原文，显示待核实 |
| `PREPARATION_UNSUPPORTED`、`PREPARATION_UNKNOWN`、`BROADCAST_UNKNOWN` | 钱包不可用或未知 | 不显示成功；未知只查询，不新建交易 |

未列入的错误落到通用失败文案。未知错误不得显示为成功、已取消或“未发布”。内容路径不再产生 `REVISION_COVERAGE_INCOMPLETE` 错误：覆盖不完整改为界面提示，不阻止发布。

### 6.4 契约边界

- 同步请求体额外或缺少键、幂等键与 `txid` 不一致时由后端拒绝，前端不自行降级为“无签名发布”。
- 同步响应的 `status` 只作记录，是否发布成功以内容回读为准；不读取 `broadcastMode`、`profile`、`profileDigest`。
- 409 `REVISION_CONFLICT` 的响应是否携带最新版 TxID 或分支列表未约定（§11）；前端需要最新版入口时重新读取 `versions`，读取失败只给版本历史入口。
- 前端不新增产品字段、状态或协议；新增错误码只有 `REVISION_CONFLICT`、`REVISION_UNCHANGED` 两个。
- 版本入口、去重与选中都使用 `txid`；`revisionNo` 只用于历史展示与排序。

## 7. 一致性与幂等

### 7.1 草稿基线不被静默改写

- `baseTxid`、`baseMarkdown` 在草稿生命周期内不因发现新版本、检查失败或发布拒绝而改写；任何换基线都必须创建新草稿。
- `revisionKey` 唯一索引保证同一基线在单浏览器最多一个活动修订草稿；新建同一基线的修订草稿时复用已有草稿。
- 发布拒绝、冲突、无变化与检查失败都不清理草稿；草稿清理只在回读成功且草稿未被改动时执行。
- 旧正文不自动合并到最新版；用户手动重新应用，界面提供最新版对照入口。

### 7.2 检查结果与快照失效

| 事件 | 失效对象 | 说明 |
| --- | --- | --- |
| 正文改动 | `ReviewSnapshot` | 版本线结论不失效；未变化判定需重新计算 |
| `savedRevision` 变化或保存失败 | `ReviewSnapshot` | 快照保存代数不一致即过期 |
| 作者或 epoch 变化 | `ReviewSnapshot`、`RevisionCheck`、页面状态 | 旧账户响应在写回前比较 epoch 后丢弃 |
| 草稿被替换或删除 | `ReviewSnapshot` | Review 页只保留“返回编辑” |
| 检查结论变为 `stale`、`parallel`、`unavailable` | `ReviewSnapshot` | 不再允许签名入口 |
| 点击“签名并发布” | 旧 `RevisionCheck` | 必须重新检查，不复用第一次结论 |

### 7.3 Journal 与同 txid 幂等

- 同一 `operationId` 只对应一次发布；`saveOperation` 在同一事务内写操作与账户入口，发现其他未终结操作返回 `OPERATION_CONFLICT`。
- 本地写入失败不进入钱包流程；进入钱包后每个阶段先登记再执行，避免重复准备或重复广播。
- 同一 txid 同步可重放：首次 201，重放 200；txid 已属其他 BAP 返回 409 `OPERATION_CONFLICT`。
- 结果未知只查询、不新建交易；`signed` 且无提交尝试才允许继续广播；已提交或已有 accepted 回执只能查询。
- 回读不一致不视为发布成功，保持 `sync-pending`，不清理草稿。

### 7.4 自动合并与跨设备锁

- 前端不做跨设备锁、不自动合并、不提供冲突解决界面；本浏览器的 origin 级 Web Lock 只用于同一浏览器多标签的写占用，不构成作者身份认证，也不阻止其他设备发布。
- 顺序场景下后到设备在打开检查或签名前检查时发现 `stale`，停止签名并保留草稿；即使绕过检查，后端 409 `REVISION_CONFLICT` 兜底并拒绝落库。
- 两个设备几乎同时发布时检查不是原子操作，交易可能已广播；这是已知边界（§11），不声称可完全避免，也不因此新增数据库唯一约束。

### 7.5 本地状态与服务端结论不一致

| 场景 | 权威 | 前端处理 |
| --- | --- | --- |
| 本地检查 `current`，同步返回 409 `REVISION_CONFLICT` | 服务端写侧 | 以 409 为准；置 `failed` + 冲突，保留原交易与草稿，不自动重签、不合并 |
| 覆盖不完整时检查放行，后端发现前版已有后继 | 服务端写侧 | 以 409 为准；按冲突处理，界面提示先核对再决定 |
| 本地检查失败但用户继续编辑 | 本地检查 | 允许编辑、进入 Review；签名前重新检查，失败即停止签名 |
| 回读字段与快照不一致 | 链上证据与投影 | 标为 `sync-pending`，不显示已发布，不清理草稿 |
| 历史并行但用户直接构造 `/content/revisions/{txid}` | 前端检查 | 创建前检查以 `parallel` 阻止，不创建草稿；已创建草稿的签名前检查同样阻止 |
| 服务端最新版与本地草稿基线不同 | 服务端读取 | 保留原草稿；提示已有更新版本；需要换基线时新建草稿 |
| 账户在流程中变化 | 会话 | 旧快照与旧检查失效；不把旧账户的迟到响应写入新账户状态 |

## 8. 决策记录

编号只在本文使用，不与后端实现设计或领域设计的决策编号对应。

| 编号 | 决策 | 选择 | 依据 | 影响 |
| --- | --- | --- | --- | --- |
| D-01 | 修改范围 | 前后端同轮修改；前端实现单线修订与签名前检查 | 用户 2026-12-03 决定第 1 条；验收清单 §1、§5 | 前端不能单独发布；§9 列出成对发布与回滚约束 |
| D-02 | 版本线数量 | 同一篇文章只允许一条版本线，一个前版最多一个后继，不允许 v2a/v2b | 决定第 2 条；核心认知 §7.5；领域设计 §7.5 | 前端只允许在唯一最新版上创建修订；多个叶子时冻结 |
| D-03 | 后到设备发布 | 顺序场景下拒绝；原草稿原样保留，打开最新版对照，用户手动重新应用，不自动合并 | 决定第 3 条；核心认知 §11 第 10 项；BDD `@ACC-10` | 需要“打开最新版”“以最新版为基线新建草稿”“保留草稿”三个动作；不提供合并界面 |
| D-04 | 并发边界 | 不考虑两个设备几乎同时发布；前端不做跨设备锁；极端并发是已知边界 | 决定第 4 条；验收清单 §8 | 不新增数据库唯一约束；签名前检查不是原子操作，冲突由后端 409 兜底 |
| D-05 | 检查时点 | 打开编辑页检查一次，点击“签名并发布”前再检查一次；两次都属于编辑流程 | 决定第 5 条；验收清单 `FE-01`、`FE-02` | Review 入口不新增第三次远程检查；第一次结果不能替代第二次 |
| D-06 | 检查失败 | 断网、超时、502/503 时停止签名，保留草稿，不调用钱包、不付费 | 决定第 6 条；`FE-03` | 检查必须在 `runTransaction` 之前；失败不登记操作 |
| D-07 | 过期修订 | 后端 409 `REVISION_CONFLICT`；提示“已有更新版本，请刷新后继续” | 决定第 7 条；`FE-08` | 结果页显示冲突，不显示已发布；原交易可能已广播，必须显示 TxID |
| D-08 | 正文未变化 | 后端 422 `REVISION_UNCHANGED`；提示“内容没有变化” | 决定第 7 条；`FE-07` | 本地先判定，后端兜底；不显示成功，不清除草稿 |
| D-09 | 历史并行 | 冻结修订、旧版可读；不选主、不合并、不删除 | 决定第 8 条；`FE-06`；BDD `@REL-04` | 正文页与历史页只展示与标注，不提供修订入口 |
| D-10 | 覆盖不完整 | 按“当前已知最新版”放行，界面注明；后端发现后继时兜底 | 决定第 9 条；`FE-05` | 覆盖标志不再阻止发布；只影响提示与最新版措辞 |
| D-11 | 版本号展示 | 只在版本历史显示；正文页始终显示最新版、不显示版本数字 | 决定第 10 条；`FE-09`、`FE-10` | 正文页与历史页需要不同的展示组件；历史是唯一显示 `revisionNo` 的位置 |
| D-12 | 无唯一最新版 | 正文页显示最近同步的一版并提示“存在多个版本” | 决定第 10 条；`FE-11` | 需要从 `versions` 分页选择最近同步版本；不可确定时只提示、不声称最新 |
| D-13 | 历史排序与标记 | 服务端同步时间排序；版本号降序、同号按同步时间降序；并行条目显示“第 N 版（并行）” | 决定第 10 条；`FE-09`；读取与投影实现设计 §5.3.4 | 排序键固定；`?current` 为前端内部参数，用于选中标记，不进入后端契约 |
| D-14 | 同步契约 | 只发 `bapId/txid/rawTx`；移除 `broadcastMode/profile/profileDigest` 响应依赖 | 决定第 11 条；读取与投影实现设计 §6.2；`FE-12` | 同步成功不等于发布成功，以内容回读为准 |
| D-15 | 恢复路径 | 移除 `/identity-operations/{id}`、`/transactions/{txid}` 调用与代理放行；恢复只用 Journal、原交易、同一 txid 同步 | 决定第 11 条；`FE-12` | 代理删除前需切换 Identity 调用方；旧路径返回 404 |
| D-16 | 门禁口径 | 写作门禁与签名前身份校验统一为：`kind` 缺失或不为 `unknown`、资料完整、签名有效 | 决定第 11 条；`FE-12` | 不再要求 `kind = published`；资料不完整仍阻止；`unknown` 进入身份设置 |
| D-17 | 版本线检查数据源 | `versions.data.revision` 作关系结论；单条读取只确认基版本可读、作者与签名有效 | 读取与投影实现设计 §5.3.5、§6.2 | 不按作者列表、发布时间或交易 ID 猜测最新；两处根不一致按不可核实 |
| D-18 | 阅读时间 | 使用服务端同步时间 `firstObservedAt`；`blockTime` 恒为 `null`，不作为时间来源 | 决定第 10 条；读取与投影实现设计 §4.6、§5.3.6 | 正文与历史时间一致；未知显示“时间未知”，不用本地时间补齐 |
| D-19 | 本地写占用 | 同一 origin 单写者；Web Locks 写占用，不是跨设备锁 | 决定第 4 条；领域设计 §7.5 | 其他标签只读；浏览器不支持 Web Locks 时保持只读，不伪造假互斥 |
| D-20 | legacy 修订字段 | 修订继续携带 `ownword.revision`、`ownword.rootTxid`、`ownword.previousTxid` 三个既有字段，不改名、不改位置、不新增、不扩展 | 核心认知 §7.5；2026-12-03 产品裁决的临时例外；读取与投影实现设计 §5.2.3 | 迁移关闭前可发布修订；不能声称协议合规或第三方互通；迁移关闭后停止使用 |

## 9. 影响面

| 类别 | 范围 | 处理与回滚 |
| --- | --- | --- |
| 页面与调用方 | `app/content-app.tsx`、`content-state.tsx`、`content-publication.tsx`、`content-revision.tsx`、`content-reader.tsx`、`content-history.tsx`、`app/content/[[...screen]]/page.tsx`、`app/read/[txid]/page.tsx`、`app/api/[...path]/route.ts` | 按 §5 流程改造；页面路由与白名单保持，不新增旧恢复路由 |
| 契约 | 新增 409 `REVISION_CONFLICT`、422 `REVISION_UNCHANGED`；同步请求三字段、响应三字段；旧恢复路由移除 | 与后端同批发布；回滚需前后端成对，单回滚前端会恢复四字段同步并再次不可用 |
| 本地数据 | `Draft` schema 不变；`ReviewSnapshot`、`RevisionCheck` 只在内存；Journal 增加冲突/无变化错误码；旧模拟记录保留 | 无本地数据迁移；旧模拟记录只读展示，不重新广播 |
| 测试 | `tests/content.test.mts`、`tests/content-api.test.mts`、`tests/content-publish.test.mts`、`tests/api.test.mts` 中的旧契约断言 | 随三字段、单模式、新错误码修正；真实 API 用例必须设置 `OWNWORD_API_TEST_URL`，跳过不算通过 |
| 发布与回滚 | 前端与后端同批；后端回滚到旧写侧前必须同时回滚前端 | 已发布内容行同列同形状，回滚不清理数据；已写入的新修订保持可读 |
| 已知不可逆 | 检查通过后到广播前出现新版本；或检查被绕过时作者可能已广播并付费，后端拒绝不退款 | 保留原交易与草稿，显示 TxID，按同一 txid 查询；不自动重签、不伪造成功 |

| 编号 | P0 阻塞项 | 影响 | 处置 |
| --- | --- | --- | --- |
| P0-1 | 代理删除旧恢复路径与 Identity 调用方切换不同步 | Identity 恢复与内容恢复在删除后请求 404 | 先切换 `identity-state` 与内容恢复调用，再删除代理白名单；同一版本发布 |
| P0-2 | 签名前检查与广播不是原子操作 | 检查通过后其他设备先发布，交易仍可能广播并付费 | 后端 409 兜底；界面按冲突处理并显示 TxID；不声称可避免（D-04） |
| P0-3 | 检查失败或绕过时可能已付费 | 交易已广播但投影拒绝，费用不可退 | 保留原交易与草稿，不自动重签；结果页不显示已发布（D-06、D-07） |
| P0-4 | 覆盖不完整时前端放行 | 后端可能发现前版已有后继或不可判定 | 界面注明；409 `REVISION_CONFLICT` 与不可判定错误分别处理，不冒充成功（D-10） |
| P0-5 | 前端单独回滚 | 恢复四字段同步与旧路由依赖，对当前后端直接失败 | 前后端成对发布与回滚；发布前确认后端写侧版本 |

## 10. 验收标准

### 10.1 口径与来源

验收以[Content 修订单线与签名前检查验收清单](../../contracts/acceptance/验收清单-Content修订单线与签名前检查-20261203-1813.md)的前端清单 `FE-01`～`FE-14`、[content.feature](../../contracts/acceptance/content.feature)的 10 个设计级场景与[核心认知 §11](../../domain/content/核心认知-Content.md#11-可验证验收)第 7～11 项为准。BDD 场景均为设计级断言，尚未接入执行器，本文不复制场景正文，只引用编号。

### 10.2 覆盖矩阵

| 验收来源 | 本文落点 | 通过判据 |
| --- | --- | --- |
| 核心认知 §11 第 7 项；`@ACC-07` | §5.2、§5.4 | 钱包拒绝后为 `cancelled`；草稿正文、作者不变；无 TxID |
| 核心认知 §11 第 8 项；`@ACC-08` | §5.2、§4.6 | 同步 200/201 且回读一致才显示已发布；确认状态独立，不声称已挖矿 |
| 核心认知 §11 第 9 项；`@ACC-09` | §5.1、§5.2、§5.3 | 只在唯一最新版上创建修订；新交易产生新版本；旧版本经 `?version` 固定可读 |
| 核心认知 §11 第 10 项；`@ACC-10`、`@REL-04` | §5.1、§5.2 | 旧版后继被拒绝；原草稿保留；最新版可对照；不自动合并 |
| 核心认知 §11 第 11 项；`@ACC-11` | §5.2 | 本地未变化判定与 422 均显示“内容没有变化”；不显示成功 |
| `@REL-03` | §1.3、§5.3 | 未归属内容不作为作者作品；不展示作者资料，不进入作者列表 |
| `@REL-04` 缺失前版 | §1.3、§5.1 | 关系不可核实时不声称唯一最新；不提供修订入口 |
| `@REL-04` 竞争后继 | §5.3 | 两版本都保留；无唯一最新；历史标注“（并行）”；冻结修订 |
| `@REL-04` legacy 例外 | §5.2、§8 D-20 | 新修订继续携带既有三字段；不新增、不扩展；迁移关闭后失效 |
| `FE-01` 打开编辑检查 | §5.1、§2.2 | 进入修订草稿即检查；各结论对应状态可见；检查期间不调用钱包 |
| `FE-02` 签名前检查 | §5.2 | 点击按钮后重新检查；`current` 才进入钱包准备 |
| `FE-03` 检查失败停签 | §5.2、§7.2 | 断网、超时、502/503 时零钱包调用；草稿保留；可重试 |
| `FE-04` 草稿保留与重新应用 | §5.1、§7.1 | 原草稿不被覆盖；提供最新版对照；手动重新应用；不自动合并 |
| `FE-05` 覆盖不完整 | §5.1、§5.2、§6.3 | 只提示，不阻止签名；409 时按冲突处理 |
| `FE-06` 历史并行 | §5.1、§5.3 | 显示“存在多个版本”；不显示修订入口；旧版本可打开；不选主 |
| `FE-07` 无变化 | §5.2 | 本地与 422 统一文案；不调用钱包；不显示成功 |
| `FE-08` 同步错误映射 | §5.2、§6.3 | 409/422 停止发布；保留原交易与草稿；不自动重签；`OPERATION_CONFLICT` 单独处理 |
| `FE-09` 版本历史 | §5.3.2 | 版本号只在历史；版本号降序、同号同步时间降序；并行标注；分页失败保留条目 |
| `FE-10` 正文页最新版 | §5.3.1 | 旧链接显示最新版并提示；`?version` 只读同根；正文无版本号；时间用 `firstObservedAt` |
| `FE-11` 无唯一最新 | §5.3.1 | 展示最近同步的一版并提示；无法确定时提示“无法确定最近同步版本”，不声称最新 |
| `FE-12` 契约对齐 | §1.4、§6、§2.2 | 三字段同步；不校验旧响应字段；旧路由 404；门禁口径统一 |
| `FE-13` 前端门禁 | §10.3 | typecheck、lint、build 通过；`npm test` 0 失败；真实 API 用例 0 失败 0 跳过 |
| `FE-14` 浏览器检查 | §10.3 | 桌面与 390px、中英文、浅色与深色；状态不只靠颜色；`role="alert"` |

### 10.3 验证方法与通过判据

在 `frontend/ownword-web` 执行：

```bash
npm run typecheck
npm run lint
npm run build
npm test
```

`npm test` 在没有 `OWNWORD_API_TEST_URL` 时会跳过真实 API 用例并可能以 0 退出；跳过必须逐条记录，不能记为通过。有可用后端时显式提供地址：

```bash
OWNWORD_API_TEST_URL=http://127.0.0.1:8080 \
  node --import tsx --test --test-isolation=none \
  tests/content-api.test.mts tests/content-publish.test.mts
```

通过判据：typecheck、lint、build 通过；单元测试 0 失败；真实 API 用例 0 失败且 0 跳过；任何跳过写明原因。浏览器检查按 `FE-14` 执行：编辑页四种检查状态、Review 停签且无钱包弹窗、正文页旧链接与历史版本提示、历史版本号与并行标记、无障碍状态表达；结果写入验收报告，不把设计文档当通过证据。

### 10.4 不验收边界

- 主网发布、确认数、真实链上 proof 与 `blockTime` 不在本设计验收范围。
- 公开媒体读取、历史并行版本的解决流程、Revision 公开协议迁移不验收，按 §11 保持未关闭。
- 两个设备几乎同时发布的原子保证不验收；只验证顺序场景下旧版发布被前端检查拦住并由后端 409 兜底。
- 设计级 BDD 场景不因本文覆盖矩阵勾选而视为通过。

## 11. 待确认与负责人

| 事项 | 状态 | 负责人 | 影响与关闭证据 |
| --- | --- | --- | --- |
| 极端并发下两设备同时发布 | 已裁决为已知边界，不纳入当前验收保证 | 产品与设计 | 签名前检查非原子；后端 409 兜底；不新增唯一约束，不阻塞单线实现 |
| 历史并行版本的解决流程（选主、合并、删除） | 未排期 | 产品与设计 | 当前只冻结修订并保留旧版可读；关闭需产品裁决与协议支持 |
| Revision 公开协议迁移（目标协议、字段映射、第三方解析、测试向量） | 未关闭 | Content 与 Contracts | 迁移关闭前只接受既有三字段，不新增、不扩展；关闭前不声称协议合规或第三方互通 |
| 公开媒体读取（格式、MIME、编码、载荷、归属、不可用状态） | 未关闭 | Content 与 Indexer | 阅读端媒体节点按源码文本展示；关闭前不提供媒体发布入口 |
| 真实链上 proof、`blockTime` 与主网确认 | 未验证 | Chain Query 与测试任务 | 阅读页只表达待确认或未知；不以 `blockTime` 冒充同步时间 |
| 跨浏览器草稿行为 | 未验证 | 前端实现 | 只在 Chromium 验证；不把单浏览器结果外推，支持范围在验收报告说明 |
| 旧模拟 Journal 记录 | 已知，保留只读 | 前端实现 | 内容路径单一 `mainnet`；旧记录不视为可继续操作，不重新广播，保留查看 |
| 409 `REVISION_CONFLICT` 响应细节（是否携带最新版 TxID 或分支） | 未约定 | Content 与 Contracts | 前端只依赖 `error.code`；需要最新版入口时重新读取 `versions`，失败只给版本历史入口 |
| 修订关系结论的产品命名与编号（读取侧 `valid/conflict/incomplete/unverified/invalid`） | 未关闭 | 核心认知维护人 | 前端按读取侧取值映射界面，不新增产品状态；命名统一不阻塞本文实现 |

上述事项均不作为本设计的阻塞项；未关闭项在验收报告中如实标注，不冒充通过。

## 12. 依据

- [核心认知 · Content](../../domain/content/核心认知-Content.md)：§6.1、§7.4、§7.5、§8、§9.3、§10.3、§11、§12。
- [共有核心认知](../../domain/核心认知-共有.md)：§5.1、§5.5、§6.3、§10.1、§10.8。
- [Content 领域设计](../../domain/content/领域设计-Content-v0.1.0-20261203-1315.md)：§6.5、§7.3～§7.6。
- [Content 读取与投影实现设计](../../domain/content/实现设计-Content-读取与投影-v0.1.0-20261203-1315.md)：§4.6、§5.3、§5.3.5、§6.2。
- [Content BDD 场景](../../contracts/acceptance/content.feature)：10 个设计级场景，标签 `@ACC-07`～`@ACC-11`、`@REL-03`、`@REL-04`。
- [Content 修订单线与签名前检查验收清单](../../contracts/acceptance/验收清单-Content修订单线与签名前检查-20261203-1813.md)：前端 `FE-01`～`FE-14`、验证命令、放行条件与不验收边界。
- [Frontend Identity v0.1.0 实现设计](../identity/实现设计-Identity-v0.1.0-20261202-165946.md)：会话 epoch、Journal、结果分类与恢复写法。
- [后端 Content 代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)：三条内容 GET、同步契约与错误码落位。
- [Content 重构计划](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md)：§6 三条读侧路径与 §8 E2E 批次。
- [Content 设计评审报告](../../domain/content/评审报告-Content-v0.1.0-20261203-1328.md)：契约与恢复路径差距来源。
- [v0.1.0 版本清单](../../versions/v0.1.0.yaml)：交付范围与门禁状态。
- 前端代码基线 `ownword-web` `feature/ownword-v0.2.0` @ `6f9bcca`：`app/content*`、`lib/content/*`、`lib/domain/{publish,journal,types}.ts`、`app/api/[...path]/route.ts`、`tests/content*.test.mts`。
