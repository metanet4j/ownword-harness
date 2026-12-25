# Explorer 完整时序图（现状）

## 1. 文档定位

本目录基于当前 `ownword-web`、`metanet4j-ownword` 代码、PostgreSQL DDL、生成态 OpenAPI 和 E2E 用例，梳理 Explorer 各功能点的时序。核心认知中的精确查找、公开主页、公开详情、标签结果与偏好设置分别成文；跨流程的现状差距汇总到[现状观察与待确认](现状观察与待确认-20261225-140000.md)。

文中的图只画当前实现；设计文档中尚未落地的条款不画成现状。未实现或与设计有差距的地方，统一记录在各文档的“现状观察”和汇总文档中，作为后续优化的输入。

| 项 | 基线 |
| --- | --- |
| 前端 | `_task/fronted-worktree/feature/v1.0.0/ownword-web`，分支 `feature/v1.0.0`，HEAD `0783726bc75d0c227daed2e8dca90a63f147e385`（detached HEAD） |
| 后端 | `_task/backend-worktree/feature/v1.0.0/metanet4j-component`，分支 `feature/v1.0.0`，HEAD `1b06306db8cdb11361a86fab487b17470b31acc8`（detached HEAD） |
| 行为证据 | `frontend/ownword-e2e`，HEAD `ce7a6b07a249f259f59cee37fb4b47e01a2fe82c`；E2E 后端以 `--spring.profiles.active=mock` 启动 |
| 核心认知 | [核心认知-Explorer](../核心认知-Explorer.md)、[核心认知-共有](<../../核心认知-共有.md>) |
| 领域与实现设计 | [Explorer/Find 前端实现设计](../../../frontend/explorer/实现设计-Explorer与Find-v1.0.0-20261219-124500.md)、[E2E 数据几何与视觉设计](../../../frontend/explorer/E2E设计-v1.0.0数据几何与视觉-20261219-124500.md) |
| 契约 | [Explorer BDD](../../../contracts/acceptance/explorer.feature)、[Generated OpenAPI v1.0.0](../../../contracts/openapi/ownword-generated-v1.0.0-20261219.yaml) |
| 编写规范 | [时序图编写规范](<../../../../../../standard/engineering/sequence-diagram.md>) |

## 2. 功能点与文档索引

| 功能/流程 | 文档 | 当前实现程度 |
| --- | --- | --- |
| 完整 BAP ID 精确查找 | [完整 BAP ID 精确查找](完整BAP-ID精确查找-20261225-140000.md) | 已实现；前端组合公开身份、Artifact 库存与详情，不访问公共索引；Current Artifact 读取与后端结构不匹配 |
| Inscription Number 查找与关联解析 | [数字 ID 查找与关联解析](数字ID查找与关联解析-20261225-140000.md) | 已实现；编号源按 profile 接入，默认 profile 恒返回待核实 |
| 编号格式、前导零与超范围 | [编号格式与前导零超范围](编号格式与前导零超范围-20261225-140000.md) | 已实现；前端本地规范化，后端与代理重复校验 |
| Find 结果展示与偏好 | [Find 结果展示与偏好](Find结果展示与偏好-20261225-140000.md) | 已实现；结果状态、复制、跳转、语言与主题 Cookie |
| 公开主页、公开详情与标签结果 | [公开主页与公开详情读取](公开主页与公开详情读取-20261225-140000.md) | 已实现；只读本地投影，读取失败保留已加载内容 |
| 跨流程观察 | [现状观察与待确认](现状观察与待确认-20261225-140000.md) | 代码核对得到的差距与待裁决项 |

## 3. 参与方与真实边界

| 参与方 | 真实边界与入口 |
| --- | --- |
| 访客或用户 | 浏览器中的页面操作；Find 入口 `/artifacts/find`，公开主页 `/u/{bapId}`，公开详情 `/read/{txid}` 与 `/share/{txid}`，标签结果 `/tag/{tag}` |
| OwnWord Web | 浏览器内的 `ownword-web` 页面与状态容器；Find 编排入口 `app/artifacts-state.tsx`、`app/artifacts/_components/Lookup.tsx`、`lib/artifact/lookup.ts`、`lib/artifact/api.ts`；公开页入口 `app/u/_components/PublicHomepage.tsx`、`app/content-reader.tsx`、`app/tag/_components/TagResultsScreen.tsx` |
| ownword-web 同源代理 | Next.js 路由 `/api/v1/[...path]`；按 `OWNWORD_API_URL` 转发，路径与查询参数白名单见 `app/api/[...path]/route.ts` |
| OwnWord API | `metanet4j-ownword`：`ArtifactController`、`IdentityController`、`ContentController`、`SocialController`、`RelationshipQueryController` 及各自读用例 |
| PostgreSQL | 逻辑库 `bap_user`；Explorer 读取 `bap_id`、`bap_signer`、`identity_availability_event`、`identity_destruction_event`、`artifact_projection`、`artifact_number_observation`、`artifact_binding`、`artifact_transfer`、`bsocial_tx_record`、`social_action`、`content_reply`、`content_tag`、`relationship_event` |
| 编号源 | 数字 ID 查找的上游：配置 `OWNWORD_LEGACY_1SAT_BASE_URL` 时为 legacy 1sat-server；`mock` profile 下为同进程 `/mock/1sat/api`；`demo` profile 下为固定夹具；未配置时为 `PendingInscriptionNumberQuery`，不访问上游 |
| 受控内容源 | Artifact 缩略图内容读取的上游；配置 `OWNWORD_CONTENT_BASE_URL` 时由 `HttpArtifactContentReader` 读取 `contentUri`，未配置时返回空并按 502/415 降级 |
| 浏览器本地存储 | 语言与主题偏好写入 Cookie `ownword-locale`、`ownword-theme`；公开主页与标签结果用 `sessionStorage` 保存筛选、分页与滚动位置；Find 结果只在页面内存中保留 |
| 公共索引 / 链上查询 | 当前 Explorer 主链路没有调用 `OneSatPublicBapReader`、WhatsOnChain 或任何公共索引；Find 与公开读取只读 OwnWord API 的本地投影 |

## 4. 读图约定

- 浏览器发出的所有 HTTP 请求先到 ownword-web 的同源代理，再由代理转发到 OwnWord API。主时序保留这一跳；细分时序按需要重复或注明省略。
- 数字 ID 查找的编号源是 OwnWord API 的后端适配器，不是浏览器直连。默认 profile 不配置上游，`PendingInscriptionNumberQuery` 恒返回空，查找结果为 `202 UNVERIFIED`；`mock` profile 使用同进程 mock 链，编号从 `900000` 起；`demo` profile 使用固定夹具。
- 数据库箭头写具体表名。一次逻辑读取可能分多次读不同表，各文档说明它们是否在同一请求内。
- 当前前端不保存 Find 的 Review 快照、操作日志或恢复材料；Find 结果只在当前页面内存中保留，刷新或账户切换后丢弃。图里不画 Journal、待完成状态或本地恢复步骤。
- Find 页面不需要连接钱包；BAP ID 与数字 ID 查找都是公开读取。钱包连接状态只影响公开主页的关系操作与内容写操作。
- Explorer 的 Find 与公开读取不调用 `@1sat/actions`、Yours Wallet 或钱包 CWI；这些参与方只在 Identity、Content、Artifact 的写入流程中出现。Explorer 只读本地投影，不验签、不落库；后端验签落库属于各上下文的同步流程。
- 所有消息的两行文本遵循“业务动作 + 唯一入口”；返回消息只保留关键业务结果。
- 分支条件使用业务条件，例如“身份已销毁”“编号源未命中”“Current 存在”，不写代码判断表达式。

## 5. 当前实现摘要

- Find 页面由 `/artifacts/find` 进入，输入同时接受完整 BAP ID 与 Inscription Number。前端用 `bapIdPattern`（20～64 位 Base58 字符）判定模式：匹配时走 BAP ID 查找，否则走数字 ID 查找。
- BAP ID 查找先调用 `GET /api/v1/identities/{bapId}` 读取公开身份，再按身份结论决定展示销毁、不可用、待核实、未找到或继续读取 Artifact 库存。身份已发布时调用 `GET /api/v1/artifact-inventory?bapId=` 读取 Current，再按需读取 `GET /api/v1/artifacts/{inscriptionId}` 补充名称、编号与缩略图；当前后端 `current` 为扁平结构，前端读取 `current.artifactRef` 取不到 Current，见[现状观察 #1](现状观察与待确认-20261225-140000.md#1-bap-id-查找读取库存-current-与后端扁平结构不匹配)。
- 数字 ID 查找先在前端规范化输入；前导零返回可修正的 `INVALID_INPUT` 与规范形式，不静默改写。规范数字调用 `GET /api/v1/artifacts/by-number/{number}`，后端经编号源定位铭文，再读取 `artifact_projection` 与 `artifact_binding` 的 ACTIVE 关联，返回 `FOUND`、`UNASSOCIATED` 或 `202 UNVERIFIED`。前端随后读取 Artifact 详情补充名称与编号，并在有关联身份时单独读取公开身份。
- Find 结果状态包括 `FOUND`、`UNASSOCIATED`、`UNVERIFIED`、`NOT_FOUND`、`INVALID_INPUT`、`SERVICE_ERROR`，BAP 模式另有 `DESTROYED`、`UNAVAILABLE`。结果身份区与身份详情使用同一字号与间距；1440 内容轴 960px，390/320 满宽且无横向溢出。
- 公开主页 `/u/{bapId}` 并行读取公开身份、作者合并流、Artifact 库存/详情与关注/粉丝人数；作者合并流由后端合并 Content 与 Repost。公开详情 `/read/{txid}` 读取内容投影、版本首页、社交摘要与评论树；媒体、Tags、Proof 与评论失败不隐藏正文。标签结果 `/tag/{tag}` 读取 `GET /api/v1/contents?tag=`。
- 语言默认英文，可切换 `zh-CN`；主题支持 Light 与 Dark。偏好写入 Cookie，由 Next.js 服务端 `layout.tsx` 读取后设置 `html lang` 与 `data-color-scheme`，不经过后端。
- 当前 BAP ID 查找在真实后端下不会展示 Current Artifact：前端读取 `current.artifactRef`，而后端 `InventoryView.current` 是扁平 `BindingSummary`。详见[现状观察](现状观察与待确认-20261225-140000.md)。

## 6. 验证范围与未验证项

- 已核对：当前前后端源码、DDL、SQL 仓储、生成态 OpenAPI、Explorer BDD、E2E 验收用例与几何用例；本目录 PlantUML 图逐张用本地 PlantUML 1.2024.7 无头渲染并检查 Markdown 链接与锚点。
- 未重新执行：浏览器实际操作、前端单元测试、后端测试、E2E、真实钱包扩展、主网广播、公共索引查询与真实编号源查询。E2E 用例只作为当前行为和调用边界的证据引用，不表示本任务重新运行通过。
- 未覆盖：Content、Artifact、Relationship 的写入时序；仅在与 Explorer 读取边界、编号源、Current Binding 与读取失败相关时引用其入口与表。真实生产部署的网关、代理超时和外部索引差异不在本文范围。
