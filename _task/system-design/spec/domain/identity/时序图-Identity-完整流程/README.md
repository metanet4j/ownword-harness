# Identity 完整时序图（现状）

## 1. 文档定位

本目录基于当前 `ownword-web` 与 `metanet4j-ownword` 代码、PostgreSQL DDL 和 E2E 用例，梳理 Identity 各功能点的时序。核心认知中的 `F-ID-01`～`F-ID-06` 各有独立文档，另补充身份销毁（`ID-14`）、链上数据归属（`ID-15`）和账户切换（`ID-10`）三条跨流程。

文中的图只画当前实现；设计文档中尚未落地的条款不画成现状。未实现或与设计有差距的地方，统一记录在各文档的“现状观察”和[现状观察与待确认](现状观察与待确认-20261224-091713.md)中，作为后续优化的输入。

| 项 | 基线 |
| --- | --- |
| 前端 | `_task/fronted-worktree/feature/v1.0.0/ownword-web`，分支 `feature/v1.0.0`，HEAD `0783726bc75d0c227daed2e8dca90a63f147e385`（detached HEAD） |
| 后端 | `_task/backend-worktree/feature/v1.0.0/metanet4j-component`，分支 `feature/v1.0.0`，HEAD `1b06306db8cdb11361a86fab487b17470b31acc8`（detached HEAD） |
| 行为证据 | `frontend/ownword-e2e`，HEAD `ce7a6b07a249f259f59cee37fb4b47e01a2fe82c`；E2E 后端以 `--spring.profiles.active=mock` 启动 |
| 核心认知 | [核心认知-Identity](../核心认知-Identity.md)、[核心认知-共有](<../../核心认知-共有.md>) |
| 领域与实现设计 | [Identity 领域设计](../领域设计-Identity-v0.1.0-20261126-150643.md)、[单一模式与简化存储](../实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md)、[后端代码结构设计](../../../backend/identity/代码结构设计-Identity-v0.1.0-20261126-163000.md)、[前端实现设计 v0.1.0](../../../frontend/identity/实现设计-Identity-v0.1.0-20261202-165946.md) |
| 契约 | [Identity BDD](../../../contracts/acceptance/identity.feature)、[Generated OpenAPI v1.0.0](../../../contracts/openapi/ownword-generated-v1.0.0-20261219.yaml) |
| 编写规范 | [时序图编写规范](<../../../../../../standard/engineering/sequence-diagram.md>) |

## 2. 功能点与文档索引

| 功能/流程 | 文档 | 当前实现程度 |
| --- | --- | --- |
| `F-ID-01` ResolveMyIdentity | [解析本人身份](F-ID-01-解析本人身份-20261224-091713.md) | 已实现；本人视图基于钱包派生的 BAP ID 与后端本地 DB 解析 |
| `F-ID-02` PublishIdentity | [发布身份](F-ID-02-发布身份-20261224-091713.md) | 已实现；创建最多拆成 ID、头像、ALIAS 三笔交易 |
| `F-ID-03` UpdateBapProfile | [更新资料](F-ID-03-更新资料-20261224-091713.md) | 已实现；复用发布链路，头像可选 |
| `F-ID-04` RotateIdentityKey | [密钥轮换](F-ID-04-密钥轮换-20261224-091713.md) | 已实现；live 模式只签名并同步，未接入独立广播步骤 |
| `F-ID-05` GetPublicIdentity | [公开身份查询](F-ID-05-公开身份查询-20261224-091713.md) | 已实现；只读本地 PostgreSQL 表，不访问公共索引上游 |
| `F-ID-06` ManageIdentityAvailability | [身份可用性](F-ID-06-身份可用性-20261224-091713.md) | 部分实现；只有读取和写入门禁，无管理接口，维护记录直接写 SQL |
| `ID-14` 身份销毁 | [身份销毁](ID-14-身份销毁-20261224-091713.md) | 部分实现；无前端入口，后端验证依赖链序来源，非 mock 环境返回 202 |
| `ID-15` 链上数据归属 | [链上数据归属](ID-15-链上数据归属-20261224-091713.md) | 部分实现；Content/Social、Relationship、Artifact 各自归属，未统一为 `V-ID-06` |
| `ID-10` 账户切换 | [账户切换与旧授权](ID-10-账户切换与旧授权-20261224-091713.md) | 已实现；会话代次丢弃迟到响应 |
| 跨流程观察 | [现状观察与待确认](现状观察与待确认-20261224-091713.md) | 代码核对得到的差距与待裁决项 |

## 3. 参与方与真实边界

| 参与方 | 真实边界与入口 |
| --- | --- |
| 用户 | 浏览器中的页面操作；Identity 入口 `/identity`、`/identity/setup`、`/identity/edit`、`/identity/review`、`/identity/result`、`/identity/security`；公开主页 `/u/{bapId}` 及别名 `/identity/{bapId}` |
| Yours Wallet | 扩展 CWI（`window.CWI`）或本地官方核心测试钱包进程；前端经 `WalletProvider` 调用；测试钱包服务实现见 `frontend/ownword-e2e/src/wallet/server.ts` |
| OwnWord Web | 浏览器内的 `ownword-web` 页面与状态容器；身份编排入口 `app/identity-state.tsx`、`lib/domain/publish.ts`、`lib/identity/rotation.ts` |
| ownword-web 同源代理 | Next.js 路由 `/api/v1/[...path]`、`/api/wallet`、`/api/wallet/rpc`；按 `OWNWORD_API_URL`、`OWNWORD_TEST_WALLET_URL` 转发 |
| OwnWord API | `metanet4j-ownword`：`IdentityController`、`IdentityAssetController`、`IdentityKeyHistoryController`、`TransactionSyncApi` 及 Identity/Transaction 用例 |
| PostgreSQL | 逻辑库 `bap_user`；Identity 主链路读写 `bap_id`、`bap_signer`、`bsocial_tx_record`、`identity_transaction_evidence`、`identity_destruction_event`、`identity_availability_event`、`idempotency_record` |
| 资产文件存储 | 本地目录 `OWNWORD_ASSET_DIR`，文件名为资产 txid；对外基地址 `OWNWORD_ASSET_BASE_URL`（默认 `http://file.ownword.xyz`） |
| BSV 主链 / MockServices | 钱包的广播目标；后端不持有广播通道。模拟模式使用官方核心测试钱包的隔离 MockServices |
| 平台维护 | 当前通过受控数据维护直接向 `identity_availability_event` 追加记录；没有 HTTP 管理接口或运营账号 |
| 公共索引 / 链上查询 | 代码中存在 `OneSatPublicBapReader`（`api.1sat.app/1sat/bap/profile/`）与 `WhatsOnChainTransactionReader`，但当前 Identity 主链路未调用；WhatsOnChain 读取器由 Relationship 通信公钥与 Artifact 转移用例使用 |

## 4. 读图约定

- 浏览器发出的所有 HTTP 请求先到 ownword-web 的同源代理，再由代理转发到 OwnWord API 或测试钱包。主时序保留这一跳；细分时序按需要重复。
- 钱包统一归入 `Yours Wallet` 这一逻辑边界。模拟模式下每个 CWI 方法经 `/api/wallet/rpc` 转发到本地官方核心测试钱包；live 模式直接调用扩展的 `window.CWI`。两类传输的差异见各文档的钱包细分图。
- 钱包负责构造资金输入、签名与广播交易；后端只解码已签交易、验签和写投影，不构造、不签名、不广播。当前 Identity 身份与资料交易的 BAP/AIP 输出脚本由前端 `lib/domain/publish.ts` 组装后再交给钱包封装；轮换由钱包适配器组装。该边界观察见各文档和汇总。
- 数据库箭头写具体表名。一次逻辑会话中可能分多次写不同表，各文档说明它们是否在同一事务内。
- 身份交易同步入口为 `POST /api/v1/transactions/sync`，幂等键必须以 `Idempotency-Key` 传入且等于请求体 `txid`。`200` 为幂等重放，`201` 为新写入，`202` 为未归属且不写数据面，`403` 为身份销毁/停用门禁，`409` 为幂等或归属冲突，`422` 为协议/签名确定不成立，`503` 为存储或可用性不可用。
- 当前前端不保存 Review 快照、操作日志或恢复材料；页面只保留当前输入与当前解析结果。图里不画 Journal、待完成状态或本地恢复步骤。
- 所有消息的两行文本遵循“业务动作 + 唯一入口”；返回消息只保留关键业务结果。

### 4.1 身份密钥派生约定（与 Yours Wallet 对齐）

- **参考版本**：BAP 0.3.7（commit `c732cfc`，changelog 说明恢复 0.3.4 行为）、Yours Wallet 5.1.1（commit `ccdd6f4`）、Yours Wallet 依赖 `@1sat/actions 0.0.235`（`1sat-sdk-yours` commit `be69d54`）；`1sat-sdk` 最新 master 为 `bd71384`（`@1sat/actions 0.5.1`），OwnWord 当前仍使用 `0.0.221`。
- **钱包根密钥**：Yours Wallet 从助记词按 BIP32 `m/0'/236'/0'/0/0` 派生 `identityWif`（`DEFAULT_IDENTITY_PATH`）；ownword-web 的官方核心测试钱包使用同一路径（`YOURS_ID_PATH`），并作为 `createNodeWallet` 的 `privateKey`。见 [constants.ts](<../../../../../../reference/yours-wallet-main/yours-wallet-main/src/utils/constants.ts>)、[keys.ts](<../../../../../../reference/yours-wallet-main/yours-wallet-main/src/utils/keys.ts>)、[yours-core.ts](<../../../../../fronted-worktree/feature/v1.0.0/ownword-web/lib/wallet/yours-core.ts>)。
- **`identity-0` / `identity-1` / `identity-N`**：它们是钱包根密钥通过 BRC-100 `KeyDeriver` 派生的兄弟密钥，不是 BIP32 路径，也不是 `identity-1` 由 `identity-0` 再派生。派生参数为 `protocolID=[1,"sigma"]`、`keyID="identity-N"`、`counterparty="self"`；invoice number 为 `1-sigma-identity-N`。子私钥为 `k_N = (r + HMAC-SHA256(ECDH(r, R), invoice)) mod n`，其中 `r` 是钱包根私钥、`R = r·G`。见 `ownword-web/node_modules/@bsv/sdk/dist/cjs/src/wallet/KeyDeriver.js` 与 `PrivateKey.js`。
- **BAP ID**：`Base58(RIPEMD160(SHA256(identity-0 地址)))`，哈希对象是地址字符串，不是公钥。当前 BAP 0.3.x/BRC-100 实现中，`identity-0` 地址就是 BAP 的 `rootAddress`；钱包根密钥的直接地址（Yours Wallet 的 `identityAddress` / `accountPublicKey`）不是 BAP ID。见 [identity/index.ts](<../../../../../../reference/1sat-sdk-yours/packages/actions/src/identity/index.ts>)、[utils.ts](<../../../../../../reference/bap-master/bap-master/src/utils.ts>)、[CHANGELOG.md](<../../../../../../reference/bap-master/bap-master/CHANGELOG.md>)。
- **`computeBapId` 的归属**：由 `@1sat/actions` 实现（ownword-web 0.0.221；Yours Wallet 0.0.235），它调用钱包 `getPublicKey` 取 `identity-0` 公钥，再转地址、哈希、Base58。OwnWord Web 只调用，不持有私钥；后端 `BapId.derive(address)` 只做地址→BAP ID 的验证性哈希。
- **`@1sat/actions` 的图示角色**：它是运行在 ownword-web 浏览器上下文的客户端库，不是独立服务；时序图把它作为实现参与方列出，用于区分协议计算（`computeBapId`、`executeTrackedAction`、`applyBapAip`）与钱包 CWI 调用。
- **BAP 库路径与当前流程的区别**：BAP 库的 Type42 `bap:0` 与 `currentPath` 是 BAP 库自己的派生/轮换路径，不是 OwnWord/Yours Wallet 当前 BRC-100 流程使用的路径；`currentPath` 是路径字符串，不是签名地址；当前签名地址是 `identity-N` 地址。见 [MasterID.ts](<../../../../../../reference/bap-master/bap-master/src/MasterID.ts>)、[PROTOCOL.md](<../../../../../../reference/bap-master/bap-master/PROTOCOL.md>)。
- **轮换实现归属**：BAP 0.3.7 源码没有 `incrementPath()`、`rotate()`、`getCurrentAddress()` 等轮换实现，只有 `currentPath` 字段和文档描述；Yours Wallet 使用的 `@1sat/actions 0.0.235` 通过 `rotateIdentity` 实现轮换（BAP basket `seq:` 标签、`identity-N` 签名、声明 `identity-(N+1)`、`relinquishOutput` 旧输出）。Yours Wallet 5.1.1 UI 的 `useIdentity` 没有调用 `rotateIdentity`；该动作在 `@1sat/actions` 中提供。见 [identity/index.ts](<../../../../../../reference/1sat-sdk-yours/packages/actions/src/identity/index.ts>)、[MasterID.ts](<../../../../../../reference/bap-master/bap-master/src/MasterID.ts>)、[CHANGELOG.md](<../../../../../../reference/bap-master/bap-master/CHANGELOG.md>)、[useIdentity.ts](<../../../../../../reference/yours-wallet-main/yours-wallet-main/src/hooks/useIdentity.ts>)。

## 5. 当前实现摘要

- 连接钱包时，前端调用 `@1sat/actions` 的 `computeBapId`，由钱包提供 `identity-0` 公钥，再对 `identity-0` 地址做哈希得到 BAP ID，然后调用 `GET /api/v1/identities/{bapId}` 读取后端结果。钱包观测与公共结果分开，但当前钱包观测只包含账户、BAP ID 与能力，不读取钱包内的发布记录。
- 创建身份由最多三笔交易组成：`ID` 初始化、可选的头像 `B + MAP + AIP` 交易、`ALIAS` 资料交易。每笔独立准备、广播、同步并给出独立结论；没有整体回滚。
- 更新资料复用同一条提交链路，至少包含一笔 `ALIAS` 交易；提交前前端用钱包的 `identity-1` 地址与后端 `bap_signer.is_current` 地址核对。
- 密钥轮换先读取钱包 BAP basket 的最大 `seq` 并派生下一签名地址，再与后端当前地址核对；签名后调用同一个 `/transactions/sync`。live 模式下钱包动作默认 `noSend=true`，前端没有额外的广播调用。
- 公开身份查询只读本地 `bap_id`、`bap_signer`、`identity_availability_event`、`identity_destruction_event`；无记录返回 `kind=unknown`，不访问 1sat 公共 BAP 上游，也不实时查询链上覆盖。
- 可用性没有写入 HTTP 接口和管理界面。当前通过 SQL 直接追加 `identity_availability_event`，后端读取最新记录并执行写入门禁；该门禁只接到 `transactions/sync` 和 `contents/sync`。
- 身份销毁只存在于 `transactions/sync` 的后端验证分支，前端没有入口。销毁判定要求链序块高；非 mock 环境的 `UnknownIdentityChainOrder` 返回 `null`，因此生产默认路径无法完成销毁验证。
- 链上数据归属目前分散在 Content/Social 的 `bap_signer` 地址反查、Relationship 的签名者反查和 Artifact 的 SIGMA/BAP 双验证，没有统一的 `V-ID-06` 证据记录与签名时路径重建。
- 写入门禁、销毁状态展示和可用性未知在前后端的处理并不一致，详见[现状观察与待确认](现状观察与待确认-20261224-091713.md)。

## 6. 验证范围与未验证项

- 已核对：当前前后端源码、DDL、SQL 仓储、生成态 OpenAPI、Identity BDD 与 E2E 验收用例；本目录 PlantUML 图逐张用本地 PlantUML 1.2024.7 无头渲染并检查 Markdown 链接。
- 未重新执行：浏览器实际操作、前端单元测试、后端测试、E2E、真实钱包扩展、主网广播、公共索引查询与 reorg 实验。E2E 用例只作为当前行为和调用边界的证据引用，不表示本任务重新运行通过。
- 未覆盖：Content、Artifact、Relationship 的完整业务时序；仅在与 Identity 读写边界、门禁和归属相关时引用其入口与表。真实生产部署的网关、代理超时和外部索引差异不在本文范围。
