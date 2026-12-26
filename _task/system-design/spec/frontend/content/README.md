# Frontend / Content

- **2026-12-18 Review 无快照改造**：[改造说明](改造说明-Review无快照-20261218-170000.md)。Review 展示当前草稿并提交当前值；删除 `ReviewSnapshot`/`REVIEW_EXPIRED`、发布 Journal/恢复/unknown、多标签写锁/保存代数/修订预检；草稿只保留保存/读取并按 BAP 隔离；钱包切换清空当前 Review。代码已实现并合入 `dev @ d0860bd`。
- **v0.2.0 写侧增量（2026-12-17，v1.0-refactor）**：[Frontend Content v0.2.0 实现设计](实现设计-Content-v0.2.0-20261217.md)。发布改为 `POST /contents/sync`（`bapId`+`rawTx`，无 txid/operationId/Idempotency-Key），成功 200 后进入 `/content/operations/{txid}` 只读回执；删除 Operation/Journal、未决恢复与阶段机；Review 与草稿按 2026-12-18 改造说明收敛。实现待人工复核。
- **v1.0.0 媒体与 Tags（r17 对齐）**：[Content v1.0.0 前端实现设计](实现设计-Content-v1.0.0-20261219-121500.md)：已发布媒体库、内存上传队列、一步发布、服务端归档重试、文章插入、阅读、Tags、Social/Comment 与截图验收；前端基线 `feature/v1.0.0 @ 50f4947`。
- **v0.1.0 实现基线（已实现待复核，2026-12-04）**：[Frontend Content v0.1.0 实现设计（工作台 / 发布 / 阅读 / 修订）](实现设计-Content-v0.1.0-20261203-1315.md)。发布成功以钱包广播 accepted + OwnWord 写入为准，不做回读比较；Proof/确认读本地快照，缺失显示 `-` 或省略；查看链上交易固定 Bitails 外链；页面不显示内部关系名称。实现提交 `0506ad2`（含 `532b43a`、`7fb08e5`）；typecheck/lint/build 退出 0，真实 API test-gate 61/61，后端 HTTP/DB E2E 81/81；final 截图见工作区根 `.tmp/e2e-content-run/shots/final-*.png`（隔离测试钱包）。并行 conflict、同步失败、取消浏览器场景与主网验证未执行，不声称已通过产品验收。其中 Review/草稿/写锁/修订预检表述已失效，见改造说明。
- **核心模型与状态**：[Content 核心认知](../../domain/content/核心认知-Content.md)与[共有核心认知](../../domain/核心认知-共有.md)；Content 领域入口见[Domain / Content](../../domain/content/README.md)。
- **后端契约**：[Content 代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)；Content 重构计划原文档已清理，历史追溯 Git。
Content 属于当前 v1.0.0 目标；验收状态与实现基线以[版本清单](../../versions/v1.0.0.yaml)为准。媒体库、Tags、Social/Comment 的 v1.0.0 增量已实现，待胡先生复核。
