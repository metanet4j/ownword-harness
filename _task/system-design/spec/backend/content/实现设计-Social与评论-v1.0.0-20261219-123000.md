# 实现设计：Social 与评论后端

> 状态：**needs-review**。本文是 D4 后端实现设计；接口以 [Social Contracts v0.1.0](../../contracts/content/Contracts-Social-v0.1.0-20261219-123000.md) 为准。
> 基线：后端 `dev @ dac105d`。

## 1. 范围

- Like/Unlike/Repost 原交易解析、验签、幂等与投影。
- Reply 评论树投影、旧数据兼容与分页查询。
- 社交摘要与评论列表 API。
- 单元、契约、PostgreSQL 与 E2E。

## 2. 写侧解析

新增 `SocialActionProtocol`：

1. raw/EF/BEEF 解码并重算 TxID。
2. 必须恰好一个业务 OP_RETURN。
3. 解析 `MAP\0 SET app=ownword type=like|unlike|repost tx=<target>`。
4. 验证 AIP 覆盖 MAP 脚本并归属请求 BAP。
5. 目标 Content 必须存在。
6. Repost 插入并捕获 `(actor_bap_id,target_txid)` 唯一约束冲突；重复 409，不采用先查后写。
7. 写 `social_action`；同 TxID 重放幂等。

Reply 复用 `PostProtocol`：识别 `context tx tx`，写 Content 后写 `content_reply`。Reply 只校验目标 TxID 为 64 位十六进制，不要求目标已同步；目标存在且可归属为评论时派生深度，否则按根评论 `depth=1`。

`PostProtocol` 在 I4 一次性完成布局改造：按 B/MAP/AIP 字段判别普通 Post、Revision、Reply 与 Tags，不再用 16/22 字段数；允许内容输出 + Tags 输出，并允许 Reply 的 `context tx tx` 字段。同步回执新增 `kind=content-reply`。

## 3. 评论树

`content_reply` 字段：

```text
txid, content_txid, reply_tx_id, reply_root_tx_id,
reply_root_child_tx_id, author_bap_id, depth, created_at
```

派生规则：

- 目标为普通 Content：根评论，`depth=1`，`reply_root_tx_id=null`，`reply_root_child_tx_id=null`。
- 目标为根评论：`depth=2`，根为目标的 `replyRootTxid`，二级为当前 TxID。
- 目标为二级评论：`depth=3`，保留根与二级引用。
- 目标为三级评论：真实 `reply_tx_id` 指向三级评论，`reply_root_tx_id` 与 `reply_root_child_tx_id` 复制目标行的同名字段，展示时归入同一二级父节点下，`depth=3`，不产生第 4 层。
- 目标行缺失或不可归属为已同步评论：按根评论 `depth=1`，`reply_root_tx_id/reply_root_child_tx_id` 为空。
- 旧 Reply 无层级字段：按根评论迁移，`reply_tx_id=content_txid`、`depth=1`。

## 4. 查询

- `SocialSummaryReader`：统计最新 Like 态度、Repost 数、评论数；最新动作优先链上位置，缺失回退 `created_at,txid`。viewer 状态按 `viewerBapId` 查询参数计算，仅用于展示。
- `CommentReader`：不传 `parentTxid` 时按根评论分页；每个节点内联第一页直接子评论并提供 `childrenNextCursor`，传 `parentTxid` 时加载该节点直接子评论。游标复用 base64url JSON `{binding,scope,firstObservedAt,txid,parentTxid}`。
- `RepostListReader`：按 `actorBapId/type=REPOST` 分页，时间倒序，附目标内容摘要；目标缺失返回 `target=null`。
- `AuthorStreamReader`：服务端合并作者 Content 与 Repost，按有效时间倒序分页；返回 `kind=content|repost`。
- 计数与列表使用已同步投影；读取失败 503。
- 不调用 Mongo 历史实现；PostgreSQL `PostgresBsocialService` 的 Reply 方法当前返回 null，不能作为可用能力。
- 旧 Reply 兼容分支保留，但 PostgreSQL 无存量 Reply 行；S02-C 以 Mongo/夹具验证，不在本期增加 Mongo→PostgreSQL 迁移。

## 5. DDL

新增 `social-v1.0.0.sql`：

- `social_action`：TxID 主键，`target_txid/type` 索引。
- Repost 部分唯一索引：`(actor_bap_id,target_txid) WHERE type='repost'`，并由 `CHECK` 限制小写枚举。
- `content_reply`：TxID 主键，`(content_txid,created_at,txid)` 与 `(reply_root_tx_id)` 索引。
- DDL 手工执行，回滚按表删除。

## 6. 验证

- `SocialActionProtocolTest`：三类动作、错目标、缺 AIP、错 BAP、重复 Repost、TxID 重放。
- `ReplyProjectionTest`：根/二级/三级、三级回复展平、旧数据迁移。
- `SocialSummaryReaderTest`：最新态度、计数、viewer、失败态。
- `CommentReaderTest`：分页、排序、空态、游标。
- PostgreSQL：唯一索引、重放、回滚。
- OpenAPI：I4 新增 `/social-actions/sync`、`/contents/{txid}/social`、`/contents/{txid}/comments`、`/social-actions`、`/authors/{bapId}/stream` 五条路由与错误模型。
- E2E：Like/Unlike、Reply 树、Repost、公开卡片与详情。

## 7. 非目标

- 不实现 Repost 撤销。
- 不新增第 4 层评论。
- 不保存前端 Review/Journal/恢复材料。
- 不把 SocialAction 当内容作者归属的替代证据。
