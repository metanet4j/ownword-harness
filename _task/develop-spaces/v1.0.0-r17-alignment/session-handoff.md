# 会话交接

## 当前状态

- r17/r18 视觉与交互、BAP 鉴权、文件域名和 E2E 验收已完成，等待胡先生人工验收。
- 胡先生于 2026-12-27 07:47 指示不要清空数据；当前受控 E2E 数据库、`.tmp/assets`、`.tmp/wallets`、`.fixtures/seed.json` 保留，不再执行 reset 或清理。
- 所有功能项保持 `needs-review`；未 push、未打 tag、未新建分支。
- Session goal：`goal-2a1403fd-9f88-482a-b082-e1bcf2a7bc9f`，revision 11，active。

## 仓库与提交

提交以各仓库最终 `git log -1` 为准。当前任务改动按仓库提交，根仓库只提交任务文档与证据入口。

- 根仓库：`dev`
- 前端：`frontend/ownword-web / feature/v1.0.0`
- 后端：`backend/metanet4j-component / feature/v1.0.0`
- E2E：`frontend/ownword-e2e / main`
- 原型：`codex/prototype-v0.1.0 @ 4ae7e88`，`v1.0.0-r18`；`.cache/`、`compare/` 为既有未跟踪目录，不要清理。

## 验证证据

- 前端：562 tests / 544 pass / 0 fail / 18 skip；typecheck、lint、build 通过。
- 后端：api-common 60/60；ownword 622 执行 / 0 failure / 0 error / 1 skip；package 15/15 SUCCESS。
- E2E：protocol 5/5；221 个用例已串行执行并通过。全量运行中出现的失败已修复并逐项复跑通过。
- 文件域名：`http://file.ownword.xyz/` 头像与媒体归档均 200。
- 复制按钮：BAP ID、Artifact Owner/Current outpoint、Homepage Share 已实际拦截 `writeText` 验证。
- 对照页：`http://127.0.0.1:4316/compare.html`
- 生产预览：`http://127.0.0.1:5092/`
- 最终报告：`doc/r17-r18视觉与BAP鉴权验收报告-20261227-080000.md`

## 保留数据与未执行项

- 当前受控 E2E 数据保留，供胡先生后续验收。
- `scripts/seed-final-volume.mts` 与 `npm run e2e:seed:final-volume` 已准备，但未执行；不要擅自 reset 或清空。
- Challenge 为单实例内存存储；多实例需共享存储。
- Media Proof 硬编码、媒体使用量仅统计草稿、发布前 Tags 无编辑入口。
- Artifact Transfer inscriptionId 仅 sessionStorage 同会话恢复。
- 280/240px 公开页头溢出、真实 API 3 个未修改路径失败、store-sql PostgreSQL 存量集成测试环境问题已登记。

## 唯一下一步

等待胡先生基于当前保留数据人工验收；不要 reset、不要清空、不要 push、不要打 tag。
