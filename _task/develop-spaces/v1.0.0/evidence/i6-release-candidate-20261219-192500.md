# I6 发布候选收口证据（2026-12-19）

## 范围

- 前后端全量单测、契约、OpenAPI、Checkstyle 与真实 PostgreSQL 集成。
- 前端 typecheck/lint/build、Tailwind 预算、S2 控件与无障碍回归。
- 本期 E2E 全量回归、验收覆盖矩阵、关键截图与外部门禁。
- 锁定设计、原型、前端、后端、E2E 观察 SHA；保持 `needs-review`，不 push、不打 tag。

## 自动化结果

| 检查 | 结果 |
| --- | --- |
| 后端全量（排除 integration/external） | 729 tests，0 fail，0 error，1 skipped |
| 真实 PostgreSQL integration | 30 pass / 0 fail / 0 skip |
| Checkstyle | 0 violations（ownword） |
| OpenAPI / 契约 | 通过；30 条路由 |
| 前端 typecheck / lint / build | 通过；lint 0 errors（2 个既有 warning） |
| 前端单测 | 469 pass / 0 fail / 18 skip |
| Tailwind / CSS / Layer / Editor boundary | 0 warning，strict 通过 |
| 补充验收（skip link、主题、404、状态播报） | 4 项通过 |
| axe + S2 data-rac E2E | 8 pass / 0 fail |
| 全量 E2E | 82 pass / 0 fail / 0 skip / 0 flaky |

前端 18 个 skip 均为既有真实 Yours Core 外部依赖用例；`verify:test-gate --require-zero-skip` 因此不通过，未伪装为 0 skip。独立 `check-data-rac.mjs` 的钱包依赖屏幕无法在匿名 E2E Web 上完整采集，改由真实钱包夹具的 Playwright S2 断言覆盖。

## 验收覆盖矩阵

| 模块 | 验收编号 | 主要证据 |
| --- | --- | --- |
| Artifact | A1–A7、A04 | `tests/artifact/rebind.spec.ts`、`transfer.spec.ts`、`transfer-boundaries.spec.ts` |
| Identity | A01–A03、Review 无快照 | `tests/identity/visual.spec.ts`、`review.spec.ts`、`wallet.spec.ts` |
| Content 媒体/Tags | M01–M10、T01–T05、X01 | `tests/content/media-tags.spec.ts`、`tests/media/` |
| Social/Comment | S01–S05、A06–A07 | `tests/social/actions.spec.ts`、`tests/geometry/public-social.spec.ts` |
| Explorer/Find | EX-01–EX-06、A08、B01–B02 | `tests/geometry/find.spec.ts`、`tests/tags/tag-results.spec.ts`、`tests/public/`、`tests/relationship/follow.spec.ts` |
| 视觉/无障碍 | 1440/390/320、中英、深浅、axe | `tests/visual/`、`tests/a11y/`、I1–I5 截图证据 |

I0 基线为 65 条 E2E；本期新增 17 条（含 I6 四条无障碍/S2 用例），最终套件 82 条。

## 外部门禁（未验证，不计通过）

- 生产 Yours Wallet SDK 锁定、执行恢复与真实浏览器扩展。
- 主网广播、生产 Indexer/relay、生产 Artifact 编号源。
- 主链 reorg、销毁证明、全链数据归属/历史覆盖、可用性维护审计。
- 生产 DDL/DBA 执行与用户人工复核。

## 截图与对照

I1–I5 已保存实现前后 1440/390/320、中文与深色证据；I6 直接引用各模块归档，不重复生成截图。
