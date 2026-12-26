# 实现设计：Social 与评论前端

> 状态：**needs-review（r16/r17 对齐修订）**。本文是 Social 与评论前端实现设计；产品规格见 [Content v1.0.0 PRD §6.9](../../prd/v1.0.0/content/设计文档-Content多媒体管理-v1.0.0-20261211-101700.md)，接口以 [Social Contracts v0.1.0](../../contracts/content/Contracts-Social-v0.1.0-20261219-123000.md) 为准。
> 基线：前端 `feature/v1.0.0 @ 50f4947`；原型 `4eb07d8 / v1.0.0-r17`。

## 1. 页面与组件

| 位置 | 组件/行为 |
| --- | --- |
| 公开内容卡片 | Like、Reply、Repost 紧凑图标与计数；不替代标题/预览点击 |
| 公开详情 | 完整操作按钮、评论树、回复编辑器 |
| 卡片/详情挂载 | `PublicContentRow` 摘要后挂紧凑操作区；`LoadedReader` 增加 `afterByline/afterArticle` 插槽；不新增路由 |
| 个人公开主页 | “X reposted”卡片引用原内容预览 |
| 回复者主页 | Reply 作为普通 Content 展示，并标注 Replying to |
| 评论作者 | 头像与姓名进入对应公开身份主页，显示发布时间与真实回复对象 |
| 320px | 操作区换行，评论缩进受限，无横向溢出 |

## 2. 状态与数据

- 当前态度、计数、评论树来自后端读侧；`viewerBapId` 只用于展示，可伪造，不参与授权或计数。
- Review 只展示当前 Identity、目标 TxID 与公开影响；不冻结、不比较、不判断失效。
- Reply 草稿按 `BAP + 目标 TxID` 隔离，使用独立 localStorage 键 `ownword-reply-draft:{bapId}:{targetTxid}`；不写入 Content 草稿 store，不出现在工作区草稿列表。
- Like/Unlike/Repost 不保存 Journal、rawTx、Action reference、pending target 或恢复状态。
- 钱包切换清空未提交 Review；已提交动作保留原 BAP。
- Reply 发布成功后清除对应草稿；目标内容失效时保留草稿并提示，不自动删除。

## 3. Like / Unlike

1. 点击进入 Review，显示当前态度与目标。
2. Wallet 编码标准 MAP + AIP，构造交易并广播。
3. `POST /social-actions/sync` 200 后刷新摘要。
4. 已点赞时再次点击进入 Unlike。
5. 失败显示真实错误；不自动重发。

## 4. Reply 与评论树

- 编辑器顶部显示目标内容与作者；支持 Markdown。
- 发布走 `/contents/sync`，作为新 Post 出现在目标详情与回复者主页。
- 评论列表按根评论分页，每个节点内联第一页直接子评论；`childrenNextCursor` 非空时按 `parentTxid` 继续加载。树最多 3 层：根、二级、三级均可回复。
- 对三级评论的回复展平为同一二级父节点下的三级兄弟节点，保留真实 `replyTxId` 并显示 `Replying to`，不产生第四层。
- 旧 Reply 缺字段按根评论展示。
- 评论总数包含全部层级；详情默认加载完整树，卡片展开显示摘要与入口。
- 详情循环读取根 `nextCursor` 与节点 `childrenNextCursor` 直到为空，按 TxID 去重；中途失败保留已加载节点并提示覆盖不足，不把部分树冒充完整树。

## 5. Repost

- 点击直接进入 Review，显示转发者、原作者与目标 TxID。
- 发布后主页显示“X reposted”卡片；原内容字节与作者不变。
- 公开主页消费 `/authors/{bapId}/stream` 的服务端合并流，不在前端合并两路分页。
- 同一 BAP 重复 Repost 被后端 409 拒绝，前端显示已有记录。
- 不提供撤销。

## 6. 错误与覆盖

| 情况 | 展示 |
| --- | --- |
| 写侧目标不存在 | 422 `CONTENT_NOT_FOUND`，不显示操作成功；读侧不存在仍为 404 |
| 签名/归属失败 | 422 错误码与修正说明 |
| Repost 重复 | 409 `REPOST_CONFLICT` 与已有记录提示 |
| 读取失败 | 错误与重试，不显示伪造 0 |
| 评论覆盖不足 | 显示已加载部分与覆盖提示 |
| 取消/失败 | 真实结果，无 unknown/恢复入口 |

## 7. 高保真与截图

- 沿用 r16/r17 卡片操作区、详情按钮、评论作者行、回复对象、回复编辑器与 Repost 卡片。
- 1440/390 必截；补 320、中文、深色。
- 图标按钮 44px、可访问名称、焦点可见、状态不只靠颜色。

## 8. 验收映射

- `ACC-16` → S01/S03。
- `ACC-17` → S02。
- `ACC-18` → S04/S05。
- 轮换无快照复用 D2 `ID-R01`～`ID-R03`，不新增第二套规则。

## 9. 验证

- `npm run typecheck`、`npm run lint`、`npm test`、`npm run build`。
- E2E：Like/Unlike、Reply 三层树、Repost、重复/失败、身份切换、320px。
