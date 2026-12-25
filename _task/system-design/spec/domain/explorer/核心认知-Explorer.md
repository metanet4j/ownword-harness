# Ownword 核心认知 · Explorer

> 拆分说明：本文件由原统一核心认知（已归档只读）按领域拆出，只保留 Explorer 子域章节（原 §6.1 Explorer 与偏好、§11）；章节编号与原文一致，正文未改写。跨领域通用部分见[共有核心认知](../核心认知-共有.md)。

## 6. 功能

### 6.1 MVP

#### Explorer 与偏好

- 使用完整 BAP ID 或 `165`/`#165` 精确查找。
- BAP ID 直接解析已发布 Identity；Inscription Number 经 Artifact、Origin、Current Binding 解析 Identity。
- 默认语言为英文，可切换 `zh-CN`；用户选择持久化。
- 支持 Light 与 Dark；组件使用语义 Token，并满足 WCAG AA。
- 公开主页混合展示作者 Content 与 Repost；Content 包含 Markdown、独立媒体与 Tags，详情提供 Like/Unlike、Reply、Repost 与最多 3 层评论树。
- Find 在 1440 使用 960px 内容轴，390/320 满宽且无横向溢出；结果身份区与身份详情同字号、同间距；完整 BAP ID 与数字 ID 的结果分别表达，不把未核实编号当已找到。

## 7. 查询模型

| 编号 | 模型 | 定义 |
| --- | --- | --- |
| Q-EX-01 | PublicHomepageView | 公开身份摘要、作者合并流、类型筛选、分页与覆盖；不包含私有草稿或本地媒体库资料 |
| Q-EX-02 | FindResult | 输入原值、规范化数字、FOUND/UNASSOCIATED/UNVERIFIED/NOT_FOUND/INVALID_INPUT/SERVICE_ERROR、可核实身份与 Artifact 引用 |
| Q-EX-03 | PublicContentDetail | 公开 Content、媒体、Tags、Proof、社交摘要与评论树；读取失败不改变链上事实 |

## 8. 关系

Explorer 不拥有业务事实：Identity、Content、Artifact 与 SocialAction 由各自上下文提供可验证投影，Explorer 只组合公开读取结果。Repost 引用原 Content，不复制作者或正文；评论是 Content 的 Reply 关系。

## 9. 状态

Explorer 只有读取状态：加载中、可读、空、失败、未找到、未核实。它们不是产品状态，不改变 Identity、Content 或 Artifact 的状态；覆盖不足时保留已读内容并明确提示。

## 10. 界限

- 只展示公开可验证数据；不读取私有草稿、本地媒体标题/备注或 Review 材料。
- 不根据作者、付款地址、creator 或自报字段推断身份归属。
- 公开主页的 Repost 卡片保留原作者与原内容引用；原内容不可读时显示不可用，不伪造预览。
- 评论最多 3 层，三层均可回复，对第 3 层的回复展平为同一第 2 层下的兄弟节点并显示回复对象；读取失败不显示伪造 0 或完整树。
- 返回链路回到原公开主页/列表，保留滚动与筛选；不把浏览器历史当业务状态。

## 11. 可验证验收

| 编号 | 验收项 |
| --- | --- |
| 1 | 无 Artifact 的已发布 Identity 能被完整 BAP ID 搜索、复制并用于 Relationship。 |
| 2 | 公开主页混合展示 Content 与 Repost，媒体进入对应类型筛选，Tags 可进入公开结果。 |
| 3 | 公开详情展示独立媒体、Tags、社交摘要与 3 层评论树；资源失败不影响正文与 Proof。 |
| 4 | Find 在 1440 使用 960px 内容轴；390/320 满宽且无横向溢出，长 BAP ID 不溢出；结果身份区与身份详情字号/间距一致。 |
| 5 | 公开读取失败、未找到、未核实与空结果分别表达，不显示伪造 0 或完整覆盖。 |
| 6 | 从公开详情返回时保留原列表筛选与滚动上下文；浏览器历史不作为业务状态。 |
