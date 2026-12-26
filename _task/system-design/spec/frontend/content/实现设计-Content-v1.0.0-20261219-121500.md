# 实现设计：Content v1.0.0 媒体库与 Tags 前端

> 状态：**needs-review（r17 对齐修订）**。本文是 Content 前端实现设计；产品规格见 [Content v1.0.0 PRD](../../prd/v1.0.0/content/设计文档-Content多媒体管理-v1.0.0-20261211-101700.md)，接口以 [Contracts v0.4.0](../../contracts/content/Contracts-Content-v0.4.0-20261226-121341.md) 为准。
> 基线：前端 `feature/v1.0.0 @ 50f4947`；原型 `4eb07d8 / v1.0.0-r17`。

## 1. 路由与页面

| 路由 | 页面 |
| --- | --- |
| `/content` | Drafts / Published / Media 三标签 |
| `/media` | 媒体库独立路由 |
| `/media/{id}` | 已发布媒体详情、本地资料与公开入口 |
| `/content/drafts/{id}` | 编辑器新增 Insert media 与 Tags |
| `/content/drafts/{id}/review` | Review 当前正文、Tags 与媒体引用 |
| `/content/operations/{txid}` | 发布回执 |
| `/read/{txid}`、`/share/{txid}` | 私有/公开阅读媒体与 Tags |
| `/tag/{tag}` | 公开标签结果 |

`/media` 不与 `/content/{txid}` 冲突；媒体 ID 是本地 UUID，不是 TxID。

## 2. 本地模型

### 2.1 IndexedDB

- 数据库 `ownword-media`，store `blobs` 与 `media`；`media` 主键 `id`，索引 `authorBapId`，用于保存已发布媒体的本地资料与预览。
- 发布前文件只在内存队列暂存，不写 IndexedDB、不显示 Local 卡片。
- Blob 键使用 `authorBapId:id`；元数据按 `authorBapId` 隔离。
- 元数据：`id/authorBapId/blobId/originalName/title/note/mime/size/kind/width/height/duration/tags/status/txid/createdAt/updatedAt`。
- 标题、备注、原始文件名仅本地；不写入公开 Content。
- 媒体草稿属于 Content 草稿例外，按 BAP 隔离；操作日志、Review 快照、rawTx 不持久化。
- “被引用”以当前 BAP 的 Content 草稿 Markdown 中包含该媒体公开 URL/txid 为唯一来源；不扫描其他身份草稿。

### 2.2 Tags

- `lib/content/tags.ts`：trim、Unicode 长度、忽略大小写去重、最多 5 个。
- `Draft.tags` 随草稿保存；Review 读取当前 Tags。
- 显示加 `#`，签名/存储使用原值。
- 空 Tags 不产生协议输出。

## 3. 媒体库

- 工具栏：搜索、All/Images/Video/Audio、Upload media。
- 卡片：4:3 预览、本地标题、MIME/大小/实际时长、状态、使用情况、ActionMenu。
- 桌面 3 列、平板 2 列、手机 1 列。
- 图片真实预览；视频中性封面；音频类型图标与实际时长。
- 空库、搜索无结果、预览失败分别表达。
- 已发布媒体不提供删除；被草稿或文章引用时说明保护原因，未发布文件通过取消 Review 从内存队列移除。

## 4. 上传

- 多文件选择与拖放；逐文件校验、进度、失败重试。
- MIME 白名单与 Contracts 12 种一致，保留 GIF/OGG 存量兼容。
- 本期实现上限 2 MiB；UI 文案与契约一致，不显示原型 20 MiB。relay/反代/Indexer 上限仍是外部门禁。
- 失败不阻塞其他文件；校验成功后直接进入发布 Review 队列。

## 5. 发布与引用

### 5.1 编码与签名

按 ADR-002 实测修订：

- `ContentEncoder` 纯函数生成 B/MAP/AIP/tags 脚本。
- Wallet `createAction` 组装交易、找零并广播；`createSignature` 生成 AIP。
- 现有适配器旧路径为 `signHash`；实现时统一到已验证的 `createSignature(hashToDirectlySign)` 或证明等价。
- 媒体使用 `B(binary,mime,binary)`，首输出 0 sat；Tags 使用独立第二 OP_RETURN。
- 不在前端组装 `Transaction` 或选择资金输入。

### 5.2 发布流程

```text
当前媒体/草稿 → Review 当前值 → Wallet 编码/签名/广播
→ POST /contents/sync → 200 回执 → PUT /contents/{txid}/media 归档原始字节
→ 归档成功：保存已发布媒体本地资料并置 PUBLISHED
→ 归档失败：只重试上传，TxID 不变
→ 同步失败：显示真实错误，保留草稿，无恢复入口
```

- Review 不冻结、不比较、不判断失效。
- 媒体发布成功后状态 `PUBLISHED`，记录 txid；不可覆盖。
- 钱包切换清空当前 Review 与未提交输入；草稿按 BAP 保留。

### 5.3 文章插入

- 只允许已发布媒体。
- 图片：`![alt](<public-media-url>)`。
- 音视频：`[title](<public-content-url>)`。
- 图片 URL 固定为 `https://{publicOrigin}/api/v1/contents/{txid}/media`；音视频固定为 `https://{publicOrigin}/share/{txid}`。`publicOrigin` 为部署配置，不使用私有阅读路由、`blob:`、私有 API 或哈希路由。
- 手动 HTTP(S) 图片沿用现有 Markdown 能力，但不进入媒体库。

## 6. 阅读与标签结果

- 编辑器预览、Review、私有阅读、公开阅读共用媒体解析。
- 图片完整查看；音视频实际播放，离开停止。
- 资源失败不影响正文、作者或签名结论。
- 公开页展示 Tags；`/tag/{tag}` 调用后端标签查询，混合文章与媒体。
- 旧内容无 Tags 显示空，不报错。

## 7. 状态与错误

| 情况 | 页面 |
| --- | --- |
| 上传/存储失败 | 行内错误与重试，其他文件保留 |
| 归档上传失败 | 显示 TxID 与上传重试，不重新签名、不生成新 TxID |
| 发布取消/失败 | 真实错误，草稿保留，无恢复入口 |
| 同步 422 | 错误码文案与 TxID，草稿保留 |
| 媒体资源失败 | 媒体区域不可用，正文可读 |
| 标签查询失败 | 错误与重试，不显示伪造空列表 |
| 账户切换 | 清空 Review，按 BAP 重新加载草稿/媒体库 |

## 8. 高保真与截图

- 沿用 r17 媒体库网格、详情 L 弹窗、一步发布队列、Tags 组件、阅读页与标签结果布局。
- 1440/390 为实现前后必截；受影响状态补 320、中文、深色。
- 核对字级、间距、4:3 预览、卡片信息顺序、按钮与焦点。
- S2 组件与 Token 继续使用绑定版本 1.6.0。

## 9. 验收映射

| 验收 | 场景 |
| --- | --- |
| M01–M04 | 媒体库、上传、本地资料、删除保护 |
| M05–M10 | 发布、插入、统一阅读、公开详情、主页接入、状态/账户切换 |
| T01–T05 | Tags 编辑、Review、公开展示、结果、Revision |
| X01 | 320px、键盘、中英、深浅主题 |

## 10. 验证

- `npm run typecheck`、`npm run lint`、`npm test`、`npm run build`。
- 真实 API/E2E 显式启用；跳过不计通过。
- `agent-browser` 走通上传、筛选、发布、插入、阅读、Tags 与失败态。
