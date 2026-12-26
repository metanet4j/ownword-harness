# Ownword 核心认知 · Content

> 拆分说明：本文件由原统一核心认知（已归档只读）按领域拆出，只保留 Content 子域章节（原 §6.1、§7.4、§7.5、§8、§9.3、§10.3、§11、§12）；章节编号沿用原文，后续在本文维护。跨领域通用部分见[共有核心认知](../核心认知-共有.md)。

## 6. 功能

### 6.1 MVP

#### Content

- 创建和导入 UTF-8 Markdown Draft。
- Write、Preview、Review 后用明确 Identity 执行 `Sign & Publish`。
- Review 只展示当前草稿的当前值，确认后按当前值签名发布；不保存快照、不判断失效，也不提供恢复入口（[共有核心认知 §6.3](../核心认知-共有.md#63-统一高影响操作流)）。本域只保留 Draft 作为本地持久化例外，见 §10.3。
- MVP 链上协议为 `B + MAP(type=post) + AIP`。
- 发布取消或失败时保留 Draft，只结束本次发布尝试；重新打开或编辑草稿时状态回到 `DRAFT`，可再次发布。发布以钱包广播成功且 `POST /contents/sync` 返回 200 为成功；同步失败直接显示错误并保留草稿，用户重新发布会生成新交易，本轮不保证同 TxID 重试。发布验收要求钱包广播成功、OwnWord 验签/写入成功且本地可读，确认状态单独展示。
- 链上查询是支撑域，不阻塞发布与读取；内容读取不实时查链，Proof 与确认字段取自本地快照，缺失时显示 `-` 或省略，链上证据由支撑域异步补写。
- 已发布内容只允许 `Create Revision`。
- 同一篇文章只允许一条版本线：新修订必须基于当前唯一最新版；顺序场景下，后到设备基于旧版的发布被拒绝，草稿保留，用户刷新到最新版后重新应用，不自动合并。
- 正文与上一版完全相同时不产生新版本。
- 导入图片、视频和音频后先进入当前页面内存队列，经 Review、身份签名、广播、内容同步与服务端归档后发布；公开主页和文章可以引用已发布媒体。
- 为文章与媒体添加公开 Tags，用于搜索和筛选；标签通过额外的 `MAP ADD tags ... | AIP ...` 输出发布，不进入 Markdown 正文。
- Like/Unlike、Reply、Repost 采用 BitcoinSchema Social Schema：态度与转发绑定目标 TxID，Reply 是带 `context tx` 的新 Post。评论列表最多展示 3 层，三层均可回复；对第 3 层的回复展平为同一第 2 层下的兄弟节点并显示回复对象；目标无法归属为已同步评论时按根评论兼容读取。

## 7. 实体与属性

### 7.4 `Content`

| 属性 | 约束 |
| --- | --- |
| CT-A01 `id: UUID` | 本地唯一标识 |
| CT-A02 `txid?: string` | 发布后唯一、不可变 |
| CT-A03 `authorBapId: string` | 必填、不可变 |
| CT-A04 `type: POST` | 内容沿用 BitcoinSchema Post；界面展示分类不改变协议类型 |
| CT-A05 `content: text / binary` | 内容载荷；Draft 可修改，发布后不可变；公开媒体读取按协议解析 |
| CT-A06 `mediaType: MIME string` | 必填，发布后不可变；文字编辑固定为 `text/markdown`，公开读取可识别支持的图片、视频和音频 |
| CT-A07 `encoding: string` | 发布后不可变；Markdown 使用 UTF-8，二进制媒体遵循实际协议编码，不强制转成文本 |
| CT-A08 `status` | 必填，遵循 Content 产品状态机 |
| CT-A09 `publishedAt?: datetime` | 发布后必填、不可变 |
| CT-A10 `tags: string[]` | 默认空数组；最多 5 个，每个 1～24 个 Unicode 字符，去首尾空白、忽略大小写去重；公开值随 Post 签名，修订创建新版本且不覆盖旧版本标签 |
| CT-A11 `replyToTxid?: string` | 仅 Reply；指向被回复的交易，发布后不可变；标准 Post 使用 `context tx tx <txid>` 表达 |

### 7.5 `ContentRevision`

每个 Revision 是新 Content 版本，使用 `rootContentId`、`previousContentId` 和新 `txid` 串联，不修改旧 Content。`txid` 是唯一版本身份；同一 `txid` 的重复同步按[共有核心认知 §4 第 23 项](../核心认知-共有.md#4-全局不变量)幂等，不产生第二份版本记录。`revisionNo` 是版本关系派生的展示与判定序号，不是协议字段，也不作为对外唯一标识。

Revision 沿用标准 BitcoinSchema Post。修订必须归属同一 BAP Identity，根与前版关系可核验且无环。同一篇文章只允许一条版本线，一个前版最多一个后继；新修订必须基于当前唯一最新版，历史覆盖不完整时按当前已知最新版判断。顺序场景下，后到设备基于旧版发出的修订被拒绝，草稿保留，用户刷新到最新版后重新应用，不自动合并。

历史并行版本（旧数据或极端并发产生）保留可读，但不再接受新修订，不做选主、合并或删除。历史覆盖不完整不阻止发布；写入侧发现前版已有后继时拒绝。修订是否放行由写入侧按关系结论统一判定；前端不预检版本线，收到冲突错误后保留草稿并提示最新版。放行规则：关系 `invalid`、没有作者归属、没有唯一最新叶子（含历史并行 `conflict`）时阻止；历史覆盖不完整（关系 `incomplete`）本身不阻止，存在唯一最新叶子时按当前已知最新放行。单条读取 202 同时表示作者未归属或关系不完整，不单独等于不可修订；已归属内容仍展示作者。版本号（`revisionNo`）只在版本历史展示，正文页不显示版本号；有唯一最新版时正文页展示最新版，存在历史并行版本时展示最近同步的一版并提示存在多个版本。版本历史按 `revisionNo` 倒序、同号按服务端同步时间倒序，时间取服务端同步时间。页面只显示用户语言，只使用「第 N 版」「并行」「历史不完整」「历史版本」等可见标签，不显示 `valid`、`incomplete`、`conflict`、`unverified`、`invalid` 等内部关系枚举；内部枚举只用于判定与接口字段。

v0.2.0 曾通过 OwnWord 命名空间的 MAP 元数据（`ownword.revision`、`ownword.rootTxid`、`ownword.previousTxid`）声明根版本和直接前版，声明与正文一并受 AIP 签名覆盖。该扩展已标记 legacy。2026-12-03 产品决定：迁移关闭前，新修订继续接受这三个既有字段，作为对[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性)的显式、临时产品例外；例外仅覆盖这三个字段的既有字段名与语义，不新增、不扩展；公开协议迁移关闭后失效，迁移要求见第 12 节。

### 7.6 `SocialAction`

| 属性 | 约束 |
| --- | --- |
| SC-A01 `txid: string` | 链上交易 ID，唯一、不可变 |
| SC-A02 `actorBapId: string` | 操作身份，由 AIP 签名归属，必填、不可变 |
| SC-A03 `type: LIKE / UNLIKE / REPOST` | 必填、不可变 |
| SC-A04 `targetTxid: string` | 目标 Content 交易 ID，必填、不可变 |
| SC-A05 `createdAt: datetime` | 服务端观测时间，必填 |

SocialAction 是 BitcoinSchema 链上记录的可重建投影，不是本地操作日志。当前点赞态度由同一 `actorBapId/targetTxid` 的最新有效 `LIKE` 或 `UNLIKE` 推导；Repost 不提供撤销。

## 8. 关系

| 编号 | 主体 | 关系 | 客体 | 基数及唯一定位 |
| --- | --- | --- | --- | --- |
| REL-03 | BAP Identity | publishes | Content | 1 : N；作者以 BAP ID 标识 |
| REL-04 | Content | revises | Content | 1 : N；版本关系遵循 §7.5 |
| REL-05 | Content | references | Content（媒体） | 0 : N；仅引用已发布媒体，文章通过已签名 Markdown 中的公开 URL 表达；引用不转移媒体所有权，也不替代媒体自身签名 |
| REL-06 | BAP Identity | performs | SocialAction | 1 : N；按操作 BAP ID 与 TxID 定位 |
| REL-07 | Content | replies to | Content | 0 : N；Reply 仍是标准 Post，`replyToTxid` 指向目标；评论树最多展示 3 层 |

## 9. 状态

### 9.3 Content

```text
产品：DRAFT → PUBLISHING → PUBLISHED
异常：PUBLISHING → CANCELLED | FAILED（本次发布尝试终止）
重开：CANCELLED | FAILED → DRAFT（草稿保留，用户重新打开或编辑）
链上：BROADCAST → SEEN → ACCEPTED → MINED → IMMUTABLE
```

`PUBLISHED` 表示业务发布成功，以钱包广播成功且 OwnWord 内容同步返回 200 为准，不要求已经 `MINED`。OwnWord 同步失败返回错误并保留草稿；本轮前端不保存原交易操作记录，不提供同 TxID 重试，重新发布会生成新交易。OwnWord 验签/写入成功且本地可读是发布验收条件。Proof 与确认字段来自本地快照，缺失时显示 `-` 或省略；链上查询失败不改变业务状态。

`CANCELLED`、`FAILED` 表示**本次发布尝试**终止，不等同于内容删除、作废或无主：草稿正文、作者与草稿标识保留；用户重新打开或编辑草稿时内容状态回到 `DRAFT`，可再次进入 `PUBLISHING`。因此 `status` 始终是内容状态，`CANCELLED`、`FAILED` 只是其中表达「本轮发布尝试结束」的取值；同一内容可以经历多次发布尝试，不为此新增发布尝试实体或产品字段（2026-12-04 产品裁决）。

前端不维护发布状态机，也不持久化发布尝试；`PUBLISHING`、`CANCELLED`、`FAILED` 只在本次操作页面显示，刷新或重新打开后按草稿与后端内容记录呈现。

`PUBLISHED` 不自动回退（2026-12-04 产品裁决）：reorg 或证据失效只降低确认展示，例如确认字段显示 `-` 或省略，内容状态保持 `PUBLISHED`，不自动改回 `DRAFT` 或 `FAILED`。本期不提供人工撤稿；未来是否提供人工处置待确认。

媒体上传、预览、播放与取消队列是本地操作状态，不新增 Content 产品状态；待发布文件只在内存，服务端归档成功且本地资料保存后，媒体独立 Post 才进入 `PUBLISHED`。

### 9.4 SocialAction 与评论

SocialAction 没有独立产品状态：`LIKE`/`UNLIKE` 是不可变事件，当前态度按同一 BAP 对同一目标的最新有效动作推导；`REPOST` 表示持续放大，不提供撤销。评论是带 `replyToTxid` 的 Content，沿用 Content 状态机。

评论树固定最多 3 层：根评论为第 1 层，第 2 层与第 3 层均可回复。对第 3 层的回复保留真实 `replyToTxid`，在展示上作为同一第 2 层父节点下的第 3 层兄弟节点，不产生第 4 层，并显示被回复对象。评论总数包含全部层级。

## 10. 界限

### 10.3 Content

- 文字编辑与发布使用 `Post + Markdown + UTF-8 + BitcoinSchema`；1.0.0 支持独立媒体 Post 的创建与发布，以及标准 Tags 输出；不实现通用 Attachment。公开主页可以读取第 6.2 节约定的独立媒体 Post。
- 待发布媒体字节只在当前页面内存队列；发布成功后由服务端归档原始字节，浏览器按 BAP 隔离保存已发布媒体的本地标题、备注、原始文件名与预览。本地资料不是公开链上元数据。仅已发布媒体可以插入文章；图片使用 Markdown 图片语法，音视频使用普通链接。
- 媒体签名上链并同步后上传原始字节到服务端归档；归档失败只重试上传，不重新签名、不同步、不生成新 TxID。同一 TxID 的相同字节幂等，字节或 MIME 与已同步记录不一致时拒绝且不覆盖原归档。
- Tags 通过额外的 `MAP ADD tags ... | AIP ...` 输出签名；空集合不产生输出，标签不进入 Markdown 正文，不实现层级、别名、合并或管理台。
- SocialAction 使用标准 `MAP SET app=ownword type like|unlike|repost tx <txid> | AIP ...`；Reply 使用标准 Post 的 `context tx tx <txid>`。不新增私有社交协议。
- 同一 BAP 对同一目标只允许一个有效 Repost；重复 Repost 拒绝。Like/Unlike 保留历史，最新动作决定当前态度。评论树三层均可回复，回复草稿按 BAP 隔离持久化。
- 禁止设计 Custom Post、Reply、Follow 或 Friend 协议。第 7.5 节的 `ownword.*` 签名 MAP 修订元数据是 v0.2.0 历史实现，不符合[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性)，已标记 legacy。[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性) 已正式登记临时例外：迁移关闭前，新修订继续使用 `ownword.revision`、`ownword.rootTxid`、`ownword.previousTxid` 这三个既有字段；例外仅覆盖这三个字段的既有字段名、位置与语义，不新增、不扩展；迁移关闭后失效，迁移要求见第 12 节。Post 类型、B 载荷和 AIP 协议保持标准语义，不能将 Reply 引用解释为修订。
- Draft 可修改；Published 不可覆盖；Revision 追加历史。
- 本域前端只在浏览器本地持久化 Draft，按作者 BAP 隔离；Review、发布操作与恢复材料不落盘。钱包切换清空当前 Review 与未保存输入，草稿保留，重新连接后按 BAP 加载。

## 11. 可验证验收

| 编号 | ACC | 验收项 |
| --- | --- | --- |
| 7 | `ACC-07` | Wallet 拒绝发布时状态为 `CANCELLED`，Draft 内容保持不变；重新打开同一草稿时状态回到 `DRAFT`，可再次发布。 |
| 8 | `ACC-08` | 钱包广播成功且 `POST /contents/sync` 返回 200、`GET /contents/{txid}` 本地可读时发布验收通过。同步失败直接返回错误并保留草稿，不保存原交易操作状态、不提供同 TxID 重试。Proof 与确认字段来自本地快照，缺失显示 `-` 或省略；不依赖 indexer/pending，不声称 `MINED`，不显示确认数。 |
| 9 | `ACC-09` | Published Content 的修改产生新 Revision 和新 Transaction，旧版本可继续访问。第三方公开协议互通验证在 Revision 公开协议迁移关闭后单独验收，不作为本轮发布阻塞。 |
| 10 | `ACC-10` | 基于已有后继的旧版发起的修订被拒绝；该前版与其后继保持可读，原草稿保留，用户可刷新到最新版后重新应用。 |
| 11 | `ACC-11` | 正文与上一版完全相同的修订不产生新版本；不新增内容版本，原版本保持可读。 |
| 12 | `ACC-12` | 所有链上交易按 TxID 全局幂等：内容写侧由 `idempotency_record`（`CONTENT_SYNC`）承载，同一 TxID 的重复同步、并发同步只产生一份内容记录；同 TxID 同 `bapId` 重放 200，换 `bapId` 返回 409 `OPERATION_CONFLICT`，不把 503 当作正常结果。 |
| 13 | `ACC-13` | 媒体作为独立 Content Post 发布并可在文章中引用；服务端归档原始字节，同 TxID 相同字节幂等，归档失败只重试上传；本地库资料按 BAP 隔离，不显示为未经协议验证的公开元数据。 |
| 14 | `ACC-14` | Tags 随文章或媒体签名发布，公开页可展示并按标签查询；旧 Revision 标签不被新版本覆盖。 |
| 15 | `ACC-15` | 未发布媒体不能插入文章；已发布媒体的删除/引用保护正确，资源不可用不影响文章正文与签名结论。 |
| 16 | `ACC-16` | Like/Unlike 与 Repost 均经当前值 Review 和 Wallet 授权；计数、当前态度与重复提交行为正确，Repost 不可撤销。 |
| 17 | `ACC-17` | Reply 作为标准 Post 发布并进入最多 3 层评论树；三层均可回复，对第 3 层的回复展平为兄弟节点并显示回复对象，旧数据按根评论兼容。 |
| 18 | `ACC-18` | 社交动作取消、失败或切换 Identity 时不显示虚假成功、unknown 或恢复入口；已提交动作保留原身份。 |

> `ACC-*` 是验收场景编号，与本节第 7～18 项一一对应（`ACC-07` 对第 7 项，依此类推），场景见 [content.feature](../../contracts/acceptance/content.feature)与 v1.0.0 Content PRD；`REL-03`～`REL-07` 保持第 8 节关系编号。修订放行以关系结论为准：关系 `invalid`、没有作者归属、没有唯一最新叶子（含历史并行 `conflict`）时阻止；历史覆盖不完整（`incomplete`）本身不阻止，存在唯一最新叶子时按当前已知最新放行。单条读取 202 同时表示作者未归属或关系不完整，不单独等于不可修订；已归属内容仍展示作者，并按当前已知最新修订。`ACC-09` 的第三方互通验证依赖 Revision 公开协议迁移，迁移关闭后单独验收，不作为本轮发布阻塞；其余编号按当前设计验收。页面展示不暴露内部关系枚举，只用「第 N 版」「并行」「历史不完整」「历史版本」等用户语言。

## 12. 待确认

> 编号与原文一致；引言见[共有核心认知 §12](../核心认知-共有.md#12-待确认)。

| 编号 | 待确认事项 |
| --- | --- |
| 6 | **公开媒体读取**：由 Content 与 Indexer 实施任务验证已有媒体 Post 的 MIME、编码、载荷获取和作者签名归属，并明确受支持格式与不可用状态；页面资源地址只是读取引用，不能替代原始内容及链上来源。 |
| 7 | **Tags 协议与钱包编码**：标准 `MAP ADD tags ... | AIP ...` 的额外输出、AIP 覆盖、重复/空标签规则与第三方解析需用真实交易向量验证；Yours Wallet 自定义编码能力由 D3 实测关闭。 |

> **Revision 公开协议迁移**：`ownword.*` 私有 MAP 字段已标记 legacy。[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性) 已正式登记 Content 三字段临时例外：迁移关闭前，新修订继续使用 `ownword.revision`、`ownword.rootTxid`、`ownword.previousTxid` 三个既有字段；例外仅覆盖这三个字段的既有字段名、位置与语义，不新增、不扩展，迁移关闭后停止并失效；例外只在 Content 分册登记，§5.5 全局规则不变。目标协议（BitcoinSchema 登记或其他公开协议）、字段映射、第三方解析方式和测试向量由 Content 与 Contracts 负责人在迁移设计中给出。第三方公开协议互通验证不作为本轮阻塞，迁移关闭后单独验收；本轮未验证第三方互通。两个设备几乎同时发布不纳入保证，并发写入不保证单线，是已知边界。
