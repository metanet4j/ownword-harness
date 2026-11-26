# Ownword 核心认知 · Artifact

> 拆分说明：本文件由[核心认知](../../核心认知.md)按领域拆出，只保留 Artifact 子域章节（原 §6.1、§7.6、§7.7、§8、§9.4、§10.4、§11、§12）；章节编号与原文一致，正文未改写。跨领域通用部分见[共有核心认知](../核心认知-共有.md)。

## 6. 功能

### 6.1 MVP

#### Identity Artifact

- 创建 1Sat Ordinal Artifact，或选择钱包已持有的 Artifact；创建后以当前身份为默认关联目标；编号分配且可核实后才开放设为 Current Artifact，创建与 Binding 的结果分别反馈。
- 创建时请求 BAP identity signing，写入 `ord` 所需 MAP 字段。
- 编号由 Indexer 回填，展示待确认、已分配和稳定状态；判定规则以第 9.4 节为准，不在本地预估或发号。
- 支持多 Artifact、切换 Current Artifact、Transfer 后重新校验 ownership 和 Binding。
- Artifact 详情分层展示 Inscription Number、Associated BAP ID，以及 Proof 标识。

## 7. 实体与属性

### 7.6 `BapNFT`

| 属性 | 约束 |
| --- | --- |
| `inscriptionId: string` | 唯一、必填、不可变，格式 `txid_vout` |
| `inscriptionNumber?: decimal string` | 确认并解析后存在；reorg 后可变；禁止使用浮点数；不包含显示前缀 `#` |
| `numberStatus` | 编号解析与稳定性派生状态；取值和判定遵循第 9.4 节，与 Artifact、Binding 及交易状态分别保存 |
| `numberConfirmations?: int` | 编号对应铭文交易在当前主链的确认数；未入块为 0，来源不可用时为未知，不能伪装成 0；Transfer 交易的确认数不替代此值 |
| `numberObservedAt?: datetime` | 最近一次成功核实编号、确认数及所在链的时间；派生只读，保留查询来源 |
| `ordinalNumber?: decimal string` | 解析后存在，使用字符串避免精度丢失 |
| `origin: string` | 当前 1Sat 链的领域定位键；burn 后可产生新 Origin |
| `currentOutpoint: string` | 必填，Transfer 后更新 |
| `currentSequence?: int` | 当前 1Sat 转移/重铭刻位置 |
| `contentType`, `contentUri` | Inscription 内容描述 |
| `owner` | 当前 Output 控制者；不得自动解释为 BAP ID |
| `status`, `createdAt` | 产品状态与创建时间 |

### 7.7 `IdentityNFTBinding`

使用 `bapId + ordinalOrigin` 关联 Identity 与 Artifact。状态为 `ACTIVE / HISTORICAL / INVALID`；同一 `bapId` 的 `ACTIVE` Binding 必须不超过一个。

同一 `ordinalOrigin` 同时最多关联一个有效当前 BAP ID，确保数字 ID 精确查找没有歧义。切换 Current 保留旧关联历史，只有有效 ACTIVE Binding 可用于当前 Identity 解析。Binding 的授权证据、公开记录和撤销验证由后续实现契约明确，不得仅以数据库写入、创建者或签名者推导有效绑定。

## 8. 关系

| 编号 | 主体 | 关系 | 客体 | 基数及唯一定位 |
| --- | --- | --- | --- | --- |
| REL-06 | BAP Identity | binds | BapNFT | 1 : N 历史关联，通过 IdentityNFTBinding 表达 |
| REL-07 | BAP Identity | current artifact | BapNFT | 1 : 0..1；同一 BAP ID 的有效 ACTIVE Binding 唯一 |
| REL-08 | BapNFT | current associated identity | BAP Identity | 1 : 0..1；同一 Origin 的有效当前 BAP ID 唯一 |

Identity 与 Artifact 的关联必须经过 Binding 表达，禁止仅靠 Artifact 元数据、owner 或 signer 推断。关系基数描述业务约束，不自动等同数据库外键或复合唯一索引。

## 9. 状态

### 9.4 Artifact 与 Binding

```text
Artifact 产品：DRAFT → CREATING → CREATED
编号：NUMBER_PENDING → NUMBER_ASSIGNED → NUMBER_STABLE
reorg：NUMBER_ASSIGNED | NUMBER_STABLE → REORGED → NUMBER_PENDING | NUMBER_ASSIGNED | NUMBER_STABLE
Binding 系统：UNBOUND | ACTIVE | HISTORICAL | INVALID
Binding 用户：Not Used | Current | Historical | Unavailable
```

编号稳定阈值默认是 **6 个确认**，属于产品策略，不是链上永久不可变保证。确认数针对生成该编号的铭文交易；该交易所在块算第 1 个确认。交易在当前主链时，确认数为 `当前主链高度 - 交易所在块高度 + 1`；节点或索引器未能核实主链归属时不能据此计算稳定状态。

| 编号状态 | 判定条件 | 用户表达 |
| --- | --- | --- |
| `NUMBER_PENDING` | 铭文未确认，或编号尚未成功解析；编号为空 | 编号待确认；已确认但解析未完成时显示“编号解析中” |
| `NUMBER_ASSIGNED` | 编号已解析，且当前主链确认数为 1–5 | 显示实际编号与确认进度，尚未稳定 |
| `NUMBER_STABLE` | 编号已解析、主链归属核实且至少 6 个确认 | 显示实际编号与“稳定” |
| `REORGED` | 检测到重组，编号或确认依据需重新核实 | 编号重新核实中；原值仅作历史信息 |

```plantuml
@startuml
[*] --> NUMBER_PENDING
NUMBER_PENDING --> NUMBER_ASSIGNED : 编号已解析，1–5 个确认
NUMBER_PENDING --> NUMBER_STABLE : 首次解析时已达到 6 个确认
NUMBER_ASSIGNED --> NUMBER_STABLE : 主链确认数达到 6
NUMBER_ASSIGNED --> REORGED : 检测到重组
NUMBER_STABLE --> REORGED : 检测到重组
REORGED --> NUMBER_PENDING : 未入主链或编号待解析
REORGED --> NUMBER_ASSIGNED : 重新解析后为 1–5 个确认
REORGED --> NUMBER_STABLE : 重新解析后达到 6 个确认
@enduml
```

新增或替换 Current 要求编号处于 `NUMBER_ASSIGNED` 或 `NUMBER_STABLE`，并独立满足 Origin、控制权及 Binding 校验。编号待确认、解析中、重组或无法核实时不能新增关联；1–5 个确认且编号已分配的资产仍可关联，必须标明尚未稳定。新建资产的编号尚未分配时保留为未关联，不自动继续签署 Binding。编号不确定本身不撤销既有 Binding，也不直接禁止符合控制权要求的转移。

`REORGED` 不表示 Artifact 被删除。页面仍可展示 Inscription ID、Origin 和 Transaction；重新核实后可以回到较低确认状态，编号也可能变化。查询失败保留带时间的上次结果并显示“待核实”，不得把未知数据当作空值、稳定结果或已删除。1–5 个确认时可以展示和查询已解析编号，但必须明确尚未稳定；数字 ID 查找仍须独立验证当前 Binding。编号稳定不证明 ownership、Binding 或身份签名有效。

## 10. 界限

### 10.4 Artifact

- 有效 1Sat Inscription 必须位于 1-satoshi Output。
- Transfer 前必须获取新鲜 `WalletOutput`；优先携带 BEEF，不能只复用历史 outpoint。
- Artifact 进入大于 1 satoshi 的 Output 后，原 Origin 失效；再次进入单聪 Output 会产生新 Origin，旧 Binding 不得静默沿用。
- Binding 有效性至少检查 Origin 可解析、当前 ownership 满足要求、Current Binding 不超过一个。
- Inscription body、可沿链更新的 MAP metadata、当前 ownership 必须分别展示和处理。
- Inscription Number 来自链上收录顺序，创建 Artifact 不承诺获得短号或指定号码；已有号码需取得对应资产控制权后再申请关联。

## 11. 可验证验收

| 编号 | 验收项 |
| --- | --- |
| 2 | `165` 与 `#165` 解析为同一 Artifact；存在有效 Binding 时返回同一关联 Identity。 |
| 4 | Artifact 未确认时编号为 `null`，UI 显示 Pending，不显示猜测编号。 |
| 5 | reorg 后重新解析 Inscription Number，不改变 Inscription ID 或伪造 Artifact 删除；原来稳定的编号必须允许重新核实和降级。 |
| 12 | Artifact owner、creator、signer 或 Binding 任一单独存在时，系统都不会推导另外三者。 |
| 13 | 编号已解析且处于主链时，5 个确认显示尚未稳定，第 6 个确认变为稳定；首次查询已超过阈值时可以直接稳定。 |
| 14 | 编号未解析、主链归属未知或查询失败时，不能仅凭高度或缓存显示当前已稳定；Transfer 交易确认数不改变原铭文编号的稳定性计数。 |
| 15 | 同一 Origin 的有效当前 Binding 不会同时指向两个 BAP ID；转移后旧关联须重新校验，不把数字 ID 转让解释为 BAP Identity 或历史言论转让。 |

## 12. 待确认

> 编号与原文一致；引言见[共有核心认知 §12](../核心认知-共有.md#12-待确认)。

| 编号 | 待确认事项 |
| --- | --- |
| 1 | **metanet4j 编号 API**：由 metanet4j 后续实现任务负责补齐编号解析、按编号精确查找、Origin 与当前输出追踪、确认数和重组修正。实现前明确编号算法和可重建事实来源、主链标识、更新时效及错误语义，以实际 API 输出和重组样例验证；接口路径尚未确定，不复用已属 Historical 的旧 API 作为既定生产契约。 |
| 4 | **Binding 的公开验证契约**：由 metanet4j 与钱包适配实现任务共同验证持有人授权、BAP 身份关联、双向唯一约束及转移后的失效，明确可重建记录和验证器；本期原型只演示结果，不把本地 Binding 记录宣称为链上事实。 |
