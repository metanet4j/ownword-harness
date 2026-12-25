# 支撑域完整时序图（现状）

## 1. 文档定位

本目录基于当前 `ownword-web`、`metanet4j-ownword` 代码、PostgreSQL DDL、生成态 OpenAPI 与 E2E 用例，梳理支撑域 Wallet、Transaction、Chain Query 的当前流程。领域设计中的 `SUP-01`～`SUP-10` 与账户切换、幂等、钱包模式按实际实现分文件记录；具体编码和运行边界以图为准。

文中的图只画当前实现。设计文档中尚未落地的条款不画成现状；未实现、与设计有差距或只在 Mock 环境验证的部分，记录在各文档的“现状观察”和[现状观察与待确认](<现状观察与待确认-20261225-140000.md>)。

| 项 | 基线 |
| --- | --- |
| 前端 | `_task/fronted-worktree/feature/v1.0.0/ownword-web`，分支 `feature/v1.0.0`，HEAD `0783726bc75d0c227daed2e8dca90a63f147e385`（detached HEAD） |
| 后端 | `_task/backend-worktree/feature/v1.0.0/metanet4j-component`，分支 `feature/v1.0.0`，HEAD `1b06306db8cdb11361a86fab487b17470b31acc8`（detached HEAD） |
| 行为证据 | `frontend/ownword-e2e`，HEAD `ce7a6b07a249f259f59cee37fb4b47e01a2fe82c`；后端以 `--spring.profiles.active=mock` 启动；测试钱包是本地官方核心 `0.0.121` 与按账户隔离的 `MockServices` |
| 核心认知 | [核心认知-支撑域](../核心认知-支撑域.md)、[共有核心认知](<../../核心认知-共有.md>) |
| 领域与实现设计 | [支撑域领域设计](../领域设计-支撑域-20261118-141904.md)、[钱包与交易执行](../../../frontend/supporting/实现设计-钱包与交易执行-v0.1.0-20261118-164032.md)、[Review 无快照](../../../frontend/supporting/改造说明-Review无快照-20261218-170000.md)、[链与 Ordinal 查询](../../../backend/supporting/实现设计-链与Ordinal查询-v0.1.0-20261118-164032.md) |
| 契约 | [supporting.feature](../../../contracts/acceptance/supporting.feature)、[Generated OpenAPI v1.0.0](../../../contracts/openapi/ownword-generated-v1.0.0-20261219.yaml) |
| 编写规范 | [时序图编写规范](<../../../../../../standard/engineering/sequence-diagram.md>) |

### 1.1 参考仓库与依赖版本

当前参考基线为 BAP 0.3.7（`reference/bap-master`，`c732cfc`）、Yours Wallet 5.1.1（`reference/yours-wallet-main`，`ccdd6f4`）、Yours 锁定的 `@1sat/actions 0.0.235`（`reference/1sat-sdk-yours`，`be69d54`）。OwnWord Web 锁定 `@1sat/actions 0.0.221`、`@bsv/sdk 2.8.6`；E2E 测试钱包使用官方 `Yours Core 0.0.121`。`reference/sources.lock.json` 记录 Yours 5.1.1 依赖 `@1sat/actions 0.0.235`，与本产品依赖不同版本，不能把参考版本行为直接当成本产品已实现行为。详见[现状观察与待确认](<现状观察与待确认-20261225-140000.md>)。

## 2. 功能与流程索引

| 功能／流程 | 文档 | 当前实现程度 |
| --- | --- | --- |
| `SUP-01` 钱包发现、连接与会话 | [钱包发现连接与会话](<SUP-01-钱包发现连接与会话-20261225-140000.md>) | 已实现；live 扩展只验证到连接与读取，写侧准备能力未打开；完整链路使用 simulated 官方核心测试钱包 |
| 账户切换与旧授权失效 | [账户切换与授权失效](<跨流程-账户切换与授权失效-20261225-140000.md>) | 已实现；页面 epoch 丢弃迟到响应，钱包在签名、准备与广播前复核账户；依赖焦点或可见性触发 |
| `SUP-03` 业务载荷身份签名、`SUP-04` 交易准备 | [业务身份签名与交易准备](<SUP-03-SUP-04-业务身份签名与交易准备-20261225-140000.md>) | 已实现；前端组装协议输出并取 AIP/BSM 签名，钱包准备交易；live 的通用准备被能力门禁阻断 |
| `SUP-04` 钱包广播与回执 | [钱包广播与回执](<SUP-04-钱包广播与回执-20261225-140000.md>) | 已实现；官方核心 simulated 经 MockServices 提交，live 路径存在但未完整验证；非官方 simulated 直接返回 accepted 回执 |
| `SUP-05` 结果读取、`SUP-06` 已签交易同步 | [已签交易同步与结果](<SUP-05-SUP-06-已签交易同步与结果-20261225-140000.md>) | 部分实现；`POST /api/v1/transactions/sync` 只接收身份与头像交易，没有独立交易证据读取接口 |
| 幂等记录与冲突 | [幂等记录与冲突](<跨流程-幂等记录与冲突-20261225-140000.md>) | 已实现；5 个按 txid 的入口共用 `idempotency_record`，关系事件用 `relationship_event.operation_id` 单独幂等；事务边界不统一 |
| `SUP-07` 链上查询、Proof 与确认来源 | [链上查询与证明来源](<SUP-07-链上查询与证明来源-20261225-140000.md>) | 部分实现；内容 Proof 只取本地快照，WhatsOnChain 只用于关系通信公钥与 Artifact 转移确认；无交易 Proof 接口与自动重组处理 |
| `SUP-08` 钱包持有 Ordinal | [钱包持有资产](<SUP-08-钱包持有资产-20261225-140000.md>) | 已实现；读取钱包 `1sat` basket 输出并映射 origin，限 100 条、无 BEEF、不是公开历史 |
| `SUP-09` Ordinal 查询、`SUP-10` 铭文编号 | [Ordinal 查询与铭文编号](<SUP-09-SUP-10-Ordinal查询与铭文编号-20261225-140000.md>) | 部分实现；生产默认返回待核实，mock profile 读取本地投影；编号只接 legacy 1sat-server，默认未配置时不可验证 |
| 钱包模式、MockServices 与真实链边界 | [钱包模式与 Mock 链边界](<跨流程-钱包模式与Mock链边界-20261225-140000.md>) | 已实现隔离测试环境；该环境只证明代码分支可走通，不证明真实扩展、主网广播或公共索引结论 |
| 跨流程汇总 | [现状观察与待确认](<现状观察与待确认-20261225-140000.md>) | 代码核对得到的差距与待裁决事项 |

## 3. 参与方与真实边界

| 参与方 | 真实边界与入口 |
| --- | --- |
| 用户 | 浏览器中的页面操作；钱包连接入口 `/`，交易入口 `/identity/*`、`/content/*`、`/artifacts/*`、`/read/{txid}`、`/u/{bapId}`；E2E 通过测试钱包控制接口切换账户与授权结果 |
| Yours Wallet | 逻辑边界由两种实现承载：live 模式是浏览器扩展 `window.CWI`；simulated 模式是 `OWNWORD_TEST_WALLET_URL` 指向的本地官方核心测试钱包（E2E 仓库 `src/wallet/server.ts`，Yours Core `0.0.121` + `MockServices`）。业务层只调用 `WalletProvider` |
| OwnWord Web | 浏览器内的 `ownword-web`；钱包适配入口 `lib/wallet/index.ts`、`lib/wallet/adapters/*`，交易准备与同步编排 `lib/domain/publish.ts`、`lib/content/publish.ts`、`lib/identity/rotation.ts`，页面状态入口 `app/identity-state.tsx`、`app/artifacts-state.tsx` |
| `@1sat/actions` | 运行在 ownword-web 浏览器上下文的客户端库（0.0.221），不是独立服务；实际调用出现在 `computeBapId`、`executeTrackedAction`、`inscribe`、`applyBapAip`，调用最终落到 `Yours Wallet` 的 CWI 方法 |
| ownword-web 同源代理 | Next.js 路由 `app/api/[...path]/route.ts`、`app/api/wallet/route.ts`、`app/api/wallet/rpc/route.ts`；按 `OWNWORD_API_URL`、`OWNWORD_TEST_WALLET_URL`、`OWNWORD_TEST_WALLET_TOKEN` 转发 |
| OwnWord API | `metanet4j-ownword`：写侧 `TransactionSyncApi`、`ContentSyncController`、`SocialSyncController`、`ArtifactOperationController`、`ArtifactTransferController`、`RelationshipOperationController`；读侧 `IdentityController`、`ContentController`、`ArtifactController` 等；交易证据与链适配 `WhatsOnChainTransactionReader`、`LegacyOneSatClient`、`MockIdentityChainOrder`、`MockOrdinalQuery` |
| PostgreSQL | 逻辑库 `bap_user`；主链路涉及 `bap_id`、`bap_signer`、`bap_tx_record`、`bsocial_tx_record`、`identity_transaction_evidence`、`identity_destruction_event`、`identity_availability_event`、`idempotency_record`、`artifact_projection`、`artifact_transfer`、`artifact_number_observation`、`relationship_event` |
| 资产文件存储 | 本地目录 `OWNWORD_ASSET_DIR`，头像文件名为资产 txid；对外基地址 `OWNWORD_ASSET_BASE_URL` |
| BSV 主链与 MockServices | 钱包的广播目标；后端不持有广播通道。simulated 官方核心测试钱包以每账户独立 `MockServices` 作为资金与广播环境，交易脚本与签名仍由官方实现执行 |
| 链上查询上游 | `WhatsOnChain API`（`https://api.whatsonchain.com/v1/bsv/main/tx/`）；`legacy 1sat-server`（`OWNWORD_LEGACY_1SAT_BASE_URL`，`/inscriptions/*`、`/blocks/tip`）；mock profile 下由 `MockChainController` 提供 `/mock/1sat/api`；`OneSatPublicBapReader` 存在但没有调用方 |
| E2E 后端 mock 链 | `MockIdentityChainOrder` 按 `identity_transaction_evidence` 最大块高递增；`MockOrdinalQuery`、`LegacyInscriptionNumberQuery` 读取 `artifact_projection`，来源标记 `mock-chain`；只在 `mock` profile 生效 |
| 平台维护 | 支撑域没有钱包、交易或链查询的后台管理接口；mock 控制接口 `/control` 属于 E2E 测试钱包服务，不是产品接口 |

## 4. 读图约定

- 浏览器发出的 HTTP 请求先到 ownword-web 同源代理，再由代理转发到 OwnWord API 或测试钱包。主时序保留这一跳，细分时序按需要重复。
- 钱包统一归入 `Yours Wallet` 逻辑边界；simulated 模式下每个 CWI 方法经 `/api/wallet`、`/api/wallet/rpc` 转发到本地官方核心测试钱包，live 模式直接调用 `window.CWI`。两类传输的差异见[钱包发现连接与会话](<SUP-01-钱包发现连接与会话-20261225-140000.md>)与[钱包模式与 Mock 链边界](<跨流程-钱包模式与Mock链边界-20261225-140000.md>)。
- `@1sat/actions` 作为浏览器上下文客户端库参与实现，主时序在调用处画出；它不是独立部署服务。
- 当前前端 Review 不保存快照、Journal 或已签材料，只保留当前输入与 Content 草稿。交易失败后展示钱包或后端错误，不提供跨页面恢复入口。
- 后端只解码、验签、幂等落库与读取，不构造、不签名、不广播。当前通用写流程由前端组装协议输出（BAP/AIP、内容、关系等）并取钱包签名，钱包负责资金输入、交易组装、输入签名与广播；高层钱包动作由适配器直接调用 CWI。
- 数据库箭头写具体表名。同步写入涉及多张表时，各文档说明是否在同一事务内；当前 `transactions/sync`、`contents/sync`、`social-actions/sync` 使用记录尾部写 `idempotency_record`，Artifact 操作与转移使用事务型 `execute`。
- `POST /api/v1/transactions/sync` 的请求体只允许 `bapId`、`txid`、`rawTx` 三键，`Idempotency-Key` 必须等于 `txid`。当前返回 `200` 重放、`201` 新写入、`202` 未归属且不落库、`403` 身份销毁或停用门禁、`409` 幂等或归属冲突、`422` 协议或签名失败、`503` 存储或可用性不可用；生成态 OpenAPI 暂未列出 `403`。
- 生成态 OpenAPI 只列出 `POST /api/v1/transactions/sync`。设计文档中的 `GET /api/v1/transactions/{txid}/proof` 与独立交易回读接口当前没有代码实现，本目录不画成现状。
- 钱包运行模式、官方核心测试钱包、MockServices、后端 mock profile 与生产默认链序的差异集中记录在[钱包模式与 Mock 链边界](<跨流程-钱包模式与Mock链边界-20261225-140000.md>)；Mock 证据不作为主网或真实索引结论。
- 所有消息的两行文本遵循“业务动作 + 唯一入口”；返回消息只保留关键业务结果。主时序超过 12 条消息或包含多个独立分支时，拆成主时序与细分时序。

## 5. 当前实现摘要

- 连接钱包时先经 `GET /api/wallet` 探测 live 或 simulated；simulated 通过 `/api/wallet/rpc` 调用本地官方核心测试钱包，live 要求 `window.CWI`。`connectWallet` 建立 `WalletProvider`，`connect` 调用 `waitForAuthentication`（静默恢复除外），读取 `isAuthenticated`、`getPublicKey(identityKey)`、`getNetwork`，再由 `@1sat/actions` 的 `computeBapId` 读取 `identity-0` 公钥计算 BAP ID。
- 当前通用提交使用两阶段准备与广播：`prepareTransaction` 通过 `executeTrackedAction` 调用钱包 `createAction`/`signAction`，强制 `noSend` 并返回 final `rawTx`；`broadcastTransaction` 再以钱包 `createAction(sendWith)` 提交同一 TxID。`canPrepare` 只在 simulated 模式为 true，live 扩展会在准备阶段返回 `PREPARATION_UNSUPPORTED`。
- 高层钱包动作不走上述两阶段：`inscribeArtifact` 调用 `@1sat/actions inscribe` 并在动作内尝试提交；`rotateIdentityKey`、`signArtifactBinding`、`signArtifactTransfer`、`signRelationship` 由适配器构造交易，live 默认 `noSend=true`，simulated 默认 `noSend=false`。这些动作没有统一的广播回执，部分路径只签名后直接同步。
- 前端以 `sessionEpoch` 丢弃旧账户或旧请求响应，钱包在准备、广播与签名前通过 `checkAccount` 复核账户；账户切换由窗口聚焦或页面可见性触发 `getSession` 发现，没有钱包事件订阅。`disconnect()` 只清除前端连接状态，不撤销扩展授权。
- `POST /api/v1/transactions/sync` 只接身份（BAP）与头像（图片 Post 兼容）交易；内容交易返回 `422 CONTENT_SYNC_REQUIRED`，内容、社交、关系、Artifact 各自走独立同步入口。后端先做请求形状与 TxID 复算，再做幂等或已应用检查，之后才执行身份可用性门禁、验签和落库。
- 同步写入使用 `idempotency_record`、`identity_transaction_evidence`、`bap_id`/`bap_signer`、头像文件与 `bsocial_tx_record`。`identity_transaction_evidence.state` 由 `IdentityChainOrder` 决定：mock profile 递增块高写 `CONFIRMED`，默认 profile 返回空块高写 `BROADCAST`；同步不实时查询链上确认。
- 内容读侧 Proof 只从本地 `bsocial_tx_record` 与身份投影组装，`networkAccepted`、`confirmations`、`blockTime`、`observation` 当前恒为 `null`，读路径不查链。WhatsOnChain 仅用于关系通信公钥读取和 Artifact 转移同步的一次确认查询；没有自动重组处理、块哈希/Proof 校验或交易 Proof 读取接口。
- 钱包持有资产通过 `listOutputs(basket="1sat")` 读取并映射 origin，限 100 条、不带 BEEF、不包含公开历史。`OrdinalQueryPort` 默认实现 `PendingOrdinalQuery` 恒返回空，mock profile 用 `MockOrdinalQuery` 读取 `artifact_projection`；铭文编号在配置 `OWNWORD_LEGACY_1SAT_BASE_URL` 后使用 legacy 1sat-server，否则 `PendingInscriptionNumberQuery` 恒返回空。
- E2E 以 `--spring.profiles.active=mock` 启动后端，钱包是每账户独立 `MockServices` 的官方核心测试钱包；`supporting.feature` 的 18 个场景在设计层映射到当前代码，E2E 只证明受控环境下的分支，不证明真实扩展、主网广播、真实索引或重组实验。

## 6. 验证范围与未验证项

- 已核对：当前前后端源码、DDL、SQL 仓储、生成态 OpenAPI、支撑域 BDD 与 E2E 验收用例；本目录 PlantUML 图逐张用本地 PlantUML 1.2024.7 无头渲染并检查 Markdown 链接。
- 未重新执行：浏览器实际操作、前端单元测试、后端测试、E2E、真实钱包扩展、主网广播、公共索引查询与重组实验。E2E 用例只作为当前行为和调用边界的证据引用，不表示本任务重新运行通过。
- 未覆盖：Identity、Content、Artifact、Relationship 的完整业务流程；仅在与权限、签名、同步、幂等和链上证据相关时引用其入口与表。真实生产部署的网关、代理超时、外部索引版本差异不在本文范围。
