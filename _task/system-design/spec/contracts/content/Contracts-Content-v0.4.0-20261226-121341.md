# Contracts / Content v0.4.0（媒体归档上传、Tags 与编码边界）

> 状态：**frozen v4（2026-12-26，胡先生确认）**。本文在 [v0.3.0](Contracts-Content-v0.3.0-20261219-121500.md) 基础上增加媒体上链后的服务端归档上传；Tags、Revision 与社交规则不变。
> 编码与签名责任按 [ADR-002 实测修订](../../decisions/ADR-002-交易执行归属钱包-20261119-140000.md)：OwnWord `ContentEncoder` 纯函数序列化协议字节，Wallet 负责交易构造、签名、广播与回执。

## 1. 编码与签名责任

| 责任 | 归属 |
| --- | --- |
| B/MAP/AIP/tags 协议字节序列化 | OwnWord `ContentEncoder` 纯函数 |
| 输入选择、找零、交易组装 | Yours Wallet `createAction` |
| AIP 身份哈希签名 | Yours Wallet `createSignature(hashToDirectlySign)` |
| 广播与回执 | Yours Wallet |
| rawTx 解析、验签、幂等、投影 | OwnWord 后端 |
| 媒体归档字节上传与读取 | OwnWord 后端 |

钱包原生不支持 MAP/AIP/tags 编码；不得设计 `inscribe/map/tags` 等不存在的钱包方法。真实浏览器扩展的 2 MiB opaque script 接受度仍是外部门槛。

## 2. 写侧

### 2.1 内容同步

`POST /api/v1/contents/sync` 请求仍恰好为 `{bapId, rawTx}`，成功统一 200。

交易必须包含：

1. **内容输出**：`OP_RETURN B(<bytes>,<mime>,<encoding>) | MAP\0 SET app=ownword type=post [legacy revision fields] | AIP ...`。
2. **Tags 输出（可选）**：独立 `OP_RETURN MAP\0 ADD tags <tag1> ... | AIP ...`。
3. 两个输出各自携带 AIP，签名地址必须解析到同一 BAP ID。
4. 除上述 1～2 个 OP_RETURN 外，不接受其他业务 OP_RETURN；钱包找零和资金输出由 Wallet 构造。

布局判别依据协议字段和输出用途，不使用字段数 16/22 判断 Revision。Reply 仍在内容输出的 MAP 中使用标准 `context tx tx <targetTxid>`；目标 TxID 只要求 64 位十六进制，不要求已同步。同步回执 `kind` 为 `content-post | content-revision | content-reply`。

### 2.2 Tags 规则

- 最多 5 个，每个 1–24 个 Unicode 字符。
- 去首尾空白，忽略大小写去重，保留原大小写。
- 空集合不产生 Tags 输出；标签不进入 Markdown 正文。
- 读侧按 `tag_key` 升序返回；修订未变化判定忽略顺序与大小写。
- Tags-only 修订允许产生新 Revision；仅正文与 Tags 均未变化时返回 `REVISION_UNCHANGED`。

### 2.3 媒体规则

- 媒体是标准 `Content.type=POST`，不新增 Media 业务表；新增的是可重建归档投影 `content_media_archive`。
- 上限 **2 MiB**；MIME 白名单 12 种：`image/jpeg`、`image/png`、`image/webp`、`image/gif`、`video/mp4`、`video/webm`、`audio/mpeg`、`audio/mp3`、`audio/mp4`、`audio/wav`、`audio/m4a`、`audio/ogg`。
- 二进制编码使用 `binary`；空载荷拒绝。
- `rawTx` 上限 **12 MiB 十六进制字符**；relay、反代 body 与 Indexer 上限仍是外部门槛。

### 2.4 媒体归档上传

`PUT /api/v1/contents/{txid}/media`

请求头：

- `Content-Type`：上述白名单中的实际 MIME。
- `X-OwnWord-BAP-Id`：当前操作 BAP ID。

请求体为原始媒体字节，最大 2 MiB；不使用 JSON、Base64、multipart 或私有包装。

处理规则：

1. `txid` 必须为 64 位十六进制；内容不存在返回 404 `CONTENT_NOT_FOUND`，非媒体返回 415 `CONTENT_NOT_MEDIA`。
2. `X-OwnWord-BAP-Id` 必须与已同步媒体的作者归属一致；不一致返回 409 `IDENTITY_MISMATCH`。
3. MIME 不在白名单返回 415 `CONTENT_UNSUPPORTED`；空载荷返回 422 `CONTENT_EMPTY`；超过 2 MiB 返回 413 `CONTENT_TOO_LARGE`。
4. 服务端计算字节摘要；与已同步媒体记录的 `contentDigest` 不一致返回 422 `CONTENT_DIGEST_MISMATCH`，不得覆盖链上结论。
5. 首次上传写入归档并返回 200；同一 TxID、同一作者、同一 MIME、同一摘要的重复上传幂等返回 200。
6. 通过链上摘要与 MIME 校验后，若同一 TxID 的归档行自身元数据与请求不一致，返回 409 `MEDIA_ARCHIVE_CONFLICT`；字节与链上摘要不符仍按第 4 条返回 422。
7. 存储失败返回 503 `STORAGE_UNAVAILABLE`；前端只重试上传，不重新签名、不生成新 TxID。

成功响应：

```json
{
  "data": {
    "txid": "...",
    "bapId": "...",
    "mime": "image/png",
    "size": 12345,
    "digest": "...",
    "archiveStatus": "stored"
  }
}
```

### 2.5 错误

| 状态 | 错误码 | 说明 |
| --- | --- | --- |
| 400 | `INVALID_IDENTIFIER` | TxID 或 BAP ID 非法 |
| 404 | `CONTENT_NOT_FOUND` | 内容不存在 |
| 409 | `IDENTITY_MISMATCH` | 上传作者与已同步媒体作者不一致 |
| 409 | `MEDIA_ARCHIVE_CONFLICT` | 同一 TxID 的归档内容冲突 |
| 413 | `CONTENT_TOO_LARGE` | 媒体超过 2 MiB |
| 415 | `CONTENT_NOT_MEDIA` | 目标不是媒体 |
| 415 | `CONTENT_UNSUPPORTED` | MIME 不在白名单 |
| 422 | `CONTENT_EMPTY` | 请求体为空 |
| 422 | `CONTENT_DIGEST_MISMATCH` | 上传字节与链上同步摘要不一致 |
| 503 | `STORAGE_UNAVAILABLE` | 归档存储失败 |

## 3. 读侧

### 3.1 单条与列表

`GET /api/v1/contents/{txid}`、`GET /api/v1/contents`、版本列表返回 `tags`；无标签返回 `[]`。字段顺序保持现有契约，Tags 位于 `summary` 之后。

### 3.2 标签查询

`GET /api/v1/contents?tag=<tag>&limit=20&cursor=...`

- `authorBapId` 与 `tag` 至少提供一个；同时提供取交集。
- 标签去首尾空白、忽略大小写匹配；非法空值返回 400 `INVALID_TAG`。
- 返回公开文章与媒体混合分页，按服务端同步时间倒序。
- 读取失败返回 503，不返回伪造空列表。

### 3.3 媒体字节

`GET /api/v1/contents/{txid}/media` 保持 200/206、MIME、Range、415/416/422 语义：

1. 归档存在时优先返回归档字节。
2. 归档缺失或不可读时回退已同步链上投影字节。
3. 两者均不可用返回 422 `CONTENT_UNAVAILABLE`。
4. 缓存仍为 `public, max-age=31536000, immutable`；归档与链上字节摘要一致才可复用缓存。

公开 URL 模板不变：图片 `https://{publicOrigin}/api/v1/contents/{txid}/media`；音视频 `https://{publicOrigin}/share/{txid}`。

## 4. 归档投影

新增可重建 `content_media_archive`：

```sql
create table content_media_archive (
  txid text not null,
  author_bap_id text not null,
  mime text not null,
  byte_length bigint not null,
  content_digest text not null,
  storage_path text not null,
  created_at bigint not null,
  primary key (txid)
);
create index idx_content_media_archive_author
  on content_media_archive (author_bap_id, created_at);
```

- 只保存已同步、已归属媒体的归档结果。
- `storage_path` 由现有 `FileClient` 生成；本地标题、备注、原始文件名仍只存浏览器，不进入公开投影。
- 同一 TxID 重放不重复写；归档可从已同步媒体重建。

## 5. 待办与外部门槛

- 真实浏览器扩展对 2 MiB opaque script 的接受度。
- 上游 Tags 向量的第三方解析验证。
- 真实媒体格式、播放、Indexer 与生产存储配置。
- 归档存储的备份、清理与迁移由平台存储负责人评审。
