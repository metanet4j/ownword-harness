# Relationship 完整时序图（现状）

## 1. 文档定位

本目录基于当前 `ownword-web`、`metanet4j-ownword`、PostgreSQL DDL 与 E2E 用例，梳理 Relationship 的当前实现流程。图只画当前代码可以定位的参与者、入口、表与分支；[核心认知](../核心认知-Relationship.md) 中尚未落地的规则、前端说明与实现之间的差距，统一记录在各文档的“现状观察”和[现状观察与待确认](现状观察与待确认-20261225-140000.md)，不写成已经实现的能力。

Relationship 目前没有独立的领域设计、后端实现设计或专属 BDD 契约；现有依据是[Relationship 核心认知](../核心认知-Relationship.md)、[前端 Review 无快照改造说明](../../../frontend/relationship/改造说明-Review无快照-20261218-170000.md)、生成态 OpenAPI 与代码实现。核心认知 §12 第 5 条仍把 Friend 协议、通信公钥派生与双向归并列为待确认。

| 项 | 基线 |
| --- | --- |
| 前端 | `_task/fronted-worktree/feature/v1.0.0/ownword-web`，HEAD `0783726bc75d0c227daed2e8dca90a63f147e385`（detached HEAD）；依赖 `@1sat/actions 0.0.221`、`@bsv/sdk 2.8.6` |
| 后端 | `_task/backend-worktree/feature/v1.0.0/metanet4j-component`，HEAD `1b06306db8cdb11361a86fab487b17470b31acc8`（detached HEAD） |
| 行为证据 | `frontend/ownword-e2e`，HEAD `ce7a6b07a249f259f59cee37fb4b47e01a2fe82c`；E2E 后端以 `--spring.profiles.active=mock` 启动 |
| 核心认知 | [核心认知-Relationship](../核心认知-Relationship.md)、[核心认知-共有](../../核心认知-共有.md) |
| 前端结论 | [Review 无快照改造说明](../../../frontend/relationship/改造说明-Review无快照-20261218-170000.md)、[Frontend Relationship README](../../../frontend/relationship/README.md) |
| 契约与生成态 OpenAPI | [OpenAPI v1.0.0](../../../contracts/openapi/ownword-generated-v1.0.0-20261219.yaml)（6 条 Relationship 路由） |
| DDL | `metanet4j-component/doc/DDL-Relationship-v0.1.0.sql`（`relationship_event`） |
| 编写规范 | [时序图编写规范](<../../../../../../standard/engineering/sequence-diagram.md>) |
| 体例参考 | [Identity 完整时序图](../../identity/时序图-Identity-完整流程/README.md) |

## 2. 功能与文档索引

| 功能/流程 | 文档 | 当前实现程度 |
| --- | --- | --- |
| `F-REL-01` Follow / Unfollow | [关注与取消关注](F-REL-01-关注与取消关注-20261225-140000.md) | 已实现；当前值 Review、钱包 MAP+AIP 签名、同步后重新读取 |
| `F-REL-02` Friend 申请 / 接受 | [好友申请与接受](F-REL-02-好友申请与接受-20261225-140000.md) | 部分实现；申请与接受共用 `FRIEND` 记录，仅双向记录归并为 `FRIENDS`；存在前后端状态值大小写不一致 |
| `F-REL-03` 当前关系读取 | [关系状态读取](F-REL-03-关系状态读取-20261225-140000.md) | 已实现；公开接口直读 `relationship_event` 并投影 |
| `F-REL-04` 公开 Following / Followers | [公开关注与粉丝列表](F-REL-04-公开关注与粉丝列表-20261225-140000.md) | 已实现；按 BAP ID 去重排序、偏移游标、批量读取 `bap_id` 资料 |
| `F-REL-05` 通信公钥读取 | [通信公钥读取](F-REL-05-通信公钥读取-20261225-140000.md) | 已实现；优先读最近 Friend 公钥，否则读当前签名者交易并请求 WhatsOnChain |
| `REL-06` 操作 Identity 与钱包切换 | [操作 Identity 与钱包切换](REL-06-操作Identity与钱包切换-20261225-140000.md) | 已实现；操作方取钱包派生 BAP ID，公开主页/名单只作为读取与目标对象 |
| `REL-07` 关系事件同步与投影 | [关系事件同步与投影](REL-07-关系事件同步与投影-20261225-140000.md) | 已实现；MAP+AIP 验证、双幂等入库、读侧投影 |
| 跨流程观察 | [现状观察与待确认](现状观察与待确认-20261225-140000.md) | 代码核对得到的差距、风险与待确认事项 |

## 3. 参与方与真实边界

| 参与方 | 真实边界与入口 |
| --- | --- |
| 用户 / 访客 | 浏览器页面：公开主页 `/u/{bapId}`（别名 `/identity/{bapId}`）、名单页 `/u/{bapId}/following`、`/u/{bapId}/followers`，以及需要钱包的 Identity 页面（关系操作在 `/u/*` 与名单页发起） |
| OwnWord Web | 浏览器内的 `ownword-web` 页面与业务模块：`app/u/_components/RelationshipActions.tsx`、`RelationshipList.tsx`、`PublicHomepage.tsx`，`lib/relationship/{api,execute,model}.ts`，钱包适配器 `lib/wallet/adapters/relationship.ts` |
| ownword-web 同源代理 | Next.js 路由 `app/api/[...path]/route.ts`：按白名单放行 Relationship 读接口与 `POST /api/v1/relationship-operations/sync`，转发到 `OWNWORD_API_URL`；另有 `/api/wallet` 与 `/api/wallet/rpc` 钱包传输代理 |
| `@1sat/actions`（客户端库） | 运行在 ownword-web 浏览器上下文的实现库（0.0.221），不是独立服务；关系流程调用 `createContext`、`applyBapAip`，连接流程调用 `computeBapId`。Yours Wallet 5.1.1 使用 `@1sat/actions 0.0.235` |
| Yours Wallet | 钱包逻辑边界：live 模式为扩展 CWI（`window.CWI`）；simulated 模式为 `OWNWORD_TEST_WALLET_URL` 指向的本地官方核心测试钱包，前端经 `/api/wallet/rpc` 逐方法转发。提供 `getPublicKey`、`createSignature`、`listOutputs`、`createAction` 等 CWI 能力 |
| OwnWord API | `metanet4j-ownword`：`RelationshipOperationController`、`RelationshipQueryController`、`RelationshipControllerBase`、`SyncRelationshipUseCaseImpl`、`ReadRelationshipUseCaseImpl`、`BsvIdentityCommunicationKeyReader` |
| PostgreSQL | 逻辑库 `bap_user`；关系事件读写 `relationship_event`；归属与资料读取 `bap_id`、`bap_signer`；关系读侧不读取 `identity_availability_event`、`identity_destruction_event` |
| WhatsOnChain | 外部公共链上查询，仅在通信公钥读取的回退分支调用：`GET https://api.whatsonchain.com/v1/bsv/main/tx/{txid}/hex` 与 `/{txid}` details；mock profile 未替换该读取器 |
| BSV 主链 / 测试钱包 MockServices | 钱包的交易落点。当前 live 模式 `noSend=true` 且前端没有后续广播调用；simulated 模式 `noSend=false`，由本地官方核心测试钱包经 MockServices 接受（见[现状观察](现状观察与待确认-20261225-140000.md)） |

## 4. 读图约定

- 浏览器发出的关系 HTTP 请求先到 `ownword-web` 同源代理，再到 OwnWord API；主时序保留这一跳。代理只允许 GET `api/v1/relationships/{bapId}`（仅 `targetBapId` 查询）、GET `.../following|followers`（仅 `limit`、`cursor`）、GET `.../communication-key`、POST `api/v1/relationship-operations/sync`；其余关系路径或多余/重复查询参数返回 `400/404`。代理请求超时 25 秒，请求体上限 12 MiB，转发 `content-type`、`idempotency-key` 等头。后端 `GET /api/v1/relationship-operations/{operationId}` 仍存在，但不在代理白名单中，前端也没有调用方。
- 钱包统一归入 `Yours Wallet` 这一逻辑边界。simulated 模式下每个 CWI 方法经 `/api/wallet/rpc` 转发到本地官方核心测试钱包；live 模式直接调用扩展的 `window.CWI`。两种传输的差异与[Identity 的派生与传输说明](../../identity/时序图-Identity-完整流程/README.md)一致。
- `@1sat/actions` 是运行在 ownword-web 浏览器上下文的客户端库；关系签名由 `lib/wallet/adapters/relationship.ts` 组装 MAP 字段并调用它的 `applyBapAip`，再调用钱包 `createAction` 生成 0 聪交易。该库不是独立服务。
- 数据库箭头写具体表名。`relationship_event` 的写入由一次 `POST /relationship-operations/sync` 完成单行插入，不跨表事务；读取分别查 `relationship_event`、`bap_id`、`bap_signer`。状态与归属校验失败由后端返回错误，不写数据面。
- 每条消息采用“业务动作 + 唯一入口”；钱包能力写 CWI 方法名，平台能力写接口路径，HTTP 入口写 API 路径，数据库写表名。返回消息只保留关键业务结果。
- Review 只展示当前操作方、目标方、动作与公开影响；前端不保存 Review 快照、操作 Journal、已签材料或恢复材料，关系页面只在组件内存保存当前状态。名单页的 `sessionStorage` 仅保存可视条数与滚动位置，不保存关系状态（见 [F-REL-04](F-REL-04-公开关注与粉丝列表-20261225-140000.md)）。
- **操作 Identity 与主页 Identity 不同**：操作方是钱包会话派生的 `identity.state.bapId`（按 BAP ID 哈希得到）；主页 Identity 是路由 `/u/{bapId}` 或名单页路径中的 BAP ID。关系写请求的 `bapId` 必须等于后端按 AIP 签名地址归属出的身份，不能由路由参数控制；关系读接口是公开的，不依赖当前连接的钱包。
- 后端 `relationship_event.kind` 与关系状态字符串使用大写（`FOLLOW`、`UNFOLLOW`、`FRIEND`、`NONE`、`REQUEST_SENT`、`REQUEST_RECEIVED`、`FRIENDS`）；前端 `RelationshipState.friend` 类型与比较使用小写。该不一致对 Follow 布尔值无影响，但影响 Friend 状态的界面与守卫，详见[现状观察与待确认](现状观察与待确认-20261225-140000.md)。
- 状态 `UNKNOWN` 表示证据不足，不是操作结果未知。当前后端只在事件缺少可用排序证据时返回 `known=false`；普通读取失败由控制器映射为 `503 STORAGE_UNAVAILABLE`，前端显示错误与“重新查询关系”，不推断为无关系。

## 5. 当前实现摘要

- 关系写入统一走：当前值 Review → 钱包签名并构造 MAP+AIP 交易 → `POST /api/v1/relationship-operations/sync` → 后端验签、按 `bap_signer` 地址历史归属 Identity 并写入 `relationship_event` → 前端派发 `ownword:relationships-changed` 后重新读取关系、名单与人数。前端不使用响应事件直接改写状态，也不在本地累加人数。
- Follow 与 Unfollow 是单方向记录；Friend 使用同一个 `FRIEND` 记录类型，单方记录投影为 `REQUEST_SENT`/`REQUEST_RECEIVED`，两个方向都有有效记录才投影为 `FRIENDS`。当前没有 `friend_request`、`friend_accept`、`unfriend` 等类型，也没有拒绝、撤销或解除好友的事件路径。
- Friend 的通信公钥来自目标 BAP ID 的 `GET /api/v1/relationships/{bapId}/communication-key`：后端优先返回该 Identity 最近一条 `FRIEND` 记录的 `public_key`，没有时读当前 `bap_signer` 登记交易并请求 WhatsOnChain，从输入解锁脚本提取与当前签名地址匹配的压缩公钥。前端用目标公钥在钱包中派生本 Identity 的通信公钥，写入 `FRIEND` 的 `publicKey` 字段；后端只校验压缩公钥格式。
- 关系事件由 `RelationshipProjection` 从 `relationship_event` 派生。当前读侧没有把区块高度/区块索引传入投影，排序回退到同步写入时的 `observed_at`；写入后的重复事件按 `txid+vout` 去重。删除或重组没有独立处理路径。
- 写侧没有接入 `IdentityWriteGate`：关系同步只校验 AIP、地址归属与自关系，不读取可用性、销毁或身份发布状态；公开读接口也不按可用性/销毁过滤关系数据。公开主页在 `destroyed` 时不渲染关系操作按钮，但名单页只检查 `resolution.exists`。
- 后端 `SyncRelationshipUseCaseImpl` 对 `operationId` 与 `txid+vout` 做双向幂等；同内容重放返回既有记录，换内容返回 `409`。控制器始终以 `200` 返回已登记或重放事件。
- 前端 `@1sat/actions` 版本为 0.0.221，Yours Wallet 5.1.1 使用 0.0.235；OwnWord 的 Friend 本地派生调用 `getPublicKey` 时传 `forSelf: true`，参考 `getFriendPublicKey` 使用 `forSelf: false`。这些差异与尚未关闭的 Friend 契约待确认一起记录在观察文件。

## 6. 验证范围与未验证项

- 已核对：当前前后端源码、PostgreSQL DDL、SQL 映射、生成态 OpenAPI v1.0.0、核心认知、前端改造说明、E2E 用例与测试辅助代码；本目录全部 PlantUML 图用本地 PlantUML 无头渲染通过，Markdown 相对链接/锚点与表格列数已检查，根仓库 `git diff --check` 无输出。
- 未执行：浏览器实际操作、`ownword-web` 单元测试、后端测试、E2E、真实钱包扩展、主网广播、MockServices 集成、WhatsOnChain 实际请求与 reorg 实验。E2E 用例只作为当前行为与调用边界的代码证据，不表示本次重新运行通过；E2E 关系用例覆盖 Follow 成功与 Review 无快照/钱包切换，公开名单仅覆盖空名单可达，未覆盖 Friend 申请/接受与通信公钥链路。
- 未覆盖：Identity、Content、Social、Artifact 的完整业务时序；仅在身份归属、钱包会话、同源代理和数据库边界相关处引用各自入口与表。真实部署的网关、代理超时、外部索引差异与 WhatsOnChain 可用性不在本文验证范围。
