# 实现设计：Explorer/Find v1.0.0 整合

> 状态：**needs-review**。本文是 D5 前端实现设计；产品事实见 [Explorer 核心认知](../../domain/explorer/核心认知-Explorer.md)，接口见 Content/Social Contracts。
> 基线：前端 `feature/v1.0.0 @ 50f4947`；原型 `4eb07d8 / v1.0.0-r17`。

## 1. 路由与页面

| 路由 | 改造 |
| --- | --- |
| `/u/[bapId]` | 消费作者合并流，展示 Content/Repost、媒体、Tags、社交操作与评论入口 |
| `/read/[txid]` | 公开详情增加 Tags、SocialActions、CommentList 与媒体播放 |
| `/share/[txid]` | 与公开详情一致，不要求连接钱包 |
| `/artifacts/find` | 1440 为 960px 内容轴，390/320 满宽；结果身份区对齐原型 v1.0.0-r18 身份开放档案 |
| `/tag/[tag]` | 新增公开标签结果路由，消费 Content `tag` 查询，复用作者流卡片与社交操作 |
| `/u/[bapId]/[direction]` | Following/Followers 关系页由现有 Relationship 设计承接，Explorer 只补返回作者主页链路 |

不新增 Social/Comment 独立路由。

关系页 `/u/[bapId]/[direction]` 只复用 D2 身份摘要与 Relationship 关注/好友操作，并提供返回作者主页链路；媒体、Tags、Social 操作与评论树仍集中在作者主页和内容详情，不在关系列表重复承载。

## 2. 公开主页

- 数据源改为 `GET /authors/{bapId}/stream`，服务端合并 Content 与 Repost。
- 作者流契约/OpenAPI 归 D4 Social Contracts 与 I4；接口未就绪时复用现有 `readAuthorContents`，但不得用 mock 冒充 Repost 合并流。
- `PublicContentRow` 在摘要后挂紧凑 SocialActions 与评论入口，不包裹标题/预览链接。
- Repost 卡片显示“X reposted / Original by …”，目标不可读时保留卡片并显示原内容暂不可用。
- 媒体卡片进入现有类型筛选；Tags chips 点击进入 `/tag/{tag}`。
- 分页、筛选、滚动恢复沿用现有实现；读取失败保留已加载项并提示。

## 3. 公开详情

- `LoadedReader` 增加 `afterByline` 与 `afterArticle` 插槽。
- `afterByline`：Tags、SocialActions。
- `afterArticle`：CommentList、ReplyComposer。
- 媒体优先展示；图片完整查看，音视频用户启动、离开停止。
- 评论按根与子游标加载完整树；失败保留已加载节点并提示覆盖不足。
- Proof 保留内容签名、Tags 签名与媒体来源，不互相替代。

## 4. Find

- 页面容器 `max-w-[960px]`；1440 内容轴为 960px，390/320 满宽且无横向溢出。标题 28px/600，≤700px 为 20px，与 D2 `task-title` 断点一致。
- 表单最大 640px，输入 480px + Find 按钮。
- 结果身份区：头像 48px，姓名 20px Sans/500、行高 1.3、字距 0；标签 12px。该字号依赖 D2 Identity 字号收敛，I5 同步核对。
- BAP ID 与 Artifact 摘要桌面双列，390/320 单列；长值换行或省略并可复制完整值。
- 结果状态沿用 `FOUND/UNASSOCIATED/UNVERIFIED/NOT_FOUND/INVALID_INPUT/SERVICE_ERROR`，不新增状态。
- 未核实编号不提供未经核实的身份跳转。

## 5. 状态与本地数据

| 数据 | 来源 | 生命周期 |
| --- | --- | --- |
| 公开身份/合并流/详情 | 后端读侧 | 会话缓存，失败可重试 |
| 社交摘要/评论树 | 后端读侧 | 按 TxID 缓存，操作后刷新 |
| Tags 筛选 | URL/页面状态 | 返回列表保留 |
| Reply 草稿 | localStorage，按 BAP+目标隔离 | 发布成功清除，切换身份清空 |
| Review/操作材料 | 内存 | 刷新或切换身份清空 |

不持久化 Journal、rawTx、Review 快照或恢复入口。

## 6. 高保真与截图

- 公开主页、详情、Find、标签结果按 r17 同数据截图核对。
- 1440/390 必截；补 320、中文、深色。
- 检查 Find 960px 内容轴与 48px 结果头像、公开身份桌面 72px/移动 56px 头像、20/500 姓名、12px 元信息、44px 操作区、焦点与无横向溢出。

| 状态 | 断点 | 语言/主题 | 验证 |
| --- | --- | --- | --- |
| 加载中 | 1440/390/320 | 中英、深浅 | 骨架/状态文案不溢出 |
| 空 | 1440/390/320 | 中英、深浅 | 空态与主操作可见 |
| 失败 | 1440/390/320 | 中英、深浅 | 错误与重试，不显示伪造 0 |
| 未连接 | 1440/390/320 | 中英、深浅 | 只读内容可见，写操作门禁 |
| 未找到 | 1440/390 | 中英、深浅 | 与未核实/失败分别表达 |
| 未核实 | 1440/390 | 中英、深浅 | 不提供未经核实身份跳转 |

## 7. 验收映射

- Explorer 验收 2 → 公开主页合并流、媒体与 Tags。
- Explorer 验收 3 → 公开详情媒体/Tags/Social/Comment。
- Explorer 验收 4 → Find `EX-04` 几何与 320px。
- Explorer 验收 5 → 读取失败、空、未找到、未核实。
- Explorer 验收 1 → `EX-01`；验收 6 → `EX-06`。
- E2E 新增 `public/social.spec.ts`、`public/comments.spec.ts`、`public/tags.spec.ts`、`artifact/find.spec.ts` 扩展。

## 8. 验证

- `npm run typecheck`、`npm run lint`、`npm test`、`npm run build`。
- E2E 使用真实 API 时显式启用；模拟与真实结果分别记录。
- 视觉基线首轮人工确认后更新，不自动接受差异。

## 9. r6 整改映射

| 编号 | 页面/状态 | 验收 |
| --- | --- | --- |
| A06 | 社交操作区与标题/预览点击分离，320px 换行 | `S05-A`、`EX-03` |
| A07 | 评论列表与正文同轴，3 层缩进，三级可回复并展平为兄弟节点 | `S02-B`、`S02-D`、`EX-03` |
| A08 | Find 960px 内容轴与身份详情几何 | `EX-04` |
| B01 | 关系状态短句，使用具体对象名 | `tests/relationship/follow.spec.ts` 与关系页视觉断言 |
| B02 | 公开页头收敛，关系操作与 Details 分区 | `EX-02`、`EX-03` |

A06/A07/B02 的点击分离、同轴与页头收敛由几何/视觉断言补充，不以 Social 场景数量替代。
