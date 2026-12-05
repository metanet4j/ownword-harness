# Frontend Artifact v0.1.0 实现设计（工作台 / 创建 / 详情 / 数字 ID / Current / 无效关联 / 查找）

> 状态：needs-review。本文是 v0.1.0 Artifact 的**前端目标实现设计**，不代表已实现、已接入或已验证；人工复核前不标记完成。
> 定位：只写前端如何消费、呈现、失败与验收，不重定义产品事实（[核心认知 · Artifact](../../domain/artifact/核心认知-Artifact.md)），不重写领域规则（[Artifact 领域设计](../../domain/artifact/领域设计-Artifact-v0.1.0-20261205-145354.md)），不改写接口形状（[后端 Artifact 代码结构设计](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md)）。
> 产品事实来源：核心认知 §6.1 / §6.7 / §7.6 / §7.7 / §7.12 / §9.4 / §10.4 / §11 / §12；领域设计 §2–§7 与「验收映射」「待确认」；[Artifact 历史 PRD（原 v0.3.0 命名）](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md) §3–§6；原型 `v0.4.0-r6` 载体中的 Artifact 模块。
> 契约来源：后端 Artifact 读写与投影实现设计 §7 与代码结构设计 §8（`F-API-AR-01`~`07` 共 7 条）。Contracts 已冻结 v1（2026-12-05），接口形状、状态码与错误码以[契约冻结稿](../../contracts/artifact/Contracts-Artifact-v0.1.0-20261205.md)为准。
> 基线（取证时点 2026-12-05 15:56–16:00，四仓均在 `dev`，`git rev-parse HEAD` 实测）：根仓库 `ownword` `5dd7ce6`、原型 `designs/own-word-prototype-pick` `7e093a0`、前端 `frontend/ownword-web` `5892328`、后端 `backend/metanet4j-component` `280ecfe`。开工时若最新 `dev` 已变化，以最新 `dev` 为准。
> 当前实现状态：**无 Artifact 前端代码**。`app/` 只有 `identity` / `content` / `read` / `api` 四组路由，无 `/artifacts`；`app/providers.tsx` 只组合 `IdentityProvider → ContentProvider`，无 Artifact Provider；`lib/` 只有 `content` / `domain` / `wallet`，无 `lib/artifact`；`app/api/[...path]/route.ts` 的 `allowed` 正则不含任何 Artifact 路径；`app` 与 `lib` 内检索 `artifact` 为 0 命中。本文全部为目标。
> 原型载体：`designs/own-word-prototype-pick`（`v0.4.0-r6`，`7e093a0`）中的 **Artifact 模块**（`artifact.jsx`、`artifact-components.jsx`、`artifact-compose.jsx`、`artifact-detail.jsx`、`artifact-find.jsx`、`artifact-operations.jsx`、`artifact-transfer.jsx`、`artifact-model.js`、`copy.js`）。原型使用确定性模拟数据，不证明钱包、索引或主网能力。
> 视觉与组件：沿用现有 Spectrum S2 绑定（`@react-spectrum/s2`，与 `app/providers.tsx` 同版本），不新增第二套设计系统。本文不写变更历史。
> 决策：OwnWord Binding 上链、编号不阻塞 Current、v0.1.0 不含 Transfer、详情静态图片可预览，详见[决策记录](../../domain/artifact/决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)。

## 1. 目标与范围

### 1.1 本期交付的页面与流程

```text
/artifacts 工作台（门禁 / 库存 / 三组计数 / Current 摘要）
  → /artifacts/new 创建草稿（内容来源 / 名称 / 图片 / 本地保存）
  → /artifacts/new/review Review（冻结内容、名称、操作 BAP ID、默认关联目标）
  → 钱包逐笔授权与身份签名（Wallet，唯一执行入口）
  → ArtifactJournal 登记 → POST artifact-operations/sync → 回读
  → /artifacts/operations/{operationId} 结果、部分成功、恢复

/artifacts/{inscriptionId} 详情（内容 / 持有 / Proof / 历史 四标签）
  → /artifacts/{inscriptionId}/transfer 转移表单与 Review
  → /artifacts/{inscriptionId}/bind 关联 Review（设 Current / 替换）
  → /artifacts/{inscriptionId}/remove 移除关联 Review

/artifacts/select 选择钱包持有的资产（资格原因、冲突、Current）
/artifacts/find 数字 ID 查找（分阶段 / 六类结果 / 过期响应保护）
```

设计目标下用户能够：

1. 打开工作台，分别看到 Current、其他钱包持有、关联历史三组计数，读取失败不显示为空库存；
2. 用默认内容或单张 PNG/JPEG 加名称创建草稿，草稿按 BAP ID 隔离保存，刷新后恢复最后保存成功的内容与名称；
3. 经 Review 冻结内容、名称、操作 BAP ID 与默认关联目标，逐笔完成钱包授权与身份签名，并分别看到「创建」与「默认关联」结论；
4. 打开详情，分层看到数字 ID 与编号状态、关联身份、内容、持有、Proof 与关联历史，creator / signer / owner / 关联身份分别标注；
5. 按 6 值编号状态展示待确认、解析中、已分配（1–5 确认）、稳定（≥6 确认）、重组与待核实，并保留带时点的上次结果；
6. 在资格校验通过后把资产设为 Current，成功才替换、失败或取消保留原 Current，重复设置当前资产不触发授权；
7. 提交转移并对接收地址、新鲜输出、身份签名做前置检查，转移结果与 ownership / Binding 重验分开表达；
8. 处理失效关联，区分控制权变化、Origin 失效、唯一性冲突与暂时无法核实，移除只改关联；
9. 用 `165` 与 `#165` 得到同一结果，按字符串处理、不丢精度，旧查询响应不覆盖新查询。

### 1.2 非目标

| 项 | 处理 | 依据 |
| --- | --- | --- |
| OpNS 名称、可记忆名称 | 不提供入口 | 核心认知 §6.8、PRD §2.2 |
| Burn、重铭刻编辑 | 不提供入口，不提供绕过路径 | 核心认知 §6.8、§10.4.1 |
| 市场、拍卖、价格、稀有度、合集、批量铸造 | 不展示、不排序、不营销化 | PRD §2.2、§4.2 |
| 平台发号、选号、预估编号 | 不实现；不做任何本地编号计算或计时升级 | 核心认知 §9.4.2、`AR-06` |
| 后端构造/签名/广播交易 | 不调用、不依赖；执行只经钱包 | [ADR-002](../../decisions/ADR-002-交易执行归属钱包-20261119-140000.md)、`AR-19` |
| OwnWord Binding 协议载荷 | 按用户 2026-12-05 裁决实现；协议编码/版本/签名封装待 Contracts 冻结，不自造第二套 | 共有核心认知 §5.5 例外、核心认知 §7.14、决策记录 |
| 真实链上执行闭环 | 未闭环部分不伪造：钱包缺 `inscribe` / `listOrdinals` / SIGMA 时按「暂不可用」门禁 | 领域设计 `OQ-AR-03`、`OQ-AR-10` |
| Explorer / Relationship / Messaging | 不进入本期 | PRD §2.2、§4.1 |
| 把原型模拟结果当生产事实 | 禁止；页面不出现样例编号或演示 TxID | 核心认知 §10.4.4、§10.4.5 |

### 1.3 依赖与缺口

下表每一项在关闭前都只能按降级路径设计与表达；不得因为文档存在而声称可用。

| 依赖 | 当前状态 | 对本期前端的约束 | 关闭证据 |
| --- | --- | --- | --- |
| 7 条后端 Artifact API（`F-API-AR-01`~`07`） | **Contracts frozen v1**；后端实现以交付仓库为准 | 前端按冻结稿消费；后端不可用或契约门禁未通过时显示「暂不可用」 | 后端路由落地 + 后端 OpenAPI 契约测试同步 + 真实响应样例 |
| 钱包 Ordinal 持仓（`listOutputs` + `1sat` basket） | CWI 方法表含 `listOutputs`（28 方法），1Sat `getOrdinals` 即 `listOutputs` + `1sat` basket；OwnWord 尚未封装为 `WalletArtifactPort.listOrdinals` | 新增 `listOutputs` 适配与能力位；`held` 组使用钱包返回的 metadata（不声称完整历史）；仅适配缺失/调用失败时显示「钱包持仓暂不可用」 | 实际运行钱包版本能力核对 + 最小调用样例 + fixtures |
| 钱包 `inscribe`（创建执行） | 前端零命中；`@1sat/actions` 仅接入 `computeBapId/createContext/executeTrackedAction` 等底层，高层 `inscribe` 未接入 | 创建页 Review 可完成，但「签名并创建」按钮走 capability gate 禁用并说明原因 | 受支持的钱包 Action 或 SDK 封装 + 真实样例 |
| 创建签名（后端） | 后端已支持 SIGMA 创建签名验证；编码与 201/202/422 边界已冻结 | 前端不据此打开创建入口；只消费 `registered`/`evidence-pending`/422，不显示「签名已验证」 | 后端 SIGMA 201 响应样例 + test-java 证据；前端门禁仍按钱包能力 |
| 钱包 SIGMA / 普通转移身份签名 | 钱包 `inscribe`/SIGMA 签名能力仍未接入 OwnWord；`signWithBAP` 仅重铭刻可用，普通转移返回 `sign-with-bap-requires-inscription` | 创建与转移入口保持 capability gate；不得用重铭刻绕过；不得本地构造 SIGMA tape 或显示未经证实的签名结果 | 钱包高层 `inscribe`/SIGMA 实际调用样例 + 真实签名 |
| 编号查询 API（SUP-10） | 无生产接口；后端 `InscriptionNumberQuery` 为 pending，恒返回未核实 | 编号源未接入时 `NUMBER` 观测恒走 202，当前结论保持最近成功（初始 `NUMBER_UNVERIFIED`），6 值分支待源关闭后可达；查找恒走 202 待核实；不得本地发号 | 编号与 Inscription ID / Origin 对应、确认数、重组、未找到与服务错误样例 |
| OwnWord Binding 协议 | 已由用户裁决上链，编码已冻结；验证器与真实向量待完成；后端 `OwnWordBindingVerifier` | Current/Bind/Remove 按协议实现；前端不本地写 `ACTIVE`，不宣称公开标准 | 协议验证器、真实交易向量与双唯一样例 |
| S2 绑定版本 | 沿用现有 `@react-spectrum/s2` 绑定 | 不升级、不平行引入第二套组件库 | 与 `app/providers.tsx` 同版本，`verify:tailwind` 通过 |
| 真实 API 联调 | 需 `OWNWORD_API_TEST_URL`；未配置时 node:test 会 skip | 未执行、跳过与设计级断言都不写成通过；`npm run verify:test-gate` 要求 0 skip | 配置上游后 `npm test` 无 skip + 真实响应断言 |

### 1.4 当前代码基线与目标差距

| 现状组件 | 当前事实（`5892328`） | Artifact 本期需要 |
| --- | --- | --- |
| 路由 | `app/identity/[[...screen]]/page.tsx` 白名单 5 个 screen；`app/content/[[...screen]]/page.tsx` 白名单 `revisions/{txid}`、`operations/{uuid}`、`drafts/{uuid}[/review]`；`/read/*` 公开只读 | 新增 `app/artifacts/[[...screen]]/page.tsx`，白名单见 §3.2；`/read` 不承载 Artifact |
| Provider 组合 | `app/providers.tsx`：S2 `Provider` → `IdentityProvider` → `ContentProvider` | 新增 `ArtifactProvider`，插在 S2 `Provider` 内、`ContentProvider` 之后，与现有 Provider 平级；不新建第二套会话 |
| 会话与 epoch | `app/identity-state.tsx` 持有 `epoch`、`getWallet()`、解析结果 | 复用 `useIdentity()`；账户切换递增 `epoch` 使旧 Review 与旧响应失效，不复制会话逻辑 |
| 库分层 | `lib/content/*`（读 DTO、草稿、工作区、发布）、`lib/domain/*`（types/publish/journal/protocol/aip/copy）、`lib/wallet/*` | 新增 `lib/artifact/{api,model,draft,image-store,journal,eligibility,lookup,protocol}.ts`，与 `lib/content/*` 同构 |
| 同源代理 | `allowed` 正则只放行 `v1/identities/{bapId}`、`v1/transactions/sync`、`v1/assets/{txid}`、`v1/contents[...]`；只有 `transactions/sync` 是 POST | 扩正则、扩查询键（`bapId` 等）、扩 POST 白名单（`artifact-operations/sync`、`artifacts/{id}/observations`），并补代理测试 |
| 本地存储 | `ownword-content-drafts`（草稿）、`ownword-wallet-receipts`（`operations` + `accounts`）、`navigator.locks` 写锁 | 新增 `ownword-artifact-drafts`、`ownword-artifact-images`；扩展 Journal 的 `kind` 与 `flows`；写锁沿用同一模式并新增具名锁 |
| HTTP 封装 | `lib/domain/types.ts` 的 `ServiceError`、`{data,meta}` / `{error,meta}` 解析 | 复用同一 `ServiceError` 与信封解析，不自造第二套 |
| 文案 | `lib/domain/copy.ts`（中英同维护）与 `lib/content/copy.ts` | Artifact 文案键集中在 `lib/domain/copy.ts` 的 `artifact*` 段，与编号状态、资格原因、结果分类一一对应 |
| 测试 | 21 个 `tests/*.test.mts` / `*.test.tsx`；真实 API 用例读 `OWNWORD_API_TEST_URL` | 新增 `tests/artifact-*.test.mts`（DTO 映射、查找解析、资格判定、代理、Journal）；真实 API 用例同样受环境变量门禁 |
| 目录入口 | `spec/frontend/artifact/README.md` 已建立并指向本文，声明「无 Artifact 前端代码」 | 入口随本批设计同步维护；路由命名确认见 `OQ-FE-AR-10` |

## 2. 事实来源与冲突处置

### 2.1 依据

| 来源 | 本文使用部分 |
| --- | --- |
| [核心认知 · Artifact](../../domain/artifact/核心认知-Artifact.md) | `F-AR-01`~`08`、`AR-A*` / `AR-B*` / `V-AR*` / `Q-AR*` 字段语义、§9.4 状态集合、`AR-01`~`20`、§11 验收、§12 待确认 |
| [共享核心认知](../../domain/核心认知-共有.md) | §4 全局不变量、§5.5 协议与互通、§6.3 统一高影响操作流、§10.1 安全与权限、§10.5 UI 与无障碍 |
| [Artifact 领域设计](../../domain/artifact/领域设计-Artifact-v0.1.0-20261205-145354.md) | §2 结构（无可写聚合）、§3 用例与 A01–A09 编排、§4.3 端口、§5.4 本地对象字段约束、§6 三层状态与迁移责任、§7 边界、`OQ-AR-01`~`12` |
| [后端 Artifact 读写与投影实现设计](../../domain/artifact/实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md) | 读/写/观测流程、202/201 语义、幂等与错误映射、验收矩阵；**行为契约草案来源** |
| [后端 Artifact 代码结构设计](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md) | §8.1 七条路由、§8.2 状态码与错误码、§8.3 错误码清单、§8.6 信封与边界；**端点/字段来源**；Contracts 已冻结，字段以冻结稿为准 |
| [Artifact 历史 PRD（原 v0.3.0 命名）](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md) | §3 全局规则落点、§4 页面与交互、§5 模拟边界、§6 BDD（A01–A09、X01–X05） |
| 原型 `v0.4.0-r6` 的 Artifact 模块 | 信息架构、四标签、Review/结果布局、`NumberStatus` 表达、文案键 |
| [Frontend Identity 实现设计](../identity/实现设计-Identity-v0.1.0-20261202-165946.md) | 文档结构、端口/模块写法、会话与 epoch、Journal、错误码到页面分类、验收映射写法 |
| [Frontend Content 实现设计](../content/实现设计-Content-v0.1.0-20261203-1315.md) | 路由白名单写法、门禁顺序、写锁状态、HTTP 消费与 202 分流、Journal 幂等与 `syncStatus` |
| [artifact.feature](../../contracts/acceptance/artifact.feature) | 3 个设计级 BDD 场景的断言边界 |
| [Contracts 入口](../../contracts/README.md) | 信封与证据语义、不得虚构 Artifact 生产 API 的约束 |
| [ADR-002](../../decisions/ADR-002-交易执行归属钱包-20261119-140000.md) | 交易构造、签名、广播归钱包；前端不接触私钥 |
| 现有代码 `5892328` | `providers.tsx`、`identity-state.tsx`、`content-state.tsx`、`app/api/[...path]/route.ts`、`lib/domain/*`、`lib/wallet/*`、`tests/*` |

### 2.2 冲突处置

| 冲突 | 现行走法 | 处置 |
| --- | --- | --- |
| 原型用 localStorage `ownword-artifact-v030` 保存资产、Binding 与操作 | 生产前端不使用 localStorage 保存业务对象 | 原型数据模型只作行为参考；生产用「后端投影 + 钱包持仓 + IndexedDB 草稿/图片/Journal」，不引入原型键名与场景开关 |
| 原型 `artifact-model.js` 的 `numberState` / `bindingState` 派生 | 生产必须按核心认知 6 值与 5 类资格原因重新表达 | 派生函数在 `lib/artifact/{model,eligibility}.ts` 重写，输入换成契约字段；不照抄原型内部枚举（如 `origin-invalid`、`not-owned`、`duplicate`）作为用户状态 |
| 原型在浏览器内写入资产并标记「已创建」 | 生产创建必须经钱包签名、网络接收与回读 | 只以回读投影（`GET artifacts/{id}`）作为「已创建」证据；钱包返回、同步 201、编号待确认都不等于创建可用 |
| 原型样例编号（如 `#165`）与演示 TxID | 生产禁止展示样例编号与演示交易 | 编号区在未解析时只显示状态文案，不显示任何数字；TxID 只在 Proof 中出现且来自 `proofRefs` |
| 原型「模拟钱包授权」阶段 | 生产只有真实钱包授权 | 阶段由 `WalletExecutionPort` 返回材料驱动；缺 `inscribe` 能力时 capability gate 禁用入口，不模拟成功 |
| 钱包能力缺口（高层 `inscribe`/`sendOrdinals` 未接入、SIGMA 仅重铭刻可用；`listOutputs` 已存在但未封装 Ordinal 持仓）与 PRD 的完整交互 | 参考库存在 Action，但 OwnWord 未接入高层 Action 且版本漂移 | `listOutputs` 可封装为 `held` 来源；`inscribe`/SIGMA 仍按「运行时能力核对后启用」，能力未知视为不可用，不据参考库推断；见 `OQ-FE-AR-01` |
| ADR-002（前端不构造交易）与现状（`lib/content/protocol.ts`、`lib/domain/protocol.ts` 直接依赖 `@bsv/sdk` 构造脚本） | 现状存在漂移，ADR 本身为 needs-review | Artifact 不加深漂移：ord 信封编码只放在 `lib/artifact/protocol.ts` 且仅做构造前校验与载荷组装；是否由前端组装待 `OQ-FE-AR-06` 裁决，未裁决前不进入签名路径 |
| 后端 `held` 字段缺失 vs PRD 的三组计数 | 后端 `ArtifactInventoryView` 不含钱包持有字段 | 三组由前端合并：`current` / `associationHistory` 取后端，`held` 取钱包；钱包不可用时该组显示「暂不可用」并单独计数不清零 |
| 后端新增受限内容读取（仅静态 PNG/JPEG） | 详情给 `contentType`/`contentUri`，内容经 `F-API-AR-07` 读取 | 静态 PNG/JPEG 内联预览；HTML/SVG/脚本/动图仍 `TYPE_ONLY`；不拼接外部 URL |
| 代理当前只允许 `transactions/sync` 为 POST | 写侧需要两个新 POST | 三处同改（正则 / 查询键 / 方法门禁）；未改前请求被 404 拦截，功能必须门禁不可用 |
| 7 条 API 已冻结 | 前端实现状态以仓库为准 | 前端按冻结稿实现类型与分支；后端不可用时功能门禁关闭并给出可重试说明，不伪造成功 |

## 3. 路由与页面状态

### 3.1 路由

实现位置统一为 `app/artifacts/[[...screen]]/page.tsx`（可选 catch-all，沿用 `identity` / `content` 的既有模式）。原型对应关系来自 `v0.4.0-r6` Artifact 模块的 hash 路由。

| 路由 | 原型对应 | 用途 | 进入条件 | 只读 |
| --- | --- | --- | --- | --- |
| `/artifacts` | `#/artifacts` | 工作台：Current 摘要、钱包持有、关联历史、创建入口、状态筛选 | 已连接；未连接显示连接引导 | 否（含入口） |
| `/artifacts/new` | `#/artifact-create` | 创建草稿：内容来源、名称、图片、本地保存 | 写门禁通过（§3.2） | 否 |
| `/artifacts/new/review` | `#/artifact-review` | Review：冻结内容、名称、操作 BAP ID、默认关联目标、影响说明 | 草稿校验通过且 Review 快照有效 | 否 |
| `/artifacts/select` | `#/artifact-select` | 选择钱包持有的资产并进入关联 Review | 写门禁通过 | 否 |
| `/artifacts/find` | `#/find` | 数字 ID 查找：输入、分阶段、六类结果 | 无（访客可用） | 是 |
| `/artifacts/{inscriptionId}` | `#/artifact/<id>` | 详情四标签：内容 / 持有 / Proof / 历史 | 无（访客可用，写操作各自门禁） | 是 |
| `/artifacts/{inscriptionId}/transfer` | `#/artifact-transfer/<id>` | 转移表单与 Review；**v0.1.0 不交付，入口禁用，v0.1.1 开放** | 写门禁 + 当前钱包控制该输出 + v0.1.1 | 否 |
| `/artifacts/{inscriptionId}/bind` | `#/artifact-action`（bind） | 关联 Review：设 Current / 替换 | 写门禁 + 资格为 `ELIGIBLE` | 否 |
| `/artifacts/{inscriptionId}/remove` | `#/artifact-action`（remove） | 移除关联 Review：只改关联 | 写门禁 + 存在生效关联 | 否 |
| `/artifacts/operations/{operationId}` | `#/artifact-operation/<id>` | 结果、部分成功、逐笔相位、恢复与查询 | 操作属于当前 BAP ID，或只读展示 Journal 记录 | 否（只查询） |

`/identity` 页的 Current 摘要：**本期需要，但只做最小注入**。身份页现有标识区保留同一位置的「未关联 / 设置数字 ID」入口，点击进入 `/artifacts`；注入内容只有一行 Current 摘要（编号状态 + 详情链接），数据源与工作台相同（`GET /artifact-inventory?bapId=`）。读取失败时不占位、不显示空编号、不显示「未关联」。不把详情、Proof、转移或 Artifact 列表搬进身份页（PRD §4.1、§4.2）；本注入属对现有身份页的增量改动，不新建 Artifact 管理区，也不复制身份布局。

### 3.2 catch-all 白名单与门禁

`page.tsx` 只做白名单判断，未知路由交给 `notFound()`，不返回空页面、不落到另一项资产：

```text
screen = []
  或 ["new"] 或 ["new","review"]
  或 ["select"] 或 ["find"]
  或 ["operations", operationId]        operationId 需匹配 uuid 形式（复用 content 的 isOperationId 口径）
  或 [inscriptionId]                   inscriptionId 需匹配 ^[0-9a-f]{64}_[0-9]+$
  或 [inscriptionId, "transfer" | "bind" | "remove"]
其余 → notFound()
```

- 保留段优先于 `{inscriptionId}` 判断，避免 `new` / `select` / `find` / `operations` 被当作文档 ID；`inscriptionId` 正则本身也不可能等于这些词。
- 路由只决定展示位置，不授予权限：每个写操作仍以当前钱包会话、`epoch`、资产资格与 Journal 冲突结论为准。路由参数不能替换操作身份，也不能把他人资产变成可写。
- 未知 `inscriptionId` 形态直接 `notFound()`；形态合法但后端 404 走页内「未登记」状态（§5.1），不跳转、不猜测。

**页面门禁**（工作台、创建、选择、转移、关联、移除共用同一判定，写操作另加资格与冲突检查）：

```text
已连接
  且 identity.resolution.signatureStatus = "valid"
  且 profile 通过校验（名称、类型、简介、头像地址）
  且 (resolution.kind 缺失 或 resolution.kind ≠ "unknown")
  且 后端 Artifact 契约可用（契约门禁，见 §4.4）
```

只读页（详情、查找）不需要门禁，未连接时隐藏写操作入口并说明原因，不弹登录拦截。

### 3.3 页面状态

每个路由至少有 gate / loading / ready 三态，数据页另有 empty / error / unknown；写操作页另有 review / executing / result / unknown。

| 路由 | gate | loading | empty | error | unknown | ready |
| --- | --- | --- | --- | --- | --- | --- |
| `/artifacts` | 未连接 / 身份不可写 / 契约不可用，三者文案不同 | 库存读取中（Skeleton，不显示 0） | 无资产：突出创建入口，说明身份与查找照常可用 | 读取失败：错误文案 + 重试，**不显示为空库存** | 钱包持仓适配缺失或读取失败：`held` 组显示「暂不可用」并保留后端两组，不永久关闭该组 | 三组分别计数，Current 在前 |
| `/artifacts/new` | 写门禁 | 草稿恢复中 | 新草稿（默认内容来源） | 草稿读取/保存失败：保留原内容并提示，不宣称已保存 | 保存代数被新标签页推进：提示并重新读取 | 表单可编辑，保存状态可见 |
| `/artifacts/new/review` | 写门禁 + 快照有效 | 快照恢复中 | — | 快照缺失/失效：只给「返回修改」 | — | 冻结内容与身份，可签名 |
| `/artifacts/select` | 写门禁 | 钱包持仓读取中 | 钱包无资产：给创建入口 | 持仓读取失败：错误 + 重试，不等于空 | 资格未知：显示原因与「重新核实」 | 列表按 Current → 可关联 → 不可关联排序 |
| `/artifacts/find` | — | 逐阶段：定位资产 → 核实关联 | 输入为空 | 服务错误：保留输入与重试 | 待核实：不提供身份跳转 | 六类结果之一（§7.9） |
| `/artifacts/{id}` | — | 详情读取中 | 无有效关联：明确「当前没有关联身份」 | 404 未登记 / 503 读取失败，文案分开 | 编号或 ownership 待核实：保留上次结果与时点 | 四标签可分别展开 |
| `.../transfer` | 写门禁 + 控制权 | 新鲜输出检查中 | — | 地址无效 / 输出过期 / 非控制者：就地停止并给修正入口 | 结果待核实：禁止再次转移，只查询 | Review 可签名 |
| `.../bind` | 写门禁 + 资格 | 资格与唯一性检查中 | — | 5 类资格原因，逐条给可修正动作 | 资格输入未知：不可关联但可重试 | Review 显示旧/新 Current |
| `.../remove` | 写门禁 + 存在生效关联 | 关联读取中 | 无生效关联：说明并返回详情 | 服务临时不可用：待核实 + 重试 | — | Review 明确「只改变关联」 |
| `/artifacts/operations/{id}` | 会话（只为判定账户归属） | 查询中 | — | 操作未登记：显示本地 Journal 记录与重试查询 | 结果待核实：逐笔相位保留，只查询 | 逐笔结论 + 回读结果 |
| `/identity`（Current 摘要最小注入） | 未连接/身份未完成：不显示 Artifact 区块 | 库存读取中：占位不显示 0 | 无 Current：显示「未设置数字 ID」入口 | 读取失败：显示「暂不可用」+ 重试，不显示为空 | 关联/编号待核实：保留上次结果与时点 | 显示 Current 数字 ID 与状态，链接到详情；不改身份页主结构 |

### 3.4 页面要素与视觉

| 页面 | 关键要素 | 约束 |
| --- | --- | --- |
| 工作台 | Current 摘要、三组计数、资产项（数字 ID / 编号状态 / 关联标记）、创建入口、状态筛选 | Current 用单一标记，不重复解释句；不可关联项排后并显示原因；列表不含价格与营销元素 |
| 创建 | 内容来源二选一、单图上传与完整预览、名称、保存状态、返回 | 名称 1–100 码点；图片 PNG/JPEG ≤2 MiB 且通过解码；不压缩裁剪；无效新文件不覆盖已选 |
| Review | 内容预览、名称、完整可复制 BAP ID、编号待确认说明、旧 Current 影响、主/次操作 | 冻结字段不可变；确认即请求钱包授权；不展示费用或环境模拟说明 |
| 结果 | 业务结果标题、逐笔签名与接收结论、TxID（若有）、详情/查询入口 | 不把接收写成确认；交易详情默认折叠 |
| 详情 | 数字 ID 与复制、编号状态与确认进度、关联身份（名称 / BAP ID / 用户状态）、四标签 | 数字 ID 与 `#` 分离展示，复制不带 `#`；无关联时明确说明；creator / signer / owner / 关联身份各自成标签 |
| 编号组件 | 6 值状态 + 确认进度 + 上次结果时点 + 刷新 | 是工作台、身份摘要、详情、查找结果**唯一**的编号状态组件；页面不自行计时升级 |
| 转移 | 完整接收地址、资产、操作 BAP ID、输出新鲜度说明、Review | 地址按网络校验；BAP ID 与编号不能当地址；返回保留已填地址 |
| 选择器 | Current、可关联、不可关联三组与原因 | 当前项不重复授权；资格原因逐条可读 |
| 查找 | 输入、规范化提示、阶段反馈、六类结果 | 输入全程按字符串；前导零给规范形式；`#` 展示统一省略 |
| 关联历史 | 结束原因、结束时点、替换目标 | 缺失时明确「未记录」，不按当前状态编造 |
| 内联提示 | `InlineAlert` / `StatusLight` / `ContextualHelp` | 状态不只用颜色；图标有可访问名称 |

- 视线与层级沿用原型：桌面以数字 ID 与关联身份两栏开篇，窄屏依次数字 ID → 关联身份 → 主操作 → 标签 → 内容卡；`NumberStatus` 与复制紧邻编号；`Inscription ID` 与 `Current Outpoint` 收进「交易详情」展开区。
- 320px 无横向溢出，主操作可达，触控目标 ≥44px；标签支持 `Tab` / 方向键 / `Home` / `End`，隐藏面板不参与键盘顺序；键盘焦点环可见，点击不叠加外环。
- 状态文字与颜色并存；长标识缩略显示、复制取完整原值；复制失败保留标识并给重试与可选全文。
- 不新增第二套设计系统：组件复用 S2 的 `Button` / `ActionButton` / `ActionMenu` / `Tabs` / `Dialog` / `InlineAlert` / `StatusLight` / `Disclosure` / `TextField` / `FileTrigger` / `CardView` / `Skeleton`，领域组合组件为 `ArtifactSummary`、`ArtifactCard`、`NumberStatus`、`BindingSummary`、`ArtifactProof`。

## 4. 模块与端口

### 4.1 模块

| 文件 | 职责 |
| --- | --- |
| `app/artifacts/[[...screen]]/page.tsx` | 路由白名单与 `notFound()`；不承载业务分支 |
| `app/artifacts-state.tsx` | `ArtifactProvider`：会话快照、门禁结论、库存合并、草稿上下文、Review 快照、Journal 恢复、钱包执行编排、写锁、错误码 |
| `app/artifacts-app.tsx` | 路由内页面分流：`operations` → 写门禁 → 只读页 → 写操作页；导航与返回 |
| `app/artifacts/_components/ArtifactGate.tsx` | 未连接 / 身份不可写 / 契约不可用 / 写锁占用 / 存储失败的统一提示与重试入口 |
| `app/artifacts/_components/Inventory.tsx` | 三组计数、Current 摘要、空/错误/未知分离、筛选 |
| `app/artifacts/_components/Composer.tsx` | 内容来源、图片选择与校验、名称、保存状态、离开保护 |
| `app/artifacts/_components/Review.tsx` | Review 冻结展示、逐笔签名入口、返回修改 |
| `app/artifacts/_components/Operation.tsx` | 结果页：逐笔相位、部分成功、未知与查询、恢复入口 |
| `app/artifacts/_components/Detail.tsx` | 四标签容器、标识复制、刷新入口、写操作入口 |
| `app/artifacts/_components/Transfer.tsx` | 地址表单、新鲜输出提示、Review |
| `app/artifacts/_components/Select.tsx` | 钱包持有列表、资格原因、冲突与排序 |
| `app/artifacts/_components/Lookup.tsx` | 输入、规范化提示、阶段、六类结果 |
| `app/artifacts/_components/NumberStatus.tsx` | 唯一编号状态组件（6 值 + 确认进度 + 上次时点 + 刷新） |
| `app/artifacts/_components/BindingSummary.tsx` | 关联用户状态、失效原因、替换/移除入口 |
| `app/artifacts/_components/Proof.tsx` | 分层证据引用、来源与覆盖、签名验证结论 |
| `lib/artifact/api.ts` | HTTP 消费：详情、库存、查找、同步、操作查询、观测；信封解析与状态码分流 |
| `lib/artifact/model.ts` | 读 DTO 到视图映射、编号状态文案、Binding 用户状态、预览安全派生、覆盖与来源提示、`Clock` 注入点 |
| `lib/artifact/draft.ts` | 草稿读写、保存代数、按 `bapId` 隔离、校验结论 |
| `lib/artifact/image-store.ts` | 图片 Blob 存取、失效与清理、格式/解码结论 |
| `lib/artifact/journal.ts` | 操作 Journal 读写、`operationId` 索引、冲突判定、恢复相位 |
| `lib/artifact/eligibility.ts` | 5 类资格原因派生、双向唯一候选判定、可重试与永久失效区分 |
| `lib/artifact/lookup.ts` | 数字 ID 字符串解析与规范化、查询代次、过期响应丢弃 |
| `lib/artifact/protocol.ts` | ord 信封与载荷构造前校验、身份签名覆盖校验（纯函数，不调钱包、不广播） |

`artifacts-state.tsx` 持有唯一的库存视图、草稿工作区与 Journal 句柄；页面通过 `useSyncExternalStore` 订阅工作区版本，不各自复制状态。页面不 import `lib/wallet`，也不读取 `window.CWI`。

### 4.2 端口

| 端口 | 实现位置 | 职责 | 失败语义 |
| --- | --- | --- | --- |
| `ArtifactReadPort` | `lib/artifact/api.ts` | `GET artifacts/{id}`、`GET artifact-inventory?bapId=` 到视图 | 200 已核实；400 请求非法；404 本平台未登记（**不表示链上不存在**）；503 存储不可用，可重试；网络/超时归未知，保留上次结果 |
| `ArtifactLookupPort` | `lib/artifact/api.ts` + `lib/artifact/lookup.ts` | `GET artifacts/by-number/{number}`；输入规范化与查询代次 | 200 `FOUND`/`UNASSOCIATED`；202 `UNVERIFIED`（不当失败）；400 `INVALID_INPUT`；404 `NOT_FOUND`；502 `SERVICE_ERROR`；旧代次响应丢弃 |
| `ArtifactOperationPort` | `lib/artifact/api.ts` | `POST artifact-operations/sync`（`Idempotency-Key = operationId`）、`GET artifact-operations/{operationId}` | 200/201/202 分别映射已重放/已登记/待核实；400/409/413/422 停止并保留材料；502/503 可重试；未知只查询不重签 |
| `ArtifactObservationPort` | `lib/artifact/api.ts` | `POST artifacts/{id}/observations`（`kind` 取 `NUMBER` 或 `OWNERSHIP`） | 200 有结论；202 来源不可用（写待核实并保留上次结果）；404 未登记；502 上游失败；503 可重试；不因失败伪造确认数 |
| `WalletArtifactPort` | `app/artifacts-state.tsx`（经 `identity-state` 的 `getWallet()`，能力声明在 `lib/wallet/contracts.ts`） | `listOutputs(basket:'1sat', includeTags)` 读取钱包管理的 Artifact metadata | 能力缺失或调用失败返回「不可用」，`held` 组标注不可用；不推断为空库存；不读取钱包内部存储；不等于完整转移历史 |
| `WalletExecutionPort` | `app/artifacts-state.tsx` → `lib/domain/publish.ts`、`lib/wallet/*` | 创建：准备/签名/广播；Binding：BAP 签名 + owner 花费签名、花费并重锁 Artifact 输出；恢复/中止 | 拒绝映射取消或规则拒绝；未知保留原引用；不重建交易；缺 `inscribe`/签名能力时上层 capability gate 禁止对应入口 |
| `ArtifactJournalPort` | `lib/artifact/journal.ts` | `operationId` 索引、账户入口、冲突拦截、恢复相位 | 写入失败阻止提交；冲突返回 `ARTIFACT_OPERATION_CONFLICT` 语义；未知不新建交易 |
| `ArtifactDraftStore` | `lib/artifact/draft.ts` | 草稿读写、保存代数、按 `bapId` 隔离 | 事务未完成不算保存；代数冲突提示重新读取；失败保留原内容 |
| `ArtifactImageStore` | `lib/artifact/image-store.ts` | 图片 Blob 存取、失效与清理 | 读取失败显示「图片不可用」并提供重选；不静默替换内容 |
| `ArtifactContentPort` | `lib/artifact/api.ts` + `lib/artifact/model.ts` | `GET artifacts/{id}/content` 读取静态 PNG/JPEG；本地草稿 Blob 预览 | 200 显示图片；404/415/413/502/503 显示类型与占位并给重试；不内联 HTML/SVG/脚本；不可预览不改变 Origin、编号、ownership 或资格 |
| `IdentitySessionPort` | 复用 `app/identity-state.tsx`（`useIdentity()`） | 会话、`epoch`、BAP ID、钱包取得、解析状态 | 账户变化使旧授权失效；未提交动作终止；迟到响应按捕获的 `epoch` 丢弃 |
| `ApiProxyPort` | `app/api/[...path]/route.ts` | 白名单转发、查询键与方法门禁 | 非法路径/键/方法直接拒绝；未配置上游 503；上游超时按未知处理 |
| `Clock` | `lib/artifact/model.ts` 注入 | 展示相对时间与「上次结果时点」 | 只用于展示与超时判定；**不得**用于推算编号、确认数或稳定状态 |
| `Clipboard` | 复用现有标识复制组件 | 复制完整原值（BAP ID / 数字 ID / TxID / Origin / Outpoint） | 复制失败保留标识并给重试与可选全文；不得复制缩略值 |

- `Clock` 与 `Clipboard` 不是业务端口，只为消除「按时间推测」与「复制缺省值」两类缺陷而显式登记。
- pending 能力：编号查询（SUP-10）仍无接口；`ArtifactLookupPort`/`ArtifactObservationPort` 的编号分支只能产出「待核实」。钱包 `listOutputs` 可封装 `held`；高层 `inscribe`、BAP/owner 签名仍需能力核对。**不得为 pending 能力写本地兜底实现。**

### 4.3 依赖方向

```text
app/artifacts/*（页面与组件）
  → app/artifacts-state.tsx（Provider：会话、门禁、库存、Review、Journal、写锁、钱包编排）
     → lib/artifact/*（HTTP、视图映射、草稿、图片、Journal、资格、查找、协议校验）
        → lib/domain/*（types、copy、journal、publish、protocol）
           → lib/wallet/*（适配器）→ 钱包
     → app/identity-state.tsx（会话与 epoch）
```

- 页面不直接调用钱包、不 import `@bsv/sdk`、不解析 HTTP 信封；钱包只经 Provider，HTTP 只在 `lib/artifact/api.ts`。
- 协议编码与钱包调用集中在 `lib/artifact/protocol.ts` 与 `lib/domain/publish.ts`；页面只消费结论与错误码。
- `lib/artifact/*` 不反向 import `app/*`；`lib/artifact/model.ts` 不 import React。
- 同源代理只在 `app/api/[...path]/route.ts`；不在 `lib/artifact` 里拼上游地址。

### 4.4 执行路径

```text
门禁（会话 + 身份 + 契约可用 + 写锁）
  → 草稿校验与本地保存（失败不进入 Review）
  → Review 冻结（内容、名称、操作 BAP ID、目标、旧/新 Current、epoch）
  → 逐笔钱包授权与身份签名（Wallet：prepare → 落 Journal → broadcast）
  → 后端 sync（POST artifact-operations/sync，Idempotency-Key = operationId）
  → 观测（POST observations，NUMBER / OWNERSHIP）
  → 回读（GET artifacts/{id}、GET artifact-inventory）
  → 页面结果（逐笔结论 + 回读结果）
```

| 关口 | 判定 | 未通过时 |
| --- | --- | --- |
| capability gate | 连接后由 adapter 填充 `WalletSession.capabilities`：`listOutputs(basket:'1sat')`、高层 `inscribe`、身份签名（AIP/SIGMA 覆盖）；连接时用最小 `listOutputs` 探测，失败/未知按不可用 | 显示「暂不可用（钱包能力待接入）」并禁用对应主操作，不给本地替代路径 |
| 契约 gate | 进入 Artifact 工作区时探测 `GET /api/v1/artifact-inventory?bapId={current}`：200 视为可达；404（路由缺失/未登记）视为不可用；503/超时视为暂时不可用、可重试；400 视为实现错误并记录 | 显示「暂不可用（等待后端契约）」；读侧页面仍展示缓存与说明 |
| 写锁 | `navigator.locks` 具名锁 `ownword-artifact-writer`：进入 Artifact 工作区到离开期间持有（与 content 模块级锁同口径），不是每操作短锁 | `busy` 显示「其他标签页正在执行 Artifact 操作」；`unavailable` 显示「当前浏览器不支持写入，只读」；离开页面释放并由接手页重读最新记录 |
| Journal | 冻结材料是否已持久化 | 保存失败不进入提交，保留页面与内容 |

钱包能力缺失、契约不可达、写锁不可用时，页面**只发出一条明确说明 + 重试入口**，不渲染假成功、不渲染样例编号、不渲染演示 TxID。

## 5. HTTP 契约消费

### 5.1 通用约定

7 条端点已冻结（Contracts v1）。前端按本节实现类型与分支，但整体位于契约门禁之后（§4.4）：后端不可用时功能不可用，前端不提供本地替代。请求与响应字段以冻结稿与后端实现设计为准，本节只写前端用途、状态码分流、文案与重试。

信封在 7 条端点一致：成功 `{data, meta}`；错误 `{error{code, retryable, field}, meta}`。`meta` 键序固定 `requestId`、`network`、`respondedAt`、`source`、`observedAt`，Artifact 追加 `scope`、`coverage`；`retryable` 由后端给出（`status >= 500`），前端不重算、不覆盖。

| 通用项 | 前端处理 |
| --- | --- |
| 错误分类 | 只按 `error.code` 映射文案与分支；不解析错误文本、不读未契约字段、不由状态码猜业务原因。409/422 的冲突对象/资格原因依赖冻结的 `error.details`；只消费 `reason`/`conflict`，不以猜测补细节 |
| `coverage` | 取值 `COMPLETE` / `PARTIAL` / `UNKNOWN` / `CONFLICT`；`UNKNOWN` 与「空结果」分别表达，不折叠为「没有」 |
| `meta.source`、`meta.observedAt` | 详情、编号区与查找结果展示来源与观测时点；来源不可用时两者为 `null`，不拿响应时间冒充观测时间 |
| `meta.scope`、`meta.network` | 只作展示与排查；不参与权限或资格判定 |
| 未知语义 | 未知一律不写成 404、空列表、空编号或「已稳定」；前端用「待核实 + 上次结果 + 时点」表达 |

7 条端点共用的状态码页面含义：

| 状态 | 业务含义 | 前端默认处理 |
| --- | --- | --- |
| 200 | 已核实读取 / 幂等重放 | 按 `data` 渲染；写侧重放不重复提交、不重复广播 |
| 201 | 新登记 | 进入回读；逐笔结论各自表达 |
| 202 | 已受理但证据未齐或未归属 | 不显示成功也不显示失败；显示「待核实」+ 保留引用 + 只查询 |
| 400 | 请求形状、标识或数值非法 | 就地提示修正；前端本地校验应已拦截，不重试同一响应体 |
| 404 | 本平台投影或操作未登记 | 显示「未登记」，并明确「不表示链上不存在」 |
| 409 | 幂等键或唯一性冲突 | 停止并展示已有关联或冲突对象；不覆盖、不换键逃逸 |
| 413 | 请求体超限 | 说明上限与实际体积；保留草稿；不重试同体积请求 |
| 422 | 协议、资格或签名不成立 | 逐原因给出可修正动作；不打成系统失败 |
| 502 | 上游不可用 | 归未知，可重试；不折叠为 404 或「未找到」 |
| 503 | 本仓存储不可用 | 归未知，`retryable`，用同一材料重试 |

### 5.2 详情 `GET /api/v1/artifacts/{inscriptionId}`

用途：详情四标签、查找结果的跳转目标、工作台条目展开。前端只读投影，不触发上游。

| `data` 字段 | 前端落点 | 约束 |
| --- | --- | --- |
| `artifactRef.inscriptionId` / `.origin` / `.ordinalNumber?` | 标识区 | 复制完整原值；`ordinalNumber` 缺失显示未解析，不推算 |
| `number`（`V-AR-01` 子集） | `NumberStatus` + 确认进度 + 上次结果时点 | 用 `data.number.result` 分流 6 值；`inscriptionNumber` 缺失时不渲染任何数字 |
| `association` | `BindingSummary` | `null` 时明确「当前没有关联身份」，不用 creator 或 owner 填充 |
| `content`（类型 + 引用） | 内容卡 | 静态 PNG/JPEG 经 `F-API-AR-07` 内联预览；HTML/SVG/脚本/动图仍 `TYPE_ONLY`；失败显示类型与占位 |
| `ownership` | 持有卡 | 4 值分层；`PENDING` 显示「所有权待核实」并保留上次观测 |
| `proofRefs` | Proof 标签 | 只显示各层引用与验证结论；材料缺失显示未验证 |
| `history[]` | 历史标签 | 结束原因与时点；缺失写「未记录」，不按当前状态编造 |
| `observation` | 来源 / 覆盖 / 时点 | `coverage != COMPLETE` 时在详情顶部提示覆盖范围 |

| 状态 | 错误码 | 前端分支与文案 | 重试 |
| --- | --- | --- | --- |
| 200 | — | 渲染四标签；编号或 ownership 未知也走 200，由字段表达 | — |
| 400 | `INVALID_REQUEST` / `INVALID_IDENTIFIER` | 链接无效；提示返回工作台或查找 | 否 |
| 404 | `ARTIFACT_NOT_FOUND` | 「本平台尚未登记该 Artifact」+ 明确不代表链上不存在 | 否（换入口） |
| 503 | `STORAGE_UNAVAILABLE` | 读取失败 + 重试；有缓存时显示缓存与 `observedAt` | 是 |

分流字段：先用 `data.number.result` 与 `data.ownership` 判定分层状态，再用 `data.association === null` 判定无关联；不读 `error` 分支的 `data`。

### 5.3 库存 `GET /api/v1/artifact-inventory?bapId={bapId}`

用途：工作台与身份页 Current 摘要。后端只返回 `current` 与 `associationHistory`；**`held` 不在契约内，由前端钱包列表合并**（后端设计 §6、`OQ-BE-AR-07`）。

| 合并步骤 | 规则 |
| --- | --- |
| 1. 读取后端 | `data.current?`、`data.associationHistory[]`、`data.observation{source, observedAt, coverage}` |
| 2. 读取钱包 | `WalletArtifactPort` 返回当前钱包管理的资产引用 | 
| 3. 去重 | 以 `inscriptionId` 为键；同时出现在 `current` 的资产不再计入 `held` |
| 4. 计数 | 三组分别计数，不合并、不相加为「总数」 |
| 5. 未知 | 任一组来源不可用只把该组标为「暂不可用」，不清零其他组 |

| 状态 | 错误码 | 前端分支 | 重试 |
| --- | --- | --- | --- |
| 200 | — | 三组渲染；`associationHistory` 为空数组表示「已核实无关联历史」，与读取失败分开 | — |
| 400 | `INVALID_IDENTIFIER` | `bapId` 形态非法：显示会话异常提示，不重试同一值 | 否 |
| 503 | `STORAGE_UNAVAILABLE` | 「库存读取失败」+ 重试；**不得显示为空库存** | 是 |

- `held` 由 `WalletArtifactPort.listOutputs(basket:'1sat', includeTags)` 的 metadata 构造；适配缺失或调用失败时显示「钱包持仓暂不可用」，不计 0，不代为推断。钱包返回的 metadata 不等于完整转移历史或公共可发现性。
- `bapId` 变化（账户切换）时丢弃在途响应：响应写回前比对捕获的 `bapId` 与 `epoch`。

### 5.4 查找 `GET /api/v1/artifacts/by-number/{number}`

前端必须在发请求前完成输入规范化（`lib/artifact/lookup.ts`）；不合规输入在本地判为 `INVALID_INPUT`，不发请求：

```text
去首尾空白 → 允许一个前置 "#" → 剩余必须为 0 或非零开头的十进制数字串
拒绝：负数、小数、科学计数法、分组/千分位分隔符、多个 "#"、空串、非数字字符
前导零（如 "0165"）：提示规范形式 "165"，给可点击的修正值，不静默改写用户输入
全程按字符串处理，不转 Number；位数上限 78 位（覆盖超出安全整数范围的值），超长按输入无效处理
```

| `data` 字段 | 前端落点 | 约束 |
| --- | --- | --- |
| `inputRaw` | 保留原始输入 | 结果页回显原输入，不显示规范化后替换掉用户输入 |
| `normalizedNumber?` | 展示与复制 | 复制不带 `#` |
| `stage` | 阶段反馈（定位资产 / 核实关联） | 阶段与结论分开；阶段文案只表达进度，不预告结论 |
| `result` | 六类结果分支（主分流字段） | `FOUND` / `UNASSOCIATED` / `UNVERIFIED` / `NOT_FOUND` / `INVALID_INPUT` / `SERVICE_ERROR` |
| `artifactRef?` | 资产摘要 | 只在已定位时渲染；`NOT_FOUND` 时为空 |
| `association?` | 关联身份（BAP ID + 链接） | 只在 `FOUND` 且有有效关联时出现 |
| `observation` | 来源 / 覆盖 / 时点 | 待核实结果必须显示上次结果与时点 |

| 状态 | 错误码 | 结果 | 前端分支 | 重试 |
| --- | --- | --- | --- | --- |
| 200 | — | `FOUND` / `UNASSOCIATED` | 分别渲染「找到且有关联」「找到但无关联」；无关联时明确说明，不用 creator 或 owner 填充 | — |
| 202 | `ARTIFACT_EVIDENCE_PENDING` | `UNVERIFIED` | 「编号待核实」+ 保留输入 + 允许重试；**不提供未经核实的身份跳转** | 是 |
| 400 | `INVALID_NUMBER` | `INVALID_INPUT` | 就地提示修正；`error.field="number"` 时聚焦输入；前导零给规范形式 | 否 |
| 404 | `ARTIFACT_NOT_FOUND` | `NOT_FOUND` | 「未找到该数字 ID」+ 保留输入；与服务错误分开；不表示编号不存在 | 否 |
| 502 | `UPSTREAM_UNAVAILABLE` | `SERVICE_ERROR` | 「查找暂不可用」+ 保留输入 + 重试；不显示为未找到 | 是 |
| 网络 / 超时 | 本地 `SERVICE_ERROR`* | `SERVICE_ERROR` | 同上；不落成空结果 | 是 |

- 分流优先 `data.result`；只有响应无 `data` 时才用 `error.code` 归类。两者不得同时决定结论。
- 202 不是失败：不显示红色错误态，显示中性「待核实」。
- 旧响应保护：每次查询递增 `LookupSequence`，响应写回前比对代次与 `epoch`，不一致直接丢弃。

### 5.5 同步 `POST /api/v1/artifact-operations/sync`

请求键必须恰好是 `{operationId, kind, bapId, txid, rawTx, inscriptionId?, origin?, outpoint?}`（多一个或少一个由后端返回 400）；`Idempotency-Key` 必须等于 `operationId`；v0.1.0 `kind ∈ CREATE | BIND | REMOVE`，`TRANSFER` 返回 `ARTIFACT_OPERATION_UNSUPPORTED`；`CREATE` 可不带 `inscriptionId`（后端从 rawTx 派生），`BIND/REMOVE` 必须带 `inscriptionId`；`origin/outpoint` 可选，由后端用 `OrdinalQueryPort` 与 rawTx 交叉校验。

| `data` 字段 | 前端落点 | 约束 |
| --- | --- | --- |
| `status` | 结果主分支 | `registered` / `replayed` / `evidence-pending` / `unattributed` 四值，不新增第二套状态容器 |
| `operationId` | 与本地 Journal 对齐 | 必须等于请求值，否则按数据错误处理并保留双方值 |
| `kind` / `bapId` | 结果页身份与对象 | 与 Review 冻结值不一致时停止并提示 |
| `txid?` | 结果页交易引用 | 未产生交易时不渲染 TxID，不制造占位 |
| `evidenceState` | 技术相位（仅供排查与结果分级） | 7 值技术状态；**不直接展示为用户业务状态** |
| `conclusion?` / `rejectionCode?` | 结果分级与原因 | 只作辅助；用户文案由 `kind` + 页面状态决定 |

| 状态 | 错误码 | 前端分支与文案 | 重试 |
| --- | --- | --- | --- |
| 200 | — | `replayed`：视为已登记/已替换，继续回读；**不重新广播、不重新签名** | — |
| 201 | — | `registered`：CREATE 资产投影，或 BIND/REMOVE 首次绑定/解绑已写；继续观测与回读，不表示编号已分配或身份已公开可验证 | — |
| 202 | `ARTIFACT_ATTRIBUTION_UNKNOWN` / `ARTIFACT_EVIDENCE_PENDING` | `unattributed` / `evidence-pending`：显示「已提交，结果待核实」，保留 `operationId` 与 `txid`；不写业务投影、不显示已关联或已创建；Binding 双签/顺序未决时走此分支 | 是（同一材料） |
| 400 | `INVALID_REQUEST` / `INVALID_IDENTIFIER` | 请求形状、幂等键或标识错误：停止，记录错误码，不重发同一请求体 | 否 |
| 409 | `ARTIFACT_OPERATION_CONFLICT` / `ARTIFACT_BINDING_CONFLICT` | 停止；`BINDING_CONFLICT` 展示已存在的 `ACTIVE` 关联并要求先替换或移除；`OPERATION_CONFLICT` 提示存在未完成操作 | 否 |
| 413 | `REQUEST_TOO_LARGE` | 「登记请求体超出上限」：说明上限、保留草稿与本地材料；提示内容体积可能超出当前契约上限 | 否 |
| 422 | `ARTIFACT_PROTOCOL_INVALID` / `ARTIFACT_ELIGIBILITY_FAILED` / `ARTIFACT_SIGNATURE_INVALID` / `INVALID_ADDRESS` / `ARTIFACT_OPERATION_UNSUPPORTED` | 协议、资格、签名、地址不成立，或 v0.1.0 不支持 Transfer：停在失败，保留草稿与资产；资格原因逐条给修正动作 | 修正后重新 Review；Transfer 等 v0.1.1 |
| 502 | `UPSTREAM_UNAVAILABLE` | 证据或链上观测失败：归未知，保留引用 | 是 |
| 503 | `STORAGE_UNAVAILABLE` | 存储写入失败：不显示完成，不清理草稿，不允许重复提交 | 是 |

- Binding 双签由 `OwnWordBindingVerifier` 验证；创建交易的 `ArtifactSignatureVerifier` 关闭前，创建签名/归属相关走 202 `evidence-pending`，前端不得依赖 422 `ARTIFACT_SIGNATURE_INVALID` 分支，也不得把 AIP-only 结果当 Artifact 签名已验证。
- 幂等：`operationId` 一旦冻结不得更换；换键盘「重试」只重发同一 `operationId` 与同一 `txid`。前端不靠换键重试，因为那会制造第二笔操作。
- 接收不等于确认：200/201 之后仍必须走观测与回读；编号分配、编号稳定、设为 Current 各自独立表达（§6.7 的规则不在前端合并）。
- 413 与本契约的请求体上限相关：代理 12 MiB、后端 6 MiB，签名后 `rawTx` 可能超过后端上限。前端在 Review 阶段按内容字节给出风险提示并保留草稿，不预判成功。

### 5.6 操作查询 `GET /api/v1/artifact-operations/{operationId}`

用途：结果页刷新、恢复、刷新后的待核实查询。该端点只读，不触发重签、不唤醒钱包。

| `data` 字段 | 前端落点 | 约束 |
| --- | --- | --- |
| `operationId` / `kind` / `bapId` | 结果页头部 | 与本地 Journal 记录比对；不一致停止并保留双方值 |
| `txid?` | 交易引用 | 缺失时显示「尚未产生交易引用」，不制造 TxID |
| `evidenceState` | 相位条 | 7 值技术状态；只表达证据阶段，不改判业务结论 |
| `conclusion?` / `rejectionCode?` | 结论与原因 | 与本地相位冲突时以服务端为准并提示已刷新 |
| `observedAt` | 时点 | 显示观测时间，不显示「刚刚」等推算措辞 |

| 状态 | 错误码 | 前端分支 | 重试 |
| --- | --- | --- | --- |
| 200 | — | 按 `evidenceState` + `conclusion` 渲染；未知相位保持未知，不改判失败 | — |
| 400 | `INVALID_IDENTIFIER` | 路由参数非法：走 `notFound()`，不发请求 | 否 |
| 404 | `ARTIFACT_OPERATION_NOT_FOUND` | 服务端未登记：若有本地 Journal 记录，显示「本地有记录、服务端未登记」并给重试；否则显示「操作不存在」 | 是 |
| 503 | `STORAGE_UNAVAILABLE` | 读取失败：保留原相位与引用，显示重试 | 是 |

- 查询失败不等于操作失败；只有 `conclusion` 明确否定时才转失败。
- 禁止在查询期间启用「再次签名」入口；确认结果为未接收后才允许重新 Review。

### 5.7 观测 `POST /api/v1/artifacts/{inscriptionId}/observations`

请求体 `{kind: "NUMBER" | "OWNERSHIP"}`；不需要 `Idempotency-Key`，幂等按 `(inscription_id, observed_at, source)` 收敛。

| `data` 字段 | 前端落点 | 约束 |
| --- | --- | --- |
| `kind` | 观测到的层 | `NUMBER` 与 `OWNERSHIP` 分别作用于编号区与持有卡，不互推 |
| `numberStatus` / `ownershipStatus` | 状态组件 | 编号取 6 值、ownership 取 4 值；不由前端重算 |
| `inscriptionNumber?` / `confirmations?` | 编号与确认进度 | 只显示观测值；`REORGED` 时原编号只作历史信息 |
| `source` / `coverage` / `observedAt` | 来源与时点 | 必须展示；`observedAt` 用观测时点，不用刷新时间 |
| `previous?` | 上次成功观测 | 待核实时与当前结论并列展示，明确标「上次成功结果」；失败诊断不当成当前结论 |

| 状态 | 错误码 | 前端分支 | 重试 |
| --- | --- | --- | --- |
| 200 | — | 观测成功并已写入：`NUMBER` 为 6 值之一（源可用时）；`OWNERSHIP` 为 4 值之一 | — |
| 202 | `ARTIFACT_EVIDENCE_PENDING` | 来源不可用：只追加诊断观测（`observation_success=0`），当前结论保持最近成功；`NUMBER` 源未接入时恒 202；显示中性「待核实」 | 是 |
| 400 | `INVALID_REQUEST` / `INVALID_IDENTIFIER` | `kind` 或标识非法：停止，不发第二次 | 否 |
| 404 | `ARTIFACT_NOT_FOUND` | 投影未登记：提示「暂无该 Artifact 的观测记录」 | 否 |
| 502 | `UPSTREAM_UNAVAILABLE` | 上游失败：保留上次结果与时点 | 是 |
| 503 | `STORAGE_UNAVAILABLE` | 观测写入失败：保留上次结论，不写稳定值 | 是 |

- 触发时机只有三种：用户点「刷新状态」、详情首次打开的一次显式刷新、查找流程的核实阶段。**不做后台轮询**，不按等待时间升级状态。
- 202 不增加确认数、不缩短稳定阈值；转移交易的确认数不得覆盖铭文交易的确认数。


### 5.8 内容读取 `GET /api/v1/artifacts/{inscriptionId}/content`

用途：详情“内容”标签的静态图片预览。仅当投影 `contentType` 为 `image/png`/`image/jpeg` 且通过解码检查时请求；其他类型不请求，直接 TYPE_ONLY。

| 状态 | 错误码 | 前端分支 | 重试 |
| --- | --- | --- | --- |
| 200 | — | `<img>` 展示；失败时回退类型与占位 | — |
| 404 | `ARTIFACT_NOT_FOUND` | 内容引用缺失：显示类型与占位 | 否 |
| 413 | `CONTENT_TOO_LARGE` | 超过预览上限：显示类型与占位，提示内容过大 | 否 |
| 415 | `UNSUPPORTED_CONTENT_TYPE` | 非 PNG/JPEG 或解码失败：TYPE_ONLY | 否 |
| 502 | `UPSTREAM_UNAVAILABLE` | 内容源失败：占位 + 重试 | 是 |
| 503 | `STORAGE_UNAVAILABLE` | 读取失败：占位 + 重试 | 是 |

- 只经同源代理请求，不直接访问 `contentUri`；响应必须带 `X-Content-Type-Options: nosniff`。
- 不把内容字节写入 IndexedDB/localStorage；只保留浏览器缓存与内存 object URL，页面卸载时 revoke。
- 图片加载失败不改判 Origin、编号、ownership 或资格。

### 5.9 同源代理改造


`app/api/[...path]/route.ts` 当前只放行 `v1/identities/{bapId}`、`v1/transactions/sync`、`v1/assets/{txid}`、`v1/contents[...]`，且只有 `v1/transactions/sync` 允许 POST。Artifact 必须三处同改，否则请求被 404 拦截：

| 位置 | 当前 | 目标 |
| --- | --- | --- |
| `allowed` 正则 | 4 类路径 | 追加：`artifacts/{txid_vout}`、`artifacts/{txid_vout}/observations`、`artifacts/{txid_vout}/content`、`artifacts/by-number/{digits}`、`artifact-inventory`、`artifact-operations/sync`、`artifact-operations/{uuid}` |
| 查询键 | `contents` → `authorBapId`/`cursor`/`limit`；`.../versions` → `cursor`/`limit` | 追加 `artifact-inventory` → `["bapId"]`；其余 Artifact 路径不接受查询参数，重复键、未知键、>2048 字符返回 400 `INVALID_REQUEST` |
| 方法门禁 | 仅 `v1/transactions/sync` 为 POST | POST 集合追加 `v1/artifact-operations/sync` 与 `v1/artifacts/{txid_vout}/observations`；其余 Artifact 路径必须 GET，否则 405 |
| 请求体上限 | 12 MiB（`ASSET_TOO_LARGE` 413） | 保持不变；后端 6 MiB 的 413 原样透传，前端按 §5.5 处理 |
| 错误信封 | 代理自身 `failure()` 复用既有形状 | 不改；不新增第二套信封 |

参考正则（目标形态，实现时按实际测试校准）：

```text
/^v1\/(identities\/[1-9A-HJ-NP-Za-km-z]{1,64}|transactions\/sync|assets\/[a-f0-9]{64}|
     contents(?:\/[a-f0-9]{64}(?:\/versions)?)?|
     artifacts\/[0-9a-f]{64}_[0-9]+(?:\/observations|\/content)?|
     artifacts\/by-number\/[0-9]{1,78}|
     artifact-inventory|
     artifact-operations\/(?:sync|[0-9a-f-]{36}))$/
```

（上式为可读分行形态，落代码时合为单行。）`by-number` 段与 `{txid_vout}` 段互不冲突：前者以 `by-number` 开头，后者要求 64 位 hex 加下划线。

必须新增 `tests/artifact-proxy.test.mts`（参照现有代理测试口径）：

| 用例 | 断言 |
| --- | --- |
| 旧 Artifact 形态路径（如 `v1/artifacts/{裸 txid}`） | 404 `NOT_FOUND` |
| 7 条目标路径在未配置上游时 | 503 `SERVICE_UNAVAILABLE`（证明通过白名单而非被 404 拒绝） |
| `artifact-inventory` 带未知查询键、重复键、超长查询串 | 400 `INVALID_REQUEST` |
| `artifact-operations/sync` 用 GET、`artifacts/{id}` 用 POST | 405 `METHOD_NOT_ALLOWED` |
| 跨源 POST | 403 `ORIGIN_MISMATCH` |

代理改造完成前，Artifact 全部读写调用处于契约门禁不可用状态（§4.4），页面显示「暂不可用（同源代理未放行）」。

### 5.10 读侧不实时查链

| 端点 | 是否触达上游 | 上游不可用时的前端表达 |
| --- | --- | --- |
| 详情 | 否，只读投影 | 记录仍返回 200，`coverage=UNKNOWN`；详情顶部提示覆盖范围，不显示 502 |
| 库存 | 否，只读关联索引 | 200 + 覆盖提示；只有存储失败才 503 |
| 查找 | 是（编号源） | 502 `SERVICE_ERROR`，与 404 `NOT_FOUND` 分开展示 |
| 观测 | 是（编号/Ordinal 上游） | 202 `UNVERIFIED` 并保留上次结果；上游硬失败 502 |
| 同步 | 是（证据与链上观测） | 502 归未知；503 存储失败可重试 |

- `404` 与 `502` 必须在文案上分开：`404` 是「本平台未登记」，`502` 是「上游暂时不可用」，两者都不等于「不存在」。
- 前端不得在详情或库存页自行发起链上查询来「补全」投影；补全只经观测端点，且只在 §5.7 规定的时机。

## 6. 本地数据与状态

### 6.1 总览

前端不拥有服务端事实，也不在本文定义 IndexedDB 详细 schema；本节只记录职责、键、生命周期与失效规则。

| 数据 | 存储位置 | 键或索引 | 生命周期 | 失效与清理 |
| --- | --- | --- | --- | --- |
| 草稿 `ArtifactDraft` | IndexedDB `ownword-artifact-drafts` | 主键 `id`；索引 `bapId`；唯一 `draftKey = bapId` | 创建页编辑到 Review 冻结；成功后保留至用户清理 | `bapId` 变化即隔离不展示；创建成功且回读通过后按用户动作清理；保存失败不清除 |
| 图片 Blob `ArtifactImage` | IndexedDB `ownword-artifact-images` | 主键 `imageId`；索引 `bapId` | 与草稿同寿命；Review 冻结后仍保留到操作终结 | 草稿删除、换图、放弃草稿时清理；被其他草稿引用时不删 |
| ReviewSnapshot | 内存 + Journal | `operationId` | 从 Review 冻结到操作终结 | 内容、名称、操作 BAP ID、目标、旧/新 Current、`epoch` 任一变化即失效 |
| OperationJournal | IndexedDB `ownword-wallet-receipts`（沿用 `operations` / `accounts`） | 主键 `operationId`；索引 `bapId`、`flowId` | 只追加；跨会话恢复 | 不自动清理；终态记录保留供排查；恢复材料缺失不补造 |
| 库存缓存 | 内存（Provider） | `bapId` + `epoch` | 单次会话 | 账户切换、`epoch` 递增、手动刷新即失效；不落盘 |
| 详情缓存 | 内存（Provider） | `inscriptionId` + `epoch` | 单次会话 | 同上；过期后仍显示但标「带时点的上次结果」 |
| `LookupSequence` | 内存 | 单调递增 `sequence` + `epoch` | 单次会话 | 新查询使旧代次失效；`epoch` 变化清空全部代次 |
| 写锁 | `navigator.locks` 具名锁 | `ownword-artifact-write` | 单次操作 | 操作结束释放；不支持时 `unavailable`（只读），占用时 `busy` |

### 6.2 草稿与图片

- 草稿按 `bapId` 隔离：同一浏览器可有多份草稿，但同一时刻只编辑当前 `bapId` 的一份；切换账户后不展示旧账户草稿内容。
- 保存代数：每次成功保存递增 `savedGeneration`；写入前比对读取时的代数，落后即拒绝并提示重新读取，避免多标签页互相覆盖。
- 草稿字段只存用户输入与校验结论（内容来源、名称、`nameCheck`、`imageRef`、`savedGeneration`、`storageState`）；不存编号、不存 TxID、不存「已创建」标记。
- 图片只接受单张 PNG/JPEG，≤2 MiB；先做文件头与 MIME 检查，再做解码检查；不合格的新文件不覆盖先前选择，也不落盘。
- 图片 Blob 与草稿分离存储：草稿记录引用，图片缺失时创建页显示「图片不可用」并提供重选，不静默替换内容。

### 6.3 ReviewSnapshot

冻结字段：`operationId`、`operationBapId`、`scope`、`accountRef`、`sessionEpoch`、内容来源与摘要、名称、`imageDigest`（如有）、目标（创建 / 绑定的资产或转移的接收地址）、旧 `Current`、新 `Current`、执行路径、冻结时点。已冻结字段不可在页面上编辑；确认即请求钱包授权。

失效条件（任一成立即只保留「返回修改」）：内容或名称变化、图片摘要变化、目标资产变化、接收地址变化、`outpoint` 或关联候选变化、资格结论变化、账户或 `epoch` 变化、草稿保存代数变化。失效时不显示主操作，也不静默替换目标。

### 6.4 OperationJournal

- 沿用 `ownword-wallet-receipts` 的 `operations`（`keyPath: operationId`）与 `accounts`（`keyPath: bapId`）两个 store，**不新建第二个 Journal 库**；扩展 `kind` 取值为 `artifact-create`、`artifact-bind`、`artifact-remove`、`artifact-transfer`，并沿用已有 `flowId` 表达「创建 + 默认关联」这类多笔流程。
- 只存实际取得的材料：`operationId`、`flowId`、`bapId`、`kind`、`status`、`txid?`、`rawMaterial?`（钱包返回的原交易时才有）、`walletReference?`、`broadcastReceipt?`、`syncStatus?`、`recoveryPhase`、`lastObservedAt?`、`relatedOperationId?`。缺失保持 `null`，不制造 TxID 或引用。
- 与账户入口在同一事务内写入；写入失败不进入钱包流程。
- 冲突：同一资产或同一 `bapId` 存在未终结操作时阻止新的写操作，返回 `OPERATION_CONFLICT` 语义并给恢复入口；不同 `flowId` 不覆盖。
- 恢复相位只表达本域意图相位；钱包阶段由返回材料映射，前端不复制钱包状态机。

### 6.5 账户切换、断开与多标签页

| 事件 | 处理 |
| --- | --- |
| 账户切换 | `epoch` 递增；未提交的 Review、草稿上下文与旧授权失效；重新读取新账户库存；旧账户 Journal 记录保留原 `bapId`，不改归属、不展示为当前账户数据 |
| 断开钱包 | 结束应用会话，不移除 Journal 与草稿数据；回到连接引导；重新连接同一账户后按 Journal 恢复 |
| 已提交但未完成 | 保留原账户、`network`、`scope` 与已提交引用；只能查询，不用新账户续办，不宣称撤回 |
| 第二标签页 | 写锁保证单写者：后到页面显示「其他标签页正在执行 Artifact 操作」并等待；原页面离开后自动重读最新记录并恢复；允许其他页面公开只读 |
| 迟到的异步响应 | 回调前比对捕获的 `epoch`、`bapId` 与查询代次，不一致直接丢弃 |

不得用新账户继续旧操作，不得把旧账户的库存或详情写入新账户视图，不得因为切回原账户就重新签名。

### 6.6 存储失败

| 失败点 | 处理 |
| --- | --- |
| 草稿保存失败 | 显示保存失败 + 重试；保留页面内容；**不进入 Review、不调用钱包**；不显示「已保存」 |
| 图片写入失败 | 保留先前选择，提示重选或重试；不把失败写入当作已选 |
| Journal 写入失败 | 阻止准备与广播，保留 Review 与草稿；提示本地存储不可用 |
| 库存/详情缓存不可用 | 退回服务端读取；读取失败显示错误，不显示空 |
| 写锁不可用 | 进入只读提示，禁止写操作，不绕过并发保护 |
| 观测写入失败（服务端 503） | 保留上次结论与时点并标待核实；**不得**本地推进状态 |

存储失败一律不产生「完成」假象；未落盘不得允许重复提交，也不得清理用户输入。

## 7. 流程 A01–A09

编号沿用 [PRD §2.1](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md#21-本版功能)；领域规则只引用编号，不重述正文。所有流程同为「目标设计、未实现」。

### 7.1 A01 工作台

| 项 | 内容 |
| --- | --- |
| 入口与页面 | `/artifacts`；导航进入；身份页 Current 摘要映射到本页。门禁 = 会话 + 身份可写 + 契约可用 |
| 步骤 | ① 捕获会话快照与 `epoch`；② 并行读取后端库存与钱包持仓；③ 以 `inscriptionId` 去重合并三组；④ Current 置顶，可关联其次，不可关联排后并显示原因；⑤ 渲染来源、覆盖与时点 |
| 状态迁移 | `gate → loading → ready \| empty \| error \| partial`；`partial` 表示 `held` 组不可用而其余两组可用；账户切换重置到 `loading`；写操作完成后回读回到 `ready` |
| 成功结果 | 三组分别计数，Current 在前；空库存显示创建入口并说明身份、内容与查找照常可用 |
| 失败 / 取消 / 未知 / 恢复 | 后端 503 → 错误 + 重试，不显示空库存；钱包不可用 → `held` 组「暂不可用」；400 → 会话异常提示；只读页无取消；刷新即恢复 |
| 禁止动作 | 不把 503 渲染为空；不把钱包持仓当公开可发现证据；不显示样例编号；不把三组合并为「总数」 |
| 证据不可替代 | 钱包持仓不证明公共可发现；索引读取失败不证明没有资产；后端 `current` 不证明 ownership 已验证 |

### 7.2 A02 创建草稿

| 项 | 内容 |
| --- | --- |
| 入口与页面 | `/artifacts/new`，工作台创建按钮进入；门禁同 A01 |
| 步骤 | ① 读取当前 `bapId` 的草稿（存在则恢复）；② 选择内容来源（默认内容 / 上传图片）；③ 图片校验 MIME + 文件头 + 解码 + ≤2 MiB，仅 PNG/JPEG；④ 名称去首尾空白后 1–100 码点；⑤ 800ms 去抖保存并递增 `savedGeneration`；⑥ 离开保护：保存并离开 / 放弃 / 继续编辑；⑦ 校验通过后进入 Review |
| 状态迁移 | `restoring → editing(dirty \| saving \| saved \| error)`；校验失败留在 `editing` 并聚焦字段；进入 Review 要求 `dirty=false` 且校验通过 |
| 成功结果 | 刷新后恢复最后保存成功的内容与名称；保存状态真实可见 |
| 失败 / 取消 / 未知 / 恢复 | 图片无效 → 保留先前选择并就地报错；保存失败 → 保留内容 + 重试，不进入 Review；草稿读取失败 → 新建空草稿并提示，不覆盖已有草稿；保存代数落后 → 提示重新读取 |
| 禁止动作 | 不压缩、裁剪或替换用户确认的图片；无效文件不覆盖已选；未落盘不显示已保存；不把编号写入图片或文案；草稿不存编号与 TxID |
| 证据不可替代 | 本地草稿不证明资产存在；保存代数不是链上状态；解码通过只说明可预览，不说明协议合规 |

### 7.3 A03 Review、签名与创建

| 项 | 内容 |
| --- | --- |
| 入口与页面 | `/artifacts/new/review`；门禁 + 快照有效 + capability gate（`inscribe`） |
| 步骤 | ① 重建快照（内容摘要、名称、图片摘要、操作 BAP ID、默认关联目标、旧 Current、`epoch`）；② 展示编号待确认说明与关联影响；③ 确认后逐笔执行：创建子操作，可选默认关联子操作；④ 每笔：钱包 prepare → 落 Journal → broadcast → sync，`operationId` 不变；⑤ 每笔 sync 后观测与回读；⑥ 结果页逐笔结论 |
| 状态迁移 | 意图 `EDITING → REVIEWED → IN_EXECUTION → COMPLETED \| FAILED \| OUTCOME_UNKNOWN \| CANCELLED`；产品态 `DRAFT → CREATING → CREATED \| CANCELLED \| FAILED \| UNKNOWN`；两层分别保存，不互相写入 |
| 成功结果 | 资产可读（Inscription ID、内容、creator），编号为空或待确认，尚未关联；创建与默认关联各有独立结论 |
| 失败 / 取消 / 未知 / 恢复 | 钱包拒绝且确认未提交 → 已取消，草稿保留；签名无效或归属不符 → 停在失败，不广播，草稿保留；网络明确拒绝 → 重新 Review 再试；未知 → 只查询同一 `operationId`，不改键、不建第二笔；部分成功（创建成功、关联失败/取消/待核实）→ 保留已建资产，只重试关联 |
| 禁止动作 | 不把接收当确认；编号未分配时不显示编号；不重复创建；不用花费签名代替身份签名；结果页不出现样例 TxID |
| 证据不可替代 | 签名不证网络接收；接收不证编号已分配或已关联；sync 201 只证已登记 |

### 7.4 A04 详情与 Proof

| 项 | 内容 |
| --- | --- |
| 入口与页面 | `/artifacts/{inscriptionId}`；来自工作台、查找结果与身份页摘要；访客可读 |
| 步骤 | ① 读取详情投影；② 渲染首屏（数字 ID 与复制、编号状态、关联身份）；③ 四标签：内容 / 持有 / Proof / 历史；④ 显式刷新触发观测；⑤ 写操作入口按门禁与资格出现 |
| 状态迁移 | `loading → ready \| not-found \| error`；编号与 ownership 在 `ready` 内各自迁移（待核实 ↔ 有结论）；无关联是 `ready` 的子态 |
| 成功结果 | 四层可分开展示；creator、signer、owner、关联身份各自独立；缺失显式写「未记录」 |
| 失败 / 取消 / 未知 / 恢复 | 404 → 「本平台未登记」+ 明确不代表不存在 + 换入口；503 → 错误 + 重试 + 缓存时点；编号或 ownership 待核实 → 保留上次结果并中性提示；静态图片加载失败或非 PNG/JPEG → 类型与占位 |
| 禁止动作 | 不用 creator 或 owner 填充关联身份；不内联执行 HTML/SVG/脚本；不因内容不可预览改判 Origin 或资格；不把编号当资产主键；不生成假浏览器链接 |
| 证据不可替代 | 详情读取不证 ownership；编号状态不证关联有效；Proof 只证密码学归属，不证现实身份 |

### 7.5 A05 编号追踪

| 项 | 内容 |
| --- | --- |
| 入口与页面 | 详情编号区、工作台与身份页摘要、查找结果；`NumberStatus` 是唯一编号状态组件 |
| 步骤 | ① 读取投影中的最近成功观测；② 用户点「刷新状态」→ 调 `observations(kind=NUMBER)`；③ 按 6 值渲染并显示确认进度与上次结果时点；④ `NUMBER_ASSIGNED` 显示「尚未稳定 · n/6」，≥6 显示稳定 |
| 状态迁移 | 六值迁移只由服务端观测驱动；前端只弃用与展示，不自行迁移；重组时原编号降为历史信息，重新核实后可升降 |
| 成功结果 | 5 个确认显示未稳定，第 6 个确认变稳定；首次观测已达阈值可直接稳定 |
| 失败 / 取消 / 未知 / 恢复 | 202 → 待核实 + 上次结果 + 时点；502 → 同上；重组显示「重新核实中」，与「待核实」分别表达、互不覆盖；刷新失败不清空已显示值 |
| 禁止动作 | 不本地发号、不预估、不按时间或高度差推算；不按等待时间增加确认数；不用转移交易确认数覆盖；不把未知显示为空编号或已稳定；不用 OrdFS `seq` 推算 |
| 证据不可替代 | 确认数只针对铭文交易；编号稳定不证 ownership、签名或 Binding |

### 7.6 A06 多 Artifact 与 Current

| 项 | 内容 |
| --- | --- |
| 入口与页面 | 详情「未关联」处的设置按钮、`/artifacts/{id}/bind`、`/artifacts/select`、身份页「设置数字 ID」；OwnWord Binding 协议实现后开放，编号未分配不阻止 |
| 步骤 | ① 门禁；② 资格判定（5 类原因，见核心 §9.4.4）；③ 目标是当前资产时直接短路，不触发授权；④ Review 显示旧 / 新 Current；⑤ 钱包构造 OwnWord Binding 交易（OP_RETURN + 花费重锁 + BAP/owner 双签）→ Journal → sync → 关联索引写入 → 回读；⑥ 并行读取当前 BAP ID 库存与目标资产资格 |
| 状态迁移 | Binding 系统态 `UNBOUND → ACTIVE`，旧 `ACTIVE` 转 `HISTORICAL`；编号未分配不阻塞；失败或取消保持原状；意图态同 A03 |
| 成功结果 | 新 `ACTIVE` 唯一、旧转 `HISTORICAL`、历史保留；身份页 Current 摘要同步更新；编号未分配时显示“编号待分配”但不阻止 Current |
| 失败 / 取消 / 未知 / 恢复 | 5 类原因逐条给修正动作；取消或失败保留原 Current；`DUPLICATE_ACTIVE` 要求先替换或移除；Review 后资格或关联变化 → 旧 Review 失效并重新校验；未知 → 只查询，禁止再次设置与转移 |
| 禁止动作 | 不并存两个当前关联；不乐观替换；不因 creator 或 owner 放行；不把资格原因显示成系统状态或「已永久失效」；不改写原 Binding |
| 证据不可替代 | OwnWord 双签不证公开标准；关联建立不证编号稳定 |

### 7.7 A07 转移（v0.1.0 不交付，v0.1.1）

| 项 | 内容 |
| --- | --- |
| 入口与页面 | v0.1.0 隐藏/禁用转移入口；v0.1.1 开放 `/artifacts/{id}/transfer` |
| 步骤 | ① 门禁与控制权检查；② 按网络校验接收地址（拒绝 BAP ID、编号、空值与错网络）；③ 取新鲜 WalletOutput 与所需 BEEF；④ Review 显示完整地址、资产、操作 BAP ID 与关联影响；⑤ 签名前再次核查输出；⑥ Journal → sync → 转移观测 → ownership 与关联重验 → 回读 |
| 状态迁移 | ownership `VERIFIED → TRANSFER_PENDING → VERIFIED \| PENDING \| ORIGIN_INVALID`；意图态同 A03；提交后禁止再次转移与设置 Current |
| 成功结果 | 转移已确认、outpoint 与 owner 更新；关联重验结果独立表达；确认转出且原关联不成立时旧关联转 `HISTORICAL` |
| 失败 / 取消 / 未知 / 恢复 | 地址无效、输出过期、非控制者、只有花费签名 → 阻止执行并给修正入口；取消 → 保持原状；未知 → 禁止再次转移与设 Current，只查询；不宣布接收者已拥有或原关联必已失效 |
| 禁止动作 | 不用 BAP ID 或编号当地址；不复用历史 outpoint 或公共只读输出；不把接收地址写成 owner；不从接收地址推导接收者身份 |
| 证据不可替代 | 转移接收不证关联已失效；原关联不证接收者身份；转移确认数不替代铭文确认数 |

### 7.8 A08 无效关联

| 项 | 内容 |
| --- | --- |
| 入口与页面 | 身份页失效横幅、详情关联区、`/artifacts/{id}/remove`；OwnWord Binding 协议实现后开放 |
| 步骤 | ① 读取失效原因（控制权变化 / Origin 失效 / 唯一性冲突 / 暂时无法核实）；② 提供「选择其他资产」与「移除关联」；③ 移除 Review 明确只改变关联；④ 签名 → sync → 关联索引转 `HISTORICAL`（原因 `REMOVED`）→ 回读 |
| 状态迁移 | `ACTIVE → HISTORICAL`（保留原因与时点），或替换为新的 `ACTIVE`；`INVALID` 只表示待核实，不写成失败 |
| 成功结果 | 身份页回到无 Current 或替换为已通过资格校验的资产；资产、Identity、关联历史与 Proof 全部保留 |
| 失败 / 取消 / 未知 / 恢复 | 服务临时不可用 → 「暂时无法核实」+ 重试，不冒充永久失效；取消 → 保持原 Current；未知 → 只查询 |
| 禁止动作 | 不删除资产、不删除 Identity、不转移资产；不把临时不可用说成永久失效；未核实前不把关联标为失效并据此移除 |
| 证据不可替代 | 关联结束不证资产失效；资产失效也不自动等于关联已结束 |

### 7.9 A09 数字 ID 精确查找

| 项 | 内容 |
| --- | --- |
| 入口与页面 | `/artifacts/find`；访客可用，无需钱包 |
| 步骤 | ① 本地规范化（§5.4 规则）；② 递增 `LookupSequence`；③ 发请求；④ 按 `stage` 显示「正在查找资产 / 正在核实关联」；⑤ 按 `data.result` 渲染六类结果；⑥ 写回前比对代次与 `epoch` |
| 状态迁移 | `idle → validating → looking-up(stage) → found \| unassociated \| unverified \| not-found \| invalid \| service-error`；新查询重置到 `looking-up` |
| 成功结果 | `165` 与 `#165` 同一结果；复制编号为完整十进制串；`UNVERIFIED` 不提供身份跳转 |
| 失败 / 取消 / 未知 / 恢复 | 输入无效 → 就地修正，不发请求；202 → 待核实 + 重试；404 → 未找到 + 保留输入；502 或网络失败 → 服务不可用 + 保留输入；快速更换查询 → 旧响应丢弃 |
| 禁止动作 | 不转 `Number`（不丢精度）；不把错误显示为空结果；不把待核实显示为「未找到」；待核实时不跳转身份；不静默改写用户输入 |
| 证据不可替代 | 找到资产不证有关联；未找到不证编号不存在；202 不证编号为空 |

## 8. 账户切换、断开与恢复

### 8.1 会话与 epoch

Artifact 不新建会话：`bapId`、`accountPublicKey`、`network`、`epoch` 全部来自 `app/identity-state.tsx` 的 `useIdentity()`。Artifact Provider 在挂载与账户事件时捕获 `epoch`，所有异步回调（库存、详情、查找、观测、sync、钱包）写回前比对 `epoch` 与 `bapId`，不一致直接丢弃。

### 8.2 切换与断开

| 事件 | 处理 |
| --- | --- |
| 账户切换（未提交） | `epoch` 递增；`ReviewSnapshot`、草稿上下文、后到响应全部失效；清空旧账户库存与详情缓存；重新读取新账户库存与身份 |
| 账户切换（已提交未终结） | Journal 记录保留原 `bapId`、`network`、`scope`、`txid` 与 `operationId`；不改归属、不写入新账户视图；只允许查询，不用新账户续办，不宣称撤回 |
| 断开钱包 | 结束应用会话，保留草稿与 Journal；回到连接引导；重新连接同一账户后按 §8.3 恢复 |
| 切回原账户 | 先查询原操作，再决定是否重新 Review；不因回到原账户就自动重签 |
| 已提交操作出现在结果页 | 按原账户展示；切到新账户后不展示旧账户的结果页内容，但可通过 Journal 记录查看 |

### 8.3 恢复顺序

启动、刷新、重新连接或进入 `/artifacts/operations/{operationId}` 时：

1. 按 `bapId` 与 `operationId` 读取本地 Journal 的最新记录；
2. `COMPLETED` → 直接展示，不重复提交、不重新广播；
3. 有 `txid` 且未终结 → 以同一 `operationId` 调 `GET artifact-operations/{operationId}` 查询；查询不到再看是否需要用同一 `txid` 与 `rawTx` 重新 `sync`（`operationId` 不变）；
4. 有 `rawMaterial` 但无回执 → 不重新准备，按同一原交易查询或重试 sync；
5. 只有 `operationId` 没有 `txid` → 保持 `OUTCOME_UNKNOWN`，等待钱包记录或服务端受理记录，不推测已广播；
6. 新建操作前，若同一资产或同一 `bapId` 存在未终结操作 → 阻止并给恢复入口；
7. 刷新后未提交的 Review 与授权失效：只恢复草稿，不恢复钱包授权。

### 8.4 禁止

- 不得重建交易、不得换 `operationId` 或 `txid` 逃逸幂等、不得用新账户继续旧提交。
- 不得把「刷新后仍未知」写成失败或成功；不得因超时判定未提交。
- 不得把钱包阶段名（如 `PREPARED`、`SUBMITTED`）当作用户业务状态展示。
- 不得在 `OUTCOME_UNKNOWN` 期间执行同一 Artifact 的冲突写入，或同一 BAP ID 的其他 Current 变更。

## 9. 验收映射

状态列一律为「设计级（未执行）」：本文只建立需求到前端落点的映射，不表示实现完成、通过或已验证。需求正文见 [PRD §6](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md#6-bdd-验收) 与核心认知 §11，此处只引用编号。

### 9.1 PRD 场景

| 场景 | 需求要点 | 前端落点 | 状态 |
| --- | --- | --- | --- |
| A01-A | Current 与其他项可区分，数字 ID 与 BAP ID 分别可见 | `/artifacts`；`Inventory`、`NumberStatus`、`BindingSummary` | 设计级（未执行） |
| A01-B | 无资产显示创建入口；服务错误显示重试 | `/artifacts` 的 `empty` / `error` 分流；§5.3 | 设计级（未执行） |
| A01-C | 访客只读详情；创建引导连接与设置，不产生授权 | `/artifacts/{id}` 只读；`ArtifactGate` | 设计级（未执行） |
| A02-A | 同一身份恢复图片与名称；Review 用最新完整内容 | `/artifacts/new`；`ArtifactDraftStore`、`ArtifactImageStore`、`ReviewSnapshot` | 设计级（未执行） |
| A02-B | 损坏或超限文件、保存失败不丢原内容，未保存不宣称已保存 | `Composer` 校验与 `storageState`；§6.6 | 设计级（未执行） |
| A03-A | 逐笔显示签名；创建与关联分别反馈；待确认时不能关联 | `/artifacts/new/review`、`/artifacts/operations/{id}`；`ArtifactOperationPort` | 设计级（未执行） |
| A03-B | 取消、签名无效、归属不匹配分别表达且不广播 | `Operation` 结果分级；§5.5 422/取消分支 | 设计级（未执行） |
| A03-C | 已创建但关联失败时只重试关联 | `flowId` + 子操作独立结论；§7.3 部分成功 | 设计级（未执行） |
| A03-D | 待核实期间禁止重复提交；确认未接收后才可重新 Review | `Operation` 未知态；§8.3 | 设计级（未执行） |
| A03-E | 旧授权失效；已提交结果留在原身份 | `epoch` 失效；§6.5、§8.2 | 设计级（未执行） |
| A04-A | 四者独立表达、复制完整、验证不冒充真实 | `Detail`、`Proof`、`Clipboard` | 设计级（未执行） |
| A04-B | 无有效关联或内容加载失败的提示与不推导 | `BindingSummary`、`Detail`；§7.4 | 设计级（未执行） |
| A04-C | 静态 PNG/JPEG 可预览；HTML/SVG/脚本/动图不执行，显示类型与占位 | `model.previewSafety()`、`F-API-AR-07`；§5.8 | 设计级（未执行） |
| A05-A | 5 → 6 确认升级，签名与 Binding 状态不变 | `NumberStatus`；§5.7 | 设计级（未执行） |
| A05-B | 待确认 / 解析中无假编号；禁用 Current；首次即达阈值可直接稳定 | `NumberStatus`、`eligibility` | 设计级（未执行） |
| A05-C | 重组先待核实再降级或换号，Inscription ID 不变 | `NumberStatus`；§7.5 | 设计级（未执行） |
| A05-D | 不用缓存宣称稳定，不用转移确认数覆盖 | `NumberStatus` 的 `previous` 与时点；§5.7 | 设计级（未执行） |
| A06-A | 新关联生效后切换，旧关联进历史，数字查询唯一当前结果 | `/artifacts/{id}/bind`、`/artifacts/select`；§7.6 | 设计级（未执行） |
| A06-B | 不重复授权、要求核实或重新 Review，失败不抹掉原 Current | `eligibility`、`ReviewSnapshot` 失效；§7.6 | 设计级（未执行） |
| A07-A | 交易结果与关联重验分开；新事实确认后旧 Current 失效 | v0.1.1；§7.7 | 设计级；v0.1.1 |
| A07-B | 地址无效、输出过期、只有花费签名时阻止执行 | v0.1.1；`Transfer` 前置检查 | 设计级；v0.1.1 |
| A07-C | 未知后切账户不重复转移、不称撤回、不自动绑定接收者 | v0.1.1；`epoch` + 未知守卫 | 设计级；v0.1.1 |
| A08-A | 恢复有效 Current 或无 Current，资产与 Identity 未删除 | `/artifacts/{id}/remove`；§7.8 | 设计级（未执行） |
| A08-B | 临时不可用显示待核实与重试，不冒充永久失效 | `BindingSummary`；§7.8 | 设计级（未执行） |
| A09-A | `165` 与 `#165` 同一结果，复制完整数字串 | `lookup.ts` + `Lookup`；§5.4 | 设计级（未执行） |
| A09-B | 无有效关联时只返回资产与说明 | `Lookup` 的 `UNASSOCIATED` 分支 | 设计级（未执行） |
| A09-C | 未找到、服务故障、重组、输入无效各自反馈 | `Lookup` 六类结果；§5.4 | 设计级（未执行） |
| A09-D | 超安全整数范围不丢精度；旧响应不覆盖新查询 | `lookup.ts` 字符串处理 + `LookupSequence` | 设计级（未执行） |
| X01 | 切语言或主题不改变快照、内容、编号、授权 | 文案集中在 `lib/domain/copy.ts`；状态不参与主题派生 | 设计级（未执行） |
| X02 | 320px 无溢出、键盘可达、状态不只靠颜色 | §3.4 布局与无障碍约束 | 设计级（未执行） |
| X03 | 第二标签页或存储失败不并发重复写入 | 写锁 + §6.6；Journal 单写者 | 设计级（未执行） |
| X04 | 多笔交易与历史签名各自有操作 BAP ID | `flowId` + `Proof` 分层；§7.3、§7.4 | 设计级（未执行） |
| X05 | 未保存不提交；未知只查询；阻止冲突写入 | `ArtifactGate` + Journal 冲突；§6.4、§8.3 | 设计级（未执行） |

**内容预览：** `A04-A` 的静态 PNG/JPEG 内联预览由 `F-API-AR-07` 与 `ArtifactContentPort` 承接；HTML/SVG/脚本/动图仍 TYPE_ONLY。其余 A01–A09/X01–X05 的页面级映射见上表，状态均为设计级。

### 9.2 核心 §11 验收条目

| §11 编号 | 前端落点 | 覆盖情况 | 状态 |
| --- | --- | --- | --- |
| 2 | `lookup.ts` 规范化 + `/artifacts/find` | 覆盖；依赖编号源，当前只能到 202 待核实 | 设计级（未执行） |
| 4 | `NumberStatus` 不渲染数字 | 覆盖 | 设计级（未执行） |
| 5 | `NumberStatus` 重组降级与重新核实 | 覆盖；重组样例依赖上游 | 设计级（未执行） |
| 12 | `Detail` / `Proof` / `Lookup` 四者分离 | 覆盖 | 设计级（未执行） |
| 13 | `NumberStatus` 5/6 边界 | 覆盖；均依赖观测数据 | 设计级（未执行） |
| 14 | `NumberStatus` 保留上次结果与时点，不推算 | 覆盖 | 设计级（未执行） |
| 15 | 资格双向唯一 + 详情关联展示 | 覆盖；`DUPLICATE_ACTIVE` 需 409 样例 | 设计级（未执行） |
| 28 | `Inventory` 三组与空/错误分离 | 覆盖；`held` 依赖钱包能力 | 设计级（未执行） |
| 29 | `draft.ts` 隔离与刷新恢复 | 覆盖 | 设计级（未执行） |
| 30 | `ReviewSnapshot` 与逐笔结果 | 覆盖 | 设计级（未执行） |
| 31 | `Proof` 逐笔签名与验证结论 | 覆盖展示；真实签名证据不可得 | 设计级（未执行） |
| 32 | `epoch` 与快照失效 | 覆盖 | 设计级（未执行） |
| 33 | `Detail` 四层与独立标注 | 覆盖 | 设计级（未执行） |
| 34 | `previewSafety()` 仅显示类型与占位 | 覆盖 | 设计级（未执行） |
| 35 | `eligibility` 5 原因 + Review；编号不阻塞 | 覆盖；资格输入依赖后端 | 设计级（未执行） |
| 36 | `Transfer` 地址与新鲜输出检查 | 覆盖设计；v0.1.1 交付，钱包输出能力未接 | 设计级；v0.1.1 |
| 37 | `remove` 只改关联 + 身份页恢复 | 覆盖 | 设计级（未执行） |
| 38 | `lookup.ts` 字符串处理 + 代次保护 | 覆盖 | 设计级（未执行） |
| 39 | `Lookup` 六类结果与不跳转 | 覆盖 | 设计级（未执行） |
| 40 | Journal 冲突与未知只查询 | 覆盖 | 设计级（未执行） |
| 41 | 快照不随语言/主题变化 | 覆盖 | 设计级（未执行） |
| 42 | 6 值编号表达与「重新核实中 / 待核实」分离 | 覆盖；编号源关闭前恒 `NUMBER_UNVERIFIED`，6 值分支不可达 | 设计级（未执行） |
| 43 | OwnWord Binding 双签/重锁/转移失效 | `OwnWordBindingVerifier`、`WalletExecutionPort` | 设计级（未执行） |
| 44 | 编号未分配仍可建立 Current | `eligibility`、`/bind`、`NumberStatus` | 设计级（未执行） |

创建相关的后端结论——CREATE SIGMA 201、raw/EF/BEEF、Yours parity、BIND/REMOVE 201——由[后端实现设计](../../domain/artifact/实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md) §4、§12 与 test-java `artifact_v010` 承接，不作为前端打开创建入口的依据。前端仍按钱包 `inscribe`/SIGMA 能力与契约门禁判断；后端返回 202 时只显示待核实，返回 201 也不显示「签名已验证」或「已关联」。

### 9.3 `artifact.feature` 现状

| 场景 | 前端覆盖 | 缺口 | 状态 |
| --- | --- | --- | --- |
| `Inscription number has not been assigned` | `eligibility` 的 `NUMBER_UNASSIGNED` 阻止进入 Review；`NumberStatus` 显示待确认并隐藏编号 | 未覆盖「已分配未稳定不可关联」「`DUPLICATE_ACTIVE` 冲突文案」「移除后历史」 | 设计级；未执行 |
| `Current binding cannot be inferred from asset ownership alone` | `Detail` 无关联时明确说明，不用 owner 或 creator 填充；`Lookup` 的 `UNASSOCIATED` 不给身份跳转 | 未覆盖转移后失效、来源冲突与读取失败的展示差异 | 设计级；未执行 |

两个场景只覆盖资格拒绝与「归属不互推」的最小断言；不因场景存在而宣称前端可验收，扩充场景属 Contracts 后续工作。

### 9.4 建议用例编号（仅设计级）

后端测试 seam 按领域角色登记（后端设计 §12 的行），未使用 `BE-AR-*` 编号；下表按该表的角色名对应，不复制类名。若 Contracts 后续分配 `BE-AR-*`，按同一行 1:1 映射，不另立编号。

| 编号 | 用例 | 对应后端 seam（后端设计 §12 角色行） |
| --- | --- | --- |
| `FE-AR-01` | 库存三组计数、空与错误分离、`held` 不可用 | 库存读取用例 |
| `FE-AR-02` | 草稿按 `bapId` 隔离、保存代数、刷新恢复 | 无（前端本地存储） |
| `FE-AR-03` | 图片 MIME/文件头/解码/2 MiB 校验与不覆盖 | 协议校验（内容类型部分） |
| `FE-AR-04` | Review 冻结与失效条件 | 同步用例（分支顺序） |
| `FE-AR-05` | 逐笔结论、部分成功、未知只查询 | 同步用例 |
| `FE-AR-06` | 详情四层与 creator/signer/owner 不互推 | 详情读取用例 |
| `FE-AR-07` | 编号 6 值与 5/6 边界、重组与待核实分离 | 编号状态策略 |
| `FE-AR-08` | 资格 7 原因、双向唯一、重复设置短路 | 资格策略、双向唯一策略 |
| `FE-AR-09` | 转移地址校验、新鲜输出、待核实守卫 | ownership 核实策略 |
| `FE-AR-10` | 移除只改关联与身份页恢复 | 关联写入 seam |
| `FE-AR-11` | 查找输入解析、六类结果、旧响应保护 | 查找解析 |
| `FE-AR-12` | 代理白名单、查询键、方法门禁 | 无（前端同源代理） |
| `FE-AR-13` | `epoch` 隔离与账户切换 | 无（前端会话） |
| `FE-AR-14` | Journal 冲突与恢复顺序 | 无（前端本地存储） |
| `FE-AR-15` | 存储失败不提交、不显示完成 | 无（前端本地存储） |
| `FE-AR-16` | 320px、键盘、状态不只靠颜色 | 无（前端 UI） |

### 9.5 验证方法与判据

```bash
cd frontend/ownword-web
npm run typecheck
npm run lint
npm run build
npm test
npm run verify:tailwind
npm run verify:data-rac
npm run verify:test-gate          # 要求 fail=0、skipped=0
OWNWORD_API_TEST_URL=<上游地址> npm test   # 真实 API 用例；未配置时相关用例 skip
```

| 项目 | 判据 | 本次状态 |
| --- | --- | --- |
| 类型与构建 | 四条命令退出码为 0 | 未执行（无 Artifact 代码，且本次仅产出文档） |
| 单测 | 新增 `tests/artifact-*.test.mts` 全绿；既有 21 个测试文件不回归 | 未执行 |
| 真实 API | 配置 `OWNWORD_API_TEST_URL` 后真实响应断言通过，且 `verify:test-gate` 为 0 skip | 不可执行（后端 Create 201/EF/BEEF 证据未取得） |
| 后端 SIGMA/parity | CREATE SIGMA 201、raw/EF/BEEF、Yours parity、BIND/REMOVE 201 | 由后端单测与 test-java 承接；不改变前端门禁，不计前端通过 |
| 浏览器 | 桌面与 320px、中英、浅深主题、键盘走查 | 未执行 |
| 设计系统 | 不新增依赖、不引入第二套 token，`verify:tailwind` 通过 | 未执行 |

**本次未执行任何验证命令**；上表判据是后续实施的门槛，不是当前证据。

测试 seam 约束：`lib/artifact/{journal,draft,image-store}` 必须经存储端口注入实现；Node `npm test` 使用内存实现覆盖冲突/隔离/恢复顺序，依赖真实 IndexedDB 的用例归浏览器/E2E，不冒充 `npm test` 覆盖。若引入 `fake-indexeddb`，须同步更新 `package.json` devDependencies 与 `verify:test-gate` 口径，不得默认环境已有 shim。

## 10. 影响面与回滚

### 10.1 影响面

| 类别 | 新增或改动 | 影响 |
| --- | --- | --- |
| 路由 | 新增 `app/artifacts/[[...screen]]/page.tsx`、`app/artifacts-app.tsx` | 新增 `/artifacts` 一组入口；`content` / `read` 路由不变；`/identity` 仅做 Current 摘要最小注入，主结构不变 |
| Provider | `app/providers.tsx` 增加 `ArtifactProvider` | 组合顺序变化；`IdentityProvider`、`ContentProvider` 行为不变 |
| 库 | 新增 `lib/artifact/*` 8 个文件；修改 `lib/domain/types.ts` 的 `Operation.kind`/`flowId` 联合、`lib/domain/journal.ts` 的冲突判定、`lib/wallet/contracts.ts`/adapter 的 Ordinal 能力声明 | `lib/content/*` 既有导出不变；钱包/Journal 类型扩展需要同步 28 方法测试与 Journal 测试 |
| 组件 | 新增 `app/artifacts/_components/*` 13 个组件；`app/identity/_components/MyIdentityScreen.tsx` 增加 Current 摘要区块 | 复用 S2；身份页其余区块与 `content/_components` 不变；身份页改动只读 `ArtifactReadPort`，不触发观测或写操作 |
| 本地存储 | 新增 `ownword-artifact-drafts`、`ownword-artifact-images`；`ownword-wallet-receipts` 增 Artifact `kind` 取值，沿用 `flowId` | 既有 store 与 key 不变；旧记录可继续读取（未知 `kind` 忽略） |
| 同源代理 | `app/api/[...path]/route.ts` 正则、查询键、方法门禁三处；新增 `artifacts/{id}/content` 放行 | 既有路径行为不变；必须新增测试锁住旧路径与新路径 |
| 文案 | `lib/domain/copy.ts` 增加 `artifact*` 段 | 中英同维护；既有键不改名 |
| 测试 | 新增 `tests/artifact-*.test.mts` | `verify:test-gate` 要求 0 skip；真实 API 用例受环境变量门禁 |
| 构建与 bundle | `/artifacts` 成为独立路由 chunk | 首屏 bundle 不增加（路由级代码分割）；不新增 npm 依赖 |
| 设计系统 | 无新增依赖、无第二套 token 或按钮 | 需通过 `verify:tailwind`、`verify:data-rac` |
| 文档联动 | `spec/README.md`、`domain/子域清单.md`、`domain/artifact/README.md` 与 `frontend/artifact/README.md` 均引用本文路径 | 本文不改这些文件；路由命名待确认见 `OQ-FE-AR-10` |

### 10.2 回滚

- 回滚范围：删除 `app/artifacts/**`、`app/artifacts-app.tsx`、`app/artifacts-state.tsx`、`lib/artifact/**`，撤销 `providers.tsx` 的 `ArtifactProvider`，撤销 `MyIdentityScreen.tsx` 的 Current 摘要区块，撤销代理三处规则，撤销 `copy.ts` 的 `artifact*` 键，撤回 `lib/domain/types.ts` 的 Artifact `kind`/能力位、`lib/domain/journal.ts` 的 Artifact 冲突分支、`lib/wallet/contracts.ts`/adapter 的 Ordinal 能力声明，删除 `tests/artifact-*.test.mts` 并恢复钱包 28 方法测试基线。
- 不动既有数据：`identity` / `content` / `read` 的本地库、服务端投影与钱包适配全部保留；`ownword-artifact-drafts`、`ownword-artifact-images` 随代码弃用即可，**不清空用户已在本地保存的草稿**，后续由明确的产品动作清理。
- Journal 中已写入的 `artifact-*` 记录在回滚后为未知 `kind`：恢复逻辑必须忽略未知 `kind` 并不报错，不删除记录（恢复材料不是投影）。
- 成对发布：前端按冻结契约实现，后端不可用时由契约门禁关闭功能。**不得只发布前端就宣称 Artifact 可用**；也不得为了让页面「看起来可用」而打开本地兜底、样例编号或模拟提交。

## 11. 待确认（OQ-FE-AR）

关闭前相关能力只按降级路径表达，不写成可用、已实现或已验证。映射列只引用编号，规则正文以对应文档为准。

| 编号 | 事项 | 拥有方 | 关闭证据 | 未关闭影响 | 映射 |
| --- | --- | --- | --- | --- | --- |
| `OQ-FE-AR-01` | 钱包能力：`listOutputs` 适配 `1sat` basket 的字段/分页/覆盖；高层 `inscribe`/`sendOrdinals` 与 SIGMA 身份签名在 OwnWord 运行组合中是否可用 | 前端（OwnWord Web）+ Wallet Adapter | `listOutputs` 最小调用样例与 fixtures；高层 Action 与 SIGMA 的固定版本核对 | `held` 组依赖 `listOutputs` 适配；`inscribe`/SIGMA 未就绪时创建/转移只能标「暂不可用」；不得从前端自行构造 ord 脚本绕过 | 领域 `OQ-AR-10`、`OQ-AR-03` |
| `OQ-FE-AR-02` | 后端 7 条 Artifact API 未实现：路由、信封、错误码与 `data.status` 均未冻结 | 后端 + Contracts + 前端 | 7 条路由落地、后端 OpenAPI 契约测试同步、真实响应样例与 golden | 全部 Artifact 读写不可调用；前端只能做类型与分支预置，契约门禁必须关闭 | 后端 `OQ-BE-AR-01`、`OQ-BE-AR-02`、`OQ-BE-AR-10`、`OQ-BE-AR-11`；领域 `OQ-AR-04` |
| `OQ-FE-AR-03` | 编号查询能力缺失（SUP-10）：编号解析、按编号查找、确认数与重组修正无生产接口 | metanet4j（Indexer）+ 前端 | 编号与 Inscription ID / Origin 对应、确认数、重组、未找到与服务错误样例 | 编号源关闭前 6 值均不可达（恒 `NUMBER_UNVERIFIED`）；查找恒走 202 待核实；编号 5/6 边界只能设计级 | 领域 `OQ-AR-01`；后端 `OQ-BE-AR-03` |
| `OQ-FE-AR-04` | OwnWord Binding 协议编码/版本/验证器与钱包双签能力 | 前端 + Wallet Adapter + Contracts | 协议冻结、BAP/owner 双签最小样例、正反/转移失效/双向唯一冲突样例 | Binding 入口按能力/契约门禁；不得本地写 `ACTIVE` 或宣称公开标准 | 领域 `OQ-AR-02`；后端 `OQ-BE-AR-04` |
| `OQ-FE-AR-05` | Journal 扩展：`artifact-*` 的 `kind` 取值、`flowId` 语义与 Wallet Action 是否返回可跨会话恢复的引用 | 前端 + Wallet Adapter | 固定版本 Action 实际返回材料、刷新与换账户后的恢复样例 | 恢复只能按已得材料降级；未知相位可能长期保持；跨会话恢复可能只剩 `operationId` | 领域 `OQ-AR-07`；Identity `OQ-ID-01` |
| `OQ-FE-AR-06` | 同源代理改造：新增路径正则、`bapId` 查询键与两个 POST 端点的方法门禁 | 前端 | 代理改造落地 + `tests/artifact-proxy.test.mts` 覆盖放行、拒绝与 405 | 未改前请求被 404 拦截，Artifact 全链路不可用 | 后端 `OQ-BE-AR-02`（端点形态）；Contracts（方法约定） |
| `OQ-FE-AR-07` | ord/Binding 载荷组装归属：由钱包 Action 承载还是前端组装；创建签名与 Binding 双签的职责边界 | 前端 + Wallet Adapter + Contracts | 选型裁决记录 + 协议载荷真实样例 | `lib/artifact/protocol.ts` 只能做校验/组装，不进入签名路径；创建/Binding 不得显示未经证实的签名结果 | 领域 `OQ-AR-12`、`OQ-AR-03`；[ADR-002](../../decisions/ADR-002-交易执行归属钱包-20261119-140000.md) |
| `OQ-FE-AR-08` | 受限内容读取与预览安全：端点契约、字节上限、格式/解码、缓存/超时与恶意内容阻断 | 前端 + 后端 | 内容端点契约、安全测试与浏览器验证 | 未关闭前按 §10.4.3 仅显示类型与占位，不内联 HTML/SVG/脚本 | 领域 `OQ-AR-06`；后端 `OQ-BE-AR-08` |
| `OQ-FE-AR-09` | 库存合并口径：`held` 由前端合并的字段形状、覆盖表达与去重键 | Contracts + 前端 + 后端 | `held` 合并口径与覆盖字段样例、本人创建/他人转入/已转出/索引缺口 fixtures | 三组计数的 `held` 组只能标覆盖不足；空与错误表达未被契约锁定 | 领域 `OQ-AR-05`；后端 `OQ-BE-AR-07` |
| `OQ-FE-AR-10` | 路由命名：`/artifacts`、`new/review`、`select`、`find`、`{inscriptionId}/transfer\|bind\|remove`、`operations/{operationId}` 是否作为最终命名（原型使用 `#/artifact-create`、`#/artifact-action` 等不同形态） | 设计方 + 前端 | 用户或评审确认路由清单；确认后同步 `frontend/artifact/README.md` 与 `spec/README.md` 的表述 | 若改名，`spec/README.md`、`子域清单.md` 与代理白名单需同步；改名期间旧链接返回 `notFound()` | 无直接领域/后端 OQ（文档与契约层） |
| `OQ-FE-AR-11` | 真实 API 测试环境：`OWNWORD_API_TEST_URL` 指向的后端与数据夹具未就绪，`verify:test-gate` 的 0 skip 无法满足 | 测试基础设施 + 后端 | 可用测试环境、夹具数据与无 skip 的 `npm test` 摘要 | 真实 API 用例只能 skip，不得写成通过；`verify:test-gate` 会失败 | 后端 `OQ-BE-AR-01`（无表则无数据）、Contracts |
| `OQ-FE-AR-12` | 数字 ID 路径段长度与超长处理：`by-number/{number}` 的位数上限、超长响应用哪个错误码 | Contracts + 后端 + 前端 | 契约冻结的长度约束与错误码；`INVALID_NUMBER` 与 400 的对应样例 | 前端暂按 78 位本地拦截；超长行为未与后端对齐，可能出现前端拒绝而后端可接受的差异 | 后端 `OQ-BE-AR-10`（错误码冻结）；领域 `OQ-AR-01` |
| `OQ-FE-AR-13` | v0.1.1 Transfer：普通转移身份签名、新鲜输出、关联重验与前端入口恢复 | Wallet Adapter + 前端 | v0.1.1 真实转移样例与验收 | v0.1.0 入口禁用；不得用本地兜底或重铭刻绕过 | 领域 `OQ-AR-03`；后端 `OQ-BE-AR-13` |

上表全部为设计期未决项；任何一项关闭后只更新本文对应小节，不改写核心认知、领域设计与后端契约。

## 12. 依据

### 12.1 产品与领域事实

- [核心认知 · Artifact](../../domain/artifact/核心认知-Artifact.md)：`F-AR-01`~`08`、`AR-A*` / `AR-B*` / `V-AR*` / `Q-AR*`、§8 关系、§9.4 状态、§10.4 界限、§11 验收、§12 待确认。
- [共享核心认知](../../domain/核心认知-共有.md) §4、§5.5、§6.3、§9、§10.1、§10.5。
- [Artifact 领域设计](../../domain/artifact/领域设计-Artifact-v0.1.0-20261205-145354.md)：§2 结构、§3.1–§3.5 用例与证据边界、§4.3 端口、§5.4 本地对象字段、§6 三层状态与迁移责任、§7 边界、`OQ-AR-01`~`12`。
- [Identity 核心认知](../../domain/identity/核心认知-Identity.md) §6.4、§6.6、§9.2：身份签名、归属判定与结果边界。
- [支撑域设计](../../domain/supporting/领域设计-支撑域-20261118-141904.md) §6–§8、§10：执行与提交状态、链状态归一化、Ordinal 查询与能力缺口。
- [Artifact 历史 PRD（原 v0.3.0 命名）](../../prd/v0.3.0/设计文档v0.3.0-20260918-215142.md)：§3 全局规则落点、§4 页面与交互、§5 模拟边界、§6 BDD、§8 生产能力依赖。
- [子域清单](../../domain/子域清单.md)：`SD-03` 定位与实现状态。
- [上下文映射](../../domain/上下文映射-20261117-175100.md)：本域与 Wallet / Transaction / Chain Query / Identity / Explorer 的协作方向。

### 12.2 契约与实现依据

- [后端 Artifact 读写与投影实现设计](../../domain/artifact/实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md)：读/写/观测流程、表与索引、幂等/错误映射、验收矩阵。**行为契约草案来源**。
- [后端 Artifact 代码结构设计](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md)：§8 六条路由、状态码、错误码、幂等与覆盖来源；§6 查询模型；§8.6 信封与边界。**端点/字段来源**（Contracts 已冻结，以冻结稿为准）。
- [Contracts 入口](../../contracts/README.md) 与 [artifact.feature](../../contracts/acceptance/artifact.feature)：信封与证据语义、3 个设计级场景。
- [ADR-002 交易执行归属钱包](../../decisions/ADR-002-交易执行归属钱包-20261119-140000.md)：执行、签名与私钥边界。
- [Frontend Identity 实现设计](../identity/实现设计-Identity-v0.1.0-20261202-165946.md)：文档结构与端口/会话/Journal 写法主参照。
- [Frontend Content 实现设计](../content/实现设计-Content-v0.1.0-20261203-1315.md)：路由白名单、门禁顺序、写锁、HTTP 消费与幂等写法参照。
- 现有前端代码（`frontend/ownword-web` @ `5892328`）：`app/providers.tsx`、`app/identity-state.tsx`、`app/content-state.tsx`、`app/api/[...path]/route.ts`、`lib/domain/{types,publish,journal,copy}.ts`、`lib/content/{api,drafts,workspace,publish}.ts`、`lib/wallet/*`、`tests/*`。
- 原型产品事实：`designs/own-word-prototype-pick`（`7e093a0`，`v0.4.0-r6` 载体）的 `artifact*.jsx`、`artifact-model.js`、`copy.js`；原型为确定性模拟，不证明钱包、索引或主网能力。
- 协议参考：[1Sat Ordinals 术语](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/readme/terms.md)、[OrdFS](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/ordfs.md)、[ord schema type](../../../../../reference/1sat-ordinals-master/1sat-ordinals-master/adding-metadata/ord-schema-type.md)、[BAP 协议](../../../../../reference/bap-master/bap-master/PROTOCOL.md)、[1sat-sdk Ordinal Actions](../../../../../reference/1sat-sdk/packages/actions/src/ordinals/index.ts)、[Sigma 签名](../../../../../reference/1sat-sdk/packages/actions/src/signing/sigma.ts)、[Yours Provider 文档](../../../../../reference/yours-wallet-main/yours-wallet-main/docs/provider-api.md)。参考版本不等于生产已接入版本。

### 12.3 基线与范围

- 四仓基线（取证时点 2026-12-05 15:56–16:00，均在 `dev`）：根仓库 `5dd7ce6`、原型 `7e093a0`、前端 `5892328`、后端 `280ecfe`。
- 前端当前无 Artifact 实现：无 `/artifacts` 路由、无 Artifact Provider、无 `lib/artifact`、代理白名单无 Artifact 路径、`app`/`lib` 内 `artifact` 检索 0 命中。
- 本文全部为**目标设计、未实现**；7 条 API 已冻结，编号查询（SUP-10）与普通转移身份签名（v0.1.1）仍未闭环；OwnWord Binding 编码已冻结，验证器与真实向量待完成。本文不复制核心认知与领域设计的定义表，只引用编号与章节。
