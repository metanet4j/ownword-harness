# Frontend / Content

- **v0.2.0 写侧增量（2026-12-17，v1.0-refactor）**：[Frontend Content v0.2.0 实现设计](实现设计-Content-v0.2.0-20261217.md)。发布改为 `POST /contents/sync`（`bapId`+`rawTx`，无 txid/operationId/Idempotency-Key），成功 200 后进入 `/content/operations/{txid}` 只读回执；删除 Operation/Journal、未决恢复与阶段机，草稿工作区、编辑器、阅读与修订不变。实现待人工复核。
- **v0.1.0 当前实现设计（已实现待复核，2026-12-04）**：[Frontend Content v0.1.0 实现设计（工作台 / 发布 / 阅读 / 修订）](实现设计-Content-v0.1.0-20261203-1315.md)。发布成功以钱包广播 accepted + OwnWord 写入为准，不做回读比较；同步失败仍显示已发布并重试；Proof/确认读本地快照，缺失显示 `-` 或省略；查看链上交易固定 Bitails 外链；页面不显示内部关系名称。实现提交 `0506ad2`（含 `532b43a`、`7fb08e5`）；typecheck/lint/build 退出 0，真实 API test-gate 61/61，后端 HTTP/DB E2E 81/81；final 截图见工作区根 `.tmp/e2e-content-run/shots/final-*.png`（隔离测试钱包）。并行 conflict、同步失败、取消浏览器场景与主网验证未执行，不声称已通过产品验收。
- **核心模型与状态**：[Content 核心认知](../../domain/content/核心认知-Content.md)与[共有核心认知](../../domain/核心认知-共有.md)；Content 领域入口见[Domain / Content](../../domain/content/README.md)。
- **后端契约**：[Content 代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)与[Content 重构计划](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md) §6。
Content 不在当前 v0.1.0 Identity-only 目标内；验收状态与实现基线以[版本清单](../../versions/v0.1.0.yaml)为准。v0.2.0 两份内容设计（集成核心认知与真实集成设计）已于 2026-12-03 清理，历史追溯 Git；当前实现设计见上文，历史文档不代表当前实现。
