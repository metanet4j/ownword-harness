# I3 Content 媒体与 Tags 实现证据（2026-12-19）

## 范围

- 后端：Content 双 OP_RETURN 解析、Tags AIP/投影/查询、Tags-only Revision、12 MIME/2 MiB。
- 前端：IndexedDB 媒体库、上传/发布/插入、Tags 编辑与公开展示、`/tag/{tag}`。
- E2E：媒体发布/读取、文章插入、Tags 查询与 Revision、截图。
- 提交：后端 `a133092`、前端 `d74fa82`、E2E `862a746`。

## 自动化

| 检查 | 结果 |
| --- | --- |
| 后端全量 | 717 tests，0 fail，0 error，1 skipped |
| 后端 Checkstyle / OpenAPI | 0 违规；OpenApiContractTest 通过 |
| 前端 typecheck/lint/test/build | 466 pass / 0 fail / 18 skip；lint 0 errors；build 通过 |
| Content 媒体 E2E | 1 pass / 0 fail；含 Tags-only Revision、旧版保留、删除/插入保护、320 与中英深色 |
| 全量 E2E | 69 pass / 0 fail / 0 skip / 0 flaky |

## 截图

- [媒体库空态 1440](i3-media-library-empty-1440.png) / [390](i3-media-library-empty-390.png)
- [媒体库空态 320](i3-media-library-empty-320.png) / [390 中文深色](i3-media-library-390-zh-dark.png)
- [媒体库上传后 1440](i3-media-library-uploaded-1440.png) / [390](i3-media-library-uploaded-390.png)
- [媒体 Review 1440](i3-media-review-1440.png) / [390](i3-media-review-390.png)
- [媒体阅读 1440](i3-media-reader-1440.png) / [390](i3-media-reader-390.png)
- [媒体阅读 320](i3-media-reader-320.png)
- [标签结果 1440](i3-tag-results-1440.png) / [390](i3-tag-results-390.png)

## 只读评审

- 原 5 项 P1 全部关闭，无 P0、无新增 P1。
- 重复键插入改为 `ON CONFLICT DO NOTHING`，避免外层事务中止后 503。
- 畸形 Revision、Tags 顺序/大小写未变化判定、publishing 超时自愈均已补测试。
- X01 已覆盖 320px、中文、深色与现有 axe 回归；键盘焦点专项、标签结果页中英/深浅组合未单独覆盖，登记为后续视觉验收项。

## 未验证 / 外部门禁

- 真实浏览器扩展对 2 MiB opaque script 的接受度。
- 生产 relay/反代/Indexer 的 body 与媒体覆盖限制。
- 真实媒体格式播放与第三方 Tags 解析。
