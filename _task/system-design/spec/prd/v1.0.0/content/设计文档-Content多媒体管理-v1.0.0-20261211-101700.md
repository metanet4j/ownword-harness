# OwnWord 1.0.0 · Content 多媒体、标签与社交动作原型设计方案

> 状态：Content 媒体、标签与社交动作原型已实现并验证，待胡先生验收；生产协议与真实钱包门禁仍按待确认项推进。
> 产品目标：OwnWord 1.0.0。  
> 原型基线：`codex/prototype-v0.1.0` @ `4eb07d8`，载体版本 `v1.0.0-r17`。
> 设计系统：项目绑定的 React Spectrum S2 `1.6.0`，沿用现有 Token、封装与源码入口。

## 1. 文档定位

本文定义 OwnWord 1.0.0 中 Content 多媒体文件管理、内容标签与公开主页社交动作的原型范围、页面、流程、状态、视觉方向和验收。产品事实仍以[共有核心认知](../../../domain/核心认知-共有.md)与[Content 核心认知](../../../domain/content/核心认知-Content.md)为准；本文只提出本版本的应用方案，不定义 API、数据库或链上协议。

[Content 核心认知 §10.3](../../../domain/content/核心认知-Content.md#103-content)已允许独立媒体 Post 与标准 Tags，不实现通用 Attachment。生产实施以 [Contracts v0.4.0](../../../contracts/content/Contracts-Content-v0.4.0-20261226-121341.md) 为准，包含媒体上链后的服务端归档上传。

历史方案页：[Content 多媒体管理 · 1.0.0](../../../../../prototype-worktree/ownword-v0.1.0/ownword-prototype/design-proposal-media-management-v1.0.0-20261211-101700.html)、[Content Tags · 1.0.0](../../../../../prototype-worktree/ownword-v0.1.0/ownword-prototype/design-proposal-content-tags-v1.0.0-20261211-121833.html)与[公开主页社交动作 · 1.0.0](../../../../../prototype-worktree/ownword-v0.1.0/ownword-prototype/design-proposal-social-actions-v1.0.0-20261211-132123.html)。当前功能以 r17 原型和本文件为准。

## 2. 版本目标与范围

### 2.1 用户目标

用户能够在同一个 Content 工作区中：

1. 上传图片、视频和音频，检查格式与大小，在内存队列中预览待发布文件。
2. 浏览已发布媒体，编辑仅用于本地整理的标题和备注，搜索、筛选并保护已发布或已引用内容。
3. 将媒体作为独立内容签名发布，在“我的内容”和公开主页出现。
4. 在 Markdown 文章中插入已发布媒体：图片内联，视频和音频链接到独立媒体页。
5. 在编辑预览、发布确认和公开阅读中看到一致的媒体结果。
6. 在取消、失败、资源不可用和身份切换时知道哪些内容已保留、下一步做什么。
7. 为文章和媒体添加公开标签，并按标签查找和筛选内容。
8. 在公开主页和内容详情中点赞、回复和转发内容，并看清操作身份与公开影响。

### 2.2 本版功能

| 编号 | 功能 | 原型交付 |
| --- | --- | --- |
| M01 | 媒体库 | “我的内容”新增 Media 标签；展示已发布媒体的网格、类型筛选、搜索、状态与使用情况 |
| M02 | 上传与发布队列 | 多文件选择、拖放、格式/大小校验、内存暂存、进度与失败重试；选择后直接进入发布 Review |
| M03 | 本地元数据 | 库标题、原始文件名、备注；按 Identity 隔离；明确标注未公开发布 |
| M04 | 媒体管理 | 预览、编辑本地资料、取消内存队列、已发布与已引用内容保护 |
| M05 | 独立媒体发布 | 复用现有 Review、Wallet 授权、签名、发布、结果查询与 Proof 流程 |
| M06 | 文章媒体插入 | 编辑器新增“插入媒体”；仅允许已发布媒体；图片内联，音视频使用普通链接 |
| M07 | 统一阅读 | 私有预览、私有阅读、Review 与公开阅读共用媒体解析和错误表达 |
| M08 | 公开媒体详情 | 图片完整查看；视频/音频实际播放；离开停止；格式与资源失败明确提示 |
| M09 | 公开主页接入 | 新发布媒体进入现有公开内容流，不重做主页布局 |
| M10 | 状态与错误 | 上传、保存、发布、播放、账户切换、重复操作与真实错误 |
| M11 | 内容标签 | 文章与媒体的公开标签编辑、Review 当前值、阅读展示、标签结果与 Proof |
| M12 | 社交动作 | 公开主页与详情中的 Like/Unlike、Reply、Repost、当前值确认与真实结果 |
| M13 | 评论列表 | 公开主页卡片可展开评论列表；详情展示根、二级、三级评论，兼容后端 BsocialReply 字段与旧 Reply 数据 |

### 2.3 非目标

本版不实现：

- 任意文件附件、压缩包、文档、可执行文件或 Attachment 发布。
- 图片裁剪、视频剪辑、转码、压缩、滤镜、AI 说明、字幕或文字稿生成。
- 文件夹、标签层级与标签管理台、专辑、批量数字资产管理或协作编辑；标准 Post 的公开标签编辑与筛选属于本版范围。
- 文章与媒体的一次性原子发布；文章发布失败不回滚已发布媒体。
- 覆盖已发布媒体、删除已发布内容或伪造链上撤回。
- 私有媒体 Schema、私有 MAP 字段、`ownword.*` 扩展或借用 Artifact/Binding 承载媒体。
- 外部媒体自动抓取、下载代理或跨账户共享。
- Message 私聊、通知中心、评论树管理（删除、审核、排序）、推荐流或社交数据分析；Reply、三层评论列表与 Repost 属于本版范围。

## 3. 当前基线与主要缺口

基线已具备 Content 工作台、Markdown 编辑、发布、阅读、版本历史和公开主页媒体样例。实际页面与源码核对结果：

- `#/content` 只有 Drafts / Published 两个标签，没有媒体库。
- 编辑器默认不加载图片；私有阅读也未开启媒体，只有公开主页传入 `allowMedia`，同一篇文章会出现私有不显示、公开显示的不一致。
- Markdown 媒体渲染只支持图片，没有音频/视频内联语法；可视化编辑器没有媒体插入 API。
- 公开主页的图片、视频和音频是静态 fixture，没有上传、暂存、发布和作者隔离的媒体模型。
- 发布记录与 Proof 当前只覆盖正文、作者和 TxID；加入媒体后必须明确签名覆盖的是媒体引用还是媒体字节，不能把播放成功写成签名有效。
- 现有版本元数据仍为 `v0.4.0-r22`，任务说明仍写着“内容页面本期不改”，实施时需要按 1.0.0 决策同步。

基准截图：[Content 工作台 · 1440×1000](../../../../../prototype-worktree/ownword-v0.1.0/ownword-prototype/evidence/media-design-20261211/baseline-content-1440.png)。

## 4. 产品模型

### 4.1 媒体是 Content

已发布媒体沿用 `Content.type = POST`，拥有自己的 `txid`、作者、MIME、编码、状态和 Proof。媒体分类只影响界面展示，不改变协议类型。文章通过 Markdown 中的公开地址引用媒体；引用随文章签名，但不替代媒体自身的签名与作者归属。

本版不新建独立 Media 聚合。`StagedMedia`、上传操作和选择器状态属于当前页面内存；`PublishedMediaMetadata` 与库视图属于 Content 的本地对象，媒体库是当前 Identity 的已发布 Content 查询投影。

### 4.2 本地资料与公开信息

| 信息 | 存放与公开性 |
| --- | --- |
| 文件字节 | 发布前仅在内存队列暂存；发布后由标准 Post 载荷表达并上传服务端归档，浏览器保留已发布媒体的本地资料与预览 |
| 库标题、备注 | 仅本地整理信息，按 Identity 隔离；编辑不产生链上 Revision |
| 原始文件名 | 本地展示与搜索使用；不宣称已签名或可由第三方重建 |
| MIME、大小、尺寸、时长 | 从实际文件读取；大小与媒体特征可由字节验证 |
| 文章替代文本 | 写入 Markdown，随文章签名 |
| 公开媒体标题 | 使用可验证的协议信息；没有公开标题字段时显示“图片 / 视频 / 音频 + 简短 TxID” |
| 作者、TxID、签名、确认 | 来自 Content 记录与 Proof，和本地库资料分开 |

当前公开协议资料没有定义独立的媒体标题、备注或替代文本字段。因此本版不把这些本地字段伪装成已发布元数据；若胡先生要求公开标题和说明，需先确认标准 Post 中的可验证映射，再修改方案。

### 4.3 文章引用规则与协议

文章和媒体各自是一条标准 BitcoinSchema Post：文章使用 `B(text/markdown, UTF-8)`，媒体使用 `B(binary, MIME, encoding)`，二者都通过 `MAP type=post` 和 `AIP` 表达类型与身份签名。文章对媒体的引用发生在已签名的 Markdown 正文中，使用 CommonMark 的标准图片和链接语法；不新增 MAP 字段、私有 URI Scheme 或 `ownword.*` 扩展。

```text
图片：
![替代文本](https://<public-media-host>/m/<media-txid>)

视频或音频：
[标题](https://<public-content-host>/content/<media-txid>)
```

以上 URL 只说明“公开地址中应包含可解析的媒体 TxID”这一形态，具体域名和路径属于部署设计，不是链上协议字段。地址必须指向可公开读取的解析服务，不能使用 `blob:`、浏览器本地路径、私有 API 或仅限当前浏览器可打开的哈希路由。

生产模板由 Contracts v0.4.0 冻结：图片使用 `https://{publicOrigin}/api/v1/contents/{txid}/media`，音视频使用 `https://{publicOrigin}/share/{txid}`；`publicOrigin` 为部署配置。

阅读方按以下顺序验证：

1. 从 Markdown 提取图片或链接地址。
2. 通过公开解析服务定位原始媒体 Post 的 TxID。
3. 读取原交易的 B 载荷、MIME、编码和 AIP 签名，验证媒体作者归属。
4. 将实际渲染的字节与原 Post 载荷比较，确认资源没有被替换。
5. 单独验证文章 Post 的 AIP 签名，确认文章作者签署了这段 Markdown 引用。

文章签名证明“文章作者发表了这段引用”，不替代媒体自身的签名与作者归属。媒体地址不可用时，文章正文仍可阅读，对应媒体区域显示不可用说明。若要求直接上链的媒体关系，当前公开协议资料没有定义通用的“引用已发布媒体”字段，不能擅自把 Post 的 Context/Subcontext 或 Reply 的 `context tx` 改作媒体引用。

BitcoinSchema 定义了 [Attachments](../../../../../../reference/schema-master/schema-master/docs/social_schema.md#attachments)，但它是同一篇文章交易中的额外 B 协议输出，用于“文章与附件一起发布”，不适合“先发布媒体，再在后续文章中引用”的流程。因此本版不使用 Attachment。

引用规则：

- 只允许插入已发布媒体。内存队列中的未发布文件不进入选择器，也不生成临时私有协议地址。
- 图片使用 Markdown 图片语法，替代文本随文章签名。
- 视频和音频使用普通 Markdown 链接，进入独立媒体页播放。
- 手动编写的 HTTP(S) 图片沿用现有 Markdown 能力，但不自动进入媒体库。
- 不使用 `ownword-media:`、私有 MAP 字段或 Artifact/Binding 承载媒体引用。

### 4.4 标签协议边界

[BitcoinSchema Tags](../../../../../../reference/schema-master/schema-master/docs/social_schema.md#tags)允许为任意 Post 添加分类标签，格式为额外的 `MAP ADD tags <tag1> <tag2> ... | AIP ...` 输出。标签用于搜索和筛选，不改变 Post 类型，也不等同于决定展示位置或视图的 Context。

本版遵循以下边界：

- 标签是公开内容，随文章或媒体发布；没有私有标签。
- 标签值是用户内容，保留大小写和 Unicode，不翻译、不本地化。
- 界面显示时添加 `#` 前缀，签名和存储使用不带 `#` 的原始值。
- 空标签集合不产生 tags 输出；修订复制当前标签，修改标签后发布新 Revision，旧版本标签保持不变。
- 原型输入规则：最多 5 个标签、每个最多 24 个 Unicode 字符、去除首尾空白、忽略大小写去重。该限制是 OwnWord 1.0.0 的界面决策，不是 BitcoinSchema 协议限制。
- 不实现标签层级、别名、合并、颜色、统计面板或全局标签管理台。

### 4.4.1 编码与签名责任

OwnWord `ContentEncoder` 负责 B/MAP/AIP/tags 协议字节序列化；Yours Wallet 负责输入选择、交易组装、身份哈希签名、广播与回执。钱包原生不支持 MAP/AIP/tags 编码，不得设计不存在的钱包方法。Tags 使用独立第二 OP_RETURN，并与内容输出各自携带 AIP；布局按协议字段判别，不按字段数猜测 Revision。

### 4.5 社交动作协议边界

[BitcoinSchema Social Schema](../../../../../../reference/schema-master/schema-master/docs/social_schema.md)定义 Like、Unlike、Reply 和 Repost：

- Like/Unlike 使用 `MAP SET type like|unlike tx <target-txid> | AIP ...`，只表达态度变化。
- Reply 是带 `context tx tx <target-txid>` 的标准 Markdown Post，拥有自己的 TxID 和作者。
- Repost 使用 `MAP SET type repost tx <target-txid> | AIP ...`，只引用原内容，不复制原正文或媒体字节。
- 所有动作都必须归属到明确 BAP Identity，并经过 Review、Wallet 授权、提交和结果查询。
- Repost 不提供撤销协议；本版防止同一 Identity 重复转发同一目标。Reply 可以多次发布。
- Message 属于实时或私密通信，Attachments 属于同交易附件；二者不进入本期公开主页社交动作范围。

## 5. 信息架构与路由

| 路由 | 页面 | 说明 |
| --- | --- | --- |
| `#/content` | 我的内容 | Drafts / Published / Media 三个标签 |
| `#/media` | 媒体库 | 独立路由，避免与公开页 `#/content/:txid` 冲突 |
| `#/media/:id` | 媒体详情 | 本地预览、资料、使用情况、发布与公开页入口 |
| `#/write/:id` | Markdown 编辑器 | 新增“插入媒体”入口 |
| `#/review/:id` | 发布前检查 | 展示文章引用的媒体摘要与公开影响 |
| `#/publish/:id` | 发布过程与结果 | 复用现有状态机 |
| `#/read/:id` | 私有内容阅读 | 开启媒体解析 |
| `#/content/:txid` | 公开内容/媒体详情 | 复用现有公开路由与 MediaReader |
| `#/share/:txid` | 免登录分享 | 复用现有分享页 |
| `#/tag/:tag` | 公开标签结果 | 显示包含该标签的公开文章与媒体，支持返回原页面 |

媒体库不放在 `#/content/media`，因为该路径会被现有公开主页解析为 txid 为 `media` 的内容页。

## 6. 页面设计

### 6.1 我的内容

保留现有标题、作者摘要和 New draft 主操作。标签改为：

```text
Drafts N   Published N   Media N
```

Media 标签内显示媒体工具栏和网格。切换标签不改变当前 Identity；数量来自当前身份可见数据，加载失败时显示 `—`，不显示为零。

### 6.2 媒体库

桌面布局：

```text
My content                                      [New draft]
A place for drafts. A record of your published words.

[Writing as Maya Chen · BAP ID]

Drafts 1   Published 2   Media 3

Search media…                 [All types ▾]       [Upload media]

┌──────────────┐ ┌──────────────┐ ┌──────────────┐
│ image        │ │ video        │ │ audio        │
│              │ │ neutral      │ │ neutral      │
│              │ │ preview      │ │ preview      │
├──────────────┤ ├──────────────┤ ├──────────────┤
│ Local title  │ │ Local title  │ │ Local title  │
│ JPEG · 1.2MB │ │ MP4 · 3.4MB  │ │ WAV · 88KB   │
│ Published    │ │ Published    │ │ Published    │
└──────────────┘ └──────────────┘ └──────────────┘
```

媒体是独立对象，使用一致的卡片网格有助于扫描和比较。图片显示真实预览；视频在用户进入详情前显示中性封面与播放标记；音频无封面时显示类型图标、标题和实际时长，不伪造波形或专辑封面。

卡片信息顺序：预览 → 本地标题 → 类型/大小/实际时长 → 状态 → 使用情况。整张卡片打开详情，右侧 ActionMenu 提供编辑本地资料、查看公开页和 Proof。桌面 3 列、平板 2 列、手机 1 列；预览统一 4:3，失败时保留窗口并显示“预览不可用”。

工具栏提供标题/文件名搜索、All / Images / Video / Audio 筛选和 Upload media。空状态说明可上传的类型；搜索无结果与库为空使用不同文案。

### 6.3 上传

上传使用 S2 `FileTrigger` 与 `DropZone`，打开 Dialog：

- 支持多文件和拖放；生产白名单为 JPEG、PNG、WebP、GIF、MP4、WebM、MP3、M4A、WAV、MP4 Audio、M4A Audio、OGG，与 Contracts 12 种 MIME 一致，并保留 GIF/OGG 存量兼容。
- 本期实现上限为每个文件 2 MiB；原型 20 MiB 仅用于演示。D3 已在 simulated yours-core 完成 2 MiB noSend 透传实测，节点 relay、反代 body、Indexer 与真实浏览器扩展接受度仍为外部门禁。
- 每个文件单独显示名称、类型、大小、校验状态和失败原因；一个文件失败不阻止其他文件进入内存队列。
- 成功校验后进入内存发布队列并打开 Review；暂存不等于发布，不写 Local 卡片。
- 校验失败显示“格式不支持”或“超过 2 MiB”，保留用户重新选择的机会。
- 发布前使用内存 Blob 与对象 URL 预览；发布成功后保存已发布媒体的本地资料，不把二进制写入 localStorage 发布日志。

### 6.4 媒体详情

页面分为预览区和资料区：

- 预览区：图片完整查看；视频/音频使用原生可访问控件，默认不自动播放。
- 资料区：库标题、原始文件名、备注、MIME、大小、实际尺寸或时长、当前状态、使用文件数。
- 本地资料编辑后立即保存；保存失败保留内存稿并提示重试。
- 已发布媒体不提供删除；被草稿或文章引用时在详情中说明保护原因。尚未发布的文件通过取消 Review 从内存队列移除。
- Published 提供 View public page、Copy link 和 Proof；不提供覆盖文件或删除已发布内容。
- 归档上传失败只重试上传；发布失败直接显示错误并保留内存队列中的文件，不保存原交易或提供恢复入口。

### 6.5 编辑器插入媒体

编辑器工具栏新增“插入媒体”，与导入/导出并列：

1. 打开媒体选择 Dialog，显示当前 Identity 的已发布媒体。
2. 搜索或按类型筛选；内存队列中的未发布文件不进入选择器。
3. 图片插入 Markdown 图片语法，替代文本使用用户填写值。
4. 视频/音频插入普通 Markdown 链接，标题使用本地库标题；链接到公开媒体详情。
5. 源码模式插入到光标位置；可视化模式通过新增的片段插入 API 放到当前选区或段落。
6. 插入后关闭 Dialog，焦点返回编辑器，预览使用最新正文。

### 6.6 Review 与发布

媒体发布复用现有 Content 流程，不增加第二套状态机：

```text
Review → Wallet Confirmation → Signing → Contents sync → Archive upload → Published
                      └────────→ Cancelled / Failed
```

Review 显示当前 Identity、完整 BAP ID、媒体预览、MIME、大小、公开影响和“发布后不能覆盖”。主按钮为“签名并发布”。文章 Review 额外列出引用的媒体标题、类型和公开地址；Review 只确认当前值，不冻结、不比较、不判断失效。

钱包广播成功且 OwnWord `/contents/sync` 返回 200 后，前端使用同一 TxID 上传原始字节到 `PUT /api/v1/contents/{txid}/media`；归档成功后才显示已发布。归档失败只重试上传，不重新签名、不生成新 TxID。同步失败直接显示错误并保留草稿，不保存原交易、不提供恢复入口。原型明确标注模拟授权与样例交易，不宣称真实上链。

### 6.7 阅读与公开主页

- 私有阅读、编辑器预览和 Review 开启同一套媒体解析，消除“私有不显示、公开显示”的不一致。
- 公开媒体详情复用现有作者、来源和 Proof 区域；媒体主体优先。
- 图片可完整查看；视频和音频使用原生控件；离开详情停止播放。
- 媒体可播放、签名有效、链上确认是三个独立结果。
- 新发布媒体进入现有公开主页的混合内容流和类型筛选，不改变主页信息架构。

### 6.8 内容标签

编辑器在标题与格式工具栏之间增加 Tags 区域：左侧为公开标签说明，中间为 S2 `TagGroup` 标签 chips，右侧为“添加标签”输入框。输入后按 Enter 或点击添加按钮生成 chip；每个 chip 提供可访问的移除按钮。输入框下方显示“最多 5 个，每个 24 个字符”和“标签将公开”的帮助文字。

标签交互规则：

- 支持从当前 Identity 已发布内容的标签中选择建议；建议只是本地/索引派生数据，不是新的链上标签表。
- 重复标签忽略大小写拦截，并保留原 chip；达到上限后输入框禁用，直到移除标签。
- 空值、纯空白和超长值不生成 chip；错误在字段旁说明，不打断正文编辑。
- 标签进入草稿保存数据，按 BAP ID 隔离；刷新后恢复。
- 源码模式不把标签写入 Markdown 正文，避免把协议元数据混进正文；标签作为独立草稿字段保存。
- 媒体详情复用同一 Tags 组件，发布时与媒体 Post 一起签名。

Review 在作者信息下方增加只读 Tags 区域，并在公开影响中说明“标签将作为额外的签名 MAP 输出发布”。Review 只展示当前草稿与当前标签，不保存快照或判断失效。

公开阅读页在作者和时间下方显示标签 chips；点击标签进入 `#/tag/:tag`。标签结果页显示标签名、匹配数量和公开内容列表，支持文章与媒体混合结果、加载失败和空结果。工作区 Published 标签页提供相同标签筛选，筛选不清除已加载列表。

Proof 展开区增加“标签签名”状态和标签值列表，与内容签名、交易确认分开。原型可演示有效、未验证和失败三态；播放成功或正文签名有效不能自动推定标签签名有效。

### 6.9 公开主页社交动作

公开内容卡片和详情页增加 Like、Reply、Repost 操作区。卡片使用紧凑图标与计数，详情页使用完整按钮；操作区不替代标题和预览的打开行为。

Like/Unlike 点击后进入确认，显示当前 Identity、目标内容与公开影响；Wallet 批准后更新状态和计数。重复点击只提交一次当前动作，已点赞时再次点击进入 Unlike。

Reply 打开 Markdown 回复编辑器，顶部显示目标内容和作者。回复草稿按 BAP + 目标 TxID 隔离保存，使用独立 localStorage 键，不进入 Content 工作区草稿列表；Review 展示当前回复文字和目标 TxID。发布后回复作为新 Post 出现在目标详情和回复者主页，并在目标内容下方显示“Replying to …”。回复不改变原内容作者，也不自动形成多层评论树管理界面。

评论列表对齐后端 `BsocialReplyDO` / `BsocialReply` 的 v0.1 兼容模型：整个评论树最多 3 层，根评论为第 1 层，第 2 层与第 3 层均可回复；对第 3 层的回复按后端 `replyRootChildTxId` 语义展平到第 2 层下，保留被回复对象并在界面显示。公开主页内容卡片提供“查看 N 条评论”的展开入口，详情页默认展示完整评论树。原型记录保留 `contentTxId`、`rootReply`、`rootChildReply`、`canReply`、`replyTxId`、`replyRootTxId`、`replyRootChildTxId` 与 `commentCount`；旧 Reply 数据缺少这些字段时按根评论迁移，不破坏已有事件。

Repost 点击后直接进入 Review，显示转发者、原作者和目标 TxID。发布后转发者主页出现“X reposted”卡片，卡片引用原内容预览；原内容字节和作者保持不变。本版不提供撤销 Repost。

社交动作复用当前值确认与钱包执行流程：Review → Wallet Confirmation → 成功或真实错误。前端不保存操作日志、unknown 或恢复状态；读侧加载/覆盖不足按 Contracts 表达。身份切换清空未提交 Review，已提交操作保留在原 Identity 下。

## 7. 状态与异常

| 环节 | 状态 | 用户可见结果与恢复 |
| --- | --- | --- |
| 上传 | 已选择 / 校验中 / 内存就绪 / 失败 | 逐文件反馈；失败不产生库条目；可重试 |
| 本地保存 | 已保存 / 保存中 / 保存失败 | 失败保留内存稿，不显示已保存 |
| 取消发布 | 确认 / 已取消 | 取消 Review 移除内存队列中的文件，不改变已发布媒体 |
| 发布 | DRAFT / PUBLISHING / PUBLISHED / CANCELLED / FAILED | 沿用核心认知 §9.3；失败显示真实错误，草稿保留，无恢复入口 |
| 预览 | 加载中 / 可预览 / 预览不可用 | 保留卡片尺寸与标题，不显示假媒体 |
| 播放 | 空闲 / 加载 / 播放 / 暂停 / 失败 | 用户启动；离开停止；失败保留作者与来源 |
| 身份 | 当前身份 / 切换中 / 已断开 | 媒体库按 BAP ID 隔离；旧操作不转移给新身份 |

上传与播放是操作状态，不写入 Content 产品状态机。已发布媒体不自动回退为 DRAFT；资源读取失败也不等于内容不存在。

## 8. 视觉、组件与无障碍

继续使用项目绑定的 S2 1.6.0 和现有封装，不引入第二套设计系统。

| 职责 | S2 组件 / Token | 应用方式 |
| --- | --- | --- |
| 内容分区 | Tabs、TabList、Tab、TabPanel | 复用 `SectionTabs`，增加 Media |
| 上传 | FileTrigger、DropZone、Dialog、ProgressBar | 逐文件进度与错误 |
| 媒体网格 | Card、Image、ActionMenu、StatusLight | 真实预览、状态文字与图标 |
| 搜索与筛选 | SearchField、Picker | 标题/文件名搜索，类型筛选 |
| 资料编辑 | TextField、TextArea、ButtonGroup | 本地资料与删除确认 |
| 播放 | 原生 image/audio/video | 不伪装成 S2 官方播放器 |
| 颜色与字体 | 现有 `--s2-gray-*`、`--s2-accent-*`、`--s2d-font-*` | 不新增自由配色或字体角色 |
| 焦点与触控 | 现有 44px 最小操作区、focus-visible | 图标按钮有名称，弹层关闭返回触发点 |

媒体卡片标题使用现有正文/标题角色，元数据使用次要文字；状态同时提供文字和图标，不只靠颜色。所有媒体由用户启动，尊重 `prefers-reduced-motion`。320px 下网格变为单列，搜索与筛选换行，主要操作不被遮挡。

## 9. 原型数据与限制

方案页和后续原型使用现有本地资源：

- 图片：`fixtures/homepage/painted-hand.jpg`，来源见 `fixtures/homepage/sources.json`。
- 视频：`fixtures/homepage/flower.mp4`。
- 音频：`fixtures/homepage/four-notes.wav`。

样例只用于证明界面与播放行为，不代表真实发布。待发布文件只存在当前页面内存中；发布成功后由服务端归档原始字节，浏览器保存已发布媒体的本地资料与预览。跨浏览器公开读取、真实钱包发布、Indexer 解析和主网确认仍按生产门禁单独验证。

## 10. 验收场景

以下场景与权威 BDD 对应，已按 r17 实现和受控栈验证；人工验收结论仍为 needs-review。

| 编号 | Given | When | Then |
| --- | --- | --- | --- |
| M01-A | 当前身份有已发布图片、视频、音频 | 打开 Media 并切换类型筛选 | 只显示对应类型的已发布媒体，数量、状态和使用情况正确 |
| M02-A | 选择白名单内且不超过 2 MiB 的文件 | 上传并进入 Review | 文件在内存队列中可预览，不产生媒体库条目 |
| M02-B | 文件格式不支持或超过演示上限 | 上传 | 显示具体原因，不产生库条目，不影响其他文件 |
| M03-A | 已发布媒体有本地标题和备注 | 编辑并刷新 | 当前身份恢复本地资料；公开记录不改变 |
| M04-A | 内存队列中有待发布文件 | 取消 Review | 文件从当前页面队列移除，不写 IndexedDB |
| M04-B | 媒体已发布或被文章引用 | 尝试删除 | 操作不可用，并说明原因 |
| M05-A | 内存队列中的媒体有效 | Review 后授权并发布 | 出现独立发布记录、公开页和 Proof；主页出现该媒体 |
| M05-B | 发布取消或失败 | 查看结果 | 内存文件保留；显示真实错误，不保存原交易或提供恢复 |
| M06-A | 已发布图片可见 | 在文章光标处插入并填写替代文本 | Markdown 使用公开地址，预览、Review、阅读一致 |
| M06-B | 已发布视频或音频可见 | 插入文章 | 生成普通链接，进入独立媒体页，不自动播放 |
| M06-C | 媒体仍在内存队列 | 在文章中选择它 | 不出现在选择器中，不生成临时协议地址 |
| M07-A | 私有文章含已发布媒体 | 分别打开预览、Review、私有阅读 | 媒体结果一致，错误不破坏正文 |
| M08-A | 本地图片、视频、音频资源有效 | 打开公开详情并使用控件 | 图片可查看，音视频实际播放/暂停，离开停止 |
| M08-B | 媒体格式不支持或资源不可用 | 打开详情 | 显示格式或读取提示，保留作者和来源，不显示假时长 |
| M09-A | 新媒体已发布 | 打开公开主页 | 媒体出现在混合流与对应类型筛选，可进入详情 |
| M10-A | 当前身份有待发布文件和已发布媒体 | 切换身份或断开 | 内存队列清空；新媒体库按 BAP 隔离，旧已提交操作仍归原身份 |
| X01 | 320px、键盘、中英、浅深主题 | 完成上传、筛选、插入和播放 | 无页面横向溢出，焦点可见，状态不只靠颜色 |
| T01-A | 草稿没有标签 | 输入标签并按 Enter 或点击添加 | 生成 chip，保存后刷新仍存在，正文不被改写 |
| T01-B | 输入重复、空白或超过 24 个字符 | 添加标签 | 分别提示重复、为空或超长，不生成无效 chip |
| T01-C | 已有 5 个标签 | 继续输入 | 输入框禁用并说明上限；移除一个后可恢复 |
| T02-A | 草稿标签已变化 | 打开 Review 后继续修改并重新进入 | Review 展示当前草稿与当前标签，不冻结、不判断失效 |
| T03-A | 文章或媒体带标签 | 发布并打开公开详情 | 标签公开显示，点击进入对应标签结果 |
| T03-B | 标签结果包含文章和媒体 | 打开 `#/tag/:tag` | 混合列表正确，空结果与加载失败分别表达 |
| T04-A | 已发布内容有标签签名样例 | 展开 Proof | 标签签名状态独立展示，不随播放或正文签名自动推定 |
| T05-A | 已发布文章创建修订 | 修改标签并发布 | 新 Revision 使用新标签，旧版本标签保持不变 |
| S01-A | 当前 Identity 未点赞目标内容 | 确认 Like 并批准 | 生成 like 记录，按钮与计数更新，重复点击不重复提交 |
| S01-B | 当前 Identity 已点赞目标内容 | 确认 Unlike 并批准 | 生成 unlike 记录，点赞状态与计数撤回 |
| S01-C | 社交动作协议非法或同 TxID 重放 | 提交同步 | 返回对应协议/签名/归属错误；同内容重放 200，换作者 409 |
| S01-D | 目标已有社交记录 | 读取摘要 | 计数与 viewer 正确；无 viewer 时 null；读取失败 503 |
| S02-A | 当前 Identity 输入有效回复 | Review 后批准发布 | 生成带目标 TxID 的新 Post，出现在详情与回复者主页 |
| S02-B | 目标内容已有根、二级、三级评论 | 展开主页评论或打开详情 | 按 3 层展示，总数包含全部层级，三级评论可回复并显示回复对象 |
| S02-C | 旧 Reply 数据缺少评论层级字段（Mongo/夹具） | 打开目标详情 | 按根评论兼容展示；本期不新增 Mongo→PostgreSQL 迁移 |
| S02-D | 对三级评论回复 | 检查 UI 或调用模型 | UI 提供 Reply；结果按后端语义展平为同一第 2 层下的第 3 层兄弟节点，不产生第 4 层，并显示被回复对象 |
| S02-E | 根评论与子评论均有多页 | 跟随游标加载详情 | 去重后得到完整 3 层树；非法游标/limit 报错；中途失败保留已加载并提示 |
| S03-A | 当前 Identity 未转发目标内容 | 确认 Repost 并批准 | 生成 repost 记录，主页显示转发卡片，原作者与正文不变 |
| S03-B | 当前 Identity 已转发同一目标 | 再次尝试 Repost | 阻止重复转发并说明已有记录 |
| S03-C | 作者有内容与 Repost，含不可读目标 | 读取公开作者流 | 服务端合并排序；目标有原作者；不可读目标 target=null |
| S04-A | 社交动作取消或失败 | 完成对应场景 | 显示取消或真实错误，不显示虚假成功，无 unknown/恢复入口 |
| S04-B | Review 或提交后切换 Identity | 继续操作 | 未提交 Review 与输入清空；已提交操作保留在原 Identity 下 |
| S05-A | 320px、键盘、中英、浅深主题 | 完成 Like、Reply、Repost | 无页面横向溢出，焦点可见，状态不只靠颜色 |

## 11. 实施边界与顺序

确认后按以下顺序实施，每项独立验证和提交：

1. **权威文档对齐**：修改 Content 核心认知 §6.1、§10.3、§12，补独立媒体 Post 的 1.0.0 边界；更新版本清单和任务说明。
2. **媒体模型与存储**：新增 `media-model.js`，实现作者隔离、校验、IndexedDB Blob 与稳定公开引用。
3. **媒体库与上传**：新增 `media-library.jsx`，接入 `#/media`、Media 标签、上传、筛选、详情和删除保护。
4. **独立发布与公开读取**：复用 ContentPublication 与 ContentReader，接入公开主页和 MediaReader。
5. **编辑器插入与标签**：新增媒体选择 Dialog、源码/可视化插入 API、Tags 组件、标签建议、Review 当前值与公开标签结果。
6. **公开主页社交动作与评论列表**：新增社交动作模型与组件，接入 Like/Unlike、Reply、Repost、当前值确认、内容流、详情页与后端兼容的 3 层评论树。
7. **验证与版本收口**：正常/边界场景、320px、键盘、主题、实际播放、构建检查；当前原型版本 `v1.0.0-r17`，内容版本 `v1.0.0`。

主要源码接入点：`content-model.js`、`content.jsx`、`content-editor.jsx`、`content-reader.jsx`、`homepage.jsx`、`visual-editor.js`、`copy.js`、`build-prototype.mjs` 及对应检查脚本。样式优先并入现有 `content.css`，不为本版新建构建体系。

## 12. 版本策略

当前版本目标：

```text
产品版本：OwnWord 1.0.0
原型载体：v1.0.0-r17
内容版本：v1.0.0
PRD：content/设计文档-Content多媒体管理-v1.0.0-20261211-101700.md
```

不自动创建 Git tag。实施提交按原型版本规则写入 `Prototype-Version`、`Content-Version`、`PRD-Version`、`Timestamp`。现有 `v0.4.0-r22` 只作为修改前基线，不继续作为本轮交付版本。

## 13. 待确认

1. **产品范围**：胡先生已确认 v1.0.0 为唯一产品目标，范围见[v1.0.0 PRD 入口](../设计文档-OwnWord-v1.0.0-20261219-105000.md)。
2. **发布顺序**：先发布媒体，再把公开地址插入文章；不实现原子发布。
3. **公开元数据**：库标题和备注仅本地保存；公开媒体使用协议可验证信息，文章替代文本随 Markdown 签名。
4. **格式与上限**：本期实现上限为 2 MiB，MIME 白名单为 Contracts 12 种；原型 20 MiB 仅用于演示。网络/部署上限仍是外部门禁。
5. **钱包编码能力**：D3 已实测 Yours Wallet 可透传 opaque lockingScript 并执行身份哈希签名，但不原生编码 MAP/AIP/tags；ADR-002 已修订为 OwnWord 纯函数序列化、Wallet 交易执行。
6. **生产 Contracts**：Tags、Social/Comment 与媒体归档上传以已冻结的 Contracts v0.4.0 为准。

## 14. 参考

- [共有核心认知](../../../domain/核心认知-共有.md)
- [Content 核心认知](../../../domain/content/核心认知-Content.md)
- [Content 领域设计](../../../domain/content/领域设计-Content-v0.1.0-20261203-1315.md)
- [Content v0.2.0 设计](../../v0.2.0/设计文档v0.2.0-20260917-210556.md)
- [公开主页 v0.4.0 设计](../../v0.4.0/设计文档v0.4.0-个人主页-20260918.md)
- [OwnWord 设计与设计系统](../../../../../../standard/OwnWord设计与设计系统.md)
- [BitcoinSchema Post](../../../../../../reference/schema-master/schema-master/docs/social_schema.md#post)
- [BitcoinSchema Tags](../../../../../../reference/schema-master/schema-master/docs/social_schema.md#tags)
- [BitcoinSchema Social Actions](../../../../../../reference/schema-master/schema-master/docs/social_schema.md#like)
- [当前原型版本](../../../../../prototype-worktree/ownword-v0.1.0/ownword-prototype/version.json)
- [当前 S2 绑定](../../../../../prototype-worktree/ownword-v0.1.0/ownword-prototype/_d_meta.json)
