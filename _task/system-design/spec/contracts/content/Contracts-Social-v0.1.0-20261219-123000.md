# Contracts / Social v0.1.0（Like、Reply、Repost 与评论）

> 状态：**frozen v1（2026-12-26 修订）**。本文定义 Social/Comment 的生产接口；Content 发布、媒体归档与 Tags 见 [Content v0.4.0](Contracts-Content-v0.4.0-20261226-121341.md)。
> 协议依据：[BitcoinSchema Social Schema](../../../../../reference/schema-master/schema-master/docs/social_schema.md)。

## 1. 写侧

### 1.1 社交动作同步

`POST /api/v1/social-actions/sync`

```json
{ "bapId": "...", "rawTx": "..." }
```

- 服务端重算 TxID；成功统一 200。
- 必须恰好一个业务 OP_RETURN：
  - Like：`MAP\0 SET app=ownword type=like tx=<targetTxid> | AIP ...`
  - Unlike：`MAP\0 SET app=ownword type=unlike tx=<targetTxid> | AIP ...`
  - Repost：`MAP\0 SET app=ownword type=repost tx=<targetTxid> | AIP ...`
- AIP 必须归属请求 BAP；目标必须存在且为已同步 Content，含 Reply、媒体与带 Tags 的 Content。
- 目标不存在属于写侧语义错误，返回 422 `CONTENT_NOT_FOUND`；404 只用于读侧。
- 同 TxID 同内容重放 200；换作者或换内容 409。
- 同一 BAP 对同一目标只允许一个 Repost；重复返回 409 `REPOST_CONFLICT`。
- Like/Unlike 均追加历史，最新有效动作决定当前态度。
- 最新动作优先按链上位置排序；缺少链上位置时回退 `created_at,txid`，确保乱序同步结果确定。

### 1.2 Reply

Reply 不使用新端点，仍走 `POST /api/v1/contents/sync`：

- 内容输出使用标准 `B(text/markdown,UTF-8) + MAP SET app=ownword type=post context tx tx=<targetTxid> + AIP`。
- `targetTxid` 只要求 64 位十六进制，不要求目标已同步；Reply 拥有自己的 TxID、作者与 Proof。目标存在且可归属为评论时派生深度，否则按根评论 `depth=1`。
- 评论树展示层数由服务端派生，不写入私有字段。
- 同步回执 `kind=content-reply`，区别于普通 `content-post` 与 `content-revision`。

## 2. 读侧

### 2.1 社交摘要

`GET /api/v1/contents/{txid}/social?viewerBapId=<bapId>`

```json
{
  "data": {
    "targetTxid": "...",
    "likeCount": 3,
    "repostCount": 1,
    "commentCount": 4,
    "viewer": {
      "likeState": "LIKED",
      "reposted": false
    }
  },
  "meta": { "scope": "mainnet", "source": "verified-transactions", "observedAt": "...", "coverage": { "status": "incomplete", "scope": "mainnet", "provider": "verified-transactions", "observedAt": "...", "historyComplete": false, "recentWindowComplete": false, "checkpoint": null } }
}
```

- 未连接或无法确定 viewer 时 `viewer=null`。
- `viewerBapId` 只用于展示当前态度，可伪造，不参与计数、授权或写入。
- 计数为已同步有效记录；读取失败 503，不返回 0 冒充空结果。
- 当前态度使用与写侧相同的链上位置优先排序；计数为全量已同步记录，`commentCount` 包含所有层级。

### 2.2 评论列表

`GET /api/v1/contents/{txid}/comments?limit=20&cursor=...&parentTxid=<comment-txid>`

```json
{
  "data": {
    "items": [
      {
        "txid": "...",
        "authorBapId": "...",
        "markdown": "...",
        "targetTxid": "...",
        "depth": 1,
        "canReply": true,
        "replyCount": 2,
        "createdAt": "...",
        "childrenNextCursor": null,
        "children": [
          {
            "txid": "...",
            "depth": 2,
            "canReply": true,
            "children": [{ "txid": "...", "depth": 3, "canReply": true, "children": [] }]
          }
        ]
      }
    ],
    "nextCursor": null,
    "commentCount": 4
  },
  "meta": { "scope": "mainnet", "source": "verified-transactions", "observedAt": "...", "coverage": { "status": "incomplete", "scope": "mainnet", "provider": "verified-transactions", "observedAt": "...", "historyComplete": false, "recentWindowComplete": false, "checkpoint": null } }
}
```

- 不传 `parentTxid` 时 `limit` 为根评论数 1..50，默认 20；每个节点内联第一页直接子评论，`childrenNextCursor` 非空时以该节点 TxID 调用 `parentTxid` 继续加载。游标非法 400 `INVALID_CURSOR`，limit 非法 400 `INVALID_LIMIT`。
- 游标为 base64url JSON：`{binding,scope,firstObservedAt,txid,parentTxid}`；与现有 `ContentCursor` 一致，前端按 TxID 去重。
- 根评论按服务端同步时间正序、同时间按 TxID；响应已按 `replyRootTxId/replyRootChildTxId` 组装最多 3 层。
- 三层 `canReply=true`；对第 3 层的回复在展示上作为同父第 3 层兄弟节点，`targetTxid` 保留被回复的三级评论。
- 对第 3 层的回复复制目标行的 `replyRootTxid/replyRootChildTxId`，`replyTxId` 保留三级目标；目标缺失或不可归属评论时按根评论。
- 目标无法归属为已同步评论时按根评论，`replyTxId=targetTxid`、`depth=1`；旧数据仅以 Mongo/夹具验证。
- 评论总数包含所有层级。

### 2.3 Repost 列表

`GET /api/v1/social-actions?actorBapId=<bapId>&type=REPOST&limit=20&cursor=...`

```json
{
  "data": {
    "items": [
      {
        "txid": "...",
        "actorBapId": "...",
        "targetTxid": "...",
        "target": { "txid": "...", "authorBapId": "...", "title": "...", "summary": "...", "mediaType": "text/markdown" },
        "createdAt": "..."
      }
    ],
    "nextCursor": null
  },
  "meta": { "scope": "mainnet", "source": "verified-transactions", "observedAt": "...", "coverage": { "status": "incomplete", "scope": "mainnet", "provider": "verified-transactions", "observedAt": "...", "historyComplete": false, "recentWindowComplete": false, "checkpoint": null } }
}
```

- 用于公开主页合并 Repost 卡片；按服务端同步时间倒序。
- `type` 仅接受 `REPOST`；省略返回 400 `INVALID_REQUEST`。
- 目标不可读时 `target=null`，保留 Repost 本身并显示原内容暂不可用。

### 2.4 作者公开流

`GET /api/v1/authors/{bapId}/stream?limit=20&cursor=...`

返回按有效时间倒序的合并项：

```json
{
  "data": {
    "items": [
      { "kind": "content", "effectiveAt": "...", "content": { "txid": "...", "title": "..." } },
      { "kind": "repost", "effectiveAt": "...", "txid": "...", "target": { "txid": "...", "authorBapId": "...", "title": "..." } }
    ],
    "nextCursor": null
  },
  "meta": { "scope": "mainnet", "source": "verified-transactions", "observedAt": "...", "coverage": { "status": "incomplete", "scope": "mainnet", "provider": "verified-transactions", "observedAt": "...", "historyComplete": false, "recentWindowComplete": false, "checkpoint": null } }
}
```

- Content 与 Repost 由服务端合并、排序、分页；前端不再自行合并两路分页。
- Repost 的 `effectiveAt` 为 Repost 同步时间；Content 使用内容同步时间。

## 3. 错误

| 状态 | 错误码 | 说明 |
| --- | --- | --- |
| 400 | `INVALID_REQUEST` | 键集/字段非法 |
| 400 | `INVALID_IDENTIFIER` | TxID/BAP ID 格式非法 |
| 400 | `INVALID_CURSOR` | 评论游标非法 |
| 400 | `INVALID_LIMIT` | 分页大小非法 |
| 400 | `INVALID_TRANSACTION` | rawTx 非十六进制或超限 |
| 422 | `CONTENT_NOT_FOUND` | 写侧目标 Content 不存在；读侧不存在仍为 404 |
| 409 | `OPERATION_CONFLICT` | 同 TxID 换作者或内容 |
| 409 | `REPOST_CONFLICT` | 同一 BAP 已 Repost 同一目标 |

`INVALID_PROTOCOL`、`SIGNATURE_INVALID`、`IDENTITY_UNATTRIBUTED`、`IDENTITY_MISMATCH`、`OPERATION_CONFLICT`、`STORAGE_UNAVAILABLE` 沿用 [Content v0.4.0 错误表](Contracts-Content-v0.4.0-20261226-121341.md)。错误信封统一为 `{error:{code,retryable,field},meta}`；读侧 404 沿用既有 Content 读侧信封。

## 4. 投影

- `social_action(txid, actor_bap_id, type, target_txid, created_at)`：追加历史，TxID 主键。
- 投影 `type` 固定存小写 `like|unlike|repost`；API 参数大小写不敏感并归一化。
- `content_reply(txid, content_txid, reply_tx_id, reply_root_tx_id, reply_root_child_tx_id, author_bap_id, depth, created_at)`：评论树投影，TxID 主键。
- Repost 唯一性由 `(actor_bap_id,target_txid)` 部分唯一索引保护。
- 唯一性口径仅覆盖 OwnWord 写侧已同步范围，不宣称链上协议全局唯一。
- 所有投影可从 rawTx 重建，不保存前端 Journal 或 Review 材料。

## 5. 待办

- 真实第三方 Social Schema 向量验证。
- 大规模评论分页与覆盖范围实测。
- Repost 在公开主页的撤销边界保持“不提供”。
