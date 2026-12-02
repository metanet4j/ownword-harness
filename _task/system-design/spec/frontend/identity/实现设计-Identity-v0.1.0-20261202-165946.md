# Frontend Identity v0.1.0 实现设计（创建 / 编辑 / 查询）

> 状态：needs-review。本文是 v0.1.0 Identity-only 目标的前端实现设计，只覆盖身份创建、编辑和查询的完整流程。产品事实以核心认知与 Identity 领域设计为准；本文只写前端如何映射、调用、保存和表达，不重定义业务规则。
>
> 基线：前端 `metanet4j/ownword-web` `feature/ownword-v0.1.0`（`04bb127`），本地 worktree 为 `_task/fronted-worktree/identity-v0.1.0`；原型 `metanet4j/ownword-design-prototype` `codex/prototype-official-s2`（`9723962`），目录为 `_task/prototype-worktree/ownword-official-s2/ownword-prototype`。
>
> 范围决定：2026-12-02 用户确认本期不做可用性/销毁门禁，登记为后续依赖；Key Rotation 按 [PRD v0.1 §9](../../prd/v0.1/设计文档v0.1.md) 的裁决下放 v0.1.1。

## 1. 目标与范围

### 1.1 本期交付

```text
Connect Wallet
  → Resolve Identity
  → Setup（新建或补全资料）
  → Review
  → Wallet 授权与提交
  → 同步与回读
  → My Identity
  → Edit Profile → Review → Wallet → 回读
  → 会话内公开预览
```

用户在本期能够：

1. 连接 Yours Wallet，读取当前账户的 BAP ID；
2. 新建身份或补全缺失资料，并在钱包授权后完成链上提交与业务同步；
3. 查看 My Identity，复制完整 BAP ID，查看头像、名称、类型和简介；
4. 编辑资料并在钱包授权后保存，回读后显示新值；
5. 在会话内预览公开身份，不生成分享 URL；
6. 在账户切换、断开、取消、失败和结果未知时得到明确状态。

### 1.2 非目标

| 项 | 处理 | 依据 |
| --- | --- | --- |
| Key Rotation / Identity Security 页 | 下放 v0.1.1 | PRD v0.1 §9 第 5 项 |
| 身份可用性停用/启用 | 本期不实现入口与门禁 | 后端无字段；用户 2026-12-02 决定延期 |
| 身份销毁 `DESTROYED` | 本期不展示、不判定 | 同上 |
| Content、Artifact、Relationship、Explorer | 不进入本期 | PRD v0.1 §2.2 |
| 任意 BAP ID 搜索 | 不提供 | PRD v0.1 §2.2 |
| 公开主页分享 URL | 不提供 | PRD v0.1 §9 第 4 项 |
| Attestation、Messaging | 不提供 | PRD v0.1 §2.2 |

### 1.3 延期的依赖

| 依赖 | 现状 | 对本期的影响 |
| --- | --- | --- |
| `IdentityAvailability`、`destroyedTxid` 读取 | 后端代码结构设计登记为 TODO，当前不产出 | 创建、编辑前不做停用/销毁门禁；不得由本地推断 |
| `GET /api/v1/transactions/{txid}/proof` | 设计已定，后端代码未落地 | 缺广播回执时只能保持 `UNKNOWN`，按 txid 等待或重查 |
| 钱包 Action 返回 actionId/reference | 现有身份 Action 不返回 | 跨会话恢复依赖本地 Journal 和 TxID |

## 2. 事实来源与冲突处理

### 2.1 依据

| 来源 | 本文使用部分 |
| --- | --- |
| [核心认知 · Identity](../../domain/identity/核心认知-Identity.md) | F-ID-01/02/03/05、§7.2 资料字段、§7.10 查询模型、§9.2 状态 |
| [Identity 领域设计](../../domain/identity/领域设计-Identity-v0.4.0-20261126-150643.md) | 意图、Review、Journal、账户切换、结果分类、恢复约束 |
| [简化设计 v0.1.0](../../domain/identity/实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md) | 单一 live、同步按 txid 幂等、读路径、proof 用途 |
| [PRD v0.1](../../prd/v0.1/设计文档v0.1.md) | 页面、交互、28 条 BDD、待确认裁决 |
| [前端实现设计 v0.4.0](实现设计-Identity-v0.4.0-20261117-175100.md) | 端口、资料映射、失败语义；作为跨版本参考 |
| [钱包与交易执行实现设计](../supporting/实现设计-钱包与交易执行-v0.4.0-20261118-164032.md) | 执行路径、Atomic BEEF 取 rawTx、恢复边界 |
| [后端 Identity 代码结构设计](../../backend/identity/代码结构设计-Identity-v0.4.0-20261126-163000.md) | 当前读侧字段、可用性 TODO |
| [Identity BDD](../../contracts/acceptance/identity.feature) | 身份解析与发布的验收断言 |
| 官方 S2 原型 `9723962` | 页面结构、状态、文案和视觉依据 |

### 2.2 冲突处置

旧 [v0.1.0 真实集成设计](../设计文档v0.1.0-真实集成-20261013-183000.md) 与生成态 OpenAPI 中以下条款已失效，实施按本表执行：

| 旧条款 | 现行口径 |
| --- | --- |
| `scope: mainnet \| broadcast-mock` 双模式 | 只有 `live`，scope 固定 `mainnet`；不存在模拟投影 |
| `POST /transactions/sync` 带 `operationId` | 请求只含 `bapId`、`txid`、`rawTx`，`Idempotency-Key` 等于 `txid` |
| `GET /identity-operations/{id}` 恢复 | 接口删除；恢复只依赖本地 `OperationJournal` 与 TxID |
| `GET /transactions/{txid}` 回执 | 接口删除；交易证据读取走只读 proof，尚未落地 |
| OpenAPI 声明 `operationId + txid` 双键幂等 | 以代码注解和实际响应为准，生成态待重新生成 |
| MongoDB 投影 | 平台 PostgreSQL `bap_id`、`bap_signer`、`bsocial_tx_record` |

## 3. 路由与页面状态

### 3.1 路由

| 路由 | 原型状态 | 用途 | 进入条件 |
| --- | --- | --- | --- |
| `/` | welcome | 品牌页与连接入口 | 未连接或主动断开 |
| `/identity` | resolving / resolve-error / identity | 解析中、解析失败、My Identity | 已连接 |
| `/identity/setup` | setup / incomplete | 新建身份或补全资料 | 解析为未知或资料不完整 |
| `/identity/review` | review | 冻结资料与钱包授权入口 | 表单校验通过 |
| `/identity/result` | processing / ready / unknown / cancelled / failed | 提交结果 | 已发起钱包操作 |
| `/identity/edit` | edit | 编辑已发布资料 | 已有完整身份 |
| `/identity/preview` | identity-view | 会话内公开预览 | 已有完整身份 |

路由只决定展示位置，不构成权限；每次操作仍以当前 Wallet 会话和实体数据为准。未知路由交给 `notFound()`。

### 3.2 解析分流

```text
已连接
  ├─ 请求失败 / 超时 / bapId 不一致 → resolve-error（Retry / Disconnect）
  ├─ kind = unknown              → setup（新建）
  ├─ 已存 + profile.name/type 缺失 → setup（补全，提示 Complete your profile）
  └─ 已存 + 资料完整              → identity
```

| 传输结果 | 前端结论 | 页面 |
| --- | --- | --- |
| `kind = unknown` | 未查到身份 | Setup，允许新建 |
| 无 `kind` 且 `bapId` 匹配 | 已存身份 | 按 `profile` 是否含 `name`、`type` 分流 |
| `profile = null` | 资料不完整 | Setup，保留 BAP ID 与当前签名地址 |
| `profile.name` 或 `profile.type` 缺失 | 资料不完整 | Setup |
| 400 `INVALID_IDENTIFIER` | 请求参数错误 | resolve-error，不重试同一值 |
| 502 / 503 / 超时 | 未知 | resolve-error，可重试 |
| 响应 `bapId` 与请求不一致 | 数据错误 | resolve-error，保留双值供排查 |

解析失败与身份不存在分开表达。`unknown` 不写成 not published，404 不当作未发布。

### 3.3 页面要素

| 页面 | 关键要素 | 约束 |
| --- | --- | --- |
| Setup / Edit | 头像、名称、类型、简介、返回、Review | 头像只接受本地 PNG/JPEG/WebP，≤5 MiB；名称 ≤100 字素簇，简介 ≤1000；类型为 Person / Organization |
| Review | 资料预览、完整 BAP ID 与复制、影响说明、返回、确认 | 冻结后字段不可变；确认即请求钱包授权 |
| Result | 处理中、成功、取消、失败、未知 | 未知显示 TxID 与“稍后重试”，不显示成功 |
| My Identity | 头像、名称、类型、简介、BAP ID、复制、编辑、查看公开身份 | BAP ID 在首屏；复制始终复制完整值 |
| Preview | 只读资料与 BAP ID | 会话内预览，不生成 URL，不提供关系或资产操作 |

文案键集中在 `lib/domain/copy.ts`，中英文同步维护。视觉与布局按原型 `9723962` 的身份页，组件使用 `@react-spectrum/s2@1.6.0`。

## 4. 端口与模块

### 4.1 端口

| 端口 | 实现位置 | 职责 | 失败语义 |
| --- | --- | --- | --- |
| `WalletIdentityPort` | `lib/wallet` | 连接、会话、accountPublicKey、BAP ID、BAP 公钥 | 未连接或权限未决时保留草稿，不推断新身份 |
| `WalletExecutionPort` | `lib/wallet` | `prepareTransaction` / `recoverPreparation` / `abortPreparation` / `broadcastTransaction` | 拒绝、未提交、未知分开；未知保留原引用 |
| `BackendIdentityReadPort` | `lib/domain/publish.ts`、`app/identity-state.tsx` | `GET /identities/{bapId}` 到视图 | 超时与 5xx 归未知，可重试 |
| `SignedTransactionSyncPort` | `lib/domain/publish.ts` | 提交已签原交易并读取回执 | 失败保留 rawTx，按同一 txid 重试 |
| `OperationJournalPort` | `lib/domain/journal.ts` | IndexedDB 保存与恢复意图、Review、执行引用 | 本地存储失败阻止广播 |
| `AssetReadPort` | 同源 `/api` | 读取头像字节 | 404 不填充占位图，显示默认头像 |

### 4.2 模块

| 文件 | 职责 |
| --- | --- |
| `app/identity-app.tsx` | 路由内页面、表单、Review、结果、导航与复制 |
| `app/identity-state.tsx` | 会话、解析、草稿、Review、发布、恢复、账户切换 |
| `app/identity/[[...screen]]/page.tsx` | 路由白名单 |
| `lib/domain/publish.ts` | 交易编排、钱包调用、同步、回读、恢复 |
| `lib/domain/journal.ts` | operationId 索引、账户入口、冲突拦截 |
| `lib/domain/types.ts` | DTO、视图映射、校验、HTTP 封装 |
| `lib/domain/protocol.ts` | BAP/ALIAS/B 输出与 AIP 签名校验 |
| `lib/wallet/*` | CWI、Yours、测试钱包适配 |

依赖方向为 `UI → Application → Domain/Ports ← Adapters`。页面不直接调用 CWI，也不读取钱包内部存储。

### 4.3 执行路径

本期采用两阶段执行：应用构造 BAP ID、ALIAS 与 B 图片输出，经钱包 `prepareTransaction` 取得已签 `rawTx` 和 `txid`，先在 IndexedDB 保存，再 `broadcastTransaction` 提交同一份原交易。该路径属于[钱包设计 §3.2](../supporting/实现设计-钱包与交易执行-v0.4.0-20261118-164032.md)的定制协议路径，需要由适配器保证签名覆盖和原交易不被替换。

高层身份 Action 不暴露 actionId/reference，也不能在广播前取得最终 rawTx，本期不作为主路径；若后续改用高层 Action，恢复语义与本文一致。

## 5. HTTP 契约

### 5.1 读取身份

`GET /api/v1/identities/{bapId}`

命中时 `data`：

```ts
type IdentityHit = {
  bapId: string;
  profile: { name: string | null; type: string | null; bio: string; imageUrl: string | null } | null;
  currentAddress: string | null;
  idTxid: string | null;
  profileTxid: string | null;
  missingFields: string[];
  signatureStatus: "valid" | "unverified";
  scope: "mainnet";
};
```

未命中时 `data`：

```ts
type IdentityUnknown = {
  kind: "unknown";
  bapId: string;
  profile: null;
  idTxid: null;
  profileTxid: null;
  missingFields: [];
  signatureStatus: "unverified";
  indexCoverage: { status: "unknown"; provider: null; checkpoint: null; historyComplete: false; recentWindowComplete: false; observedAt: null };
  scope: "mainnet";
  currentAddress: null;
};
```

前端映射：

| 传输字段 | 视图字段 | 处理 |
| --- | --- | --- |
| 是否存在 `kind = unknown` | `exists` | 只有 `unknown` 表示未查到；其余按已存身份 |
| `bapId` | `bapId` | 必须与请求一致，否则 `IDENTITY_MISMATCH` |
| `profile.name`、`profile.type` | `profile` | `bio` 缺省为空串，`imageUrl` 缺省为 `null` |
| `profile.imageUrl` 以 `b://` 开头 | 头像地址 | 通过 `GET /assets/{txid}` 读取字节 |
| `missingFields` | 完整度 | 含 `name` 或 `type` 即资料不完整 |
| `signatureStatus` | 签名状态 | 只展示，不据此推断现实身份 |
| `currentAddress` | 当前签名地址 | 与钱包 BAP 公钥派生地址不一致时禁止提交 |
| `meta.source`、`meta.observedAt` | 来源与时点 | 页面展示或用于判断 stale |

`kind` 缺失时按命中处理，兼容当前后端不返回 `kind` 的实现；`stored`、`incomplete`、`empty`、`published` 等旧值按“已存”处理，`unknown` 以外的值都不当作未发布。

### 5.2 同步原交易

`POST /api/v1/transactions/sync`

```ts
type SyncRequest = { bapId: string; txid: string; rawTx: string };
```

请求键必须恰好是这三个，多一个或少一个返回 400 `INVALID_REQUEST`；`Idempotency-Key` 必须等于 `txid`。

| 状态 | 含义 | 前端处理 |
| --- | --- | --- |
| 200 | 同一 txid 已应用 | 视为成功，继续回读 |
| 201 | 本次应用成功 | 视为成功，继续回读 |
| 202 | 未归属，未写入业务表 | 不当作成功；保留 rawTx，显示待核实 |
| 400 | 请求形状或幂等键错误 | 修正请求，不重试同一错误体 |
| 409 | txid 已属于其他 BAP ID | 停止，保留本地证据并提示冲突 |
| 422 | 交易无效或 TxID 不匹配 | 停止，保留 rawTx 与错误码 |
| 503 | 存储不可用 | 可重试，同一 txid |

同步成功只表示业务记录已写入；页面必须再读取 `GET /identities/{bapId}` 才显示资料成功。`202` 与 4xx/5xx 都不授权重新签名或新建交易。

### 5.3 头像

`GET /api/v1/assets/{txid}` 返回已验证图片字节与 `Content-Type`。仅当 `profile.imageUrl` 是 `b://<txid>` 时使用；404 显示默认头像，不回填地址、不拼接外部 URL。

### 5.4 交易 proof

`GET /api/v1/transactions/{txid}/proof` 为只读，按 txid 返回 `rawTx`、`status`、`applied`、`networkAccepted`、`confirmations`、`observedAt`。本期后端尚未实现，前端不得依赖。

可用后的使用边界：

- Journal 已有 `broadcastReceipt.status = accepted`：直接同步，不调用 proof；
- Journal 缺回执但保留 txid：用 proof 取 `rawTx`，复算 TxID 一致后记录链上观测并同步；
- 只有 txid、取不到 rawTx：保持 `UNKNOWN`；
- `status = unknown` 表示上游暂未取到，不表示未广播。

### 5.5 错误映射

| 错误码 | 页面分类 | 处理 |
| --- | --- | --- |
| `USER_REJECTED` | 取消 | 显示 Cancelled，保留草稿 |
| `ACCOUNT_CHANGED` | 取消 | 作废旧 Review，按新账户重解析 |
| `NOT_CONNECTED` | 拒绝 | 回到连接入口 |
| `PREPARATION_UNSUPPORTED` | 拒绝 | 提示钱包不支持，不降级为不签名提交 |
| `INVALID_PROFILE` | 拒绝 | 定位字段，停留表单 |
| `IDENTITY_MISMATCH` | 拒绝 | 保留双值，要求重新解析 |
| `PROFILE_CHANGED` | 拒绝 | 重新读取后再 Review |
| `BROADCAST_NOT_CONFIRMED` | 未知 | 保留原交易，等待或重试同步 |
| `SERVICE_UNAVAILABLE` / `STORAGE_UNAVAILABLE` | 未知 | 可重试，显示上次数据的时点 |
| `INVALID_REQUEST` / `INVALID_TRANSACTION` / `TXID_MISMATCH` | 失败 | 停止，不重发同一错误体 |
| `OPERATION_CONFLICT` | 冲突 | 停止并展示已有关联，不覆盖原记录 |

## 6. 本地对象与状态

### 6.1 会话

```ts
type IdentitySession = {
  accountPublicKey: string;
  bapId: string;
  network: "main";
  epoch: number;
};
```

`epoch` 在连接、账户切换和断开时递增；异步响应回调必须比对捕获的 epoch，旧响应不得写回新会话。会话不保存私钥、助记词或钱包内部记录。

### 6.2 意图与 Review

```ts
type IdentityIntent = {
  operationId: string;
  kind: "create" | "profile-update" | "identity-init" | "avatar";
  bapId: string;
  sessionEpoch: number;
  profile: Profile;
  expectedProfileTxid: string | null;
};
```

Review 冻结 `bapId`、账户、资料、头像摘要、执行路径和目标交易集合。确认后任一字段变化都要重新 Review。`operationId` 在冻结时生成，一笔原交易一个，多笔共享一个本地 `flowId`。

### 6.3 Journal

```ts
type OperationRecord = {
  operationId: string;
  flowId: string;
  bapId: string;
  kind: IdentityIntent["kind"];
  status: IntentStatus;
  profile: Profile;
  profileDigest: string;
  txid: string | null;
  rawTx: string | null;
  walletReference: string | null;
  broadcastReceipt: BroadcastReceipt | null;
  avatarFile?: File;
  lastObservedAt: string | null;
};
```

意图与 Journal 在同一本地事务写入；写入失败不进入广播。Journal 只保存实际取得的材料，缺失保持 `null`，不制造 TxID 或引用。草稿本身留在页面状态，Review 后的冻结快照随 Journal 保存以支持恢复。

### 6.4 意图状态

| 本状态 | 页面 | 进入下一状态 |
| --- | --- | --- |
| `REVIEWED` | Review 已冻结 | 请求钱包准备 |
| `PREPARED` | 已取得 rawTx 与 txid，尚未广播 | 广播 |
| `BROADCASTING` | 广播中 | accepted / rejected / unknown |
| `SUBMITTED` | 已接受，待同步 | 同步成功 |
| `READING_BACK` | 已同步，回读中 | `COMPLETED` |
| `COMPLETED` | 资料已回读 | 终态 |
| `CANCELLED` | 钱包拒绝或用户关闭，确认未提交 | 终态，保留草稿 |
| `FAILED` | 已核实失败 | 终态，可重新 Review |
| `OUTCOME_UNKNOWN` | 超时、丢回执或无法确认 | 按原 txid 恢复；不新建交易 |

`OUTCOME_UNKNOWN` 不能直接转 `FAILED`，也不能触发第二笔交易。

### 6.5 五类结果

| 类别 | 判定 | 用户可见 |
| --- | --- | --- |
| 拒绝 | 校验失败、权限不支持 | 具体原因与修正入口，停留表单 |
| 取消 | 钱包明确拒绝或关闭，且确认未提交 | Cancelled，草稿保留 |
| 不可用 | 本期延期，不产生 | 不显示 |
| 已销毁 | 本期延期，不产生 | 不显示 |
| 结果未知 | 超时、丢回执、Adapter 无法确认 | TxID 与重试入口，不显示成功 |

## 7. 流程

### 7.1 创建

1. 连接后解析为 `unknown` 或资料不完整，进入 Setup。
2. 校验名称、类型、简介、头像；计算资料摘要。
3. Review 冻结 BAP ID、账户、资料、头像摘要和计划交易。
4. 读取钱包 BAP 根公钥与当前公钥，派生地址；与解析到的 `currentAddress` 不一致时停止。
5. 构造 ID、ALIAS 与可选 B 图片输出；准备并保存 Journal，再广播同一原交易。
6. 每笔交易独立 `operationId`；同步只发送 `bapId`、`txid`、`rawTx`。
7. 全部业务交易同步成功后回读 `GET /identities/{bapId}`，资料与冻结值一致才显示成功。

交易组合按钱包能力确定：无头像时 ID 与 ALIAS 可合并为同一笔或拆成两笔；有头像时依次 ID、头像、ALIAS，最多三笔。任一笔取消不删除已提交的前序交易，结果页逐笔表达。

首次创建允许解析结果为 `unknown`，不得因为公共历史未知而阻止钱包授权。若同步或回读发现该 BAP ID 已有公开身份，停止新建并提示恢复现有身份。

### 7.2 编辑

1. My Identity 进入 Edit，预填当前资料与头像。
2. 未修改时禁止 Review；修改后校验字段。
3. Review 冻结资料与 `expectedProfileTxid`。
4. 确认前重新读取身份；`profileTxid` 变化则提示 `PROFILE_CHANGED`，回到最新资料重新编辑。
5. 头像变化时先发布头像交易，再发布 ALIAS；无变化时只发布 ALIAS。
6. 同步成功后回读，回读值替换页面资料。

编辑不改变 BAP ID，不创建第二个身份。

### 7.3 查询

- My Identity 显示回读资料；无资料时显示 BAP ID 与补全入口，不用模板文字填充简介。
- BAP ID 在首屏可见，缩略显示，复制使用完整原值；复制失败保留标识并提示。
- 头像按 `b://` 读取，缺失显示默认头像。
- 预览复用同一份已回读数据，只读展示；不显示关系、资产或内容。
- 解析失败显示可重试的未知状态与上次已核实时点，不显示“未发布”或空资料。

### 7.4 取消、失败与未知

| 情况 | 处理 |
| --- | --- |
| 钱包拒绝 | 确认未提交后标记 Cancelled；草稿保留，可再次 Review |
| 钱包报错但可能已提交 | 按未知处理，保留 TxID 与 rawTx，查询后再判定 |
| 广播超时或回执丢失 | `OUTCOME_UNKNOWN`；不重新准备、不新建交易 |
| 同步 202 | 不显示成功；保留 rawTx，按 txid 重试或等待 |
| 同步 4xx/5xx | 4xx 停止并展示原因；5xx 可按同一 txid 重试 |
| 回读未完成或失败 | 显示处理中或未知，不以同步成功代替资料成功 |

## 8. 账户切换、断开与恢复

### 8.1 账户切换

钱包账户变化时：

1. `epoch` 递增，当前未提交的 Review 与草稿失效，页面清空旧账户资料；
2. 重新读取新账户的 BAP ID 并解析身份；
3. 已提交但未完成的 Journal 保留原 `bapId`，不改成新账户，也不作为新账户数据展示；
4. 旧账户的迟到响应按捕获的 epoch 丢弃。

### 8.2 断开

只结束当前应用会话，不清除钱包数据。断开后回到 Welcome，移除页面上的身份上下文；Journal 保留在本机，重新连接同一账户时继续恢复。

### 8.3 恢复

启动或重新连接时：

1. 按 `bapId` 读取 Journal 的最新操作；
2. `COMPLETED` 直接展示，不重复提交；
3. 有 `txid` 且未完成：以同一 txid 重试同步；同步 200/201 后回读；
4. 有 `rawTx` 但无回执：不重新准备，按同一原交易查询或重试；
5. 只有 `operationId` 没有 `txid`：保持 `UNKNOWN`，等待 proof 接口或钱包记录，不推测已广播；
6. 新建操作前，已有未完成的操作阻止第二次提交并提示恢复入口。

## 9. 验收映射

PRD 共 31 条场景，减去下放 v0.1.1 的 Key Rotation 3 条，本期适用 28 条。

| PRD 场景组 | 条数 | 前端实现检查 |
| --- | --- | --- |
| 5.1 连接 Wallet | 3 | 成功进入解析；取消显示 Connection cancelled 并回 Welcome；失败显示 Connection failed 与 Try Again |
| 5.2 Account Switch 与 Disconnect | 2 | 切换后终止未提交 Review、清空旧身份并重解析；断开移除上下文并回 Welcome |
| 5.3 Identity 自动分流 | 4 | 完整资料进 My Identity；未知进 Setup；资料不完整进 Setup 并提示补全；解析失败显示重试与断开 |
| 5.4 创建 Identity | 5 | 校验通过进 Review；字段错误停留表单；授权后显示 Creating 与 ready；取消显示 Creation cancelled 且保留资料；失败显示 Couldn't create 与 Try Again |
| 5.5 查看与复制 | 3 | 首屏显示头像、名称、类型、简介、BAP ID；复制完整值并显示 Copied；复制失败保留标识并提示 |
| 5.6 修改 Profile | 3 | 保存显示 Saving 后 Saved 并更新 My Identity；取消显示 Saving cancelled 且保留编辑值；离开未保存内容时确认丢弃 |
| 8.8 国际化 | 3 | 首次英文；切换中文立即生效并持久化；切换语言不改变 BAP ID 与资料 |
| 5.9 主题 | 3 | Light/Dark 使用语义 Token 并持久化；切换不引起布局跳动；状态不只靠颜色 |
| 5.10 响应式与无障碍 | 2 | 320px 无溢出、主操作可用；键盘焦点可见、图标按钮有可访问名称 |

补充检查（不属于 PRD 场景，但由领域与当前契约决定）：

| 检查 | 期望 |
| --- | --- |
| 同步请求形状 | 只含 `bapId`、`txid`、`rawTx`，幂等键等于 txid |
| 未知身份创建 | `kind = unknown` 允许进入 Review 与钱包授权 |
| 同步 202 | 不显示成功，保留 rawTx 并显示待核实 |
| 同一 operationId 重复点击 | 只产生一次钱包调用 |
| 账户切换后的 Journal | 原 bapId 保留，不改归属 |
| 回读前后 | 同步成功但回读未完成时显示处理中，不显示 Published |

## 10. 与现有实现的差距

当前 `04bb127` 已有完整页面与钱包适配，以下行为需要按本文调整：

| 项 | 现状 | 目标 |
| --- | --- | --- |
| 运行模式 | `live` / `simulated` 双分支与 `broadcast-mock` | 只保留 `live`，删除模拟分支 |
| 同步请求 | 发送 `operationId` 并校验 `broadcastMode` | 只发送三个字段，不校验模式 |
| 操作恢复 | 调用 `/api/v1/identity-operations/{id}` | 删除调用，只用 Journal 与 TxID |
| 解析分流 | 依赖 `kind = published/incomplete/stored/empty` | 命中无 `kind` 时按已存处理，只有 `unknown` 表示未查到 |
| 首次创建 | `mainnet + unknown` 抛 `PUBLIC_IDENTITY_UNVERIFIED` | 允许未知身份进入创建，钱包能力作为准入 |
| 头像地址 | 本地 blob 预览 | 回读后按 `b://` 走 assets 接口 |
| proof | 未使用 | 接口落地后只用于缺回执恢复 |
| 可用性/销毁 | 未实现 | 本期保持未实现，不新增前端推断 |

## 11. 实施顺序与验证

1. 对齐契约与类型：`Resolution` 视图、同步三字段、删除模拟与 operation 查询。
2. 创建流程：解析分流、Setup、Review、准备与广播、同步、回读、Result。
3. 编辑流程：预填、脏检查、`profileTxid` 冲突、头像更新、回读。
4. 查询与预览：My Identity、复制、`b://` 头像、会话内预览。
5. 恢复与账户切换：Journal 恢复、epoch 隔离、取消与未知结果。
6. 视觉与文案：按原型 `9723962` 核对布局、状态和双语。

验证范围：

- `npm run typecheck`、`npm run build`、`npm test`；
- Yours 测试钱包的连接、创建、编辑、取消、账户切换和丢回执场景；
- 真实后端 `GET identities`、`POST transactions/sync`、`GET assets` 的联调；
- 浏览器检查桌面与 390px 视口、中英文、浅色与深色；
- 主网发布不在本期验收范围，模拟结果不能记为已发布。

## 12. 未决事项

| 事项 | 状态 | 处理 |
| --- | --- | --- |
| 可用性/销毁门禁 | 用户 2026-12-02 决定延期 | 后端补字段后再设计；本期不显示、不推断 |
| proof 接口落地时间 | 设计已完成，代码未实现 | 落地前缺回执只保持 `UNKNOWN` |
| 钱包 Action 无 reference | OQ-ID-01 | 跨会话恢复依赖 TxID 与本地 Journal |
| Profile 类型一致性 | 核心认知 §12.7 | 本期只支持 Person / Organization，不改身份声明类型 |
| 原型提交口径 | 用户 2026-12-02 裁决以 `master` 为准；`dev` 的 v0.4.0-r1~r6 已合入 `master`（合并提交 `50d08e2`，树与 `9723962` 一致） | 版本清单已更新为 `master` @ `9723962` |
| 分支基线 | 当前 worktree 使用 `feature/ownword-v0.1.0` | 用户确认后固定，或另建本期分支 |

## 13. 依据

- [核心认知 · Identity](../../domain/identity/核心认知-Identity.md)
- [Identity 领域设计](../../domain/identity/领域设计-Identity-v0.4.0-20261126-150643.md)
- [Identity 简化设计 v0.1.0](../../domain/identity/实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md)
- [PRD v0.1](../../prd/v0.1/设计文档v0.1.md)
- [v0.1.0 版本清单](../../versions/v0.1.0.yaml)
- [Identity BDD](../../contracts/acceptance/identity.feature)
- [钱包与交易执行实现设计](../supporting/实现设计-钱包与交易执行-v0.4.0-20261118-164032.md)
- [后端 Identity 代码结构设计](../../backend/identity/代码结构设计-Identity-v0.4.0-20261126-163000.md)
