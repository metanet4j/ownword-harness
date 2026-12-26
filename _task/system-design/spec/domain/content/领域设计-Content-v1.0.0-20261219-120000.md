# Content 领域设计：v1.0.0 媒体与 Tags

> 状态：**needs-review**。本文按七维组织 Content 在 v1.0.0 的媒体库、独立媒体发布、文章引用与 Tags 增量；产品事实见[Content 核心认知](核心认知-Content.md)。
> 基线：现有 Content Domain 与 Contracts v0.4.0；本文不重写 Markdown/Revision 的稳定规则。

## 一、目的

媒体与 Tags 支撑“发布并引用可验证媒体、按标签查找内容”的产品目标。Content 是核心域；待发布文件位于前端内存队列，媒体库展示已发布内容及其本地资料，不新建独立 Media 聚合或私有协议。

本域不追求：任意附件、剪辑转码、原子文章/媒体发布、公开本地标题/备注、标签层级或管理台。

## 二、结构

| 结构 | 角色 | 存在理由 |
| --- | --- | --- |
| `Content`（CT-A01～CT-A10） | 产品实体 | Markdown 与媒体统一为标准 Post，Tags 是不可变公开元数据 |
| `ContentRevision` | 版本关系 | 新媒体/标签修订创建新 TxID，旧版本保持可读 |
| `StagedMedia` | 前端内存对象 | 保存待发布字节、原始文件名与作者隔离；取消 Review 或刷新后消失 |
| `PublishedMediaMetadata` | 本地下对象 | 保存已发布媒体的标题、备注、原始文件名与预览，按 BAP 隔离 |
| `MediaLibraryView` | 本地查询投影 | 按当前 BAP 展示已发布媒体、使用情况与公开入口 |
| `Tag` | 值对象 | 规范化、去重、长度/数量约束与公开展示 |
| `ContentProjection` | 后端读模型 | 从已验证 Post 重建正文/媒体/Tags/Proof，不保存本地库资料 |

边界：`StagedMedia` 只归前端内存；后端接收已签原交易并重建公开 Content，再通过媒体归档上传接口保存原始字节。`content_media_archive` 是可重建归档投影，不是 Media 业务表。

## 三、功能

| 用例 | 类型 | 编排与结果 |
| --- | --- | --- |
| UploadMedia | 命令（本地） | 选择文件 → 校验 MIME/大小 → 进入当前页面内存队列并打开 Review；失败不阻塞其他文件 |
| EditMediaMetadata | 命令（本地） | 修改标题/备注/标签 → 按 BAP 保存；不产生链上 Revision |
| CancelStagedMedia | 命令（本地） | 取消 Review → 从内存队列移除文件；不写 IndexedDB，不影响已发布媒体 |
| PublishMedia | 命令 | 内存媒体 → Review 当前值 → Wallet 构造 B(binary)+MAP(type=post)+AIP → 广播 → `/contents/sync` → 200 回执 → `PUT /contents/{txid}/media` 归档 |
| InsertMedia | 命令（本地） | 只选择已发布媒体；图片写 Markdown 图片语法，音视频写普通链接；引用随文章签名 |
| ReadMedia | 查询 | 从 Content 投影读取 MIME/字节/Proof；Range 与失败态不影响签名结论 |
| EditTags | 命令（本地） | 规范化最多 5 个/24 Unicode 字符；空集合不产生输出 |
| PublishTags | 命令 | Tags 作为额外 `MAP ADD tags ... | AIP ...` 输出，与 Post 一同签名；修订保留旧版本 Tags |
| QueryContentsByTag | 查询 | 公开标签结果混合文章与媒体，分页、空态与失败明确 |

失败分支：上传失败保留已成功文件；取消或发布失败保留内存队列；归档失败只重试上传，不重新签名或生成新 TxID；同步失败显示真实错误，不保存 rawTx/恢复；已发布媒体不可删除；资源读取失败只影响媒体展示。

## 四、关系

- `Content` 通过 `REL-05` 引用已发布媒体 Content；引用是 Markdown 内容的一部分，不形成媒体所有权。
- `Tag` 只隶属于当前 Content 版本；Revision 复制并产生新值，不回写旧版本。
- `StagedMedia` 按 `authorBapId` 隔离且不持久化；发布成功后转为 `PublishedMediaMetadata` 与 Blob/本地资料关联，但不成为公开事实来源。
- Wallet 是交易执行入口；后端只解析、验签、幂等同步和投影。

## 五、属性

属性以核心认知 `CT-A01～CT-A10` 为准。本域只补本地对象：

| 本地对象 | 关键属性 | 约束 |
| --- | --- | --- |
| `StagedMedia` | `id/authorBapId/blob/originalName/mime/size/kind/width/height/duration` | 仅当前页面内存；标题/备注不公开；取消 Review 后移除 |
| `PublishedMediaMetadata` | `id/authorBapId/blobId/originalName/title/note/mime/size/kind/width/height/duration/tags/status/txid/createdAt/updatedAt` | Blob 与元数据按 BAP 隔离；标题/备注不公开；已发布不可覆盖 |
| `Tag` | `value` | 去首尾空白、1～24 Unicode 字符、忽略大小写去重、最多 5 个；显示加 `#`，签名存原值 |

后端 Content DTO 新增 `tags: string[]`；媒体特征只从实际字节解析，不相信本地元数据。

## 六、状态

Content 产品状态仍按核心认知 §9.3；媒体上传/预览/播放/取消是本地操作状态，不进入产品状态机。

```text
StagedMedia: STAGED → PUBLISHING → PUBLISHED
                  └→ CANCELLED / FAILED（保留内存文件，可重新发布或取消）
PublishedMediaMetadata: 不可覆盖、不可删除；被文章引用时显示保护说明
```

Tags 无独立状态；空数组表示无标签，修订产生新版本。

## 七、边界

- 媒体是标准 Post，不新建 Media 聚合、私有 MIME、私有 URI Scheme 或 `ownword-media:*`。
- 本地标题/备注/原始文件名不得显示为公开链上元数据。
- 只允许已发布媒体插入文章；文章签名不替代媒体签名。
- Tags 使用 BitcoinSchema 标准 `MAP ADD tags ... | AIP ...`，不进入正文，不新增私有字段。
- 前端只持久化 Content 草稿与已发布媒体本地资料；待发布字节仅在内存，Review、操作日志、rawTx、恢复材料不落盘。
- 后端只保存已验证公开投影，不保存浏览器媒体库资料。

## 八、端口与协作

| 端口 | 方向 | 职责 |
| --- | --- | --- |
| `StagedMediaQueue` | 前端内存 | 待发布字节、逐文件校验状态、Review 队列与取消 |
| `MediaLibraryStore` | 前端本地 | IndexedDB Blob、已发布媒体元数据、作者隔离与引用保护 |
| `WalletExecutionPort` | 出 | 按 ADR-002 构造、签名、广播媒体/Tags 交易 |
| `SignedContentSyncPort` | 出 | `/contents/sync` 提交已签原交易 |
| `MediaArchiveUploadPort` | 出 | `PUT /contents/{txid}/media` 上传原始字节并支持同 TxID 幂等重试 |
| `ContentReader` | 入/本地 | 读取公开 Content、媒体字节、Tags 与 Proof |
| `ContentTagQuery` | 出 | 按标签分页查询公开文章与媒体 |

## 九、验收映射

- `ACC-13` → M01–M10。
- `ACC-14` → T01–T05。
- `ACC-15` → M04/M06/M07/M08。
- `X01` → 上传、筛选、插入、播放、320px 与焦点。

## 十、待确认

- 本期实现上限为 2 MiB、12 种 MIME；节点 relay、反代 body 与 Indexer 上限仍是外部门禁。
- 公开媒体标题/备注保持本地；若需公开字段必须先确认标准协议映射。
