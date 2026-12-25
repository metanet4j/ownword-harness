# Content 完整时序图（现状）

## 1. 文档定位

本目录基于当前 `ownword-web`、`metanet4j-ownword` 代码、PostgreSQL DDL、生成态 OpenAPI 与 E2E 用例，梳理 Content 各功能点的时序。核心认知中的内容发布、修订、媒体、Tags、社交动作、评论与读取投影各有独立文档，另补充 `contents/sync` 落库与读取投影两条跨流程。

文中的图只画当前实现；设计文档中尚未落地的条款不画成现状。未实现或与设计有差距的地方，统一记录在各文档的“现状观察”和[现状观察与待确认](现状观察与待确认-20261225-140000.md)中，作为后续优化的输入。

`CT-01`～`CT-08` 是本目录的流程编号，用于索引，不是核心认知的 `F-ID`。

| 项 | 基线 |
| --- | --- |
| 前端 | `_task/fronted-worktree/feature/v1.0.0/ownword-web`，分支 `feature/v1.0.0`，HEAD `0783726bc75d0c227daed2e8dca90a63f147e385`（detached HEAD） |
| 后端 | `_task/backend-worktree/feature/v1.0.0/metanet4j-component`，分支 `feature/v1.0.0`，HEAD `1b06306db8cdb11361a86fab487b17470b31acc8`（detached HEAD） |
| 行为证据 | `frontend/ownword-e2e`，HEAD `ce7a6b07a249f259f59cee37fb4b47e01a2fe82c`；E2E 后端以 `--spring.profiles.active=mock` 启动 |
| 核心认知 | [核心认知-Content](../核心认知-Content.md)、[核心认知-共有](../../核心认知-共有.md) |
| 领域与实现设计 | [Content 领域设计 v1.0.0](../领域设计-Content-v1.0.0-20261219-120000.md)、[Content 读取与投影实现设计](../实现设计-Content-读取与投影-v0.1.0-20261203-1315.md)、[后端 v1.0.0 实现设计](../../../backend/content/实现设计-Content-v1.0.0-20261219-121500.md)、[前端 v1.0.0 实现设计](../../../frontend/content/实现设计-Content-v1.0.0-20261219-121500.md)、[Review 无快照改造说明](../../../frontend/content/改造说明-Review无快照-20261218-170000.md)、[统一幂等改造方案](../../../backend/content/改造方案-Content统一幂等-20261217-132934.md) |
| 契约 | [Contracts v0.2.0](../../../contracts/content/Contracts-Content-v0.2.0-20261217.md)、[Contracts v0.3.0](../../../contracts/content/Contracts-Content-v0.3.0-20261219-121500.md)、[Content BDD](../../../contracts/acceptance/content.feature)、[Generated OpenAPI v1.0.0](../../../contracts/openapi/ownword-generated-v1.0.0-20261219.yaml) |
| 编写规范 | [时序图编写规范](<../../../../../../standard/engineering/sequence-diagram.md>) |

## 2. 功能点与文档索引

| 流程 | 文档 | 当前实现程度 |
| --- | --- | --- |
| `CT-01` 草稿与内容发布 | [草稿与内容发布](01-草稿与内容发布-20261225-140000.md) | 已实现；草稿只存 IndexedDB，Review 当前值，钱包准备/广播后调用 `POST /api/v1/contents/sync` |
| `CT-02` 修订与版本线 | [修订与版本线](02-修订与版本线-20261225-140000.md) | 已实现；修订草稿记录 `baseTxid`/`rootTxid`，写侧按关系结论拒绝冲突与未变化，读侧保留并行与不完整提示 |
| `CT-03` 媒体发布与引用 | [媒体发布与引用](03-媒体发布与引用-20261225-140000.md) | 已实现；媒体字节与本地资料存 IndexedDB，独立 Post 发布，文章只插入已发布媒体 |
| `CT-04` Tags | [Tags](04-Tags-20261225-140000.md) | 已实现；独立 `MAP ADD tags ... \| AIP ...` 输出，`content_tag` 投影，标签查询与 Tags-only 修订 |
| `CT-05` 社交动作 | [社交动作](05-社交动作-20261225-140000.md) | 已实现；Like/Unlike/Repost 写 `social_action`，Reply 走内容同步并写 `content_reply` |
| `CT-06` 评论读取 | [评论读取](06-评论读取-20261225-140000.md) | 已实现；最多 3 层，根与二级可回复，三级只读，三级回复展平为兄弟节点 |
| `CT-07` 内容同步落库 | [内容同步落库](07-内容同步落库-20261225-140000.md) | 已实现；`POST /api/v1/contents/sync` 统一 200，`CONTENT_SYNC` 幂等，写入门禁、协议、归属、修订与投影 |
| `CT-08` 读取与投影 | [读取与投影](08-读取与投影-20261225-140000.md) | 已实现；单条、作者列表、版本、媒体字节、标签、社交摘要/评论/Repost/作者流均只读本地投影 |
| 跨流程观察 | [现状观察与待确认](现状观察与待确认-20261225-140000.md) | 代码核对得到的差距与待裁决项 |

## 3. 参与方与真实边界

| 参与方 | 真实边界与入口 |
| --- | --- |
| 用户 / 读者 | 浏览器中的页面操作；写作入口 `/content`、`/content/drafts/{id}`、`/content/drafts/{id}/review`、`/content/operations/{txid}`、`/content/revisions/{txid}`；媒体入口 `/media`、`/media/{id}`；阅读入口 `/read/{txid}`、`/read/{txid}/history`、`/share/{txid}`；标签入口 `/tag/{tag}`；公开主页 `/u/{bapId}` |
| Yours Wallet | 扩展 CWI（`window.CWI`）或本地官方核心测试钱包进程；前端经 `WalletProvider` 调用；测试钱包服务实现见 `frontend/ownword-e2e/src/wallet/server.ts` |
| OwnWord Web | 浏览器内的 `ownword-web` 页面与状态容器；内容编排入口 `app/content-state.tsx`、`app/content-app.tsx`、`lib/content/publish.ts`、`lib/content/workspace.ts`、`lib/content/media.ts`、`app/media-state.tsx` |
| ownword-web 同源代理 | Next.js 路由 `/api/v1/[...path]`、`/api/wallet`、`/api/wallet/rpc`；按 `OWNWORD_API_URL`、`OWNWORD_TEST_WALLET_URL` 转发 |
| OwnWord API | `metanet4j-ownword`：`ContentController`、`ContentSyncController`、`SocialController`、`SocialSyncController` 及 Content/Social 用例 |
| PostgreSQL | 逻辑库 `bap_user`；Content 主链路读写 `bsocial_tx_record`、`content_tag`、`content_reply`、`social_action`、`idempotency_record`、`bap_id`、`bap_signer`、`identity_availability_event` |
| 浏览器 IndexedDB | `ownword-content-drafts` v1 的 `drafts` store；`ownword-media` v1 的 `blobs` 与 `media` store；按 BAP 隔离 |
| 浏览器 localStorage | 回复草稿键 `ownword-reply-draft:{bapId}:{targetTxid}` |
| `@1sat/actions` | 运行在 ownword-web 浏览器上下文的客户端库，不是独立服务；当前用于 `computeBapId`、`executeTrackedAction` 等；Content 发布通过 `WalletProvider#prepareTransaction` 间接调用 |
| BSV 主链 / MockServices | 钱包的广播目标；后端不持有广播通道。模拟模式使用官方核心测试钱包的隔离 MockServices |
| 公共索引 / 链上查询 | 当前 Content 主链路未调用；Proof 与确认字段只取本地快照，缺失为 `null`；不实时查链 |

## 4. 读图约定

- 浏览器发出的所有 HTTP 请求先到 ownword-web 的同源代理，再由代理转发到 OwnWord API 或测试钱包。主时序保留这一跳；细分时序按需要重复。
- 钱包统一归入 `Yours Wallet` 这一逻辑边界。模拟模式下每个 CWI 方法经 `/api/wallet/rpc` 转发到本地官方核心测试钱包；live 模式直接调用扩展的 `window.CWI`。两类传输的差异见各文档的钱包细分图。
- 钱包负责构造资金输入、签名与广播交易；后端只解码已签交易、验签和写投影，不构造、不签名、不广播。当前 Content 的 B/MAP/AIP/Tags 输出脚本由前端 `lib/content/protocol.ts` 组装，再交给钱包适配器；`@1sat/actions` 是浏览器上下文客户端库，不是独立服务。
- 数据库箭头写具体表名。`SyncContentUseCaseImpl` 带 `@Transactional`，内容行、Tags 与评论树在同一事务内写入；`idempotency_record` 在控制器返回前单独登记，不与内容投影同事务。社交动作写 `social_action` 为单表写入。
- 内容写入口为 `POST /api/v1/contents/sync`，请求体恰好为 `{bapId, rawTx}`，`txid` 由服务端解码派生；成功统一 `200`，错误为 `400/409/422/503`，没有 `201/202`。读侧 `202` 只表示作者未归属或修订关系不完整，不表示链上确认中。
- 社交写入口为 `POST /api/v1/social-actions/sync`，请求体恰好为 `{bapId, rawTx}`，成功统一 `200`；重复 Repost 返回 `409 REPOST_CONFLICT`。当前该入口未接入身份写入门禁。
- 当前前端不保存 Review 快照、操作日志、rawTx 或恢复材料；页面只保留当前输入与当前解析结果。图里不画 Journal、待完成状态或本地恢复步骤。
- 所有消息的两行文本遵循“业务动作 + 唯一入口”；返回消息只保留关键业务结果。主时序不超过 12 条消息，超过时拆成主时序与细分时序。

### 4.1 参考版本与钱包边界

- **参考版本**：BAP 0.3.7（commit `c732cfc`）、Yours Wallet 5.1.1（commit `ccdd6f4`）、Yours Wallet 依赖 `@1sat/actions 0.0.235`（`1sat-sdk-yours` commit `be69d54`）；`1sat-sdk` 最新 master 为 `bd71384`（`@1sat/actions 0.5.1`），OwnWord 当前仍使用 `0.0.221`。
- **钱包根密钥与 BAP ID**：Yours Wallet 从助记词按 BIP32 `m/0'/236'/0'/0/0` 派生 `identityWif`；`identity-0` / `identity-1` / `identity-N` 是钱包根密钥通过 BRC-100 `KeyDeriver` 派生的兄弟密钥（`protocolID=[1,"sigma"]`、`keyID="identity-N"`、`counterparty="self"`）。BAP ID 为 `Base58(RIPEMD160(SHA256(identity-0 地址)))`。详见 [Identity 时序图 README §4.1](../../identity/时序图-Identity-完整流程/README.md#41-身份密钥派生约定与-yours-wallet-对齐)。
- **`@1sat/actions` 的图示角色**：它运行在 ownword-web 浏览器上下文，不是独立服务；时序图把它作为实现参与方列出，用于区分协议计算与钱包 CWI 调用。Content 发布当前通过 `WalletProvider#prepareTransaction` 间接调用 `executeTrackedAction`，AIP 签名通过 `WalletProvider#signHash` 调用钱包 `createSignature`。
- **live 扩展限制**：`createCwiWalletProvider` 在没有 `prepareWithoutBroadcast` 覆盖时令 `canPrepare = (broadcastMode === "simulated")`；`connectWallet` 未为 live 传入覆盖值。Content、媒体与 Social 发布都要求 `session.capabilities.prepareWithoutBroadcast`，因此当前完整发布链路只在 simulated 官方核心测试钱包路径成立；live 扩展会在准备阶段抛 `PREPARATION_UNSUPPORTED`。见 [现状观察](现状观察与待确认-20261225-140000.md#1-钱包执行与前端边界)。

## 5. 模块核心约定

- **草稿**：Content 草稿保存在 IndexedDB `ownword-content-drafts` v1 的 `drafts`，按 `authorBapId` 隔离；字段为 `id`、`authorBapId`、`markdown`、`tags`、`updatedAt`、`baseTxid`、`baseMarkdown`、`rootTxid`。修订草稿以 `revisionKey = authorBapId:baseTxid` 唯一索引约束。Review、发布操作与恢复材料不落盘。
- **发布成功**：以钱包广播成功且 `POST /api/v1/contents/sync` 返回 `200` 为准；不要求 `MINED`。同步失败直接显示错误并保留草稿，不保存原交易操作记录，不提供同 TxID 重试；重新发布会生成新交易。
- **修订单线**：同一篇文章只允许一条版本线；新修订必须基于当前唯一最新版。写侧按关系结论判定：关系 `invalid`、没有作者归属、没有唯一最新叶子（含历史并行 `conflict`）时阻止；历史覆盖不完整（`incomplete`）本身不阻止，存在唯一最新叶子时按当前已知最新放行。前端不预检版本线，收到 `422 REVISION_CONFLICT` 后保留草稿并提示最新版。
- **媒体**：媒体是独立标准 Post，不新增 Media 表或写 API；本地标题、备注、原始文件名只存 IndexedDB，不作为公开元数据。仅已发布媒体可以插入文章；图片使用 Markdown 图片语法，音视频使用普通链接。公开 URL 模板为图片 `https://{publicOrigin}/api/v1/contents/{txid}/media`、音视频 `https://{publicOrigin}/share/{txid}`。
- **Tags**：通过额外的 `MAP ADD tags ... | AIP ...` 输出发布，不进入 Markdown 正文；空集合不产生输出；最多 5 个，每个 1～24 个 Unicode 字符，去首尾空白、忽略大小写去重。旧 Revision 标签不被新版本覆盖；标签查询混合文章与媒体。
- **社交动作**：Like/Unlike/Repost 使用标准 `MAP SET app=ownword type like|unlike|repost tx <txid> | AIP ...`；Reply 是带 `context tx tx <txid>` 的标准 Post。Like/Unlike 保留历史，最新动作决定当前态度；Repost 不提供撤销，同一 BAP 对同一目标只允许一个有效 Repost。
- **评论树**：最多 3 层，根评论与二级评论可回复，三级评论只读；对第三层的回复保留真实 `replyToTxid`，展示为同一第二层父节点下的第三层兄弟节点，不产生第四层。评论总数包含全部层级。
- **读取**：内容读取只读本地 `bsocial_tx_record` 投影，不实时查链；Proof 与确认字段取自本地快照，缺失时显示 `-` 或省略；链上查询失败不改变业务状态。`coverage` 当前固定为 `incomplete`，只作提示，不作发布门禁。
- **身份门禁**：前端 `identityProblem` 检查销毁、停用、可用性未知与资料完整性；后端 `IdentityWriteGate` 当前只接入 `transactions/sync` 与 `contents/sync`。`SocialSyncController` 未注入门禁。

## 6. 当前实现摘要

- **内容发布**：`/content` 工作台创建/导入草稿，编辑后 800ms 去抖保存到 IndexedDB；Review 只展示当前草稿与当前身份，点击“签名并发布”时读取当前草稿，校验非空、102400 字节上限、账户与身份，构造 `B + MAP(type=post) + AIP` 输出，经 `WalletProvider#prepareTransaction` 准备、`broadcastTransaction` 广播，再调用 `POST /api/v1/contents/sync`；成功后仅当草稿正文与标签未变化时删除草稿，跳转 `/content/operations/{txid}` 只读回执。
- **修订**：阅读页在作者本人、非媒体、最新版、非并行/未知、作者未销毁时显示“创建修订”；`/content/revisions/{txid}` 读取当前内容并创建修订草稿，写入 `baseTxid`、`baseMarkdown`、`rootTxid` 与当前 Tags；发布时携带 legacy `ownword.revision`、`ownword.rootTxid`、`ownword.previousTxid` 字段，由后端 `ContentRelations` 判定冲突、未变化与非法关系。
- **媒体**：`/media` 与内容工作台 Media 标签共用媒体库；上传逐文件校验 MIME/大小并写入 `ownword-media` 的 `blobs` 与 `media`；媒体详情保存本地标题/备注/Tags，发布时写 `publishing` 状态，经钱包准备/广播与 `contents/sync` 后写 `published` 与 `txid`；失败回到 `draft`。编辑器“插入媒体”只列出已发布媒体，按类型生成公开 Markdown 链接。
- **Tags**：编辑器与媒体详情共用 `TagsField`，规范化后随草稿/媒体保存；发布时若 Tags 非空追加第二个 OP_RETURN `MAP ADD tags ... | AIP ...`；后端 `PostProtocol` 校验 Tags 输出与签名者归属，写入 `content_tag`；`GET /api/v1/contents?tag=` 按 `tag_key` 查询文章与媒体混合分页。
- **社交动作**：正文页 `SocialActionBar` 读取 `/api/v1/contents/{txid}/social` 摘要；Like/Unlike/Repost 打开当前值 Review，经钱包准备/广播后调用 `POST /api/v1/social-actions/sync`；Reply 复用内容发布链路，带 `replyTo` 调用 `POST /api/v1/contents/sync`，后端同时写 `bsocial_tx_record` 与 `content_reply`。
- **评论读取**：`CommentList` 分页读取根评论并递归读取子评论，展示最多 3 层；第三层 `canReply=false`；对第三层的回复由后端 `applyReply` 展平为同一第二层父节点下的第三层兄弟节点。
- **同步落库**：`ContentSyncController` 先校验键集、`bapId`、写入门禁、`rawTx` 形态与长度，再派生 `txid`、查 `idempotency_record`；未命中时调用 `SyncContentUseCaseImpl` 解析协议、归属、修订校验与投影写入，最后登记 `CONTENT_SYNC` 幂等记录并返回 `200`。
- **读取投影**：`ContentController` 提供单条、作者/标签列表、版本列表与媒体字节；`ReadContentUseCaseImpl` 以 `bsocial_tx_record` 为唯一内容来源，批量读 `bap_id` 作者资料，`ContentRelations` 计算修订关系；`SocialController` 提供社交摘要、评论、Repost 列表与作者合并流。
- **E2E 证据**：`content-core`、`content-revisions`、`media-acceptance`、`tags-acceptance`、`social-acceptance`、`social-reads` 覆盖发布、取消、同步失败、幂等、修订冲突/未变化/并行/不完整、媒体发布/插入/删除保护、Tags 输出/查询/修订、Like/Unlike/Reply/Repost、三层评论与作者流；后端以 `mock` profile 运行，钱包为本地官方核心测试钱包。

## 7. 验证范围与未验证项

- 已核对：当前前后端源码、DDL、SQL 仓储、生成态 OpenAPI、Content BDD 与 E2E 验收用例；本目录 PlantUML 图逐张用本地 PlantUML 无头渲染并检查 Markdown 链接、锚点与表格列数。
- 未重新执行：浏览器实际操作、前端单元测试、后端测试、E2E、真实钱包扩展、主网广播、公共索引查询与 reorg 实验。E2E 用例只作为当前行为和调用边界的证据引用，不表示本任务重新运行通过。
- 未覆盖：Artifact、Relationship、Explorer、Supporting 的完整业务时序；仅在与 Content 读写边界、身份门禁和归属相关时引用其入口与表。真实生产部署的网关、代理超时和外部索引差异不在本文范围。
