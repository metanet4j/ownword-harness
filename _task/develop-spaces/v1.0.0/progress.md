# Session Progress Log

## Current State

**Last Updated:** 2026-12-21 20:00 +08:00
**Active Feature:** `i7-full-user-acceptance`
**Status:** D0 已提交 `a0af8bb`，D1–D5 与 I0–I6 已 needs-review；I7 全量用户验收 in-progress。

## What's Done

- [x] 建立 v1.0.0 harness、功能清单与验证入口。
- [x] 核实根仓库 `3cc4759`、前端 `d0860bd`、后端 `6af5d1a`、原型 `cafdbfd`、E2E `affe467`；前端 README 更新后基线 `6702e4f`，后端库存/Tags/Social DDL 提交后基线 `035fd06`。
- [x] 启动原型 4311 与 E2E 5090 预览，保存 1440/390 基线截图。
- [x] 建立 v1.0.0 版本清单与 PRD 入口，删除 v0.1.0 清单并继承未关闭门禁。
- [x] 更新共有核心认知、支撑域、Identity/Content/Supporting BDD 与 Content PRD 冲突断言。
- [x] 重新生成并校验 25 条路由 OpenAPI 快照。

## What's In Progress

- [x] D0 只读评审、最终链接/格式校验与根仓库提交（`a0af8bb`）。
- [x] D1 冻结 OWB2/Contracts/迁移/库存/轮换方案，只读评审 P0/P1 清零；后端索引 DDL 提交 `c041661`。
- [x] D2 交付 Identity 方案 C、A01–A03、profile/轮换去快照与 47 个场景，只读评审 P0=0、P1 清零。
- [x] D3 交付媒体/Tags 设计与 31 个场景，钱包 noSend 实测通过，ADR-002 已修订；Tags DDL 提交 `dac105d`。
- [x] D4 交付 Social/Comment 设计与 44 个 Content 场景，只读评审 P0/P1 清零；Social DDL 提交 `035fd06`。
- [x] D5 交付 Explorer/Find 与 E2E 设计、6 个 Explorer 场景，两轮评审 P0/P1 清零。

## What's In Progress

- [x] I0 前后端 feature/v1.0.0 分支、基线测试与 E2E reset；前端 441 pass/18 skip、后端 610 tests/0 fail/1 skip、E2E 65 pass。
- [x] I1 OWB2、密钥历史、迁移、库存与截图/E2E；后端 2230ff6、前端 d640901、E2E 2be2f59。
- [x] I2 Identity 方案 C、A01–A03、profile/轮换去快照与截图/E2E；前端 47b5d00、E2E 80769e9。
- [x] I3 Content 媒体库、上传/发布/阅读、Tags 与截图/E2E；后端 a133092、前端 d74fa82、E2E 862a746。
- [x] I4 Social 动作、三层评论、旧数据兼容与截图/E2E；后端 `b0408ce`、前端 `cfae851`、E2E `f79ee1f`，待人工复核。
- [x] I5 Explorer/Find 整合、Tags/Revision/Reply 元数据、几何与视觉验收；后端 `59ee4de`、前端 `ff52b05`、E2E `cd04ce3`，待人工复核。
- [x] I6 全量回归、真实 PostgreSQL 集成、无障碍/视觉与四仓 SHA 锁定；发布候选已交付，待人工复核。
- [x] I7 Supporting 18/18 Case。
- [x] I7 Identity 47/47 Case；整体 65/126。
- [x] I7 Artifact 11/11 Case；整体 76/126。
- [x] I7 Content 15/15 Case；整体 91/126。
- [x] I7 Media 8/8 Case；整体 99/126。
- [x] I7 Tags 8/8 Case；整体 107/126。
- [x] I7 Social/Comments 13/13 Case；整体 120/126。
- [x] I7 Explorer 6/6 Case；权威 BDD 126/126 全部通过。
- [x] 最终证据审计：126 JSON、3,240 截图、before/after SQL 与 12 组合矩阵无缺失。
- [x] 预览复核后修复阅读页正文与社交/版本/评论区内容轴不一致；前端 `0783726`，几何回归 E2E `38ad7e0`。
- [x] 按胡先生确认自托管 OFL Inter、Noto Sans SC、Noto Serif SC，移除 SimSun/Adobe Clean 可见回退并随包保留许可证；前端 `894e22c`。
- [ ] 人工复核发布候选；当前保持 needs-review。

## What's Next

1. 进入 I7 Identity 47 个 Case，从首页经真实 UI 导航执行。
2. 每个 Case 补齐 SQL 与 12 组合截图；所有问题修复后回归。
3. 126/126 完成后交付最终复核包。

## Blockers / Risks

- D1 已冻结 OWB2 目标契约；I1 实现与真实钱包能力仍开放。
- ADR-002 钱包自定义 B/MAP/AIP 能力必须在 D0/D1 取证，不支持时停止扩展。
- 原型 r7 与 Review 无快照 ADR 冲突，r8 对齐随模块设计交付。
- I4 残留 P2：作者流 revisionNo 未回填、公开流 Reply 未增加“Replying to”标注、评论节点摘要请求仍为 N+1；移交 I5 整合。

## Evidence

- `evidence/d0-baseline-20261219-1030/`：原型与 production 实现前截图、几何 JSON、浏览器会话记录。
- `evidence/i0-baseline-20261219-125000.md`：分支、前端/后端/E2E 基线结果。
- `evidence/i4-social-comments-20261219-160000.md`：I4 728 tests、前端 469 pass、E2E 71 pass、评审与实现前后截图。
- `evidence/i5-explorer-integration-20261219-183500.md`：I5 Find/标签/关系/作者流整合与几何视觉证据。
- `evidence/i6-release-candidate-20261219-192500.md`：I6 全量回归、PostgreSQL 集成、无障碍/S2、覆盖矩阵与四仓 SHA。
- `doc/全量用户验收计划-20261219-201500.md`：I7 范围、BDD、导航、SQL、截图与修复门禁。
- I7 Supporting 发现并修复 Find broadcast-mock 身份公开化 P1（前端 `5bf25a9`）；E2E `0b98e2b`。
- I7 Identity 发现并修复 Ready BAP ID/TxID 未桌面双列对齐 P1（前端 `4d4b6fc`）；E2E `d120509`。
- I7 Identity 修复本地身份 404 阻塞 setup、身份冲突缺少切换指引 P1（前端 `85caa29`）；E2E `a020e8f`。
