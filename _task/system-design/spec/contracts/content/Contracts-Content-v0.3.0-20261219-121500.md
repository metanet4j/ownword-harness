# Contracts / Content v0.3.0（媒体、Tags 与编码边界）

> 状态：**superseded by v0.4.0（2026-12-26）**。本文保留为历史契约；当前媒体归档上传以 [v0.4.0](Contracts-Content-v0.4.0-20261226-121341.md) 为准。
> 编码与签名责任按 [ADR-002 实测修订](../../decisions/ADR-002-交易执行归属钱包-20261119-140000.md)：OwnWord `ContentEncoder` 纯函数序列化协议字节，Wallet 负责交易构造、签名、广播与回执。

## 1. 编码与签名责任

| 责任 | 归属 |
| --- | --- |
| B/MAP/AIP/tags 协议字节序列化 | OwnWord `ContentEncoder` 纯函数 |
| 输入选择、找零、交易组装 | Yours Wallet `createAction` |
| AIP 身份哈希签名 | Yours Wallet `createSignature(hashToDirectlySign)` |
| 广播与回执 | Yours Wallet |
| rawTx 解析、验签、幂等、投影 | OwnWord 后端 |

钱包原生不支持 MAP/AIP/tags 编码；不得设计 `inscribe/map/tags` 等不存在的钱包方法。
上述能力仅在 simulated yours-core 0.0.121/MockServices 的 noSend 探测中验证；真实浏览器扩展另列门禁。

## 2. 写侧布局

`POST /api/v1/contents/sync` 请求仍恰好为 `{bapId, rawTx}`，成功统一 200。

交易必须包含：

1. **内容输出**：`OP_RETURN B(<bytes>,<mime>,<encoding>) | MAP\0 SET app=ownword type=post [legacy revision fields] | AIP ...`。
2. **Tags 输出（可选）**：独立 `OP_RETURN MAP\0 ADD tags <tag1> ... | AIP ...`。
3. 两个输出各自携带 AIP，签名地址必须解析到同一 BAP ID。
4. 除上述 1～2 个 OP_RETURN 外，不接受其他业务 OP_RETURN；钱包找零和资金输出由 Wallet 构造。

布局判别依据协议字段和输出用途，不使用字段数 16/22 判断 Revision。

Reply 仍在内容输出的 MAP 中使用标准 `context tx tx <targetTxid>`；目标 TxID 只要求 64 位十六进制，不要求已同步。同步回执 `kind` 枚举为 `content-post | content-revision | content-reply`。`PostProtocol` 的字段判别、Reply 与 Tags 双输出改造在 I4 一次完成。

### 2.1 Tags 规则

- 最多 5 个，每个 1～24 个 Unicode 字符。
- 去首尾空白、忽略大小写去重；保留原大小写。
- 空集合不产生 Tags 输出。
- 签名和存储使用不带 `#` 的原值；展示加 `#`。
- 读侧 Tags 按 `tag_key` 升序返回；修订未变化判定忽略顺序与大小写。链上载荷带前导 `#` 属于非法标签。
- Tags 不进入 Markdown 正文。
- Tags-only 修订允许产生新 Revision；仅正文与 Tags 均未变化时返回 `REVISION_UNCHANGED`。

### 2.2 媒体规则

- 媒体仍是标准 `Content.type=POST`，不新增 Media 表或写 API。
- 本期实现上限：**2 MiB**，沿用后端现有 `MAX_MEDIA_BYTES`；已在 simulated yours-core 完成 noSend 透传实测。节点 relay、反代 body 与 Indexer 上限仍是外部门禁，未验证前不得宣称生产可用。原型 20 MiB 不作为生产契约。
- MIME 白名单为 12 种：保留现有 `image/gif`、`audio/ogg` 兼容，新增原型需要的 `audio/mp3`、`audio/mp4`、`audio/m4a`；完整集合为 `image/jpeg`、`image/png`、`image/webp`、`image/gif`、`video/mp4`、`video/webm`、`audio/mpeg`、`audio/mp3`、`audio/mp4`、`audio/wav`、`audio/m4a`、`audio/ogg`。
- 二进制编码使用 `binary`；空载荷拒绝。
- `rawTx` 上限为 **12 MiB 十六进制字符**（约 6 MiB 原始交易字节）；2 MiB 媒体在实测中请求体约 4 MB。反代与 Indexer 必须允许该量级，未验证前保留门禁。

### 2.3 错误

| 状态 | 错误码 | 说明 |
| --- | --- | --- |
| 400 | `INVALID_REQUEST` | 键集/字段非法 |
| 400 | `INVALID_TAG` | 标签查询为空或格式非法 |
| 400 | `INVALID_TRANSACTION` | rawTx 非十六进制或超过 12 MiB |
| 409 | `OPERATION_CONFLICT` | 同 TxID 换作者或内容 |
| 422 | `INVALID_PROTOCOL` | 输出布局、MAP/AIP 结构不成立 |
| 422 | `SIGNATURE_INVALID` | 任一 AIP 验签失败 |
| 422 | `IDENTITY_UNATTRIBUTED` | 签名地址无唯一 BAP 归属 |
| 422 | `IDENTITY_MISMATCH` | 签名地址有归属但与请求 BAP 或另一输出签名者不一致 |
| 422 | `CONTENT_UNSUPPORTED` | MIME 不在白名单 |
| 422 | `CONTENT_TOO_LARGE` | 正文超过 102400 字节或媒体超过 2 MiB |
| 422 | `CONTENT_ENCODING_INVALID` | 编码或 Tags 字符不合法 |
| 422 | `CONTENT_EMPTY` | 正文/媒体/Tags 内容不成立 |
| 422 | `INVALID_REVISION` | legacy 修订引用非法 |
| 422 | `REVISION_CONFLICT` | 前版已有后继或同根多叶子 |
| 422 | `REVISION_UNCHANGED` | 正文与 Tags 均未变化 |
| 503 | `STORAGE_UNAVAILABLE` | 投影写入失败 |

## 3. 读侧

### 3.1 单条与列表

`GET /api/v1/contents/{txid}`、`GET /api/v1/contents`、版本列表返回新增：

```json
{
  "tags": ["writing", "ownership"]
}
```

- 无标签返回 `[]`。
- 列表项与单条字段顺序一致，Tags 位于 `summary` 之后。
- 旧记录无 Tags 时返回 `[]`，不阻塞读取。

### 3.2 标签查询

`GET /api/v1/contents?tag=<tag>&limit=20&cursor=...`

- `authorBapId` 与 `tag` 至少提供一个；两者同时提供时取交集。
- `tag` 去首尾空白、忽略大小写匹配；非法空值返回 400 `INVALID_TAG`。
- 返回公开文章与媒体混合分页；按服务端同步时间倒序。
- 读取失败返回 503，不返回伪造空列表。

### 3.3 媒体字节

`GET /api/v1/contents/{txid}/media` 保持不变：200/206、MIME、Range、415/416/422 语义不变。

随 Markdown 签名的公开 URL 模板固定为：图片 `https://{publicOrigin}/api/v1/contents/{txid}/media`；音视频 `https://{publicOrigin}/share/{txid}`。`publicOrigin` 为部署配置；不得使用私有阅读路由、`blob:`、私有 API 或哈希路由。

## 4. 投影与查询

- `bsocial_tx_record` 继续保存内容主体与 Proof。
- 新增可重建 `content_tag(txid, tag, tag_key, author_bap_id, created_at)` 投影，主键 `(txid, tag_key)`，索引 `(tag_key, created_at)` 与 `(author_bap_id, created_at)`；`tag_key=lower(tag)`。
- Tags 不写入本地媒体库元数据；后端不保存标题/备注/原始文件名。
- 同一 TxID 重放不重复写 Tag 行。

## 5. 待办

- 真实浏览器扩展对 2 MiB opaque script 的接受度。
- 上游 Tags 向量的第三方解析验证。
- 真实媒体格式/播放/Indexer 覆盖测试。
