# Artifact 完整时序图（现状）

## 1. 文档定位

本目录依据当前 `ownword-web`、`metanet4j-ownword`、PostgreSQL DDL 与 E2E 用例，梳理 Artifact 各功能点和跨流程的时序。核心认知的 `F-AR-01`～`F-AR-08` 各有独立文档，另补充操作回执与幂等、钱包执行与广播边界、账户切换与无快照三条跨流程。

图中的参与方、接口入口、表名和状态都来自当前代码、DDL、生成态 OpenAPI 或 E2E 用例。设计文档中尚未落地、与代码不一致或未经验证的部分不画成现状，统一记录在各文档“现状观察”和[现状观察与待确认](现状观察与待确认-20261225-140000.md)。

| 项 | 基线 |
| --- | --- |
| 前端 | `_task/fronted-worktree/feature/v1.0.0/ownword-web`，分支 `feature/v1.0.0`，HEAD `0783726bc75d0c227daed2e8dca90a63f147e385` |
| 后端 | `_task/backend-worktree/feature/v1.0.0/metanet4j-component`，分支 `feature/v1.0.0`，HEAD `1b06306db8cdb11361a86fab487b17470b31acc8` |
| 行为证据 | `frontend/ownword-e2e`，HEAD `ce7a6b07a249f259f59cee37fb4b47e01a2fe82c`；E2E 后端以 `--spring.profiles.active=mock` 启动 |
| 核心认知 | [核心认知-Artifact](../核心认知-Artifact.md)、[核心认知-共有](../../核心认知-共有.md)、[核心认知-Identity](../../identity/核心认知-Identity.md) |
| 领域与实现设计 | [Artifact 领域设计](../领域设计-Artifact-v0.1.0-20261205-145354.md)、[Artifact v1.0.0 后端实现设计](../../../backend/artifact/实现设计-Artifact-v1.0.0-20261219-112000.md)、[Artifact v1.0.0 前端实现设计](../../../frontend/artifact/实现设计-Artifact-v1.0.0-20261219-112000.md) |
| 契约 | [Contracts v0.3.0](../../../contracts/artifact/Contracts-Artifact-v0.3.0-20261217.md)、[Contracts v0.2.0](../../../contracts/artifact/Contracts-Artifact-v0.2.0-20261217.md)、[Contracts v0.1.0](../../../contracts/artifact/Contracts-Artifact-v0.1.0-20261205.md)、[生成态 OpenAPI v1.0.0](../../../contracts/openapi/ownword-generated-v1.0.0-20261219.yaml)、[artifact.feature](../../../contracts/acceptance/artifact.feature) |
| 协议与决策 | [Binding 决策](../决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)、[交易格式与 SIGMA 决策](../决策记录-Artifact交易格式与SIGMA-v0.1.0-20261205.md)、[ADR-Artifact Transfer 协议族 v2](<../../../decisions/ADR-Artifact Transfer协议族v2-20261219-111500.md>) |
| 编写规范 | [时序图编写规范](<../../../../../../standard/engineering/sequence-diagram.md>) |

## 2. 功能点与文档索引

| 功能/流程 | 文档 | 当前实现程度 |
| --- | --- | --- |
| `F-AR-01` ArtifactInventory | [Artifact 库存](F-AR-01-Artifact库存-20261225-140000.md) | 已实现；读本地账本与关联索引，钱包持仓经 `listOutputs` 单独读取 |
| `F-AR-02` CreateArtifact | [创建 Artifact](F-AR-02-创建Artifact-20261225-140000.md) | 已实现；`@1sat/actions` 创建带 SIGMA 的铭文，后端验签写投影，不自动 BIND |
| `F-AR-03` SetCurrentArtifact | [设置 Current（BIND）](F-AR-03-设置Current-20261225-140000.md) | 已实现；OWB1 Binding 双签、ACTIVE 双向唯一与替换 |
| `F-AR-04` GetArtifactDetail | [Artifact 详情](F-AR-04-Artifact详情-20261225-140000.md) | 已实现；本地投影、关联、账本推导、Proof 与受限内容读取 |
| `F-AR-05` ObserveInscriptionNumber | [编号与持有观测](F-AR-05-编号与持有观测-20261225-140000.md) | 接口、状态策略与前端刷新已实现；默认 profile 未接入编号源与 Ordinal 源 |
| `F-AR-06` TransferArtifact | [转移 Artifact](F-AR-06-转移Artifact-20261225-140000.md) | 已实现；OWB2 转移、接收地址解析、账本与旧 Current 失效，广播边界见跨流程 |
| `F-AR-07` RemoveOrReplaceBinding | [移除或替换关联](F-AR-07-移除或替换关联-20261225-140000.md) | 已实现；REMOVE 映射 UNBIND，替换经 BIND，历史记录保留 |
| `F-AR-08` FindArtifactByNumber | [按编号查找](F-AR-08-按编号查找-20261225-140000.md) | 输入规范化、接口与结果分流已实现；默认编号源不可用时返回 202 |
| 跨流程：操作回执与幂等 | [操作回执与幂等](X-01-操作回执与幂等-20261225-140000.md) | 以服务端派生 txid 统一幂等；结果页按 txid 回放成功响应 |
| 跨流程：钱包执行与广播 | [钱包执行与广播边界](X-02-钱包执行与广播边界-20261225-140000.md) | 浏览器构造协议载荷、钱包签名；live 模式写侧 `noSend` 差异见该文 |
| 跨流程：账户切换与无快照 | [账户切换与无快照](X-03-账户切换与无快照-20261225-140000.md) | 表单、图片与 Review 只在内存；切换钱包或刷新后清空，不保存恢复材料 |
| 跨流程观察 | [现状观察与待确认](现状观察与待确认-20261225-140000.md) | 按代码核对出的差距、文档口径与待确认事项 |

## 3. 参与方与真实边界

| 参与方 | 真实边界与入口 |
| --- | --- |
| 用户 | 浏览器中的 Artifact 页面：`/artifacts`、`/artifacts/new`、`/artifacts/new/review`、`/artifacts/select`、`/artifacts/find`、`/artifacts/{inscriptionId}`、`/artifacts/{inscriptionId}/bind`、`/artifacts/{inscriptionId}/remove`、`/artifacts/{inscriptionId}/transfer`、`/artifacts/operations/{txid}` |
| OwnWord Web | 浏览器内的页面、状态容器与纯编排模块：`app/artifacts-app.tsx`、`app/artifacts-state.tsx`、`lib/artifact/api.ts`、`lib/artifact/create.ts`、`lib/artifact/binding.ts`、`lib/artifact/transfer.ts`、`lib/artifact/protocol.ts`、`lib/artifact/model.ts`、`lib/artifact/lookup.ts`、`lib/artifact/eligibility.ts`、`lib/artifact/image-store.ts`、`lib/artifact/draft.ts` |
| ownword-web 同源代理 | Next.js 路由 `app/api/[...path]/route.ts`：白名单转发 `/api/v1/*`，校验方法、查询键与 POST 的 Origin，请求体上限 12 MiB、上游超时 25 秒；`/api/wallet` 探测钱包模式，`/api/wallet/rpc` 转发测试钱包 CWI 方法 |
| `@1sat/actions` | 运行在 ownword-web 浏览器上下文的客户端库（ownword-web 使用 0.0.221），不是独立服务。Artifact 创建经 `inscribe.execute` 调用 `executeTrackedAction`，内部再调用钱包 CWI；身份连接时的 `computeBapId` 属于 Identity 流程，Artifact 写侧不重复调用 |
| Yours Wallet | 扩展 CWI（`window.CWI`）或本地官方核心测试钱包进程。ownword-web 经 `WalletProvider` 调用 `listOutputs`、`getPublicKey`、`createSignature`、`createAction`、`signAction`、`abortAction` 等；simulated 模式每个 CWI 方法经 `/api/wallet/rpc` 转发到测试钱包 `/rpc` |
| OwnWord API | `metanet4j-ownword`：`ArtifactController`、`ArtifactOperationController`、`ArtifactTransferController`、`IdentityArtifactAddressController`，以及 Artifact/Identity 用例与验证器 |
| PostgreSQL | 逻辑库 `bap_user`。Artifact 读写 `artifact_projection`、`artifact_number_observation`、`artifact_binding`、`artifact_transfer`、`idempotency_record`；身份读取 `bap_id`、`bap_signer`，查找页身份解析还读取 `identity_availability_event`、`identity_destruction_event`。跨表不建外键，DDL 由运维手工执行，应用不建表、不自动迁移 |
| legacy 1sat-server / mock chain | 编号读取来源：配置 `OWNWORD_LEGACY_1SAT_BASE_URL` 时 `LegacyInscriptionNumberQuery` 调用 `/inscriptions/{outpoint}`、`/inscriptions/num/{number}`、`/blocks/tip`；`mock` profile 将该基址指向本机 `/mock/1sat/api`，`demo` profile 使用固定夹具。默认未配置时不发外部请求 |
| Ordinal 查询源 | 生产默认 `PendingOrdinalQuery` 恒返回空；仅 `mock` profile 的 `MockOrdinalQuery` 以本机投影模拟 Ordinal 观测。`mock` 之外没有别的 `OrdinalQueryPort` 实现 |
| WhatsOnChain | 转移同步后的可选确认查询：`https://api.whatsonchain.com/v1/bsv/main/tx/{txid}`；失败只记日志，不改变同步成功响应 |
| BSV 主链 / MockServices | 钱包广播交易的目标。OwnWord Web 与 OwnWord API 都不构造、不签名、不广播 Artifact 交易；广播动作只由钱包执行 |

## 4. 读图约定

- 浏览器发出的 HTTP 请求先到 ownword-web 同源代理，再由代理转发到 OwnWord API 或测试钱包。主时序保留这一跳；细分时序按需要重复。
- 钱包统一归入 `Yours Wallet` 逻辑边界，包含扩展 CWI 与本地官方核心测试钱包两种实现。simulated 模式的逐方法转发见[钱包执行与广播边界](X-02-钱包执行与广播边界-20261225-140000.md)。
- `@1sat/actions` 作为浏览器端实现参与方列出，只用于 CREATE 的 `inscribe.execute` 与钱包 CWI 之间；其他写入的 OWB1/OWB2 载荷由 ownword-web 的 `lib/artifact/protocol.ts`、`lib/wallet/adapters/binding.ts`、`lib/wallet/adapters/transfer.ts` 组装。该边界与 Identity 文档一致。
- 后端只解码已签交易、验证签名/协议/归属、写投影与账本；不构造、不签名、不广播。钱包负责资金输入、签名与广播（live 模式当前写侧差异见观察文档）。
- 数据库箭头写具体表名；一次逻辑写入涉及多张表时，同一箭头可列出这些表，并在正文说明事务边界：
  - `artifact-operations/sync` 与 `artifact-transfers/sync` 的成功路径由 `IdempotencyService#execute` 包在一个数据库事务内：业务写入与 `idempotency_record` 插入同事务；校验失败不写幂等记录。
  - 观测接口按 `kind` 分别追加 `artifact_number_observation` 或更新 `artifact_projection`，各自独立提交，不做跨表事务。
  - 读取路径只查本地表；唯一的外部读取是受限内容源与转移同步内的 WhatsOnChain 确认查询。
- 写侧同步接口成功统一 `200`，幂等重放同样 `200`；不返回 `201/202`。读侧接口状态：详情 `200/400/404/503`，库存 `200/400/503`，观测 `200/202/400/404/502/503`（投影冲突时实际抛 `409`），按编号查找 `200/202/400/404/502`，内容 `200/404/413/415/502/503`，BAP Artifact 地址 `200/400/422/503`。
- 钱包在写侧需要的关键输入均有来源：`artifact_projection` 与 `artifact_transfer` 提供当前 outpoint/ownerBapId；钱包 `listOutputs` 提供 1-sat 输出、owner 派生材料与 BEEF；`bap_signer` 提供当前签名地址；BAP 签名使用当前代码固定的 `[1,"sigma"] identity-0` 密钥；接收地址来自 `GET /api/v1/identities/{bapId}/artifact-address`。
- 当前前端不保存 Review 快照、操作日志、rawTx、Action reference 或恢复材料。表单、图片与结果只留在内存；刷新或切换钱包后重新填写/读取。服务端的 `idempotency_record` 是唯一按 txid 回放的成功响应记录。
- 返回消息只保留关键业务结果，不展开完整响应字段。

### 4.1 协议与归属约定（当前代码）

- **BAP ID**：`Base58(RIPEMD160(SHA256(identity-0 地址)))`；钱包根密钥与 `identity-N` 的派生约定见 [Identity 读图约定](../../identity/时序图-Identity-完整流程/README.md#41-身份密钥派生约定与-yours-wallet-对齐)。Artifact 写侧不计算或持有根密钥。
- **签名密钥**：CREATE 的 SIGMA、BIND/REMOVE 的 Binding 载荷、TRANSFER 的 `OWB2|` 载荷当前都由 `identity-0` 地址签名。CREATE 经 `artifactInscribeWallet` 把 `@1sat/actions` 选到的 `identity-*` 映射为 `identity-0`；BIND/REMOVE/TRANSFER 直接使用 `BINDING_BAP_KEY`（`protocolID=[1,"sigma"]`、`keyID="identity-0"`、`counterparty="self"`）。SIGMA 与 Binding 验签使用 `BapId.derive(signer)`；Transfer 先查 `bap_signer` 记录，再以 `BapId.derive` 作初始地址补足。
- **CREATE**：铭文输出脚本尾部写 SIGMA tape（分隔符 + `SIGMA`/`BSM`/签名地址/65 字节 compact 签名/vin），签名覆盖 `inputHash=SHA256(outpointBytes(vin))` 与 `dataHash=SHA256(脚本前缀)` 的 `messageHash`。后端用 `SigmaArtifactSignatureVerifier` 验证；`creatorBapId` 由签名地址派生。
- **BIND/REMOVE**：钱包花费当前 Artifact 1-sat 输出并重锁同额给同一 owner，附独立 OP_RETURN 单次 push `OWB1|<canonical JSON>`，字段顺序为 `action,bapId,inscriptionId,origin,outpoint,signer,version,sig`；BAP 签名覆盖去掉 `sig` 后的载荷，owner 花费签名覆盖整笔交易。
- **TRANSFER**：钱包花费当前 Artifact 1-sat 输出，把 1-sat 锁到接收 BAP 当前 signing 地址，附 0 值 MAP `app=ownword/type=artifact-transfer/origin/toBapId`（非权威发现提示）与独立 OP_RETURN `OWB2|<canonical JSON>`，字段顺序为 `action,fromBapId,origin,outpoint,signer,toBapId,version,sig`。BAP 签名覆盖 `OWB2|` + 去掉 `sig` 后的精确 JSON；后端同时验证 owner 花费签名与接收地址。
- **归属**：`ownerBapId` 从创建快照 `created_bap_id` 出发，取最新有效 `artifact_transfer(kind=TRANSFER, state in BROADCAST/CONFIRMED)` 的 `to_bap_id`；当前 outpoint 从 `created_outpoint` 沿账本 `from_outpoint → to_outpoint` 走到未消费末端。BIND/REMOVE 只移动输出，不改变 `ownerBapId`；地址只表达链上控制。
- **编号与状态**：编号只由 `InscriptionNumberQuery` 提供，不在本地发号；编号稳定阈值为 6 个确认。编号状态不参与 BIND/REMOVE/TRANSFER 的资格判定。
- **网络**：当前 Artifact 接口没有 `network` 字段，创建、观测与转移按 mainnet 处理；`artifact_projection` 写 `network=main`、`scope=mainnet`，`artifact_transfer` 不保存 network/scope。

## 5. 当前实现摘要

- 库存、详情、按编号查找、观测与受限内容读取均有完整 HTTP 入口；详情/库存/查找只读本地数据库，不实时查链。受控内容读取依赖 `OWNWORD_CONTENT_BASE_URL`，未配置时返回 502，详情页面只能显示内容类型。
- CREATE 经 `@1sat/actions` 的 `inscribe.execute` 创建带 SIGMA 的铭文；后端验证信封与 SIGMA 后写 `artifact_projection` 与 `idempotency_record`，不写 `artifact_binding` 或 `artifact_transfer`，创建者 BAP 自动成为初始 `ownerBapId`。
- CREATE 的 `signWithBAP` 路径依赖钱包 `bap` basket 的 `type:id`/`seq:` 输出；E2E 用 `@1sat/actions` 预置身份，OwnWord 自身的 Identity 发布不写 basket/tags，真实链路可能无法解析当前签名密钥。
- BIND/REMOVE/TRANSFER 在浏览器内组装协议载荷，钱包完成 BAP 与 owner 双签后提交同步接口；BIND 写 `artifact_binding` 与 `artifact_transfer`，REMOVE 在存在当前关联时结束 `artifact_binding` 并写 `artifact_transfer`，TRANSFER 写 `artifact_transfer` 并结束旧 Current，三者都写 `idempotency_record`。BIND 与 REMOVE 不改变 `ownerBapId`；TRANSFER 更新 `ownerBapId`。
- Transfer 的目标编码 `OWB2|` 在代码中已实现，`BsvArtifactTransferVerifier` 与 `lib/wallet/adapters/transfer.ts` 都按 v2 canonical JSON 处理；模块 README、Contracts v0.3.0 头部与 v1.0.0 后端实现设计仍写着 `OWBAP1` 待迁移，属于文档口径落后于代码，已在观察文档列出。
- 写侧前端目前有两类广播表现：CREATE 由 `@1sat/actions` 经钱包 `signAction` 广播；BIND/REMOVE/TRANSFER 在 simulated 模式广播到测试钱包的 MockServices，在 live 模式以 `noSend=true` 只签名并上报，前端没有后续 `broadcastTransaction` 调用。
- 编号与 ownership 观测接口已打通，但默认生产 profile 没有编号源（`PendingInscriptionNumberQuery` 恒空），也没有 Ordinal 源（`PendingOrdinalQuery` 恒空）；E2E 的 `mock` profile 通过本机 mock 编号接口与 `MockOrdinalQuery` 覆盖成功分支，不能作为生产链上事实。
- 账户切换与刷新按 epoch/bapId 丢弃迟到响应；提交锁只防双击。结果页优先使用内存回执，刷新或直接打开链接时按 txid 读取 `idempotency_record`。

## 6. 验证范围与未验证项

- 已核对：当前前后端源码、DDL、生成态 OpenAPI v1.0.0、Contracts、v1.0.0 前后端实现设计与 E2E 用例文本；本目录 29 张 PlantUML 图用本地 PlantUML 1.2024.7 无头渲染全部通过；Markdown 相对链接/锚点与表格列数已用临时脚本检查；根仓库 `git diff --check` 通过。
- 未重新执行：浏览器实际操作、前端单测（`npm test`）、后端单测、E2E、真实钱包扩展、主网广播、WhatsOnChain 查询、legacy 1sat-server、公共索引与重组实验。E2E 文件只在文本层面作为当前行为证据引用，不代表本次运行通过。
- E2E 用例文本：`tests/artifact/{create,bind,rebind,detail,find,gate,review,transfer,transfer-boundaries}.spec.ts`、`tests/acceptance/{artifact-acceptance,artifact-boundaries,artifact-migration-rotation}.spec.ts`；仅作为当前行为与调用边界的证据引用。
- E2E 实际覆盖条件：后端 `mock` profile 使用本机 mock 编号上游与 `MockOrdinalQuery`；钱包为本机官方核心测试钱包，经 MockServices 广播；E2E 服务配置未设置 `OWNWORD_CONTENT_BASE_URL`，内容预览成功路径、live 扩展、真实主网确认与重组不在 E2E 覆盖内。
- 未覆盖：Content、Identity、Relationship 的完整业务时序；仅在涉及 `bap_id`/`bap_signer`/`identity_availability_event`/`identity_destruction_event` 读取、身份名称显示、写入投影与资源归属时引用其表与入口。真实生产网关超时、代理 25 秒限制与外部索引差异不在本文范围。
