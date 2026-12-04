# Ownword 核心认知 · Content

> 拆分说明：本文件由原统一核心认知（已归档只读）按领域拆出，只保留 Content 子域章节（原 §6.1、§7.4、§7.5、§8、§9.3、§10.3、§11、§12）；章节编号沿用原文，后续在本文维护。跨领域通用部分见[共有核心认知](../核心认知-共有.md)。

## 6. 功能

### 6.1 MVP

#### Content

- 创建和导入 UTF-8 Markdown Draft。
- Write、Preview、Review 后用明确 Identity 执行 `Sign & Publish`。
- MVP 链上协议为 `B + MAP(type=post) + AIP`。
- 发布取消或失败时保留 Draft，可重新打开继续发布；成功广播并被网络接收后，业务状态可为 Published，确认状态单独展示。
- 已发布内容只允许 `Create Revision`。
- 同一篇文章只允许一条版本线：新修订必须基于当前唯一最新版；顺序场景下，后到设备基于旧版的发布被拒绝，草稿保留，用户刷新到最新版后重新应用，不自动合并。
- 正文与上一版完全相同时不产生新版本。

## 7. 实体与属性

### 7.4 `Content`

| 属性 | 约束 |
| --- | --- |
| `id: UUID` | 本地唯一标识 |
| `txid?: string` | 发布后唯一、不可变 |
| `authorBapId: string` | 必填、不可变 |
| `type: POST` | 内容沿用 BitcoinSchema Post；界面展示分类不改变协议类型 |
| `content: text / binary` | 内容载荷；Draft 可修改，发布后不可变；公开媒体读取按协议解析 |
| `mediaType: MIME string` | 必填，发布后不可变；文字编辑固定为 `text/markdown`，公开读取可识别支持的图片、视频和音频 |
| `encoding: string` | 发布后不可变；Markdown 使用 UTF-8，二进制媒体遵循实际协议编码，不强制转成文本 |
| `status` | 必填，遵循 Content 产品状态机 |
| `publishedAt?: datetime` | 发布后必填、不可变 |

### 7.5 `ContentRevision`

每个 Revision 是新 Content 版本，使用 `rootContentId`、`previousContentId` 和新 `txid` 串联，不修改旧 Content。`txid` 是唯一版本身份；`revisionNo` 是版本关系派生的展示与判定序号，不是协议字段，也不作为对外唯一标识。

Revision 沿用标准 BitcoinSchema Post。修订必须归属同一 BAP Identity，根与前版关系可核验且无环。同一篇文章只允许一条版本线，一个前版最多一个后继；新修订必须基于当前唯一最新版，历史覆盖不完整时按当前已知最新版判断。顺序场景下，后到设备基于旧版发出的修订被拒绝，草稿保留，用户刷新到最新版后重新应用，不自动合并。

历史并行版本（旧数据或极端并发产生）保留可读，但不再接受新修订，不做选主、合并或删除。历史覆盖不完整不阻止发布；写入侧发现前版已有后继时拒绝。修订是否放行以关系结论为准：关系 `invalid`、没有作者归属、没有唯一最新叶子（含历史并行 `conflict`）时阻止；历史覆盖不完整（关系 `incomplete`）本身不阻止，存在唯一最新叶子时按当前已知最新放行。单条读取 202 同时表示作者未归属或关系不完整，不单独等于不可修订；已归属内容仍展示作者。版本号（`revisionNo`）只在版本历史展示，正文页不显示版本号；有唯一最新版时正文页展示最新版，存在历史并行版本时展示最近同步的一版并提示存在多个版本。版本历史按 `revisionNo` 倒序、同号按服务端同步时间倒序，时间取服务端同步时间。

v0.2.0 曾通过 OwnWord 命名空间的 MAP 元数据（`ownword.revision`、`ownword.rootTxid`、`ownword.previousTxid`）声明根版本和直接前版，声明与正文一并受 AIP 签名覆盖。该扩展已标记 legacy。2026-12-03 产品决定：迁移关闭前，新修订继续接受这三个既有字段，作为对[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性)的显式、临时产品例外；例外仅覆盖这三个字段的既有字段名与语义，不新增、不扩展；公开协议迁移关闭后失效，迁移要求见第 12 节。

## 8. 关系

| 编号 | 主体 | 关系 | 客体 | 基数及唯一定位 |
| --- | --- | --- | --- | --- |
| REL-03 | BAP Identity | publishes | Content | 1 : N；作者以 BAP ID 标识 |
| REL-04 | Content | revises | Content | 1 : N；版本关系遵循 §7.5 |

## 9. 状态

### 9.3 Content

```text
产品：DRAFT → PUBLISHING → PUBLISHED
异常：PUBLISHING → CANCELLED | FAILED（本次发布尝试终止）
重开：CANCELLED | FAILED → DRAFT（草稿保留，用户重新打开或编辑）
链上：BROADCAST → SEEN → ACCEPTED → MINED → IMMUTABLE
```

`PUBLISHED` 表示业务发布成功，不要求已经 `MINED`。实际 Wallet/Indexer 状态必须映射到产品语义。

`CANCELLED`、`FAILED` 表示**本次发布尝试**终止，不等同于内容删除、作废或无主：草稿正文、作者与草稿标识保留；用户重新打开或编辑草稿时内容状态回到 `DRAFT`，可再次进入 `PUBLISHING`。因此 `status` 始终是内容状态，`CANCELLED`、`FAILED` 只是其中表达「本轮发布尝试结束」的取值；同一内容可以经历多次发布尝试，不为此新增发布尝试实体或产品字段（2026-12-04 产品裁决）。

`PUBLISHED` 不自动回退（2026-12-04 产品裁决）：reorg 或证据失效只降低确认展示，例如确认状态显示为「未知」，内容状态保持 `PUBLISHED`，不自动改回 `DRAFT` 或 `FAILED`。本期不提供人工撤稿；未来是否提供人工处置待确认。

## 10. 界限

### 10.3 Content

- 文字编辑与发布使用 `Post + Markdown + UTF-8 + BitcoinSchema`；公开主页可以读取第 6.2 节约定的独立媒体 Post，不据此扩展媒体发布编辑器。
- 禁止设计 Custom Post、Reply、Follow 或 Friend 协议。第 7.5 节的 `ownword.*` 签名 MAP 修订元数据是 v0.2.0 历史实现，不符合[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性)，已标记 legacy。迁移关闭前，新修订按已登记的临时例外继续使用 `ownword.revision`、`ownword.rootTxid`、`ownword.previousTxid` 这三个既有字段；不新增、不扩展；迁移关闭后失效，迁移要求见第 12 节。Post 类型、B 载荷和 AIP 协议保持标准语义，不能将 Reply 引用解释为修订。
- Draft 可修改；Published 不可覆盖；Revision 追加历史。

## 11. 可验证验收

| 编号 | ACC | 验收项 |
| --- | --- | --- |
| 7 | `ACC-07` | Wallet 拒绝发布时状态为 `CANCELLED`，Draft 内容保持不变；重新打开同一草稿时状态回到 `DRAFT`，可再次发布。 |
| 8 | `ACC-08` | 交易已成功广播但未挖矿时：`proof.networkAccepted = true` 时 Content 状态为 `PUBLISHED` 并显示「Confirmation pending」；`proof.networkAccepted` 为 `null` 时只显示「网络接收未知」，不显示 pending。两种情况都不声称 `MINED`，也不显示确认数。 |
| 9 | `ACC-09` | Published Content 的修改产生新 Revision 和新 Transaction，旧版本可继续访问。 |
| 10 | `ACC-10` | 基于已有后继的旧版发起的修订被拒绝；该前版与其后继保持可读，原草稿保留，用户可刷新到最新版后重新应用。 |
| 11 | `ACC-11` | 正文与上一版完全相同的修订不产生新版本；不新增内容版本，原版本保持可读。 |

> `ACC-*` 是验收场景编号，与本节第 7~11 项一一对应（`ACC-07` 对第 7 项，依此类推），场景见 [content.feature](../../contracts/acceptance/content.feature)；`REL-03`、`REL-04` 保持第 8 节关系编号。修订放行以关系结论为准：关系 `invalid`、没有作者归属、没有唯一最新叶子（含历史并行 `conflict`）时阻止；历史覆盖不完整（`incomplete`）本身不阻止，存在唯一最新叶子时按当前已知最新放行。单条读取 202 同时表示作者未归属或关系不完整，不单独等于不可修订；已归属内容仍展示作者，并按当前已知最新修订。

## 12. 待确认

> 编号与原文一致；引言见[共有核心认知 §12](../核心认知-共有.md#12-待确认)。

| 编号 | 待确认事项 |
| --- | --- |
| 6 | **公开媒体读取**：由 Content 与 Indexer 实施任务验证已有媒体 Post 的 MIME、编码、载荷获取和作者签名归属，并明确受支持格式与不可用状态；页面资源地址只是读取引用，不能替代原始内容及链上来源。 |

> **Revision 公开协议迁移**：`ownword.*` 私有 MAP 字段已标记 legacy。2026-12-03 产品决定：迁移关闭前，新修订继续按已登记的临时例外使用 `ownword.revision`、`ownword.rootTxid`、`ownword.previousTxid`；例外仅覆盖这三个既有字段，不新增、不扩展，迁移关闭后停止；例外仅在 Content 分册登记，[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性)的全局规则不变。目标协议（BitcoinSchema 登记或其他公开协议）、字段映射、第三方解析方式和测试向量由 Content 与 Contracts 负责人在迁移设计中给出。两个设备几乎同时发布不纳入保证，并发写入不保证单线，是已知边界。
