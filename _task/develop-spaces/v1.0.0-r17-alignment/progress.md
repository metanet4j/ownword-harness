# 当前进展

## 2026-12-26

- 胡先生确认按 r17 全原型计划实施，并确认三项决策：完整后端媒体上传、三层评论均可回复、使用现有分支且不 push。
- 已建立 T0–T8 共 9 个任务；T0–T6 已实现并验证，等待胡先生复核，当前 T7 进行中。
- 计划文档：`doc/实施计划-v1.0.0-r17全原型对齐-20261226-121341.md`。
- 改前基准复用 r8–r17 既有证据，后续按任务补齐 production 实现前截图。
- 原型证据入口：`evidence/identity-media-redesign-20261222/`、`evidence/identity-profile-redesign-20261223/`、`evidence/my-identity-open-20261223/`、`evidence/artifact-proof-open-20261223/`、`evidence/chain-info-open-rows-20261225/`、`evidence/comment-fixes-20261226/`。
- 已冻结 Content v0.4.0 媒体归档上传契约，新增 `content_media_archive` DDL 设计（后端提交 `d56802e`）；Social 契约统一为三层均可回复。
- T1 已提交前端 `b0f5735`：统一 ChainRecord、IdentityAvatar、IdentityHomeLink，并迁移 Identity、Content、Media、Artifact 的链上信息与头像入口。typecheck、lint、build、verify:tailwind 通过；npm test 472 pass / 0 fail / 18 skip。
- T2 已提交前端 `ba85889`：My Identity 与公开身份改为 r17 开放档案布局，头像 72/56px，Stable 紧邻编号，Edit Profile 唯一强调，并修复 390px 公开页顶栏溢出。1440/390/320 截图完成；两页 390px axe 0 violations / 0 incomplete；npm test 472 pass / 0 fail / 18 skip。
- T6 已提交后端 `a0ecf74`：新增幂等媒体归档上传、FileClient 存储、作者/MIME/大小/摘要校验、归档优先读取与失败回退；OpenAPI 增加 PUT 并升级为 31 条 GET/POST/PUT 路由。ownword 590 tests / 0 fail / 0 error / 1 skip；真实 PostgreSQL integration 6/6；本轮变更文件 Checkstyle 0 violations（模块全量 54 条既有警告）。
- T3 已提交前端 `94fd207`、后端日志 `1212ad0`：内容页作者头像进入公开身份，`/media` 独立媒体库，上传后内存队列直达 Review，一次完成签名、上链、同步与服务端归档；归档失败只重试 PUT，本地保存失败只重试 IndexedDB，均不重新签名。真实链路完成两笔发布，68 字节文件归档回读一致；npm test 495 total / 477 pass / 0 fail / 18 skip，typecheck、lint、build、verify:tailwind 通过，变更文件 Checkstyle 0 violations。状态保持 `needs-review`。
- T4 已提交前端 `ba29344`：Artifact Current 与资产项去卡片，详情概览去容器和竖线，Proof 静态事实与交易记录统一为 ChainRecord，交易记录可展开；移除共享 Identifier 的重复 ARIA。npm test 496 total / 478 pass / 0 fail / 18 skip，typecheck、lint、build、verify:tailwind 通过；Proof 1440/390 axe 0 violations / 0 incomplete。状态保持 `needs-review`。
- T5 已提交前端 `249ac9d`、后端 `3a40d78`：评论 DTO 的 `targetTxid` 改为真实 `replyTxId`，三层均可回复；前端显示作者头像/姓名、公开身份导航、发布时间与 `Replying to`，三级回复保持同二级下的兄弟节点。npm test 499 total / 481 pass / 0 fail / 18 skip；ownword 590 tests / 0 fail / 0 error / 1 skip；OpenAPI、BDD 与 Checkstyle 通过。1440/390 axe 0 violations，3 个 S2 社交按钮颜色对比度未判定。状态保持 `needs-review`。
- T7 进行中：前端修复提交 `50f4947`，后端归档目录初始化修复提交 `b336fa5`。前端 500 tests / 482 pass / 0 fail / 18 skip，typecheck、lint、build、verify:tailwind 通过；后端 591 tests / 0 fail / 0 error / 1 skip，Checkstyle 0 violations。权威 BDD 已整理为 129 条，E2E Case ID 一一对应；Playwright 共 212 条用例。首轮全量因 20 分钟上限停止，45 pass / 4 fail / 161 not run；修复 Bitails 选择器后，4 个失败场景聚焦复跑 4/4 pass。最终源码全量回归运行中；回归中发现 Identity 可用性测试遗留禁用状态，已补文件级清理，待结束后补跑 Identity 验收。对照页 1440/390 无横向溢出，axe 0 violations / 0 incomplete。
- T7 文档收口：Content PRD、Domain、Contracts、前后端实现设计、Content/Artifact 时序图与 E2E 设计已统一到 r17；清理旧媒体草稿模型、三级只读、r7 基线与 `OWBAP1` 待迁移口径。`design-check`、JSON/YAML、本轮修改文档本地链接、表格、代码块与 `git diff --check` 通过；本机未安装 PlantUML，时序图仅完成文本结构检查。
