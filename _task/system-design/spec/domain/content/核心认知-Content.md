# Ownword 核心认知 · Content

> 拆分说明：本文件由原统一核心认知（已归档只读）按领域拆出，只保留 Content 子域章节（原 §6.1、§7.4、§7.5、§8、§9.3、§10.3、§11、§12）；章节编号沿用原文，后续在本文维护。跨领域通用部分见[共有核心认知](../核心认知-共有.md)。

## 6. 功能

### 6.1 MVP

#### Content

- 创建和导入 UTF-8 Markdown Draft。
- Write、Preview、Review 后用明确 Identity 执行 `Sign & Publish`。
- MVP 链上协议为 `B + MAP(type=post) + AIP`。
- 发布取消时保留 Draft；成功广播并被网络接收后，业务状态可为 Published，确认状态单独展示。
- 已发布内容只允许 `Create Revision`。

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

每个 Revision 是新 Content 版本，使用 `rootContentId`、`previousContentId`、`revisionNo` 和新 `txid` 串联，不修改旧 Content。

Revision 沿用标准 BitcoinSchema Post。v0.2.0 曾通过 OwnWord 命名空间的 MAP 元数据（`ownword.revision`、`ownword.rootTxid`、`ownword.previousTxid`）声明根版本和直接前版，声明与正文一并受 AIP 签名覆盖。该扩展不符合[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性)，已标记 legacy，不再扩展，也不得作为新实现或新发布的依据；公开协议迁移见第 12 节。

修订必须归属同一 BAP Identity，根与前版关系可核验且无环。多个设备可能产生分支；关系缺失、归属未验证或查询覆盖不足时不能声称唯一最新，发生分支时保留各版本并停止继续追加，不用本地排序覆盖历史。迁移前不得用私有字段新增修订关系，新 Revision 的公开关联方式待第 12 节关闭。

## 8. 关系

| 编号 | 主体 | 关系 | 客体 | 基数及唯一定位 |
| --- | --- | --- | --- | --- |
| REL-03 | BAP Identity | publishes | Content | 1 : N；作者以 BAP ID 标识 |
| REL-04 | Content | revises | Content | 1 : N；版本关系遵循 §7.5 |

## 9. 状态

### 9.3 Content

```text
产品：DRAFT → PUBLISHING → PUBLISHED
异常：PUBLISHING → CANCELLED | FAILED
链上：BROADCAST → SEEN → ACCEPTED → MINED → IMMUTABLE
```

`PUBLISHED` 表示业务发布成功，不要求已经 `MINED`。实际 Wallet/Indexer 状态必须映射到产品语义。

## 10. 界限

### 10.3 Content

- 文字编辑与发布使用 `Post + Markdown + UTF-8 + BitcoinSchema`；公开主页可以读取第 6.2 节约定的独立媒体 Post，不据此扩展媒体发布编辑器。
- 禁止设计 Custom Post、Reply、Follow 或 Friend 协议。第 7.5 节的 `ownword.*` 签名 MAP 修订元数据是 v0.2.0 历史实现，不符合[共有核心认知 §5.5](../核心认知-共有.md#55-链上协议与互通性)，已标记 legacy；不得扩展，不得作为新实现依据，迁移要求见第 12 节。Post 类型、B 载荷和 AIP 协议保持标准语义，不能将 Reply 引用解释为修订。
- Draft 可修改；Published 不可覆盖；Revision 追加历史。

## 11. 可验证验收

| 编号 | 验收项 |
| --- | --- |
| 7 | Wallet 拒绝发布时状态为 Cancelled，Draft 内容保持不变。 |
| 8 | 交易已成功广播并被网络接收但未挖矿时，Content 可显示 Published，同时显示 Confirmation pending。 |
| 9 | Published Content 的修改产生新 Revision 和新 Transaction，旧版本可继续访问。 |

## 12. 待确认

> 编号与原文一致；引言见[共有核心认知 §12](../核心认知-共有.md#12-待确认)。

| 编号 | 待确认事项 |
| --- | --- |
| 6 | **公开媒体读取**：由 Content 与 Indexer 实施任务验证已有媒体 Post 的 MIME、编码、载荷获取和作者签名归属，并明确受支持格式与不可用状态；页面资源地址只是读取引用，不能替代原始内容及链上来源。 |

> **Revision 公开协议迁移**：`ownword.*` 私有 MAP 字段已标记 legacy。目标协议（BitcoinSchema 登记或其他公开协议）、字段映射、第三方解析方式和测试向量由 Content 与 Contracts 负责人在迁移设计中给出；关闭前不得新增或扩展私有字段，新 Revision 发布不依赖这些字段。
