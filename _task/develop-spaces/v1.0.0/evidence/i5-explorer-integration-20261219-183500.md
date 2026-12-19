# I5 Explorer/Find 整合实现证据（2026-12-19）

## 范围

- 公开主页：作者合并流展示 Tags、Social 操作、Repost 与 Reply 标注；作者流补齐 Tags、revisionNo 与 replyTo。
- 公开标签结果：复用公开内容卡片与 Social 操作，保留标签返回上下文，后续页失败保留已加载内容。
- Find：1440 保持 960px 内容轴，身份区 48px 头像、20px/500 姓名、12px 标签；390/320 单列且无横向溢出。
- Relationship：关注状态使用具体对象名。
- 评论：三级树几何、三级只读、评论节点不重复请求 Social 摘要。

## 自动化

| 检查 | 结果 |
| --- | --- |
| 后端全量（排除 integration/external） | 729 tests，0 fail，0 error，1 skipped |
| Checkstyle | 0 violations（ownword） |
| 前端 typecheck / lint / build | 通过；lint 0 errors（2 个既有 warning） |
| 前端单测 | 469 pass / 0 fail / 18 skip |
| I5 定向 E2E | 14 pass；Find/标签/关系/视觉快照通过 |
| 全量 E2E | 78 pass / 0 fail / 0 skip / 0 flaky |

后端模块计数：idempotency 9、store-sql 65、component-bsocial 78、ownword 577。

## 截图

实现前基线：

- [Find 1440 实现前](i5-before-find-1440.png)
- [Find 390 实现前](i5-before-find-390.png)
- [标签结果 1440 实现前](i5-before-tag-1440.png)
- [标签结果 390 实现前](i5-before-tag-390.png)
- [公开作者页 1440 实现前](i5-before-public-author-1440.png)
- [公开作者页 390 实现前](i5-before-public-author-390.png)

实现后：

- [Find 1440](i5-find-1440.png)
- [Find 390](i5-find-390.png)
- [Find 320](i5-find-320.png)
- [标签结果 1440](i5-tag-results-1440.png)
- [标签结果 390](i5-tag-results-390.png)
- [公开作者页 Tags 1440](i5-public-author-tags-1440.png)
- [Repost 公开流 1440](i5-repost-stream-1440.png)
- [Repost 公开流 390](i5-repost-stream-390.png)
- [Reader 社交与评论 1440](i5-reader-1440.png)
- [Reader 社交与评论 390](i5-reader-390.png)
- [Reader 社交与评论 320](i5-reader-320.png)
- [三层评论 1440](i5-social-comments-1440.png)
- [三层评论 390](i5-social-comments-390.png)
- [三层评论 320](i5-social-comments-320.png)

## 只读评审

- P0：0。
- P1：4 项已修复并回归：Find 移动端 18px 字号；Repost 卡补原作者与返回上下文；写数据用例标记 `@write`；Tags 改为固定 seed 模块，视觉/标签用例不再现场发布。
- 同时修复 Social 计数未加载时被误判为 0 的问题，并验证作者流 Tags、revisionNo、replyTo 与评论摘要 N+1 消除。
- 残留 P2：Original by 显示完整 BAP ID、标签滚动恢复单次尝试、视觉套件依赖 tags seed 顺序。

## 未验证 / 外部门禁

- 真实第三方 Social Schema 向量。
- 生产 Indexer/relay 与真实浏览器扩展。
