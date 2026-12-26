# 实现设计：Content v1.0.0 媒体与 Tags

> 状态：**needs-review（r17 对齐修订）**。本文是 Content 后端实现设计；接口以 [Contracts v0.4.0](../../contracts/content/Contracts-Content-v0.4.0-20261226-121341.md) 为准。
> 基线：后端 `feature/v1.0.0 @ 687a876`。

## 1. 范围

- 解析内容输出与可选 Tags 输出。
- 媒体 2 MiB/12 MIME 白名单。
- 媒体上链后的服务端归档上传、幂等重试与归档优先读取。
- Tags 投影、查询与 Tags-only Revision。
- 读侧 DTO/OpenAPI/同源代理字段。
- 单元、契约、PostgreSQL 与 E2E。

## 2. 协议解析

`PostProtocol.decode` 改为显式布局解析：

1. 识别所有 OP_RETURN 业务输出，数量必须为 1 或 2。
2. 首输出按 B + MAP SET + AIP 解析；Revision 仅由 `ownword.revision/rootTxid/previousTxid` 字段判别，不按字段数。
3. 第二输出若存在，必须为 `MAP ADD tags ... | AIP`；否则 `INVALID_PROTOCOL`。
4. 两个 AIP 均验证；Tags AIP 覆盖去掉自身 AIP 字段后的 Tags MAP 脚本，签名地址必须与内容输出归属同一 BAP ID。
5. Tags 规范化：trim、Unicode 长度、忽略大小写去重、最多 5 个；非法返回 `CONTENT_ENCODING_INVALID` 或 `INVALID_PROTOCOL`。
6. 媒体 MIME/大小/编码按 Contracts；空媒体拒绝。
7. 返回 `ContentPost` 新增 `tags` 与 Tags AIP 证据。

不再要求“全交易恰好一个 OP_RETURN”；接受 1 个内容输出或 1 内容 + 1 Tags 输出。

## 3. 媒体

- `MAX_MEDIA_BYTES=2 MiB` 作为本期实现上限；simulated noSend 已实测，relay/反代/Indexer 上限仍为外部门禁。
- MIME 白名单扩展为 Contracts 的 12 种，保留 `image/gif`、`audio/ogg` 存量兼容。
- `ContentSyncController` 的 12 MiB rawTx 上限保持不变，并提取共享常量，避免与 TransactionSyncApi 漂移。
- 媒体读取端点、Range、缓存与错误语义不变。
- 新增 `PUT /api/v1/contents/{txid}/media`：校验作者、MIME、大小与摘要，写入 `content_media_archive` 与 `FileClient` 存储。
- 读取优先归档，归档缺失或不可读时回退链上投影；同 TxID 同字节幂等，冲突返回 409。

## 4. Tags 投影

新增 `content_tag`：

```sql
create table content_tag (
  txid text not null,
  tag text not null,
  tag_key text not null,
  author_bap_id text not null,
  created_at bigint not null,
  primary key (txid, tag_key)
);
create index idx_content_tag_tag on content_tag(tag_key, created_at);
create index idx_content_tag_author on content_tag(author_bap_id, created_at);
```

- 仅保存已验证、已归属 Content 的 Tags。
- `tag_key=lower(tag)` 用于忽略大小写查询；原值 `tag` 保留用于展示。
- 同一 TxID 重放按主键幂等，不重复写。
- 投影可从 rawTx 重建；不保存本地标题/备注/原始文件名。
- 本期为新增 Tags 能力，历史内容没有 Tags 字节可回填；旧内容读侧统一返回 `[]`，不伪造标签。
- DDL 由平台存储负责人评审后手工执行。

## 5. Tags-only Revision

当前 `REVISION_UNCHANGED` 只比较正文摘要。父版 Tags 从 `readTags(previousTxid)` 读取；校验通过后先写内容投影，再写新 TxID 的 Tag 行。改为比较：

```text
contentDigest + normalizedTags
```

- 正文不变、Tags 变化 → 允许新 Revision。
- 正文变化、Tags 不变 → 允许新 Revision。
- 正文与 Tags 均不变 → 422 `REVISION_UNCHANGED`。
- 旧版本 Tags 不更新。

## 6. 查询

`ContentReader` 新增：

- `readTags(txid)`：单条与列表批量读取，避免 N+1。
- `listByTag(tag, authorBapId?, limit, cursor)`：join `content_tag`，按服务端同步时间倒序。
- `authorBapId` 与 `tag` 至少一个；标签匹配忽略大小写。
- `isPostTransaction` 同步改为按 B/MAP/AIP 字段识别，不再以 16/22 字段数门控；内联 `MAP ADD tags` 返回 `INVALID_PROTOCOL`。
- DTO `View/ListItem` 新增 `tags`，位于 `summary` 后；无标签返回 `[]`。

公开 URL 模板固定为：图片 `https://{publicOrigin}/api/v1/contents/{txid}/media`；音视频 `https://{publicOrigin}/share/{txid}`。`publicOrigin` 为部署配置，不得写入私有阅读路由、私有 API、blob 或哈希路由。

## 7. 编码与钱包边界

按 ADR-002 实测修订：

- OwnWord `ContentEncoder` 纯函数生成 B/MAP/AIP/tags 字节。
- Wallet `createAction` 组装交易、找零并签名；`createSignature` 生成 AIP 身份签名。
- 现有适配器旧路径使用 `signHash`；I3 统一到实测的 `createSignature(hashToDirectlySign)` 或先证明两者等价。
- 后端不构造待签交易，不接收私钥。
- 真实浏览器扩展的 2 MiB opaque script 接受度保留为外部门禁。

## 8. 验证

- `PostProtocolTest`：普通 Post、Revision、Tags 双输出、单脚本双 MAP 拒绝、缺 Tags AIP、签名者不一致、超限媒体、MIME 白名单。
- `SyncContentUseCaseImplTest`：Tags-only Revision、正文+Tags 均不变、TxID 重放不重复 Tag。
- `ContentReaderTest`：Tags 字段、标签查询、大小写、分页、空态与失败。
- PostgreSQL：`content_tag` DDL、主键/索引、重放与迁移回滚。
- PostgreSQL：`content_tag` 与 `content_media_archive` DDL、主键/索引、重放与迁移回滚。
- OpenAPI：新增 `tags` 字段、`tag` 查询参数与媒体归档上传路由。
- E2E：媒体发布/归档/读取、归档重试与冲突、文章插入、Tags 发布/查询、Revision Tags 保留。

## 9. 非目标

- 不新增 Media 业务表；`content_media_archive` 仅是可重建归档投影。
- 不实现公开本地标题/备注。
- 不实现标签层级、管理台或统计。
- 不把钱包原生 `inscribe` 输出当作 Post。
