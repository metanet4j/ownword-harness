# 当前进展

## 2026-12-26

- 胡先生确认按 r17 全原型计划实施，并确认三项决策：完整后端媒体上传、三层评论均可回复、使用现有分支且不 push。
- 已建立 T0–T8 共 9 个任务；当前 T0 进行中。
- 计划文档：`doc/实施计划-v1.0.0-r17全原型对齐-20261226-121341.md`。
- 改前基准复用 r8–r17 既有证据，后续按任务补齐 production 实现前截图。
- 原型证据入口：`evidence/identity-media-redesign-20261222/`、`evidence/identity-profile-redesign-20261223/`、`evidence/my-identity-open-20261223/`、`evidence/artifact-proof-open-20261223/`、`evidence/chain-info-open-rows-20261225/`、`evidence/comment-fixes-20261226/`。
- 已冻结 Content v0.4.0 媒体归档上传契约，新增 `content_media_archive` DDL 设计（后端提交 `d56802e`）；Social 契约统一为三层均可回复。
- T1 已提交前端 `b0f5735`：统一 ChainRecord、IdentityAvatar、IdentityHomeLink，并迁移 Identity、Content、Media、Artifact 的链上信息与头像入口。typecheck、lint、build、verify:tailwind 通过；npm test 472 pass / 0 fail / 18 skip。
- T2 已提交前端 `ba85889`：My Identity 与公开身份改为 r17 开放档案布局，头像 72/56px，Stable 紧邻编号，Edit Profile 唯一强调，并修复 390px 公开页顶栏溢出。1440/390/320 截图完成；两页 390px axe 0 violations / 0 incomplete；npm test 472 pass / 0 fail / 18 skip。
