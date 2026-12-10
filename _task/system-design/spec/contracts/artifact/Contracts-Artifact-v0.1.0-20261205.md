# Artifact 前后端契约冻结稿（OwnWord v0.1.0）

> 状态：**frozen v1**（2026-12-05）。用户已授权直接冻结；本文是后端 P2/P3 与前端契约门禁的进入条件。语义变更须出新版本，笔误订正不得改变接口形状。
> 范围：7 条 Artifact API、统一信封与错误码、`fid`、OwnWord Binding v1 编码与验证、CREATE SIGMA 编码与验证、交易 raw/EF/BEEF 三格式、4 张表的持久化契约、受限内容读取、外部依赖登记。
> 权威关系：业务事实以[Artifact 核心认知](../../domain/artifact/核心认知-Artifact.md)为准；接口形状、错误码、链上编码以本文为准；后端与前端实现设计若与本文冲突，按缺陷修正设计或本文。生成后的 OpenAPI 由代码注解产出，是 schema 机读形态；生成物与本文不一致同样按缺陷处理。
> 下游：[入口说明](README.md)、[验收清单](../acceptance/验收清单-Artifact-v0.1.0-20261205.md)、[可执行 DDL](../../../../backend-worktree/artifact-v0.1.0/metanet4j-component/metanet4j-store-sql/src/main/resources/ddl/artifact-v0.1.0.sql)、[BDD 场景](../acceptance/artifact.feature)。

## 1. 冻结边界

### 1.1 范围内

| 项 | 冻结内容 |
| --- | --- |
| API | `F-API-AR-01`～`F-API-AR-08` 的 method、path、请求字段、响应字段、成功与错误状态码、幂等键、上游触达 |
| 信封 | 成功 `{data, meta}`、错误 `{error{code, retryable, field, details?}, meta}`；`meta` 追加 `scope`、`coverage` |
| 错误 | 状态码与错误码的对应、`error.details` 形状、202 的表达方式、过滤器级 403/413 的既有差异 |
| Binding | OwnWord Binding v1 的 OP_RETURN 载荷、canonical JSON、BAP 签名、owner 花费签名、验证顺序、失败映射、最新顺序、UNBIND；prevout 从 EF/BEEF 取得 |
| CREATE | SIGMA tape 位置与字段、`inputHash`/`dataHash`/`messageHash`、BSM compact 验签、creator 派生、201/202/422 边界、201 投影字段 |
| 交易格式 | `rawTx` 的 raw、EF（BRC-30）、BEEF（BRC-62）识别与 prevout 提取；请求键集不变 |
| 持久化 | `artifact_projection`、`artifact_number_observation`、`artifact_binding`、`artifact_operation` 的列、主键、唯一与部分唯一索引、`CHECK` |
| 内容 | 仅 `image/png`、`image/jpeg`，≤ 2 MiB，文件头与解码检查，`nosniff`，失败状态码 |
| 依赖 | 编号源、创建签名 verifier、钱包能力、Ordinal/内容源、主网与真实交易向量的阻塞登记 |

### 1.2 范围外

| 项 | 处理 |
| --- | --- |
| Artifact 转移（Transfer） | v0.1.1；本文只保留 `kind=TRANSFER` 的 422 拒绝和 `INVALID_ADDRESS` 预留码 |
| 钱包 `inscribe`、SIGMA/AIP 签名生成、BAP 签名与 owner 花费签名的实现 | 签名生成与交易执行由 Wallet Adapter/前端承接；后端只验证 SIGMA tape 与花费签名，不代签；能力缺失时入口门禁关闭 |
| Inscription Number 索引器与 `SUP-10` 接口 | 未接入；相关端点按 202 降级，本文不虚构端点 |
| 主网广播、主网确认与真实交易向量 | 本轮不验证；E2E 使用本地夹具与受控实例 |
| 管理端维护、缓存刷新、分页 | 不定义；Artifact 的 7 条路由均不分页 |
| 前端页面、文案、组件与本地草稿 | 由[前端实现设计](../../frontend/artifact/实现设计-Artifact-v0.1.0-20261205-145354.md)承接 |

### 1.3 变更与冲突处理

- 新增字段只增不删；新增枚举值须同时更新前端分支与验收清单，旧值继续可解析。
- 删除字段、修改状态码、修改绑定编码属于破坏性变更，须出新版本并登记兼容窗口。
- 协议版本变化保留旧版本解析能力；v1 解析器拒绝未知版本，不用数据库字段或本地记录替代链上证据。
- 与核心认知冲突时停止实现，先修本文或核心认知，不按实现反推契约。

## 2. 通用约定

### 2.1 传输与编码

- Base path：`/api/v1`；请求与响应均为 UTF-8 JSON，`Content-Type: application/json; charset=utf-8`，无 BOM。
- 时间一律 RFC 3339 UTC 字符串，例如 `2026-12-05T11:00:00Z`；数据库 epoch 毫秒只用于持久化，不直接出现在 HTTP 字段。
- 布尔值用 JSON `true`/`false`；计数用 JSON number；大整数编号（Inscription Number、Ordinal Number）一律用十进制字符串，不用 JSON number。
- 金额只出现在交易内部；HTTP 契约不暴露 satoshi 金额字段。

### 2.2 标识与时间格式

| 标识 | 格式 | 校验 |
| --- | --- | --- |
| `inscriptionId` | `^[0-9a-f]{64}_[0-9]+$` | 64 位小写十六进制 txid、下划线、十进制 vout |
| `origin` | 同上 | Origin 是 1Sat 单聪链起点，不用于推导 `inscriptionId` |
| `outpoint` | 同上 | 本次交易花费的 Artifact 当前 1-sat 输出（新输出由交易派生） |
| `txid` | `^[0-9a-f]{64}$` | 小写十六进制；不接受 `0x` 前缀 |
| `bapId` | Base58，解码后恰为 20 字节 | 用 `BapId` 的既有校验；长度不超过 64 字符 |
| `operationId` | UUID v4 小写，`^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$` | 由客户端生成；一旦提交不得更换 |
| `number` | 十进制字符串 | `0`，或 `1`～`9` 开头的 1～78 位数字；`#` 由前端剥离；前导零、负数、小数、科学计数法、分隔符判 400 |
| `rawTx` | 小写十六进制，偶数长度 | 完整已签交易；接受 raw、EF（BRC-30）、BEEF（BRC-62）三种编码；不接受 `0x` 前缀或 base64；服务端按格式识别，解析失败 422 |

`number` 的 `0` 是合法编号（首个铭文）；`78` 位上限覆盖超出安全整数范围的编号。后端按字符串处理，不转 `Number`。

`rawTx` 的格式识别（不增加请求字段）：

| 格式 | 识别 | prevout |
| --- | --- | --- |
| BEEF | 前 4 字节为 `01 00 BE EF`（BRC-62 v1）或 `02 00 BE EF`（v2） | 解出的目标交易输入 `sourceTransaction.outputs[sourceOutputIndex]` 提供金额与 scriptPubKey |
| EF | 4 字节版本之后为 `00 00 00 00 00 EF`（BRC-30） | EF 输入段自带金额与 scriptPubKey，解析后写入对应输入的 `sourceTransaction` |
| raw | 其余合法交易字节 | 无 prevout；只有 BIND/REMOVE 的花费验签因此走 202 |

- 请求体仍只有 §4.4 的 8 个键，不出现 `format`、`contentType` 或 EF/BEEF 子结构；客户端不得依赖字段提示格式。
- 识别只用于选择解析器；`txid` 一律按解出的交易本体重算，不含 EF/BEEF 容器字节。格式可识别但解析失败按 422 `ARTIFACT_PROTOCOL_INVALID`，`reason=RAW_TX_INVALID`；无法归入三种格式同样 422。
- EF/BEEF 的 prevout 只作为验签材料，不作为 owner、Origin 或金额的最终事实；仍按 §6.2、§6.11 与投影交叉校验。

### 2.3 信封

成功（含 200、201、202）：

```json
{
  "data": {},
  "meta": {}
}
```

错误（4xx、5xx）：

```json
{
  "error": {
    "code": "ARTIFACT_SIGNATURE_INVALID",
    "retryable": false,
    "field": "rawTx",
    "details": {
      "reason": "SIGNATURE_MISSING"
    }
  },
  "meta": {}
}
```

- `code`：大写蛇形错误码，见 §5。
- `retryable`：固定等于 `status >= 500`；`202` 为 `false`。
- `field`：可修正的请求字段名；无具体字段时为 `null`。
- `details`：只对 Artifact 的 409/422 出现；其他状态省略该键，不写 `null`。形状见 §5.3。
- 错误分支不返回 `data`；成功分支不返回 `error`。202 是成功信封，业务待核实由 `data` 表达，不折成 `error.code`。
- 同一 `requestId` 只对应一次响应；重试是新请求、新 `requestId`。

### 2.4 `meta`

| 键 | 类型 | 语义 |
| --- | --- | --- |
| `requestId` | string | UUID v4，每次响应生成 |
| `network` | string | v0.1.0 固定 `main` |
| `respondedAt` | string | 响应生成时间，RFC 3339 UTC |
| `source` | string \| null | 数据来源，如 `storage`、`indexer`、`ordfs`；来源不可用为 `null` |
| `observedAt` | string \| null | 该来源最近成功观测时点；不得用响应时间冒充 |
| `scope` | string | 部署范围，默认 `mainnet`，由部署配置给出；消费方按不透明字符串处理 |
| `coverage` | string | `COMPLETE` / `PARTIAL` / `UNKNOWN` / `CONFLICT` |

`meta` 键序固定为 `requestId, network, respondedAt, source, observedAt, scope, coverage`。Artifact 之外的路由沿用既有 5 键 `meta`，不因本文改变。

`coverage` 的判定：

| 取值 | 条件 |
| --- | --- |
| `COMPLETE` | 投影、编号观测与 ownership 均有成功观测且无冲突 |
| `PARTIAL` | 至少一层为已知但未完成的状态（如 `NUMBER_PENDING`、`NUMBER_RESOLVING`、`NUMBER_REORGED`、`TRANSFER_PENDING`） |
| `UNKNOWN` | 必需层没有成功观测或来源不可用（如 `NUMBER_UNVERIFIED`、ownership `PENDING`） |
| `CONFLICT` | 多来源对同一事实给出互斥结论 |

错误信封的 `meta`：`source=null`、`observedAt=null`、`coverage=UNKNOWN`；`network`、`scope` 照常给出。

202 的 `coverage` 取该结论的实际覆盖，无法确定时为 `UNKNOWN`。写侧 201 只表示“该操作可写的投影已写”：CREATE 201 固定 `PARTIAL`；BIND/REMOVE 201 取投影与关联证据的实际覆盖，不得宣称编号、ownership 或关联已完整核实。

### 2.5 空值、未知与数组

- 本文列出的响应字段全部出现；未知值为 `null`，不省略键。
- 空数组只表示“已核实为空”。读取失败返回 503，不用空数组顶替。
- `null` 不等于 `0`、空字符串、`false` 或“不存在”；前端按字段语义分别表达。
- 未知一律不写成 404、空编号、未找到或已稳定。

### 2.6 幂等

| 端点 | 幂等键 | 重复请求 |
| --- | --- | --- |
| `F-API-AR-01/02/03/05/07/08` | 安全方法 | 可重复读取，无副作用 |
| `F-API-AR-04` | `Idempotency-Key = operationId` | 同键同 `kind`、`bapId`、`txid`、`inscriptionId`、`origin`、`outpoint` → 200 `replayed`；同键任一不同 → 409 |
| `F-API-AR-06` | `(inscription_id, observed_at, source)` 唯一约束 | 冲突时回读既有观测并返回 200，不重复追加 |

- `F-API-AR-04` 的同一 `txid` 允许不同 `operationId`（一笔交易可承载多个子操作）；但同一 BIND 交易只能对应一条 `artifact_binding`，按 `authorization_ref` 去重并返回 200 `replayed`。
- 结果未知时只查询原操作；不得换 `operationId`、不得创建第二笔、不得用新请求覆盖旧记录。

### 2.7 鉴权与请求边界

- 读侧公开，无会话鉴权；写侧无登录态，权威来自 BAP 签名与 owner 花费签名。`Origin` 白名单是纵深防御，不是身份认证。
- POST 沿用 `RequestBoundary`：`Origin` 不在 `OWNWORD_ALLOWED_ORIGINS` → 403 `ORIGIN_MISMATCH`；请求体超过 6 MiB → 413 `REQUEST_TOO_LARGE`。这两个错误由过滤器直写，信封不含 `field`、`details`、`scope`、`coverage`，属于既有差异。
- `rawTx` 以十六进制字符串传输，体积约为二进制的 2 倍；6 MiB 请求体上限属于当前契约，铭文容量更大时按 413 拒绝，不静默截断。

### 2.8 上游触达

| 端点 | 触达上游 | 上游不可用的表达 |
| --- | --- | --- |
| `F-API-AR-01` 详情 | 否 | 200 + `coverage` 降级 |
| `F-API-AR-02` 库存 | 否 | 200 + `coverage` 降级；只有存储失败 503 |
| `F-API-AR-03` 查找 | 是（编号源） | 202 `UNVERIFIED`；硬失败 502 |
| `F-API-AR-04` 同步 | 是（Ordinal/证据/归属） | 202 待核实；硬失败 502 |
| `F-API-AR-05` 操作查询 | 否 | 只读 `artifact_operation` |
| `F-API-AR-06` 观测 | 是（编号/Ordinal） | 202 诊断观测；硬失败 502 |
| `F-API-AR-08` 未决操作查询 | 否 | 只读 `artifact_operation` |
| `F-API-AR-07` 内容 | 是（内容源） | 502；内容存储失败 503 |

## 3. API 全景

| 编号 | Method | Path | 成功 | 请求 | 响应 `data` | 幂等键 | 触达上游 |
| --- | --- | --- | --- | --- | --- | --- | --- |
| `F-API-AR-01` | GET | `/api/v1/artifacts/{inscriptionId}` | 200 | 路径参数 | `DetailView` | 安全方法 | 否 |
| `F-API-AR-02` | GET | `/api/v1/artifact-inventory` | 200 | `?bapId=` | `InventoryView` | 安全方法 | 否 |
| `F-API-AR-03` | GET | `/api/v1/artifacts/by-number/{number}` | 200 / 202 | 路径参数 | `NumberLookupView` | 安全方法 | 是（编号源） |
| `F-API-AR-04` | POST | `/api/v1/artifact-operations/sync` | 200 / 201 / 202 | JSON body + `Idempotency-Key` | `OperationView` | `operationId` | 是（证据/Ordinal/归属） |
| `F-API-AR-05` | GET | `/api/v1/artifact-operations/{operationId}` | 200 | 路径参数 | `OperationView` | 安全方法 | 否 |
| `F-API-AR-06` | POST | `/api/v1/artifacts/{inscriptionId}/observations` | 200 / 202 | JSON body `{kind}` | `ObservationView` | `(inscription_id, observed_at, source)` | 是（编号/Ordinal） |
| `F-API-AR-07` | GET | `/api/v1/artifacts/{inscriptionId}/content` | 200 | 路径参数 | 二进制 + 响应头 | 安全方法 | 是（内容源） |
| `F-API-AR-08` | GET | `/api/v1/artifact-operations` | 200 | `?bapId=` | `OperationView[]` | 安全方法 | 否 |

`fid` 冻结为 `F-API-AR-01`～`F-API-AR-08`，与既有 `F-API-nn`、`F-ID-nn` 编号空间并列，不覆盖、不改写既有编号。`@OwnWordApi` 的 `module` 取 `artifact 读取`、`artifact 查找`、`artifact 写侧`、`artifact 观测`、`artifact 内容读取`；`tag` 固定 `Artifact`。

## 4. 逐端点契约

### 4.0 共享响应模型

以下模型在多个端点复用；字段全部出现，未知为 `null`。

#### 4.0.1 `ArtifactRef`

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `inscriptionId` | string | 资产身份键 |
| `origin` | string | 1Sat Origin 定位键 |
| `ordinalNumber` | string \| null | Ordinal Number，十进制字符串；未解析为 `null` |
| `creatorBapId` | string \| null | 只由 Identity 归属结果写入；未归属为 `null`，不得用 owner/signer 补 |

#### 4.0.2 `BindingSummary`

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `bindingId` | string | 关联记录幂等键；API 受理为 UUID v4，重建为 UUID v5 |
| `bapId` | string | 关联的 BAP ID |
| `origin` | string | 资产 Origin |
| `inscriptionId` | string | 资产身份 |
| `state` | string | `ACTIVE` / `HISTORICAL` / `INVALID` |
| `evidenceVerified` | boolean | 链上证据与双签是否已验证；`state=ACTIVE` 时恒为 `true` |
| `startedAt` | string \| null | 关联生效时点；无生效证据为 `null` |
| `endedAt` | string \| null | 结束或失效时点；未结束为 `null` |
| `endReason` | string \| null | `REPLACED` / `REMOVED` / `TRANSFERRED` / `ORIGIN_INVALID` / `IDENTITY_UNAVAILABLE` |
| `replacedBy` | string \| null | 替换它的 `bindingId`；无替换为 `null` |
| `observedAt` | string | 最近一次证据观测时点 |

#### 4.0.3 `NumberView`

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `inscriptionId` | string | 资产身份 |
| `result` | string | `NUMBER_PENDING` / `NUMBER_RESOLVING` / `NUMBER_ASSIGNED` / `NUMBER_STABLE` / `NUMBER_REORGED` / `NUMBER_UNVERIFIED` |
| `inscriptionNumber` | string \| null | 已核实的编号；未知为 `null` |
| `confirmations` | integer \| null | 铭文交易确认数；未知为 `null`，不按高度差推算 |
| `source` | string \| null | 编号来源 |
| `coverage` | string | 见 §2.4 |
| `observedAt` | string \| null | 最近成功观测时点 |
| `previous` | object \| null | 上次成功观测：`{inscriptionNumber, confirmations, observedAt}`，各自可为 `null` |

#### 4.0.4 `OwnershipView`

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `status` | string | `VERIFIED` / `PENDING` / `TRANSFER_PENDING` / `ORIGIN_INVALID` |
| `owner` | string \| null | 当前输出 owner 地址；未核实为 `null` |
| `outpoint` | string \| null | 当前 1-sat 输出；未核实为 `null` |
| `source` | string \| null | 观测来源 |
| `coverage` | string | 见 §2.4 |
| `observedAt` | string \| null | 最近成功观测时点 |

#### 4.0.5 `ContentView`

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `contentType` | string \| null | 铭文原始 MIME；缺失为 `null` |
| `contentUri` | string \| null | 受控内容源读取引用；CREATE 201 为 Inscription ID 原值；只作服务端读取来源，客户端不得直接访问或拼接 |

#### 4.0.6 `ObservationMeta`

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `source` | string \| null | 来源 |
| `observedAt` | string \| null | 观测时点 |
| `coverage` | string | 见 §2.4 |

#### 4.0.7 `ProofRef`

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `kind` | string | `CREATE` / `BIND` / `REMOVE` / `TRANSFER`，与操作 `kind` 同一枚举 |
| `txid` | string | 证据交易 |
| `bapId` | string \| null | 该层操作 BAP ID；无归属为 `null` |
| `signer` | string \| null | 签名地址；无签名材料为 `null` |
| `signatureVerified` | boolean \| null | 验签结论；未验证为 `null`，不得用 `false` 冒充“已验证无效” |
| `confirmations` | integer \| null | 该交易确认数 |
| `source` | string \| null | 证据来源 |
| `observedAt` | string \| null | 证据观测时点 |

#### 4.0.8 `DetailView`

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `artifactRef` | `ArtifactRef` | 资产标识 |
| `name` | string \| null | 铭文内容中的原始名称；未解析为 `null`，不回落为 Inscription ID 或 creator |
| `number` | `NumberView` | 编号结论 |
| `association` | `BindingSummary` \| null | 当前 `ACTIVE` 关联；无当前关联为 `null`，历史在 `history` |
| `content` | `ContentView` | 内容类型与引用，不内联字节 |
| `ownership` | `OwnershipView` | 持有核实分层 |
| `proofRefs` | `ProofRef[]` | 按 `observedAt` 升序（`NULLS LAST`）、`txid` 字典序排列；空数组表示已核实无证据 |
| `history` | `BindingSummary[]` | 该 Origin 的历史关联，按 `startedAt` 降序（`NULLS LAST`）、`bindingId` 降序；不含当前 `ACTIVE` |
| `observation` | `ObservationMeta` | 详情来源、覆盖与时点 |

#### 4.0.9 `InventoryView`

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `bapId` | string | 查询的 BAP ID |
| `current` | `BindingSummary` \| null | 当前 `ACTIVE` 关联 |
| `associationHistory` | `BindingSummary[]` | 历史关联，排序同 `DetailView.history` |
| `observation` | `ObservationMeta` | 来源、覆盖与时点 |

`held` 不在后端契约内；钱包持仓由前端 `listOutputs` 合并，后端不访问钱包。

#### 4.0.10 `NumberLookupView`

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `inputRaw` | string | 原始路径输入 |
| `normalizedNumber` | string \| null | 规范化编号；输入无效时为 `null` |
| `stage` | string | `NUMBER_UNRESOLVED` / `NUMBER_RESOLVED` / `ARTIFACT_LOCATED` / `ASSOCIATION_VERIFIED` |
| `result` | string | `FOUND` / `UNASSOCIATED` / `UNVERIFIED` / `NOT_FOUND` / `INVALID_INPUT` / `SERVICE_ERROR` |
| `artifactRef` | `ArtifactRef` \| null | 已定位时为对象，否则 `null` |
| `association` | `BindingSummary` \| null | 只有 `FOUND` 且有 `ACTIVE` 时为对象，否则 `null` |
| `observation` | `ObservationMeta` | 来源、覆盖与时点 |

`result` 是主分流字段；`stage` 只表达已完成的阶段，不预告结论。六个取值是领域与前端的共同分流模型：服务端只在 200/202 的 `data.result` 返回 `FOUND`、`UNASSOCIATED`、`UNVERIFIED`；`NOT_FOUND`、`INVALID_INPUT`、`SERVICE_ERROR` 由错误信封的 `error.code` 在客户端映射，服务端不在错误分支重复返回 `data.result`。

#### 4.0.11 `OperationView`

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `operationId` | string | 操作幂等键，等于请求值 |
| `kind` | string | `CREATE` / `BIND` / `REMOVE` / `TRANSFER` |
| `bapId` | string | 操作 BAP ID |
| `txid` | string \| null | 已提交交易；未产生为 `null` |
| `status` | string | `registered` / `replayed` / `evidence-pending` / `unattributed`；GET 不返回 `replayed` |
| `evidenceState` | string | `NOT_OBSERVED` / `EVIDENCE_RECEIVED` / `EVIDENCE_INCOMPLETE` / `SIGNATURE_VERIFIED` / `REJECTED` / `OBSERVED` / `UNKNOWN` |
| `conclusion` | string \| null | `SUCCESS` / `CANCELLED` / `FAILED` / `UNKNOWN` / `PARTIAL`；服务端 v0.1.0 只产出 `SUCCESS`、`FAILED`、`UNKNOWN`，未终结为 `null` |
| `rejectionCode` | string \| null | 结论为 `FAILED` 时的冻结错误码；其他为 `null` |
| `observedAt` | string \| null | 最近证据观测时点；尚未观测为 `null` |

`PROJECTED`、`STALE`、`REBUILDING`、`CONFLICT` 属于投影侧状态，不写入 `evidenceState`，也不由本视图返回。

#### 4.0.12 `ObservationView`

| 字段 | 类型 | 语义 |
| --- | --- | --- |
| `inscriptionId` | string | 资产身份 |
| `kind` | string | `NUMBER` / `OWNERSHIP` |
| `numberStatus` | string \| null | `kind=NUMBER` 时为 6 值之一，否则 `null` |
| `ownershipStatus` | string \| null | `kind=OWNERSHIP` 时为 4 值之一，否则 `null` |
| `inscriptionNumber` | string \| null | 本次观测到的编号 |
| `confirmations` | integer \| null | 本次观测到的确认数 |
| `source` | string \| null | 本次观测来源 |
| `coverage` | string | 见 §2.4 |
| `observedAt` | string | 本次观测时点 |
| `previous` | object \| null | 上次成功观测，形状见下 |
| `written` | boolean | 本次是否写入成功观测；`false` 表示只追加了诊断观测 |

`previous` 形状（按 `kind` 只填对应层，其余为 `null`）：

| 字段 | 类型 |
| --- | --- |
| `numberStatus` | string \| null |
| `inscriptionNumber` | string \| null |
| `confirmations` | integer \| null |
| `ownershipStatus` | string \| null |
| `observedAt` | string \| null |

### 4.1 `F-API-AR-01` 详情

`GET /api/v1/artifacts/{inscriptionId}`

| 输入 | 位置 | 必填 | 约束 |
| --- | --- | --- | --- |
| `inscriptionId` | path | 是 | §2.2 的 `inscriptionId` 格式 |

响应 `data` 为 `DetailView`（§4.0.8）。读取只查本地投影、编号观测与关联索引，不触达上游。

| 状态 | 错误码 | 触发 |
| --- | --- | --- |
| 200 | — | 投影已登记；编号或 ownership 未知也走 200，由字段表达 |
| 400 | `INVALID_REQUEST` / `INVALID_IDENTIFIER` | 路径缺失或格式非法；`field=inscriptionId` |
| 404 | `ARTIFACT_NOT_FOUND` | 本平台投影未登记；不表示链上不存在 |
| 503 | `STORAGE_UNAVAILABLE` | 投影/索引读取失败；不用空对象顶替 |

### 4.2 `F-API-AR-02` 库存

`GET /api/v1/artifact-inventory?bapId={bapId}`

| 输入 | 位置 | 必填 | 约束 |
| --- | --- | --- | --- |
| `bapId` | query | 是 | §2.2 的 `bapId` 格式；重复键、未知键由代理或后端判 400 |

响应 `data` 为 `InventoryView`（§4.0.9）。`current` 来自 `ACTIVE` 关联；`associationHistory` 来自 `HISTORICAL`/`INVALID` 行；空数组表示已核实无历史。

| 状态 | 错误码 | 触发 |
| --- | --- | --- |
| 200 | — | 索引可读 |
| 400 | `INVALID_IDENTIFIER` | `bapId` 缺失或形态非法；`field=bapId` |
| 503 | `STORAGE_UNAVAILABLE` | 索引读取失败；不得返回空库存 |

### 4.3 `F-API-AR-03` 数字 ID 查找

`GET /api/v1/artifacts/by-number/{number}`

| 输入 | 位置 | 必填 | 约束 |
| --- | --- | --- | --- |
| `number` | path | 是 | §2.2 的 `number` 格式；`#` 不在后端路径中 |

响应 `data` 为 `NumberLookupView`（§4.0.10）。

| 状态 | `data.result` | 错误码 | 触发 |
| --- | --- | --- | --- |
| 200 | `FOUND` | — | 编号已定位，资产已登记，存在 `ACTIVE` 关联 |
| 200 | `UNASSOCIATED` | — | 编号已定位，资产已登记，无 `ACTIVE` 关联 |
| 202 | `UNVERIFIED` | — | 编号源不可用或未接入；不写业务投影，返回上次成功观测（若有）；`stage=NUMBER_UNRESOLVED` 或 `ARTIFACT_LOCATED` |
| 400 | —（错误信封） | `INVALID_NUMBER` | 非规范十进制串；`field=number` |
| 404 | —（错误信封） | `ARTIFACT_NOT_FOUND` | 编号已定位但本平台无资产记录；不表示编号不存在 |
| 502 | —（错误信封） | `UPSTREAM_UNAVAILABLE` | 编号源硬失败；不折叠为未找到 |
| 503 | —（错误信封） | `STORAGE_UNAVAILABLE` | 本地投影读取失败 |

- 202 使用成功信封：`data.result=UNVERIFIED`，`artifactRef`/`association` 为 `null`，`observation.coverage=UNKNOWN`。
- 错误分支不返回 `data`；前端把 400 `INVALID_NUMBER`、404 `ARTIFACT_NOT_FOUND`、502 `UPSTREAM_UNAVAILABLE` 分别映射为本地查找结果 `INVALID_INPUT`、`NOT_FOUND`、`SERVICE_ERROR`，服务端不重复返回 `data.result`。
- `UNVERIFIED` 不提供未经核实的身份跳转；`FOUND` 的 `association` 必须来自 `ACTIVE` 记录。
- `inputRaw` 保留原始路径值；`normalizedNumber` 只在输入合法时给出。

### 4.4 `F-API-AR-04` 操作同步

`POST /api/v1/artifact-operations/sync`

Header：

| Header | 必填 | 约束 |
| --- | --- | --- |
| `Idempotency-Key` | 是 | 必须等于 `operationId`；大小写敏感 |
| `Content-Type` | 是 | `application/json` |

请求体只允许以下 8 个键；必填项按 `kind` 生效，多一个键即 400：

| 字段 | 类型 | 必填 | 约束 |
| --- | --- | --- | --- |
| `operationId` | string | 是 | UUID v4；幂等键 |
| `kind` | string | 是 | `CREATE` / `BIND` / `REMOVE` / `TRANSFER`；`TRANSFER` 在 v0.1.0 返回 422 |
| `bapId` | string | 是 | 操作 BAP ID |
| `txid` | string | 是 | 64 位小写十六进制；必须等于 `rawTx` 重算结果 |
| `rawTx` | string | 是 | 完整已签交易十六进制；偶数长度、小写；接受 raw/EF/BEEF，服务端按 §2.2 识别；不存原文 |
| `inscriptionId` | string \| 省略 | 条件 | `BIND`/`REMOVE` 必填；`CREATE` 可省略，由 `rawTx` 派生 |
| `origin` | string \| 省略 | 否 | 可选交叉校验；出现时必须与投影和 `rawTx` 一致 |
| `outpoint` | string \| 省略 | 否 | 可选交叉校验；出现时必须等于本次交易花费的 Artifact 当前 1-sat 输出 `O` |

v0.1.0 不接受 `target`；任何额外键（包括 `target`）→ 400 `INVALID_REQUEST`。请求体上限 6 MiB，超出由过滤器返回 413 `REQUEST_TOO_LARGE`。

响应 `data` 为 `OperationView`（§4.0.11）。

| 状态 | `data.status` | 触发 |
| --- | --- | --- |
| 200 | `replayed` | 同 `operationId` 同内容重放；或同一 BIND 交易已按 `authorization_ref` 登记 |
| 201 | `registered` | CREATE：SIGMA tape 完整、验签与 creator 派生通过、创建投影写入成功；BIND：EF/BEEF prevout 可得，owner 花费签名、Binding 签名、重锁与顺序通过，新关联行写入成功；REMOVE：同样验证通过且当前关联结束 |
| 202 | `unattributed` | 保留给无法由任何受支持签名路径给出归属的 CREATE；v0.1.0 SIGMA 路径不使用，SIGMA 地址派生不成立的完整证据按 422 |
| 202 | `evidence-pending` | CREATE 的 SIGMA tape、地址、签名或 vin 缺失/不完整；BIND/REMOVE 使用 raw 无 prevout，或 EF/BEEF 的 prevout 不齐；证据未决；只登记操作，不写业务结论 |

CREATE 201 的投影字段固定见 §6.11.4；BIND/REMOVE 的 prevout 来源见 §6.2.2。

错误：

| 状态 | 错误码 | 触发 |
| --- | --- | --- |
| 400 | `INVALID_REQUEST` | 键集/类型/`Idempotency-Key`/`rawTx` 编码不合法；`field` 指向具体键 |
| 400 | `INVALID_IDENTIFIER` | `txid`、`bapId`、`inscriptionId`、`operationId` 形态非法 |
| 403 | `ORIGIN_MISMATCH` | 过滤器：`Origin` 不在白名单；无 `field`、无 `details` |
| 409 | `ARTIFACT_OPERATION_CONFLICT` | 同 `operationId` 换内容；或同一资产/同一 BAP ID 有未终结操作 |
| 409 | `ARTIFACT_BINDING_CONFLICT` | 写入时 `ACTIVE` 双向唯一索引冲突（并发竞争），保留已有对象 |
| 413 | `REQUEST_TOO_LARGE` | 过滤器：请求体超过 6 MiB；无 `field`、无 `details` |
| 422 | `ARTIFACT_PROTOCOL_INVALID` | raw/EF/BEEF 解析、ord 信封、单聪输出、SIGMA tape 结构、载荷、声明一致性失败 |
| 422 | `ARTIFACT_ELIGIBILITY_FAILED` | `ORIGIN_INVALID` 或 `NOT_OWNER`；只有证据齐全且结论确定时使用 |
| 422 | `ARTIFACT_SIGNATURE_INVALID` | CREATE 的 SIGMA 签名、签名地址派生或 vin 确定不成立；BIND/REMOVE 的 BAP 签名或 owner 花费签名确定无效 |
| 422 | `ARTIFACT_OPERATION_UNSUPPORTED` | `kind=TRANSFER` 不在 v0.1.0 范围 |
| 422 | `INVALID_ADDRESS` | 预留；v0.1.0 无 `target`，不产生该码 |
| 502 | `UPSTREAM_UNAVAILABLE` | Ordinal/证据上游硬失败 |
| 503 | `STORAGE_UNAVAILABLE` | 本地存储写入失败；不显示完成；可用同一 `operationId` 与同一 `txid` 重试，不得换键 |

- 201 只表示“该操作可写的投影已写”，不表示编号已分配、编号稳定、Current 已公开可验证或交易已确认；CREATE 201 的 `ownership_status=PENDING`、`coverage=PARTIAL` 也按此理解。
- 202 不写资产、关联或 ownership 业务结论；前端只查询原操作。CREATE 的 SIGMA 材料缺失与 BIND/REMOVE 的 prevout 缺失都属于“材料未齐”，不得判 422。
- 409 保留已有对象；不覆盖、不换键逃逸。
- 422 是“修正后可重试”的拒绝，不是系统失败；只有材料齐全且签名、地址、vin、双签、重锁或声明确定不成立时才使用。
- `meta.source` 写 `storage`；`meta.observedAt` 取操作最近证据观测时点，未观测为 `null`。

### 4.5 `F-API-AR-05` 操作查询

`GET /api/v1/artifact-operations/{operationId}`

| 输入 | 位置 | 必填 | 约束 |
| --- | --- | --- | --- |
| `operationId` | path | 是 | UUID v4 |

响应 `data` 为 `OperationView`。GET 回填最近一次登记状态，取值为 `registered` / `evidence-pending` / `unattributed`，不返回 `replayed`。

| 状态 | 错误码 | 触发 |
| --- | --- | --- |
| 200 | — | 已登记 |
| 400 | `INVALID_IDENTIFIER` | 非 UUID v4；`field=operationId` |
| 404 | `ARTIFACT_OPERATION_NOT_FOUND` | 未登记 |
| 503 | `STORAGE_UNAVAILABLE` | 读取失败 |

查询只读，不触发重签、不唤醒钱包、不重新广播。

### 4.6 `F-API-AR-06` 观测

`POST /api/v1/artifacts/{inscriptionId}/observations`

请求体恰好一个键：

| 字段 | 类型 | 必填 | 约束 |
| --- | --- | --- | --- |
| `kind` | string | 是 | `NUMBER` / `OWNERSHIP` |

不需要 `Idempotency-Key`；幂等由 `(inscription_id, observed_at, source)` 唯一约束收敛。同一毫秒同一来源的重复请求回读既有观测；需要写入新结论时使用新的 `observedAt`，服务端可在冲突时递增 1 ms，不覆盖既有行。

响应 `data` 为 `ObservationView`（§4.0.12）。

| 状态 | 触发 |
| --- | --- |
| 200 | 观测成功并写入：`kind=NUMBER` 为 6 值之一；`kind=OWNERSHIP` 为 4 值之一；`written=true` |
| 202 | 来源不可用：只追加 `observation_success=0` 的诊断观测，当前结论保持最近成功观测；NUMBER 为 `NUMBER_UNVERIFIED`，OWNERSHIP 为 `PENDING`；`written=false` |

错误：

| 状态 | 错误码 | 触发 |
| --- | --- | --- |
| 400 | `INVALID_REQUEST` | `kind` 缺失、非法或键集不是恰好 `{kind}` |
| 400 | `INVALID_IDENTIFIER` | `inscriptionId` 形态非法 |
| 404 | `ARTIFACT_NOT_FOUND` | 投影未登记 |
| 502 | `UPSTREAM_UNAVAILABLE` | 编号/Ordinal 上游硬失败 |
| 503 | `STORAGE_UNAVAILABLE` | 观测或投影写入失败；保留上次结论 |

- 202 的 `previous` 填上次成功观测；`observedAt` 用本次尝试时点，不用响应时间。
- 编号状态不参与关联资格；观测失败不撤销既有 Binding。
- 不做后台轮询，不按等待时间升级状态。

### 4.7 `F-API-AR-07` 内容读取

`GET /api/v1/artifacts/{inscriptionId}/content`

| 输入 | 位置 | 必填 | 约束 |
| --- | --- | --- | --- |
| `inscriptionId` | path | 是 | §2.2 的 `inscriptionId` 格式 |

成功响应为二进制，不返回 JSON 信封：

| 响应头 | 值 |
| --- | --- |
| `Content-Type` | 精确 `image/png` 或 `image/jpeg` |
| `Content-Length` | 实际字节数 |
| `X-Content-Type-Options` | `nosniff` |
| `Cache-Control` | `private, max-age=300` |

| 状态 | 错误码 | 触发 |
| --- | --- | --- |
| 200 | — | 静态 PNG/JPEG，文件头与解码检查通过，字节数 ≤ 2 MiB |
| 400 | `INVALID_IDENTIFIER` | 路径格式非法 |
| 404 | `ARTIFACT_NOT_FOUND` | 投影未登记，或 `contentUri` 缺失 |
| 413 | `CONTENT_TOO_LARGE` | 字节数超过 2,097,152 |
| 415 | `UNSUPPORTED_CONTENT_TYPE` | 媒体类型不是 PNG/JPEG，或文件头/解码检查失败 |
| 502 | `UPSTREAM_UNAVAILABLE` | 内容源超时或失败 |
| 503 | `STORAGE_UNAVAILABLE` | 内容读取或缓存写入失败 |

- 不返回 HTML/SVG/脚本/动图；不跟随外部重定向；不返回原字节用于内容嗅探。
- 不支持 `Range`/`206`；客户端按完整响应处理。
- 内容读取失败不改变 Origin、编号、ownership 或 Binding 结论。

### 4.8 `F-API-AR-08` 未决操作查询

`GET /api/v1/artifact-operations?bapId={bapId}`

| 输入 | 位置 | 必填 | 约束 |
| --- | --- | --- | --- |
| `bapId` | query | 是 | 完整 BAP ID；仅接受单值 |

响应 `data` 为 `OperationView[]`，按 `observedAt` 倒序返回当前 BAP ID 的操作；仅包含 `conclusion` 为空或 `UNKNOWN` 的未决操作。空数组表示已核实为无未决操作。

| 状态 | 错误码 | 触发 |
| --- | --- | --- |
| 200 | — | 返回未决操作列表 |
| 400 | `INVALID_IDENTIFIER` | `bapId` 形态非法；`field=bapId` |
| 503 | `STORAGE_UNAVAILABLE` | 读取失败 |

`F-API-AR-04` 在登记新操作前，必须由服务端检查同一 BAP ID 或同一资产的未决操作；存在时返回 409 `ARTIFACT_OPERATION_CONFLICT`，`error.details` 包含 `reason=UNRESOLVED_OPERATION` 与原 `operationId`。前端不保存本地操作 Journal，也不依赖 IndexedDB 判定冲突。

## 5. 错误码与 `details`

### 5.1 错误码表

下列错误码自本文冻结。`ARTIFACT_*` 为 Artifact 命名空间，不复用通用 `OPERATION_CONFLICT` 或 `SIGNATURE_INVALID` 来表达本域结论。

| 状态 | 错误码 | 触发 | `retryable` | 出现端点 |
| --- | --- | --- | --- | --- |
| 400 | `INVALID_REQUEST` | 键集、类型、`kind`、`Idempotency-Key` 不合法 | false | 01、04、06 |
| 400 | `INVALID_IDENTIFIER` | `inscriptionId`/`bapId`/`txid`/`operationId` 形态非法 | false | 01、02、04、05、06、07 |
| 400 | `INVALID_NUMBER` | 数字 ID 非规范十进制串 | false | 03 |
| 403 | `ORIGIN_MISMATCH` | POST `Origin` 不在白名单；过滤器直写 | false | 04、06 |
| 404 | `ARTIFACT_NOT_FOUND` | 本平台投影未登记 | false | 01、03、06、07 |
| 404 | `ARTIFACT_OPERATION_NOT_FOUND` | `operationId` 未登记 | false | 05 |
| 409 | `ARTIFACT_OPERATION_CONFLICT` | 幂等键换内容；未终结操作冲突 | false | 04 |
| 409 | `ARTIFACT_BINDING_CONFLICT` | `ACTIVE` 双向唯一冲突 | false | 04 |
| 413 | `REQUEST_TOO_LARGE` | POST 请求体超过 6 MiB；过滤器直写 | false | 04、06 |
| 413 | `CONTENT_TOO_LARGE` | 内容超过 2 MiB | false | 07 |
| 415 | `UNSUPPORTED_CONTENT_TYPE` | 非静态 PNG/JPEG 或解码失败 | false | 07 |
| 422 | `ARTIFACT_PROTOCOL_INVALID` | ord 信封、单聪输出、载荷、声明一致性失败 | false | 04 |
| 422 | `ARTIFACT_ELIGIBILITY_FAILED` | 确定不成立：`ORIGIN_INVALID` 或 `NOT_OWNER` | false | 04 |
| 422 | `ARTIFACT_SIGNATURE_INVALID` | BAP 签名或 owner 花费签名确定无效 | false | 04 |
| 422 | `ARTIFACT_OPERATION_UNSUPPORTED` | v0.1.0 不接受 `TRANSFER` | false | 04 |
| 422 | `INVALID_ADDRESS` | 预留；v0.1.0 不产生 | false | — |
| 502 | `UPSTREAM_UNAVAILABLE` | 上游不可用 | true | 03、04、06、07 |
| 503 | `STORAGE_UNAVAILABLE` | 本仓存储不可用 | true | 01～07 |

`retryable` 严格等于 `status >= 500`；`409`/`422` 为 `false`。

### 5.2 202 的表达

202 是成功信封，`data` 承载待核实结论。`ARTIFACT_ATTRIBUTION_UNKNOWN` 与 `ARTIFACT_EVIDENCE_PENDING` 保留为业务待核实码，只出现在文档与前端分支表，不作为 `error.code`：

| 业务码 | 端点 | `data` 表达 |
| --- | --- | --- |
| `ARTIFACT_ATTRIBUTION_UNKNOWN` | 04 CREATE | `status=unattributed`，`evidenceState` 取未终结值之一（`NOT_OBSERVED`/`EVIDENCE_RECEIVED`/`EVIDENCE_INCOMPLETE`/`UNKNOWN`），`conclusion=null`；v0.1.0 SIGMA 路径不产生，保留兼容 |
| `ARTIFACT_EVIDENCE_PENDING` | 04 | `status=evidence-pending`，`evidenceState` 取未终结值之一（`NOT_OBSERVED`/`EVIDENCE_RECEIVED`/`EVIDENCE_INCOMPLETE`/`UNKNOWN`），`conclusion=null` |
| `ARTIFACT_EVIDENCE_PENDING` | 03 | `result=UNVERIFIED`，`observation.coverage=UNKNOWN` |
| `ARTIFACT_EVIDENCE_PENDING` | 06 | `written=false`，`numberStatus=NUMBER_UNVERIFIED` 或 `ownershipStatus=PENDING`，`previous` 填上次成功 |

错误分支不得同时返回 `data`；前端先看 `data.status`/`data.result`，没有 `data` 时才用 `error.code` 归类。

### 5.3 `error.details` 形状

只对 Artifact 的 409/422 出现：

```json
{
  "error": {
    "code": "ARTIFACT_ELIGIBILITY_FAILED",
    "retryable": false,
    "field": "outpoint",
    "details": {
      "reason": "NOT_OWNER"
    }
  },
  "meta": {}
}
```

```json
{
  "error": {
    "code": "ARTIFACT_BINDING_CONFLICT",
    "retryable": false,
    "field": "bapId",
    "details": {
      "reason": "DUPLICATE_ACTIVE",
      "conflict": {
        "operationId": null,
        "bindingId": "3f1a0c0e-6d7b-4f0e-9a1e-2b3c4d5e6f70",
        "bapId": "示例 BAP ID",
        "origin": "示例 origin",
        "inscriptionId": "示例 inscriptionId"
      }
    }
  },
  "meta": {}
}
```

示例中的标识、地址与交易均为占位值，不是真实链上数据。

| 字段 | 类型 | 出现 | 语义 |
| --- | --- | --- | --- |
| `details.reason` | string | 409/422 必填 | 原因枚举，见 §5.4 |
| `details.conflict` | object | 仅 409 | 冲突对象 |
| `details.conflict.operationId` | string \| null | 409 | 冲突或未终结操作 |
| `details.conflict.bindingId` | string \| null | 409 | 已存在的 `ACTIVE` 关联 |
| `details.conflict.bapId` | string \| null | 409 | 冲突 BAP ID |
| `details.conflict.origin` | string \| null | 409 | 冲突 Origin |
| `details.conflict.inscriptionId` | string \| null | 409 | 冲突资产 |

`conflict` 的五个键全部出现，未知为 `null`。`details` 不携带原交易、密钥、授权原文或内部堆栈。

### 5.4 原因枚举

| 错误码 | `reason` 取值 |
| --- | --- |
| `ARTIFACT_PROTOCOL_INVALID` | `RAW_TX_INVALID`、`RAW_TX_FORMAT_UNSUPPORTED`、`TXID_MISMATCH`、`PAYLOAD_MISSING`、`PAYLOAD_PREFIX_INVALID`、`PAYLOAD_TOO_LARGE`、`VERSION_UNSUPPORTED`、`JSON_INVALID`、`FIELD_SET_INVALID`、`FIELD_ORDER_INVALID`、`FIELD_TYPE_INVALID`、`PAYLOAD_OUTPUT_COUNT`、`ARTIFACT_INPUT_MISSING`、`MULTIPLE_ARTIFACT_INPUTS`、`STALE_OUTPOINT`、`NOT_ONE_SAT`、`ONE_SAT_OUTPUT_COUNT`、`OWNER_SCRIPT_UNSUPPORTED`、`OWNER_CHANGED`、`OUTPOINT_MISMATCH`、`INSCRIPTION_MISMATCH`、`ORIGIN_MISMATCH`、`BAPID_MISMATCH`、`UNKNOWN_ACTION`、`SIGMA_TAPE_COUNT`、`SIGMA_ALGORITHM_UNSUPPORTED` |
| `ARTIFACT_ELIGIBILITY_FAILED` | `ORIGIN_INVALID`、`NOT_OWNER` |
| `ARTIFACT_SIGNATURE_INVALID` | `SIGNATURE_MISSING`、`SIGNATURE_INVALID`、`SIGNER_MISMATCH`、`OWNER_SPEND_INVALID`、`SIGMA_SIGNATURE_INVALID`、`SIGMA_ADDRESS_MISMATCH`、`SIGMA_VIN_MISMATCH` |
| `ARTIFACT_OPERATION_CONFLICT` | `IDEMPOTENCY_KEY_REUSED`、`UNRESOLVED_OPERATION` |
| `ARTIFACT_BINDING_CONFLICT` | `DUPLICATE_ACTIVE` |
| `ARTIFACT_OPERATION_UNSUPPORTED` | `TRANSFER_NOT_IN_V010` |

`SIGMA_TAPE_COUNT`、`SIGMA_ALGORITHM_UNSUPPORTED` 与 `SIGMA_*` 签名原因只在材料齐全、结构或值确定不成立时出现；SIGMA tape 缺失、push 不完整或 prevout 缺失属于 202 `evidence-pending`，没有 `error.code` 与 `details.reason`。

### 5.5 资格原因到 HTTP 的映射

核心认知 `V-AR-02` 的 5 类资格原因全部保留；HTTP 结论按证据是否可判定分流：

| 资格原因 | HTTP | 错误码 | `details.reason` |
| --- | --- | --- | --- |
| `ORIGIN_INVALID` | 422 | `ARTIFACT_ELIGIBILITY_FAILED` | `ORIGIN_INVALID` |
| `OWNERSHIP_UNVERIFIED` | 202 | —（成功信封） | —；`status=evidence-pending` |
| `NOT_OWNER` | 422 | `ARTIFACT_ELIGIBILITY_FAILED` | `NOT_OWNER` |
| `DUPLICATE_ACTIVE` | 409 | `ARTIFACT_BINDING_CONFLICT` | `DUPLICATE_ACTIVE` |
| `UNRESOLVED_OPERATION` | 409 | `ARTIFACT_OPERATION_CONFLICT` | `UNRESOLVED_OPERATION` |

未知、来源不可用或无法判定一律 202，不判 422；只有证据齐全且结论确定时才用 422。

### 5.6 过滤器级差异

`ORIGIN_MISMATCH`（403）与 `REQUEST_TOO_LARGE`（413）由 `RequestBoundary` 直写：

```json
{"error":{"code":"REQUEST_TOO_LARGE","retryable":false},"meta":{"requestId":"...","network":"main","respondedAt":"...","source":null,"observedAt":null}}
```

不含 `field`、`details`、`scope`、`coverage`。这是既有实现的差异，Artifact 不改写过滤器行为；契约消费方必须容忍缺失键。

## 6. OwnWord Binding v1

> §6.1–§6.10 为 OwnWord 独有的 Binding 协议；§6.11 为 CREATE 交易的 SIGMA 创建签名。两者都上链，但用途不同：Binding 表达身份与 Artifact 的当前关联，SIGMA 表达创建者的身份归属。

### 6.1 协议标识与版本

- 载荷前缀为 ASCII `OWB1|`（字节 `4F 57 42 31 7C`），版本字段 `version` 固定 JSON number `1`。
- 两个版本标记必须同时为 1；任一不匹配 → 422 `ARTIFACT_PROTOCOL_INVALID`，`reason=VERSION_UNSUPPORTED`。
- v1 解析器拒绝 `OWB2|` 等未来前缀；未来版本必须保留 v1 解析能力或按核心认知 §12 登记迁移。
- 协议只承载 `bapId` 与 Artifact 当前 outpoint 的关联；不写内容、资料、关系或其他业务。

### 6.2 交易形态

一次 `BIND` 或 `UNBIND` 交易必须同时满足：

| 项 | 约束 |
| --- | --- |
| 输入 | 恰好一个输入花费 Artifact 当前 1-sat 输出 `O`；允许额外手续费输入 |
| 输入金额 | `O` 的值为 1 sat；无法取得 prevout/BEEF 时为 202 |
| 输出 | 恰好一个 1-sat 输出 `O'`，锁定脚本为与 `O` 相同的 P2PKH 地址；其余输出只能是找零（值 > 1 sat）或 OP_RETURN（值 0） |
| 载荷输出 | 恰好一个 OP_RETURN 输出，脚本为 `OP_RETURN` + 单次 push 的完整载荷 |
| outpoint | 载荷 `outpoint` 必须等于本次交易花费的 Artifact 当前 outpoint `O`（即投影 `current_outpoint`）；本次交易创建的 `O'` 是新当前 outpoint，由交易与唯一 1-sat 输出派生并写入投影 |
| Origin | 不重铭刻、不改内容、不改 Origin；只改变当前 outpoint/sequence |
| 签名 | BAP 签名覆盖载荷；owner 花费签名覆盖整笔交易；缺一不得 `ACTIVE` |

`O` 必须是 P2PKH；P2SH、多签或其他脚本在 v1 返回 422 `OWNER_SCRIPT_UNSUPPORTED`。1-sat 输出数量不为 1（包括找零恰为 1 sat）→ 422 `ONE_SAT_OUTPUT_COUNT`。OP_RETURN 数量不为 1 → 422 `PAYLOAD_OUTPUT_COUNT`。

#### 6.2.1 `outpoint` 的自引用修正

核心认知 §7.14 把载荷 `outpoint` 描述为“本次交易创建的新 1-sat 输出 `txid_vout`”。OP_RETURN 载荷属于同一交易的输出，交易 txid 又由包含该载荷的全部输出决定；把新 txid 写进载荷会形成哈希自引用，无法构造出可签名的固定点。v1 因此冻结为：

- 载荷 `outpoint` 是本次交易**花费**的 Artifact 当前 outpoint `O`，与投影 `current_outpoint` 交叉校验；
- 新当前 outpoint `O' = txid_vout` 由交易本身和唯一 1-sat 输出派生，验证通过后写入投影，不需要出现在载荷里；
- 这与核心认知 §7.14 “协议只承载 `bapId` 与 Artifact 当前 outpoint 的关联”的语义一致，只修正字段表中的“新输出”措辞；
- 核心认知 §7.14 字段表已同步该措辞；它不改变协议语义，不阻塞实现。

#### 6.2.2 prevout 来源

- EF 与 BEEF 必须能提供每个输入的 prevout（金额 + scriptPubKey）。解析后，`O` 的 prevout 取该输入 `sourceTransaction.outputs[sourceOutputIndex]`；owner 花费签名按 §6.6 的 BIP143 preimage 验证。
- `rawTx` 为 raw 时不带 prevout；BIND/REMOVE 仍返回 202 `evidence-pending`，只登记操作，不写 `ACTIVE`、不结束关联，也不判 422。
- EF/BEEF 被识别但 prevout 不齐、`sourceTransaction` 缺失或金额/脚本无法读取，同样 202；prevout 齐备但 owner 花费签名确定无效，422 `ARTIFACT_SIGNATURE_INVALID`、`reason=OWNER_SPEND_INVALID`。
- prevout 只用于验签与交叉校验，不能替代投影 `current_outpoint`、Origin 或 ownership 观测；绑定成功后新 `current_outpoint` 仍由交易唯一的 1-sat 输出派生。

### 6.3 OP_RETURN 载荷

- 脚本：`0x6a` + 单次 push。载荷 ≤ 75 字节用直接 push，76～255 字节用 `OP_PUSHDATA1`，256～512 字节用 `OP_PUSHDATA2`；v1 实际载荷约 400～500 字节，通常走 `OP_PUSHDATA2`。
- push 数据为 `OWB1|` + canonical JSON 的 UTF-8 字节；脚本中不得有其他 opcode 或第二段 push。
- 载荷最大 512 字节（含前缀）；超出 → 422 `PAYLOAD_TOO_LARGE`。

### 6.4 canonical JSON

字段顺序固定为 `action,bapId,inscriptionId,origin,outpoint,signer,version,sig`；八个成员全部出现，不得排序、不得增删：

```text
{"action":"BIND","bapId":"<BAP ID>","inscriptionId":"<txid_vout>","origin":"<txid_vout>","outpoint":"<txid_vout>","signer":"<BAP 签名地址>","version":1,"sig":"<base64>"}
```

规则：

1. UTF-8，无 BOM，无空白字符（空格、换行、制表符均不得出现）。
2. 字符串只转义 `"`、`\` 和 U+0000～U+001F；控制字符写成 `\u00XX`（大写十六进制）；不转义 `/`，不做 Unicode 规范化。
3. `version` 是 JSON number `1`，不加引号、不补零。
4. 不允许重复键、注释、尾随逗号、额外字段。
5. `action` 取 `BIND` 或 `UNBIND`；`bapId`、`inscriptionId`、`origin`、`outpoint`、`signer` 为字符串。
6. 字段值只允许 ASCII 可打印字符；服务端按字节比较，不做大小写或空白归一化。

`inscriptionId` 与 `origin` 并存，不得互推；`outpoint` 是本次交易花费的 Artifact 当前输出，不是新输出（见 §6.2.1）。

### 6.5 BAP 签名

- `signer` 是 Base58Check P2PKH 地址（主网），且 `BapId.derive(signer)` 必须等于载荷 `bapId`；否则 422 `ARTIFACT_SIGNATURE_INVALID`，`reason=SIGNER_MISMATCH`。
- `sig` 是标准 Base64（RFC 4648 §4，带 `=` 填充）的 65 字节 BSM compact 签名：1 字节头（27～34）+ 32 字节 `r` + 32 字节 `s`；解码后必须恰为 65 字节。
- 签名消息为 `OWB1|` + 去掉 `sig` 成员后的 canonical JSON 的 UTF-8 字节：

```text
OWB1|{"action":"BIND","bapId":"<BAP ID>","inscriptionId":"<txid_vout>","origin":"<txid_vout>","outpoint":"<txid_vout>","signer":"<BAP 签名地址>","version":1}
```

- 去 `sig` 必须精确删除 `,"sig":"<base64>"`（含前导逗号），不得留下逗号或空白。
- 验证使用 `AipHelper.verifySign(signer, sig, messageBytes)`；该实现按 BSM 约定加 `Bitcoin Signed Message:\n` 前缀并做 compact 公钥恢复，返回值只表达密码学归属，不证明现实身份。
- 签名缺失、Base64 非法、长度不是 65、头字节越界、恢复失败或地址不匹配 → 422 `ARTIFACT_SIGNATURE_INVALID`；材料缺失（例如钱包未提供签名）→ 202，不判 422。

### 6.6 owner 花费签名

- `O` 的 scriptPubKey 必须是 P2PKH：`OP_DUP OP_HASH160 <20 字节 hash> OP_EQUALVERIFY OP_CHECKSIG`。
- 花费 `O` 的输入 scriptSig 必须是标准 P2PKH 两段 push：`<DER 签名 + 0x41>`、`<压缩或未压缩公钥>`。
- 签名哈希类型固定 `SIGHASH_ALL | SIGHASH_FORKID`，即 1 字节尾缀 `0x41`。
- 签名覆盖整笔交易：按 BSV BIP143 规则计算 `hashPrevouts`、`hashSequence`、`hashOutputs` 与当前输入索引的 preimage，取双 SHA-256 摘要后验 ECDSA；实现可用 `metanet4j-bsv-sdk` 的 `Transaction.preimage(inputIndex, 0x41, prevoutScript)` 与 `PublicKey`/`Signature` 验签。
- 公钥的 HASH160 必须等于 `O` 的 P2PKH hash；不等 → 422 `ARTIFACT_SIGNATURE_INVALID`，`reason=OWNER_SPEND_INVALID`。
- 缺少 `O` 的 prevout/BEEF 或无法计算 sighash → 202（`data.status=evidence-pending`），不判失败。
- `O'` 必须重锁到同一地址；地址变化 → 422 `ARTIFACT_PROTOCOL_INVALID`，`reason=OWNER_CHANGED`。

`signer` 与 owner 地址可以不同：前者证明 BAP 身份，后者证明当前输出控制权；两者都通过才可 `ACTIVE`。

### 6.7 验证顺序

服务端按以下顺序验证；一旦某步确定失败即返回，不再继续：

| 步骤 | 检查 | 失败结果 |
| --- | --- | --- |
| S1 | 请求形状、键集、`Idempotency-Key`、标识格式 | 400 |
| S2 | `rawTx` 可解析、重算 txid 与请求一致 | 422 `RAW_TX_INVALID` / `TXID_MISMATCH` |
| S3 | OP_RETURN 唯一、前缀、版本、JSON、字段集合与顺序、长度 | 422 对应的 `ARTIFACT_PROTOCOL_INVALID` 原因 |
| S4 | 找到 Artifact 投影与当前 outpoint `O`；载荷 `outpoint` 必须等于 `O`；确认 `O` 是 1-sat P2PKH | 投影/outpoint 未知 → 202；载荷 `outpoint` 与花费输入不一致 → 422 `OUTPOINT_MISMATCH`；`O` 已知不是当前 outpoint → 422 `STALE_OUTPOINT`；非 1 sat → 422 `NOT_ONE_SAT`；非 P2PKH → 422 `OWNER_SCRIPT_UNSUPPORTED` |
| S5 | 找到并校验 `O'`：唯一 1-sat、同 owner；派生新 outpoint 并写入投影 | 422 `ONE_SAT_OUTPUT_COUNT` / `OWNER_CHANGED` |
| S6 | 载荷 `inscriptionId`/`origin`/`bapId` 与投影、请求一致 | 422 `INSCRIPTION_MISMATCH` / `ORIGIN_MISMATCH` / `BAPID_MISMATCH` |
| S7 | BAP 签名：`signer` 派生、compact 验签 | 422 `ARTIFACT_SIGNATURE_INVALID` |
| S8 | owner 花费签名与重锁 | 材料缺失 → 202；确定无效 → 422 `OWNER_SPEND_INVALID` |
| S9 | 资格：Origin、ownership、双向唯一、未终结操作 | 见 §5.5 |
| S10 | 最新顺序：`(blockHeight, txIndex, txid)` 或证据时点回退 | 无法判定 → 202；确定较早 → 记录为历史；确定较晚 → 替换 |
| S11 | 写入操作、关联、投影；唯一索引兜底 | 冲突 → 409；存储失败 → 503 |

### 6.8 最新顺序

- 规范顺序为 `(blockHeight, txIndex, txid)`：先比区块高度，再比区块内交易序号，最后比小写 txid 字典序；较大者为更晚。
- 位置来自 `OrdinalQueryPort`/`TransactionEvidenceReader`；现有 `ACTIVE` 行的交易由 `authorization_ref` 定位并重新取位置。
- 两端都有区块位置时，必须用规范顺序；不得用 `observedAt` 覆盖已确认的区块位置。
- 任一端没有区块位置时，回退到 `(证据时点, txid)`：证据时点为该绑定交易首次成功证据观测的 `observed_at`，不是请求时间；相同则 txid 字典序较大者更晚。
- 两端都无法取得证据时点或区块位置 → 202（`data.status=evidence-pending`），不写 `ACTIVE`。
- 回退顺序是本地确定性排序，不声明链上最终顺序；区块位置可用后，重建必须按规范顺序重放并纠正。
- 新 `BIND` 较晚：旧 `ACTIVE` 转 `HISTORICAL`，`end_reason=REPLACED`，`replaced_by=新 bindingId`；新行写 `ACTIVE`。
- 新 `BIND` 较早：保留当前 `ACTIVE`；新行写 `HISTORICAL`，`end_reason=REPLACED`，`ended_at=当前 ACTIVE 的 started_at`，`replaced_by=当前 bindingId`；返回 201 `registered`。
- `UNBIND` 较晚：结束载荷 `bapId` 在该 `origin` 上的 `ACTIVE`，`state=HISTORICAL`、`end_reason=REMOVED`、`ended_at=UNBIND 证据时点`；没有当前关联时仍登记操作，不改关联。
- `UNBIND` 较早：不结束当前关联；登记操作并返回 201。
- 转移给其他 owner、Origin 失效或输出被其他交易花费：由 ownership 观测或重建把 `ACTIVE` 转 `HISTORICAL`，原因分别为 `TRANSFERRED`、`ORIGIN_INVALID`；v0.1.0 不提供 Transfer API，这一结论来自 `F-API-AR-06` 的 OWNERSHIP 观测或重建，不由本端点推断。
- 同一 `(bapId, origin)` 的 `ACTIVE` 最多一条；同一 `origin` 的当前 BAP ID 最多一个；历史行保留，不删除。

### 6.9 幂等、重放与重建

- `binding_id` 由 BIND 的 `operationId` 生成（UUID v4）；重建时可用绑定 txid 生成 UUID v5；两者都满足 §2.2 的 UUID 形态。
- 同一 `operationId` 同内容重放 → 200 `replayed`，不重复写行。
- 同一 `authorization_ref`（绑定 txid）不同 `operationId` → 200 `replayed`，按证据去重。
- 同一 `txid` 不同 `operationId` 在其他 `kind` 上允许；BIND 交易受 `authorization_ref` 唯一约束。
- 重建按证据重放，不删除 `artifact_operation`、不删除历史 `artifact_binding`；无法判定的行标 `INVALID` 或保持 `UNKNOWN` 覆盖，不伪造 `ACTIVE`。
- 重建与既有投影冲突时保留各来源证据，`coverage=CONFLICT`，不按最后写入取值。

### 6.10 测试向量

- v1 验证器至少需要：合法 BIND、合法 UNBIND、字段顺序错误、字段缺失、版本不支持、签名缺失、签名损坏、`signer` 与 `bapId` 不匹配、owner 花费签名错误、`O` 非 1 sat、`O'` 改变 owner、`O` 已不是当前 outpoint、载荷 `outpoint` 与花费输入不一致、较新 BIND 替换、较早 BIND 不替换、UNBIND 结束、顺序不可判定。
- 向量必须来自可复现的构造脚本或真实交易；样例地址、txid、签名不得写成主网事实。真实交易向量关闭前，验证器只能标记为设计级/夹具级。

### 6.11 CREATE SIGMA 创建签名

CREATE 的身份签名采用 SIGMA，与 Yours/1Sat 的 `inscribe` 输出形态一致。验证只回答“该创建交易是否由声明的 BAP ID 签名”，不证明现实身份，也不改变 owner、Origin 或编号。

#### 6.11.1 tape 位置与字段

铭文输出的锁定脚本尾部追加一段 SIGMA tape：

```text
<separator> push("SIGMA") push("BSM") push(address) push(compactSig65) push(vinDecimal)
```

| 项 | 约束 |
| --- | --- |
| 位置 | 铭文输出 scriptPubKey 的尾部；前面是 ord 信封与可选 MAP 等后缀，中间不得再有 SIGMA tape |
| 分隔符 | 输出脚本不含 `OP_RETURN` 时用 `OP_RETURN`（`0x6a`）；含 `OP_RETURN` 时用 push 单字节 `0x7c` |
| `SIGMA` | push ASCII 5 字节 `53 49 47 4d 41` |
| 算法 | push ASCII `BSM`；v0.1.0 只接受 BSM，其他算法 422 `SIGMA_ALGORITHM_UNSUPPORTED` |
| `address` | push 主网 Base58Check P2PKH 签名地址的 UTF-8 字节 |
| `compactSig65` | push 恰 65 字节 compact BSM 签名：1 字节头（27～34）+ 32 字节 `r` + 32 字节 `s` |
| `vin` | push 十进制 ASCII 的输入下标；必须小于交易输入数 |
| 数量 | CREATE 恰好一段完整 tape；多段 422 `SIGMA_TAPE_COUNT` |

分隔符与 tape 不属于被签名的脚本前缀。输出含 `OP_RETURN` 时选 `|`，否则选 `OP_RETURN`；这与 1Sat 的 `appendSigmaPlaceholder`/`sealSigma` 规则一致。

#### 6.11.2 哈希与签名验证

| 名称 | 计算 |
| --- | --- |
| `outpointBytes` | `vin` 对应输入的 source txid 32 字节 + vout 小端 4 字节 |
| `inputHash` | `SHA256(outpointBytes)` |
| `scriptPrefix` | 铭文输出脚本去掉“分隔符 + SIGMA tape”后的字节 |
| `dataHash` | `SHA256(scriptPrefix)` |
| `messageHash` | `SHA256(inputHash \|\| dataHash)`，两段各 32 字节 |
| `sig` | 对 `messageHash` 的 BSM compact 签名；验证时把 65 字节转 Base64 后调用 `AipHelper.verifySign(address, sigBase64, messageHash)` |

- `AipHelper.verifySign` 按 BSM 约定加 `Bitcoin Signed Message:\n` 前缀并做 compact 公钥恢复；等价于先 `BSM.magicHash(messageHash)` 再直接验签。
- `address` 必须是主网 Base58Check P2PKH；`BapId.derive(address)` 必须等于请求 `bapId`，否则 422 `SIGMA_ADDRESS_MISMATCH`。
- `vin` 越界 → 422 `SIGMA_VIN_MISMATCH`；签名恢复失败、头字节越界或派生地址不匹配 → 422 `SIGMA_SIGNATURE_INVALID`。
- CREATE 不需要 prevout；SIGMA 验证只用交易输入 outpoint。EF/BEEF 的 prevout 供 BIND/REMOVE 使用。
- 实现参照：`@1sat/templates` 的 `Sigma.computeInputHash/computeDataHash/computeMessageHash`、`@1sat/actions` 的 `sigma.ts`、`metanet4j-sdk` 的 `Sigma` 与 `AipHelper`。字节序以这三处一致的取法为准，不在本契约另立第二套。

#### 6.11.3 结果边界

| 结果 | 条件 | 写入 |
| --- | --- | --- |
| 201 `registered` | tape 完整；算法为 BSM；地址、65 字节签名、vin 齐全；验签通过；`BapId.derive(address)==bapId`；ord 信封与 1-sat 输出成立；创建投影写入成功 | `artifact_operation` + `artifact_projection` |
| 202 `evidence-pending` | SIGMA tape 缺失、push 不完整、地址/签名/vin 缺字段；或 1-sat 输出不是可解析 P2PKH，owner 无法取得 | 只登记 `artifact_operation`，不写投影，不判失败 |
| 422 `ARTIFACT_SIGNATURE_INVALID` | 材料齐全但签名无效、地址无法派生或派生结果不等于 `bapId`、vin 越界 | 不写投影；操作记录可按 §4.4 保留拒绝结论 |
| 422 `ARTIFACT_PROTOCOL_INVALID` | 多段 tape、算法不是 BSM、ord 信封/单聪输出/声明不一致、EF/BEEF 解析失败 | 不写投影 |

- 材料“缺失/不完整”与“齐全但确定不成立”必须分开；前者只能 202，后者才 422。
- 201 只表示创建投影已写，不表示编号已分配、ownership 已核实或 Current 已建立。

#### 6.11.4 201 投影写入口径

| 字段 | 写入值 |
| --- | --- |
| `inscription_id` | `txid_vout`，vout 为 ord 信封所在输出 |
| `origin` | 同 `inscription_id`；v0.1.0 创建即 Origin 起点 |
| `current_outpoint` | 同 `inscription_id` |
| `content_type` | ord 信封声明的 MIME |
| `content_uri` | Inscription ID 原值；由服务端受控内容源解析，不存外部 URL |
| `owner` | 铭文 1-sat 输出的 P2PKH 地址；非 P2PKH 时按 202，不写占位地址 |
| `creator_bap_id` | SIGMA 签名地址经 `BapId.derive` 得到的 BAP ID；不用 owner、AIP-only 签名或自报字段补 |
| `status` | `CREATED` |
| `ownership_status` | `PENDING`；未做 OWNERSHIP 观测前不写 `VERIFIED` |
| `coverage` | `PARTIAL` |
| `created_at` / `observed_at` | 创建交易的证据观测时点；无区块时间证据时取本次证据观测时点，不取草稿或响应时间 |
| `ordinal_number` / `current_sequence` / `inscription_name` / `map_name` | 只有证据能确定时才写，否则 `null` |

`meta.coverage` 同步为 `PARTIAL`；`meta.source` 为 `storage`。201 不写编号、Binding 或 `VERIFIED` ownership。

#### 6.11.5 Yours 1Sat 对照与互通边界

- 参考版本锁定：`@1sat/actions` 0.0.235、`@1sat/templates` 0.0.44、`@bsv/sdk` 2.8.11（`bun.lock` 解析值）。该版本只用于对照，不表示 OwnWord 运行时已接入。
- CREATE 一致性：同一内容、同一密钥锚点下，铭文输出脚本在归一化签名字段（签名地址与 65 字节签名替换为等长占位）后逐字节一致；输入 outpoint、输出顺序/金额/脚本、OP_RETURN 位置与 1-sat 输出一致。
- Node 与 Java 双向验签：Node 侧用锁定版本生成/验证 SIGMA，Java 侧用 `metanet4j-sdk` 的 `Sigma`/`AipHelper` 验证，两个方向都必须通过同一 `messageHash`。
- Binding 是 OwnWord 独有协议，没有 Yours 对照物。只要求 BIND/REMOVE 的 1Sat 形态一致：P2PKH 花费、1 sat 重锁、OP_RETURN 位置；不得声称 Binding 与 Yours 互通或要求 Yours 解析 `OWB1|`。

#### 6.11.6 测试向量

- 正例：合法 CREATE tape（含 `OP_RETURN` 与不含 `OP_RETURN` 两种分隔符）、raw/EF/BEEF 三种编码、Node/Java 双向验签。
- 反例：tape 缺失、push 不完整、地址不匹配、签名篡改、签名长度不是 65、头字节越界、vin 越界、算法不是 BSM、多段 tape、EF/BEEF 解析失败。
- 对照：Yours 锁定版本生成的 CREATE 与 Java 生成的 CREATE 在归一化签名字段后逐字节一致；同一交易的 raw/EF/BEEF 解析出相同 txid 与输出。
- 夹具地址、txid 与签名必须标注为夹具，不得写成主网事实。

## 7. 持久化契约

### 7.1 表与主键

| 表 | 用途 | 主键 | 时间语义 |
| --- | --- | --- | --- |
| `artifact_projection` | 资产详情投影，可重建 | `inscription_id` | `created_at`/`observed_at` 为 epoch ms；`create_time`/`update_time` 为 `timestamp` |
| `artifact_number_observation` | 编号观测，只追加 | `observation_id` | `observed_at` epoch ms；无 `update_time` |
| `artifact_binding` | 当前/历史关联索引，可重建、非权威 | `binding_id` | `started_at`/`ended_at`/`observed_at` epoch ms |
| `artifact_operation` | 操作受理与技术状态，恢复材料 | `operation_id` | `observed_at` epoch ms；`create_time`/`update_time` |

### 7.2 唯一与部分唯一

| 表 | 唯一约束 | 说明 |
| --- | --- | --- |
| `artifact_projection` | `origin` 唯一；`current_outpoint` 部分唯一 | Origin 唯一以“当前范围禁止重铭刻/Burn”为前提；开放重铭刻前重新裁决 |
| `artifact_number_observation` | `(inscription_id, observed_at, source)` | 同一毫秒同一来源只追加一次 |
| `artifact_binding` | `binding_id` 主键；`authorization_ref` 部分唯一；`(bap_id)` 与 `(origin)` 两个部分唯一索引，谓词 `state='ACTIVE' AND evidence_verified=1` | 双向唯一保证 `REL-07`/`REL-08`；历史行不参与唯一 |
| `artifact_operation` | `operation_id` 主键；`txid` 普通索引 | 一笔交易可承载多个子操作，txid 不唯一 |

### 7.3 状态与约束

- `artifact_projection.status` 只允许 `CREATED`；`DRAFT`/`CREATING`/`CANCELLED`/`FAILED`/`UNKNOWN` 是前端操作态，不写服务端投影。
- `artifact_projection.ownership_status` 取 4 值；`artifact_number_observation.number_status` 取 6 值；`artifact_binding.state` 取 3 值；`artifact_operation.evidence_state` 取 7 值；`artifact_operation.registration_status` 取 `registered`/`evidence-pending`/`unattributed`。
- CREATE 201 固定写 `ownership_status=PENDING`、`coverage=PARTIAL`；`owner` 取铭文 1-sat 输出 P2PKH 地址，`creator_bap_id` 取 SIGMA 签名地址经 `BapId.derive` 的结果；两者都不能反向推导 Binding 或身份关联。
- `content_uri` 存 Inscription ID 原值，作为服务端受控内容源引用；不存外部 URL、不把 `contentUri` 交给浏览器直接请求。
- `artifact_operation.conclusion` 取 5 值或 `null`；`rejection_code` 取本文冻结错误码或 `null`。
- `artifact_binding.state='ACTIVE'` 蕴含 `evidence_verified=1`；`ACTIVE` 行不得有 `ended_at`、`end_reason`、`replaced_by`。
- `artifact_binding` 的 `INVALID` 行不补造 `started_at`/`ended_at`；结束原因只在确认结束时写入。
- `artifact_operation.signature_verified` 只由 `SigmaArtifactSignatureVerifier` 的 `VERIFIED` 结论置 1；`UNKNOWN`/素材缺失保持 0，不得用 AIP-only 结果置 1。BIND/REMOVE 的 owner 花费签名由 `OwnWordBindingVerifier` 结论决定，不写入该列。

本契约相对后端结构设计 §7 的列与索引清单补齐三项，DDL 与冻结稿一致：`artifact_operation.registration_status`（GET 回填 `data.status` 的持久形态）、`uq_artifact_projection_current_outpoint`（一个当前输出只对应一个资产）、`uq_artifact_binding_authorization`（同一绑定交易只对应一条关联）。三项只约束投影与去重，不新增业务状态或第二套状态机。

### 7.4 DDL 与执行

可执行 DDL 在[DDL-Artifact-v0.1.0.sql](../../../../backend-worktree/artifact-v0.1.0/metanet4j-component/metanet4j-store-sql/src/main/resources/ddl/artifact-v0.1.0.sql)。手工执行，应用不建表、不改表、不引入 Flyway；执行前需平台存储负责人裁决（`OQ-BE-AR-01`）。DDL 只新增 4 张 `artifact_*` 表，不修改既有 8 张表，不建外键。

### 7.5 与既有表的关系

- 不修改 `bap_id`、`bap_signer`、`bap_attest`、`bap_tx_record`、`bsocial_tx_record`、`tx_utxo`、`tx_rawkey_index`、`block_task`。
- 跨上下文不建外键；`bap_id`、`inscription_id`、`origin` 只存原值。
- 4 张表同库 `bap_user`，归属 Artifact 上下文；SQL/Mapper 只在 `metanet4j-store-sql`。

## 8. 内容读取

- 允许的媒体类型只有 `image/png`、`image/jpeg`；比较前去掉参数、去空白、转小写。
- 字节上限 2,097,152 字节（2 MiB）；超过返回 413 `CONTENT_TOO_LARGE`。
- PNG 文件头为 `89 50 4E 47 0D 0A 1A 0A`；JPEG 文件头为 `FF D8 FF`，并要求可解码为静态图像。文件头或解码失败返回 415 `UNSUPPORTED_CONTENT_TYPE`。
- 响应必须带 `X-Content-Type-Options: nosniff`；不得省略、不得改为 `sniff`。
- 只返回受控内容源读取的字节；不跟随外部重定向，不把 `contentUri` 直接暴露给浏览器作为请求地址。CREATE 201 的 `contentUri` 是 Inscription ID 原值，内容读取器按部署配置解析，不把它当外部 URL。
- 内容读取失败不改变 Origin、编号、ownership 或 Binding 判定；前端显示类型与占位。
- 不缓存到 IndexedDB/localStorage；HTTP 缓存由 `Cache-Control: private, max-age=300` 表达。

## 9. 外部依赖与阻塞

| 编号 | 依赖 | 当前状态 | 影响 | 关闭责任 |
| --- | --- | --- | --- | --- |
| `DEP-AR-01` | Inscription Number 源（`SUP-10`） | pending | `F-API-AR-03` 恒 202；`F-API-AR-06` 的 NUMBER 恒 202，6 值中只有 `NUMBER_UNVERIFIED` 可达 | metanet4j Indexer；`OQ-BE-AR-03` |
| `DEP-AR-02` | 创建签名 verifier：`SigmaArtifactSignatureVerifier`（SIGMA tape + creator 派生） | 设计已关闭；实现与真实向量待完成 | 验证器未落地前 CREATE 仍走 202 `evidence-pending`；不得用 AIP-only 结果代替 | 本仓 + 测试工程；`OQ-BE-AR-11` |
| `DEP-AR-03` | 钱包 `inscribe`、SIGMA 签名生成、BAP 签名、owner 花费签名 | 未接入 | 创建与 Binding 的前端入口门禁关闭；无真实交易；后端只验证不代签 | 前端/Wallet Adapter；决策记录 §5 |
| `DEP-AR-04` | Ordinal 查询上游（OrdFS/1sat 等） | pending | ownership 观测、Binding 输入/outpoint、最新顺序无法判定时走 202/502 | Chain Query/运维；`OQ-BE-AR-12` |
| `DEP-AR-05` | 内容源（OrdFS/1Sat） | 未验证 | `F-API-AR-07` 只按夹具验证；真实可用性未证明 | 本仓 + 前端；`OQ-BE-AR-08` |
| `DEP-AR-06` | 主网 | 未接入 | 无主网广播、确认与真实交易向量；E2E 只到本地受控实例 | 发布前联调 |
| `DEP-AR-07` | OwnWord Binding 真实交易向量 | 未取得 | 验证器只能做夹具级验证，不能声称主网兼容 | 本仓 + Contracts；`OQ-BE-AR-04` |
| `DEP-AR-08` | 4 张表 DDL 评审与执行 | 未执行 | 7 条 API 无表可写；`artifact_*` 仅存在于本文件与 DDL | 平台存储负责人；`OQ-BE-AR-01` |
| `DEP-AR-09` | 创建与操作的 Identity 可用性/销毁门禁 | 未接入 | 写侧只能 fail-closed；creator 只按已有证据显示 | Identity；`OQ-BE-AR-06` |
| `DEP-AR-10` | Yours 1Sat 对照基线：`@1sat/actions` 0.0.235、`@1sat/templates` 0.0.44、`@bsv/sdk` 2.8.11 | 版本已锁定；对照夹具未取得 | 无法证明 CREATE 脚本与交易结构逐字节一致；Node/Java 双向验签未执行 | 测试工程 + Contracts；`OQ-BE-AR-14` |

阻塞项的验收状态只能是“未执行（外部阻塞）”，不得写成通过；模拟钱包、夹具交易与本地数据库结果分别记录。

## 10. 验收与放行

- 用例、映射与依赖分类见[验收清单-Artifact-v0.1.0-20261205.md](../acceptance/验收清单-Artifact-v0.1.0-20261205.md)。
- 后端门禁：`metanet4j-ownword clean test` 0 失败、Checkstyle 0、`ArchitectureRulesTest` 全绿、`OpenApiContractTest` 的 `EXPECTED_PATHS` 7→14 且 `Artifact` tag 存在。
- 前端门禁：7 条路径与两个 POST 放行、类型与错误分支、`Idempotency-Key`、`details` 分支、内容读取头检查。
- 数据门禁：DDL 在 PostgreSQL 18 上一次执行成功；4 张表、全部索引/CHECK、无外键；既有 8 表不变。
- 外部阻塞项按 §9 登记；主网、真实钱包、编号源与内容源未验证时不得宣称端到端通过。

## 11. 依据

- 核心与决策：[Artifact 核心认知](../../domain/artifact/核心认知-Artifact.md) §6.1、§7.12、§7.14、§9.4、§11；[决策记录：OwnWord Binding 协议](../../domain/artifact/决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)；[决策记录：Artifact 交易格式与 SIGMA](../../domain/artifact/决策记录-Artifact交易格式与SIGMA-v0.1.0-20261205.md)。
- 领域与实现：[Artifact 领域设计](../../domain/artifact/领域设计-Artifact-v0.1.0-20261205-145354.md)；[后端实现设计](../../domain/artifact/实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md)；[后端代码结构设计](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md) §7、§8；[前端实现设计](../../frontend/artifact/实现设计-Artifact-v0.1.0-20261205-145354.md) §5。
- 代码事实：`ApiResponses` 的 `{data,meta}`/`{error,meta}` 与 `meta` 键序；`RequestBoundary` 的 6 MiB 与 `Origin` 白名单；`AipHelper.verifySign(signAddress, signatureBase64, byte[] messageBytes)`；`BapId.derive`；`metanet4j-bsv-sdk` 的 `Transaction.fromHexEF/fromHexBEEF/toHexEF/toHexBEEF`、`PublicKey`/`Signature` 与 `Transaction.preimage`。
- SIGMA 与 Yours：[1Sat Sigma 模板](../../../../../reference/1sat-sdk/packages/templates/src/bitcom/sigma.ts)、[1Sat SIGMA action](../../../../../reference/1sat-sdk/packages/actions/src/signing/sigma.ts)、[Java Sigma](../../../../../backend/metanet4j-sdk/src/main/java/com/metanet4j/sdk/sigma/Sigma.java)、[Yours 依赖版本](../../../../../reference/yours-wallet-main/yours-wallet-main/package.json)、[Yours 交易格式解析](../../../../../reference/yours-wallet-main/yours-wallet-main/src/utils/tools.ts)。参考版本不等于生产已接入版本。
- 契约资产：[artifact.feature](../acceptance/artifact.feature)；[Contracts 入口](../README.md)；[DDL](../../../../backend-worktree/artifact-v0.1.0/metanet4j-component/metanet4j-store-sql/src/main/resources/ddl/artifact-v0.1.0.sql)。
