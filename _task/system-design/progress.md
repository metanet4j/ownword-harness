# 当前进展

当前事项为 `v1.0.0-r17-alignment`，状态 in-progress：r17 全原型前后端实现已完成，权威 BDD 129 条与 E2E Case ID 129/129 对应，最终全量 E2E 正在运行。`domain-sequence-diagrams-v100` 与既有 I4 事项保留待复核状态。

## 待办

- `remove-ownword-web-proxy`（not-started）：胡先生提出去掉 `ownword-web` 的 Next.js 同源 API 代理，认为它与网关类似，计划后续由网关或反向代理承接。已在 `feature_list.json` 登记；涉及 `app/api/[...path]/route.ts`、`app/api/wallet/*` 与 `OWNWORD_API_URL`、`OWNWORD_TEST_WALLET_URL`、`OWNWORD_TEST_WALLET_TOKEN` 配置，待确认移除范围与网关方案后实施。
- `v1.0.0-i4-social-comments`：Social 与评论已随 r17 对齐实现，等待胡先生复核。

## v1.0.0-r17 全原型对齐（2026-12-26）

- 胡先生批准完整后端媒体上传、三层评论均可回复、使用现有分支且不 push、不打 tag。
- 前端基线 `50f4947`，后端基线 `b336fa5`，原型 `v1.0.0-r17 / 4eb07d8`；E2E 本轮改动待提交。
- Identity、Content、Media、Artifact、Social/Comment 的 r8–r17 页面与交互已实现；媒体采用内存队列、一步发布、服务端归档与同 TxID 幂等重试。
- Content PRD、Domain、Contracts v0.4.0、前后端实现设计、时序图与 Artifact `OWB2` 口径已统一到当前实现。
- 前端 500 tests / 482 pass / 0 fail / 18 skip；后端 591 tests / 0 fail / 0 error / 1 skip；PostgreSQL 媒体归档集成 6/6。
- 权威 BDD 129 条，E2E Case ID 129/129；Playwright 212 条；协议单元测试 4/4 pass。
- 对照页 1440/390 无横向溢出、图片全部加载，axe 0 violations / 0 incomplete。
- 最终全量 E2E 运行中；Identity 可用性测试已补文件级清理，待结束后补跑受影响验收并汇总最终结果。

## 多模块完整时序梳理（2026-12-25）

- 胡先生要求并行派遣子代理整理 Artifact、Content、Relationship、Explorer、Supporting 的完整时序图；任务 `domain-sequence-diagrams-v100` 已交付，状态 needs-review。
- 交付目录：Artifact 13 份/29 图/87 链、Content 10 份/55 图/151 链、Relationship 9 份/13 图/83 链、Explorer 7 份/20 图/55 链、Supporting 12 份/23 图/70 链；加上 Identity 共 62 份文档、170 张图、538 条时序文档链接。
- 领域入口已同步：Artifact、Content、Relationship、Supporting README 增加时序图入口，新建 Explorer README，`domain/README.md` 更新 Artifact/Explorer 入口。
- 重要现状观察：Artifact live 模式 BIND/REMOVE/TRANSFER 只签名不广播、CREATE 依赖钱包 BAP basket、默认 profile 无编号/Ordinal 源、Artifact 写入口无身份门禁；Content live 准备阻断、读取口径与 Proof 固定结论、Social 无门禁；Relationship Friend 状态大小写与契约缺口、通信公钥语义、live 只签名；Explorer 库存结构不匹配、长数字编号误判与默认编号源不可用；Supporting live 准备阻断、同步门禁/幂等顺序不一致、无独立交易 Proof 接口。各模块现状观察与待确认文件列出代码依据。
- 验证：全部 6 个时序图目录 170/170 PlantUML 无头渲染通过；时序文档相对链接与锚点 538 条 0 悬空；领域 README 链接 73 条 0 悬空；表格列数一致；`feature_list.json` 可解析；`git diff --check` 通过。未运行应用、前端/后端测试、E2E、真实钱包或主网。
- 下一步：胡先生复核五个模块的时序图与现状观察，再确定流程优化项；之后恢复 I4 Social 与评论实现。

## reference 仓库更新（2026-12-24）

- 按胡先生要求更新 reference：BAP 0.3.7（`c732cfc`）、Yours Wallet 5.1.1（`ccdd6f4`）、1sat-sdk（`bd71384`，`@1sat/actions` 0.5.1）、1sat-stack（`e9ce45f`）、1sat-ordinals（`4f6d8d7`）、ts-stack（`7adb874`）。
- `1sat-sdk-yours` 保留 `be69d54`（`@1sat/actions` 0.0.235），与 Yours Wallet 5.1.1 的依赖一致；`go-sdk` 有本地未提交改动未更新；`schema-master`、`react-spectrum-main`、`xLog-dev` 等无上游锁定未更新。
- 更新 `reference/README.md`、`reference/sources.lock.json`，并在 Identity 时序图 README 4.1 增加参考版本说明。未升级 OwnWord 产品依赖，未运行上游构建或测试。

## Identity 完整时序梳理（2026-12-24）

- 胡先生要求以当前真实代码为基础，按核心认知整理 Identity 完整时序图；新增[Identity 完整时序图](<spec/domain/identity/时序图-Identity-完整流程/README.md>)，状态 needs-review。
- 范围：F-ID-01～F-ID-06，另含 ID-14 身份销毁、ID-15 链上数据归属、ID-10 账户切换与旧授权；共 11 份文档、30 张 PlantUML 图。
- 基线：前端 `feature/v1.0.0 @ 0783726`、后端 `feature/v1.0.0 @ 1b06306`、E2E `frontend/ownword-e2e @ ce7a6b0`（后端以 `mock` profile 运行）。每张图标注业务动作与唯一入口，数据库箭头写具体表名。
- 现状观察：live 扩展 `prepareWithoutBroadcast` 未开启；live 轮换只签名不广播；身份前端在 Review/钱包前不检查可用性或销毁；写入门禁只覆盖 `transactions/sync` 与 `contents/sync`；可用性维护只有直接 SQL，没有写入服务或 HTTP 管理入口；销毁验证在默认 profile 因块高为空返回 202；轮换后资料更新仍固定比较 `identity-1`；归属分散在 Content/Social、Relationship、Artifact，未统一为 `V-ID-06`；前端已写入显式 `identityKey`，与既有设计说明不一致；公开读取只读本地 DB，不查询公共 BAP 上游。
- 验证：30/30 PlantUML 以 1.2024.7 无头渲染通过；文档相对链接与锚点 82 条 0 悬空；Markdown 表格列数一致；`feature_list.json` 可解析且事项 id 唯一；`git diff --check` 通过。未重新运行应用、测试、E2E、真实钱包或主网。
- 2026-12-24 按 Yours Wallet identity 实现同步现有文档：README 增加 4.1 身份密钥派生约定；F-ID-01/02/03/04 修正 `identity-0`/`identity-1` 兄弟派生、BAP ID 由 `identity-0` 地址计算、`computeBapId` 归属 `@1sat/actions`；ID-14/15/10 补充 rootAddress/签名地址说明；现状观察新增 35-37 与 Yours Wallet 实现差异。
- 2026-12-24 补充 BAP 0.3.7 与 Yours Wallet 轮换实现对照：BAP 0.3.7 源码无轮换实现（`currentPath` 仅字段，README/PROTOCOL 仍有旧描述）；Yours Wallet 由 `@1sat/actions 0.0.235` 的 `rotateIdentity` 实现，5.1.1 UI 未调用；F-ID-04 新增 2.7 对照表，现状观察新增 38-39。
- 2026-12-24 在 Identity 核心认知 §6.1 补充后续实现对齐基线：以 Yours Wallet 5.1.1 / `@1sat/actions 0.0.235` 的 identity 实现为准，明确钱包根密钥、`identity-0`/`identity-1`/`identity-N` 兄弟派生、BAP ID、当前签名地址、首次发布与轮换、BAP basket 标签；明确 BAP 0.3.7 不实现轮换，`currentPath`/`incrementPath()` 文档不作为实现依据。
- 2026-12-24 将 `@1sat/actions` 作为实现参与方加入时序图：F-ID-01 主时序与 3.1 展示 `computeBapId` 调用钱包 `getPublicKey`；F-ID-02 3.3 展示 `executeTrackedAction` 调用 `createAction`/`signAction`；F-ID-04 2.4 展示 `applyBapAip` 调用 `createSignature`；README 4.1 说明其为浏览器上下文客户端库而非独立服务。
- 下一步：胡先生复核时序图与[现状观察与待确认](<spec/domain/identity/时序图-Identity-完整流程/现状观察与待确认-20261224-091713.md>)，确定 live 钱包执行、门禁范围、销毁链序与统一归属等优化目标。

## v1.0.0 D0 版本治理（2026-12-19）

- 基线：根 `3cc4759`、前端 `6702e4f`（截图采集时 production 构建为 `d0860bd`）、后端 `6af5d1a`、原型 `cafdbfd`、E2E `affe467`。
- 截图证据：`_task/develop-spaces/v1.0.0/evidence/d0-baseline-20261219-1030/`，覆盖原型与 production 的首页、Identity、Content、Artifact，以及原型的公开页和详情，1440/390。
- OpenAPI：`OpenApiContractTest` 1 run / 0 fail / 0 error / 0 skip，生成 25 条路由与 25 条 panorama。
- 下一步：I4 实现 Social 动作、三层评论与真实 E2E。

## Artifact BAP 归属与转移方案（2026-12-17）

- 交付[Artifact BAP 归属与转移改造方案](spec/backend/artifact/改造方案-Artifact-BAP转移与归属-20261217-171608.md)，状态 needs-review：CREATE 的创建者 BAP 为初始 owner；TRANSFER 为 BAP → BAP，复用 MAP `toBapId`；BIND 只选 Current；广播即生效，前端事件 + 后端实时确认；不做定时任务，重组待办。
- 同步更新[Artifact 核心认知](spec/domain/artifact/核心认知-Artifact.md)（ownerBapId、§7.15 转移协议、§9.4.5、§11/§12）与[领域设计](spec/domain/artifact/领域设计-Artifact-v0.1.0-20261205-145354.md)（D-AR-17、端口、事件、OQ-AR-13/14）。
- 下一步：胡先生复核方案、DDL、转移协议与待办，确认后再实施。

## Artifact 统一幂等方案与 v1.0-refactor 工作区（2026-12-16）

- 胡先生确定任务名 `v1.0-refactor`。`_task/develop-spaces` 只放任务 harness；代码 worktree 保留在 `_task/backend-worktree`、`_task/fronted-worktree`、`_task/prototype-worktree`，全部执行 `git worktree repair`。任务 harness 使用 harness-creator 初始化。
- 交付[改造方案](spec/backend/artifact/改造方案-Artifact统一幂等-20261216-171527.md)，状态 needs-review：统一 `idempotency_record` 与 `metanet4j-component-idempotency`；Artifact 删除 `artifact_operation`，同步成功统一 200、无 202；前端只组装与提交；结果页按 txid 保留。
- 方案覆盖 record-at-end、并发 DuplicateKey 处理、txid 单键假设、`transactions/sync` 历史兜底、迁移与验收；未修改业务代码、契约或 DDL。
- 下一步：胡先生复核目标、幂等表与 record-at-end，确认后建分支实施。

## Artifact 创建与绑定时序梳理（2026-12-16）

- 胡先生要求梳理 Artifact 创建与绑定的完整时序，用于后续流程优化；交付[时序图文档](spec/backend/artifact/时序图-Artifact-创建与绑定-20261216-141513.md)，状态 needs-review。
- 文档含 10 张 PlantUML 图：创建（写入门禁与 Review、钱包铭文与 SIGMA、sync 校验落库、观测回读）、绑定（资格输入、钱包双签、sync 校验与唯一约束、绑定后刷新）与失败/幂等/恢复表；基线为前端 `30a2820`、后端 `0d0a0a7`。
- 第 6 节列出 11 条现状观察：BIND 写路径跨三表无事务、`advance` 未接线、创建先广播后登记且同一 Review 不可重发、live 绑定不广播但更新投影、创建后三次观测往返、服务端未接资格与最新顺序策略、前端资格注释过期等。
- 验证：PlantUML 1.2024.7 无头渲染 10/10 通过（exit 0）；文档相对链接 6/6 可解析；未修改代码、OpenAPI、Contracts、领域/实现设计与原型。
- 下一步：胡先生复核时序与观察项，确定优化目标和优先级后再决定流程改动。

## Content 多媒体管理 1.0.0 方案（2026-12-11）

- 胡先生要求 Content 增加多媒体文件管理，版本直接作为 1.0.0。本轮交付[设计方案](spec/prd/v1.0.0/content/设计文档-Content多媒体管理-v1.0.0-20261211-101700.md)与[高保真方案页](../prototype-worktree/ownword-v0.1.0/ownword-prototype/design-proposal-media-management-v1.0.0-20261211-101700.html)，状态 needs-review；未修改业务原型或生产代码。
- 推荐范围：独立媒体库、上传与暂存、本地资料、图片/视频/音频独立发布、文章引用、统一阅读与公开主页接入；不做任意附件、剪辑转码或原子发布。
- 已识别权威边界冲突：Content 核心认知 §10.3 仍禁止扩展媒体发布编辑器，实施前需按 1.0.0 决策修订；公开标题/备注没有已验证的标准字段映射，方案默认仅本地保存。
- 验证：方案页 HTTP 200，1440/390/320 无横向溢出；搜索筛选、详情、上传弹层操作通过；样例视频 5.055s、音频 6s 实际播放；浅深色媒体网格 axe 0 violations，图片背景对比度保留人工复核。
- 下一步：胡先生确认 1.0.0 产品范围、发布顺序、公开元数据与格式上限；确认后同步核心认知并实施原型。

## Content Tags 1.0.0 方案（2026-12-11）

- 胡先生要求继续完成 BitcoinSchema Post 的 tags 原型设计。已在[1.0.0 Content 设计文档](spec/prd/v1.0.0/content/设计文档-Content多媒体管理-v1.0.0-20261211-101700.md)补充 §4.4、§6.8 与 T01–T05，并交付[高保真方案页](../prototype-worktree/ownword-v0.1.0/ownword-prototype/design-proposal-content-tags-v1.0.0-20261211-121833.html)，状态 needs-review；业务原型未修改。
- 方案将标签定义为额外的 `MAP ADD tags ... | AIP ...` 公开输出；标签不进入 Markdown 正文，不支持层级或标签管理台。
- 验证：方案页 HTTP 200，1440/390/320 无横向溢出；添加、重复拦截、5 个上限和 Review 协议预览联动通过；浅深色 Tags 编辑区 axe 均 0 violations、0 incomplete。
- 下一步：胡先生确认最多 5 个/24 字符、公开 `#/tag/:tag` 结果页和当前 Identity 标签建议；确认后实施原型。

## 公开主页社交动作 1.0.0 实现（2026-12-11）

- 胡先生要求继续设计个人主页 Repost、Reply 等并一并实现高保真原型。已在公开主页、内容详情和媒体详情接入 Like/Unlike、Reply、Repost，提交 `a5b9e33`（`v1.0.0-r1`），状态 needs-review。
- 交付[方案页](../prototype-worktree/ownword-v0.1.0/ownword-prototype/design-proposal-social-actions-v1.0.0-20261211-132123.html)与[验收对照页](../prototype-worktree/ownword-v0.1.0/ownword-prototype/visual-review-social-actions-v1.0.0-20261211-140200.html)。
- 验证：`npm run build/check` 通过；146 模型断言、社交动作生命周期与组件边界通过；浏览器走通 Unlike、Reply、Repost、重复转发拦截和连接后意图恢复；1440/390/320 无横向溢出；浅深色主页 axe 0 violations、0 incomplete。
- 下一步：胡先生按 S01–S05 验收；真实钱包、广播与主网确认未验证。

## Identity 姓名字号收敛方案（2026-12-11）

- 胡先生反馈 Identity 名称与字体偏大，显得突兀和刻意。已采集 My Identity 与公开主页的桌面/手机真实截图和计算样式，并交付[字号方案页](../prototype-worktree/ownword-v0.1.0/ownword-prototype/design-proposal-identity-name-scale-v1.0.0-20261211-215054.html)，状态 needs-review；业务原型未修改。
- 当前桌面姓名 40px 衬线 600；My Identity 手机 32px；公开主页手机 26px。胡先生已选择方案 C，实施为桌面 20px Sans/500、手机 18px、头像 48px，Review/Ready 姓名 18px Sans/500。
- 验证：`npm run build/check` 通过；1440/390/320 无横向溢出；浅深色公开主页与 My Identity axe 0 violations、0 incomplete。
- 下一步：胡先生按 Identity 方案 C 对照页验收；内容多媒体与标签原型继续实现。

## Content 媒体库与标签 1.0.0 实现（2026-12-12）

- 胡先生要求内容部分原型也实现。已完成媒体库、多文件上传、IndexedDB Blob、媒体发布、公开阅读、Markdown 媒体插入，以及 Tags 编辑、Review、公开展示与标签结果；提交 `8d95976`（`v1.0.0-r3`），状态 needs-review。
- 交付[验收对照页](../prototype-worktree/ownword-v0.1.0/ownword-prototype/visual-review-content-media-tags-v1.0.0-20261212-160100.html)。
- 验证：`npm run build/check` 通过；146 模型断言与 Content/Media/Social/Homepage/组件边界检查通过；浏览器走通三类上传、媒体发布、公开详情、文章插入、标签添加与标签结果；1440/390/320 无横向溢出；媒体库空态 axe 0 violations，标签区 0 violations、1 人工复核项。
- 已同步 Content 与共有核心认知：独立媒体 Post、Tags、Like/Unlike、Reply、Repost 纳入 1.0.0；Message、Attachment、Attestation 仍为后续能力。
- 下一步：胡先生按 Content 对照页验收；真实钱包、广播、主网与第三方 Indexer 未验证。

## 三层评论列表 1.0.0 实现（2026-12-12）

- 胡先生要求实现评论列表并参考后端评论功能。已按 `BsocialReplyDO` / `BsocialReply` 的 v0.1 模型实现根、二级、三级评论树；主页卡片可展开/收起，详情默认展示完整列表；根与二级可回复，三级只读。实现提交 `50ea111`，复核证据提交 `66784f8`（`v1.0.0-r4`），状态 needs-review。
- 交付[验收对照页](../prototype-worktree/ownword-v0.1.0/ownword-prototype/visual-review-comment-list-v1.0.0-20261212-213500.html)。
- 验证：`npm run build/check` 通过；三层树、旧数据迁移、三级展平、损坏数据防御与计数检查通过；UI 实际发布二级/三级评论，三级 Reply 按钮为 0；390/320 无横向溢出；评论列表 axe 0 violations、0 incomplete。
- 下一步：胡先生按三层评论列表对照页验收。

## Content 与评论 Review 修复（2026-12-12）

- 胡先生要求截图复核评论并修复 review 问题。已修复媒体状态同步、blob 预览与私有阅读、深链与插入、MIME、发布删除一致性、公开标题/作者快照、媒体 Tags、Published 筛选、Tags autosave/tagProof、社交去重/查询相位/回复草稿与评论卡片标题；提交 `5985f61`（`v1.0.0-r5`），状态 needs-review。
- 交付[修复验收对照页](../prototype-worktree/ownword-v0.1.0/ownword-prototype/visual-review-content-fixes-v1.0.0-20261212-230634.html)。
- 验证：`npm run build/check` 通过；146 模型断言、Content/Media/Social/Homepage/组件边界与 986 key copy 契约通过；浏览器 13 项回归通过，blob 预览、私有阅读、Media axe 三项失败复测通过；390/320 无横向溢出，Media tab 与深链 axe 0 violations。
- 下一步：胡先生按 Review 修复对照页验收。

## Artifact 原型符合性评审（2026-12-06）

- 三路只读审计（静态原型对照、浏览器并排截图、范围/设计系统）：结论 **部分符合**。
- 已落地：路由、四标签、6 值编号、S2 token、深色、门禁/写锁/Review 冻结、空/错/不可用诚实提示。
- 主要差距：工作台缺 Current 卡与两筛选、详情缺编号复制/身份入口/320 Tabs 收拢、创建缺返回/BAP/保存/离开确认/预览、选择页恒不可用、A08 无修复入口、查找仅编号；A03/A06/A08 `onSign` 为空。
- P0：工作区菜单连接/断开时 RAC 整页崩溃；已用稳定 `Menu key` 修复（前端 `298fde8`），连接/断开各 2 轮复测无异常。
- 证据：[评审报告](spec/frontend/artifact/评审报告-Artifact原型符合性-20261206-113000.md)、[截图](evidence/artifact-prototype-review-20261206/)。
- 2026-12-06 返工 A01/A04：工作台 Current 摘要/两标签/虚线空态，详情名称/身份入口/编号复制/320 Tabs；读页自动恢复会话；前端 `f1251d8`、后端 `d270544`。
- 2026-12-06 返工 A02/A03：返回/离开确认/BAP ID/保存草稿/首屏不报红；Review 图片预览；结果页业务标题与四阶段（`9597cb8`）。
- 2026-12-06 返工 A06/A08 首轮：选择页 Current/Held/返回；详情 INVALID 关联修复入口（`8adcc54`）。A08 已由 history INVALID 真实验证（`842ce1a`）；A01 名称由 MAP 解析（后端 `bcb3aa9`）。Held 已接入 `listOutputs`/1sat origin 映射（`2dc0e41`），映射与 UI smoke 已测（`f36043e`，274 tests）；选择页空态去重（`d8e465a`）。真实有 1sat 持仓夹具仍待补；A06 ready UI 与签名门禁已测（`f63cb52`）；关联身份姓名已接入（`6df8d5d`，276 tests）。

## Artifact v0.1.0 SIGMA/EF/BEEF 与 Yours parity（2026-12-06）

- 决策：CREATE 身份签名采用 SIGMA；`rawTx` 接受 raw/EF/BEEF；BIND/REMOVE 从 EF/BEEF prevout 验 owner 花费；Yours 锁定 templates 0.0.44/@bsv/sdk 2.8.11 做脚本/结构/双向验签。
- 后端：`ArtifactTransactionDecoder`、`SigmaArtifactSignatureVerifier`、CREATE 201 投影、BIND/REMOVE 201、409/422 details.reason、replaced_by；413/0/0/1、Checkstyle 0；提交 `dba541b`。
- test-java：18 条真实交易 fixture、HTTP 18/18、DB 7/7、自检 65/65；提交 `d519e08`（分支 `feature/artifact-v010-e2e`，未推送）。
- parity：1/1、19/19 checks；脚本 199B/314B 逐字节一致、结构一致、Node/Java 双向验签通过；原 11/11 对照不回归。
- 读侧/浏览器：CREATE 201 详情/库存/查找/内容通过，截图 `evidence/artifact-v010-sigma-20261206/shots/`。
- 未闭环：真实钱包 UI inscribe/SIGMA、编号源 SUP-10、Ordinal/内容生产源、主网；前端写入口保持门禁。
- 下一步：人工复核后更新版本清单与推送；不把外部阻塞写成通过。

## Artifact v0.1.0 实现与验收（2026-12-05）

- 契约：`spec/contracts/artifact/Contracts-Artifact-v0.1.0-20261205.md`（frozen v1）、入口 README、验收清单与 DDL；`outpoint` 自引用问题冻结为“本次花费的当前 outpoint”，核心 §7.14 已同步。
- 后端：`artifact/{domain,port,persist,adapter,app,web}`，7 条 API、4 表、`OwnWordBindingVerifier`（43 测试）、`PendingArtifactSignatureVerifier`、内容读取；OpenAPI 7→14，架构规则 24/24，Checkstyle 0，全量 373/0/0/1。
- 前端：`lib/artifact/*`、10 条路由、`ArtifactProvider`、14 组件、代理放行、草稿/图片/Journal；typecheck/lint/build 0，`npm test` 270（247/23/0），live Artifact 144/144，test-gate 270/270（0 skip），verify:tailwind 0 warning。
- E2E：18081 新构建 + PostgreSQL，受控 HTTP/DB 28/28；4 表计数 2/2/1/1；证据 `.tmp/artifact-v0.1.0/e2e/`。
- 浏览器：门禁、查找 202、详情四标签/PNG/320px/深色中文截图 `.tmp/artifact-v0.1.0/shots/`；A03/A06/A08 受钱包能力门禁，A07 禁用。
- 未验证：真实钱包 inscribe/SIGMA、编号源 SUP-10、Ordinal/内容生产源、主网；`verify:data-rac` 依赖已连接钱包的 identity/editor 屏幕，未通过。
- 下一步：人工复核实现与证据；通过后按后端/前端/根仓库分别提交，更新 `versions/v0.1.0.yaml`。

## OwnWord Binding 决策更新（2026-12-05 grilling）

用户通过 grilling 确认 Q1–Q14，设计从“Binding 待公开协议、deferred”改为“OwnWord 自定义链上协议、必须实现”：

- Q1：v0.1.0 当前里程碑接受设计完成，版本整体完成前 Artifact 实现必须通过。
- Q4/Q5/Q6：Binding 上链；独立 OP_RETURN 交易；共有核心 §5.5 登记唯一私有协议例外。
- Q7/Q8/Q9：BAP 签名 + owner 花费双证据；花费并重锁 Artifact 1-sat 输出；转移后旧 Binding 自动历史。
- Q10/Q11/Q12：v0.1.0 实现 Create/Read/Detail/Number/Current/Bind/Remove，Transfer 下放 v0.1.1；最新有效 Binding 胜出；BAP 签名覆盖 canonical 载荷，owner 花费签名覆盖整笔交易。
- Q13：编号未分配/待核实不阻塞 Current；核心 §9.4.4 资格原因由 7 类降为 5 类。
- Q14：详情新增受限内容读取，仅静态 PNG/JPEG 内联；其他类型 TYPE_ONLY。

已同步：核心 §5.5 例外、§7.14 OwnWord Binding 协议、AR-21/22、§9.4.4、§11 验收 43/44；领域/后端实现/代码结构/前端设计；决策记录 `spec/domain/artifact/决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md`。设计仍为 needs-review，Bindings 编码/验证器、编号 API、创建签名、内容读取与 Transfer 仍是开放门禁。

## Artifact 核心认知、领域设计与前后端实现设计（2026-12-05）

用户目标：基于 Artifact 原型、参考 Identity 文档集，完成核心认知、领域设计、前后端实现设计；本轮只做设计，不写业务代码，代码基线用最新 `dev`。产品目标为当前 `v0.1.0`，Artifact 属于 v0.1.0 设计范围；行为依据为历史 PRD（原 v0.3.0 命名）。

- **核心认知**：[核心认知-Artifact](spec/domain/artifact/核心认知-Artifact.md) 498 行；补齐 `F-AR-01..08`、`E-AR`/`V-AR`/`Q-AR`/`EV-AR`、`REL-06/07/08` + `REL-AR-01..03`、§9.4 六类状态、§10.4 `AR-01..20`、§11 验收（保留 2/4/5/12–15，新增 28–44）、§12 第 1、4–9 条。
- **领域设计**：[领域设计-Artifact-v0.1.0](spec/domain/artifact/领域设计-Artifact-v0.1.0-20261205-145354.md) 991 行；七维齐全，结论为本域没有可写业务聚合，OwnWord Binding 由链上协议验证后写入投影；含 `D-AR-01..16`、17 个端口、A01–A09 验收映射与 `OQ-AR-01..12`。
- **后端实现设计**：[实现设计-Artifact-读写与投影-v0.1.0](spec/domain/artifact/实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md) 520 行；覆盖同步/观测/查找/投影/重建、4 张 active 表、Binding 双签验证、受限内容读取、幂等/错误映射、验收矩阵与 `OQ-BE-AR-01..13`。
- **后端代码结构**：[代码结构设计-Artifact-v0.1.0](spec/backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md) 575 行；目标 `artifact` 包、7 条 proposed API、4 张 active 表、13 个 OQ、验收映射与测试 seam；明确当前 0 类/0 路由/0 表/0 测试。
- **前端设计**：[实现设计-Artifact-v0.1.0](spec/frontend/artifact/实现设计-Artifact-v0.1.0-20261205-145354.md) 981 行；10 条路由、14 个端口、7 条 API 消费、草稿/图片/Journal、A01–A09 流程、验收映射与 `OQ-FE-AR-01..13`。
- **两路复核**：[评审报告](spec/domain/artifact/评审报告-Artifact设计-20261205-163449.md) 记录一致性复核（4 P0/12 P1）与工程可行性复核（4 P0/9 P1）。P0 8/8 已修：错误码 400/422 冲突、同步响应缺 `status`、202 业务投影/观测诊断混用、编号当前结论取错、同步请求缺资产标识、签名证据链不可实施、Contracts 冻结未进阶段、Binding ACTIVE 自相矛盾。P1 已修或登记：编号全名/可达性、FAILED 映射、投影状态、观测 6/4 值映射、契约“权威”降为草案、OQ 映射、EV-ID-08 方向、phase 枚举、身份页注入影响、迁移表、held 组、影响面/回滚、TYPE_ONLY 偏差、network/scope、binding_id、error.details、IndexedDB seam、test vector 口径等。
- **关键收敛**：同步请求增加 `inscriptionId?/origin?/outpoint?` 与 `OrdinalQueryPort`；新增 pending `ArtifactSignatureVerifier`（未关闭前恒 UNKNOWN→202，禁止用 AIP-only `identitySignature` 冒充）；Binding 改为 OwnWord 自定义链上协议（独立 OP_RETURN、花费重锁、BAP+owner 双签、最新胜出、转移失效），`artifact_binding` active；编号不阻塞 Current；v0.1.0 不含 Transfer；`held` 改为 `listOutputs + 1sat` 适配；详情静态 PNG/JPEG 可预览。
- **入口与索引**：`domain/artifact`、`backend/artifact`、`frontend/artifact` README，`spec/README`、`domain/README`、`子域清单`、`contracts/README`、`职责结构`、`上下文映射`、Artifact 历史 PRD（原 v0.3.0 命名）链接已同步。
- **基线**：四仓均在 `dev`：根 `5dd7ce6`、原型 `7e093a0`、前端 `5892328`、后端 `280ecfe`；最新 dev 无 Artifact 业务代码、路由、表、测试。
- **校验**：六份交付与评审报告相对链接/锚点 0 悬空，表格列数一致，代码围栏/PlantUML 成对；未执行构建、测试、E2E、浏览器、OpenAPI 生成或真实链上调用。
- **未决**：OwnWord Binding 编码/版本/验证器、编号 API、创建签名/creator、内容读取安全、Transfer v0.1.1、Ordinal 上游可用性、4 张 active 表 DDL；`artifact.feature` 现有 3 个设计级场景。
- **唯一下一步**：用户复核六份设计文档、决策记录与评审报告；通过后进入 OwnWord Binding 协议编码/验证器 Contracts 冻结与实施评审；Transfer 按 v0.1.1 排期。未复核前保持 needs-review。

## Content 实现落地与验收（2026-12-04）

Content 修订单线与签名前检查已落地并完成 E2E：后端 component `b9aa262`，前端 `ownword-web` @ `0506ad2`（含 `532b43a`、`7fb08e5`，`dev`）。本文档任务只改设计、验收与状态文档；未改代码、测试、前端仓库或 E2E 仓库。

- 后端：四步单线校验、409 `REVISION_CONFLICT`/422 `REVISION_UNCHANGED`、读侧去链与本地快照 proof、TxID 重复键收敛 200/409。测试 ownword 202/0/0/1、`ArchitectureRulesTest` 18/18、Checkstyle 0、`component-bsocial` 78/78、reactor 14 模块全绿；`read-ok` 因读侧去链预期重录、其余 10 份 golden 未变。
- E2E：run `20261204-2005-content-revision-final`，11 批 81/81 通过、0 失败 0 跳过（另历史并行播种 4 条数据准备）；测试工程 `iteration-tests-java` @ `cd756e9`、`iteration-tests-python` @ `34583e4`；被测 jar sha256 `6f0a956d…`。覆盖 409/422、历史并行、ACC-09、同 TxID 并发 `[200,201]`/单行、去链读取 200 + proof null；证据 `.tmp/test-evidence/20261204-2005-content-revision-final/`。
- 前端：检查/发布/同步重试/本地 proof/Bitails/正文与历史。typecheck/lint/build 退出 0；真实 API test-gate 61/61（0 失败、0 跳过）；无 live 环境 38 通过/23 跳过；final 截图见工作区根 `.tmp/e2e-content-run/shots/final-*.png`（隔离测试钱包，页脚“广播模拟”）。
- 文档：后端实现设计 §1.3/§10.2/§11、前端实现设计头部与 §1.6/§10.2/§10.3/§11、验收清单头部/§1.3/§2/§3～§9、`content.feature` 状态注释、两份评审报告的 §9/§9.1、Content 入口与 spec README 已按最终证据同步。
- 仍未验证：真实主网广播/接收/确认；OpenAPI 持久化生成；不同作者并发同 TxID 固定 201+409（窗口内可能返回 422 `IDENTITY_MISMATCH`）；并行 conflict、同步失败与取消浏览器场景；第三方公开 Revision 协议；真实链上 proof/`blockTime`/确认数。
- 校验：相对链接 0 悬空、表格列数与代码围栏自检、`feature_list.json` 可解析、`git diff --check` 通过。
- 唯一下一步：人工复核 Content 实现、E2E 证据与文档；未复核前保持 needs-review。

## Content 设计与验收文档同步（2026-12-04）

按用户 2026-12-04 决定同步 Content 文档集，只改文档，不改代码、测试或配置；未运行单元测试、构建、E2E、浏览器或 OpenAPI 生成。

- [共有核心认知](spec/domain/核心认知-共有.md)：保留 §4 第 23 项 TxID 全局幂等；§5.4 补链上查询为支撑能力、不阻塞发布/读取、读取只读本地快照、Proof 缺失显示 `-` 或省略、异步补写；§5.5 正式登记 Content 三字段 legacy 临时例外（仅迁移关闭前、不扩展、迁移后失效）。
- [Content 核心认知](spec/domain/content/核心认知-Content.md)：§6.1/§7.5/§9.3/§10.3/§11/§12 同步发布口径、本地快照、TxID 幂等、页面语言与 `ACC-08`～`ACC-12`；`ACC-09` 第三方互通迁移后单独验收，不阻塞本轮。
- [领域设计](spec/domain/content/领域设计-Content-v0.1.0-20261203-1315.md)：§3/§6/§7 更新链上查询边界、发布/确认、Proof、TxID 幂等与 `OQ-05`/`OQ-07`；页面不显示内部关系枚举。
- [后端实现设计](spec/domain/content/实现设计-Content-读取与投影-v0.1.0-20261203-1315.md)：删除读侧 `TransactionEvidenceReader`、实时 proof 链查询与 502；Proof/确认改本地快照；同一 TxID 并发按幂等目标 200/409、不以 503 为正常结果；更新验收、影响与待确认；[后端代码结构设计](spec/backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)与 `CONTEXT` 流程同步。
- [前端实现设计](spec/frontend/content/实现设计-Content-v0.1.0-20261203-1315.md)：删除回读比较、`readback-mismatch` 与 `readbackVerified`；发布以钱包 accepted + OwnWord 写入判定，同步失败仍显示已发布并重试；Proof 缺失显示 `-` 或省略；查看链上交易固定 Bitails 外链；页面不显示内部关系名称；19 个既有测试失败修到 live 契约，验收 0 失败、0 跳过。
- [content.feature](spec/contracts/acceptance/content.feature)：15 个设计级场景；`ACC-08` 不依赖 indexer/pending；新增 Bitails 外链、TxID 幂等/并发与同步失败重试场景；标签与放行条件一致。
- [验收清单](spec/contracts/acceptance/验收清单-Content修订单线与签名前检查-20261203-1813.md)：`ACC-08`/`ACC-09`/`ACC-12`、`BE-01`～`BE-17`、`FE-01`～`FE-22`、E2E `CT-14` 及 0 失败全绿口径；未执行项逐项标注，不写成通过。
- [评审报告](spec/domain/content/评审报告-Content设计审查-20261204-0759.md) §9 更新 4 个 P0、22 个 P1 的修复状态；[spec 入口](spec/README.md)、领域/前端/后端 Content 入口与验收入口同步。第三方互通与异步补写未验证，作为已知遗留。
- 校验：相对链接 0 悬空、表格列数一致、代码围栏成对、`feature_list.json` 可解析、`git diff --check` 通过；未运行代码、测试、E2E 或 OpenAPI。
- 唯一下一步：人工复核同步后的 Content 文档集；实现仍按各设计文档的未实现项排期，不因文档同步声称已实现或已验收。


## Frontend Tailwind-first 迁移计划（2026-12-02）

用户确认目标：OwnWord 自写代码使用 Tailwind CSS，S2 控件保留官方实现。

- 新增 [Tailwind 迁移计划](spec/frontend/Tailwind迁移计划-20261202-180433.md)，覆盖目标与边界、现状、Token/变体、复杂视觉配方、内容页与编辑器例外、分阶段实施、验收、风险和待 review 决策。
- 基线：`feature/ownword-v0.2.0` @ `6f9bcca`；新 worktree `_task/fronted-worktree/ownword-v0.2.0-custom-ui`，分支 `feature/ownword-v0.2.0-custom-ui`，未安装依赖、未改代码。
- 现状统计：706 个 class token，209 个自定义类 token，497 个 utility token；`globals.css` 804 行，`content.css` 1447 行。
- 层叠取证：构建产物 utilities 从约 4716 字节开始，`.hint` 在 13230、`.dome` 在 17362，自定义规则未分层；S2 运行时 CSS 在 `@layer _.a` 到 `_.i`。
- Tailwind 4.3.3 PostCSS 探针验证 3D、mask、after、dark/zh/short 变体、Token 桥与 `@utility`；未验证 typography 插件与 v0.2 完整构建。
- 校验：feature_list.json 可解析且 id 唯一、activeItem 存在；计划文档相对链接 0 悬空、表格列数一致、代码围栏成对。未运行代码、构建或 E2E。

### 评审结果（2026-12-02）

双路子代理只读评审：技术轴 `approve with changes`，交付轴 `reject`。当前版本不能进入 Phase 0/2，需修订后复审。

- 版本治理：计划以 v0.2.0 `6f9bcca` 为基线，事项登记 `prdVersion: v0.1.0`；需拆 v0.1 Identity 与 v0.2 Content，或另立 v0.2 事项。
- S2 尺寸：`styles={fullWidth}` 不能改 `w-full`（S2 Button/TextField 排除 `className`）；需保留 `styles`、`UNSAFE_className` 或 wrapper，并逐处登记。
- 删除 `.identifier-value button`、`.editor-tools button`、`.cm-panel button` 与 44px 触控目标冲突，需先给替代方案。
- `short:fixed` 比源规则宽；源 CSS 只在 `max-height:640` 且 `max-width:650` 时固定，需改为组合变体。
- `lib/content/visual-editor.js` 注入 `markdown-body visual-surface`，不在 `app/**` 扫描范围。
- 完成标准可被“把选择器搬进 `@utility`”绕过；需登记表、数量上限和 AST 门禁。
- 验收矩阵缺 320/960/1440；Phase 0 缺 API/Mongo/钱包/env 前置；`npm test` 在缺少 API 时 skip 仍 exit 0。
- 统计口径不一致：706/497 对 720/511；S2 147 对 188+21；需 Phase 0 脚本定稿。
- 其他：`max-[650px]` 的 1px 边界、`dark` 变体不含属性持有者/portal、`[data-rac]` 断言不存在、Markdown 建议改 `@utility markdown-body`（方案 B）。

已核实：Tailwind 4.3.3 能力、层序（`_.*` 先于 `utilities`）、字节偏移、209 自定义 token、2251 行 CSS。计划修订后再复审。

### 修订（2026-12-02）

按两路评审 P0/P1 修订计划，计划 1048 行；scope 改为 v0.2.0 工程迁移（不并入 v0.1.0 Identity 目标），Markdown 采用 `@utility markdown-body`，估算 20–26 人日。

- P0：版本治理、`styles` 与 `w-full`、44px 替代、`short-narrow`、`lib/content` 注入边界、可度量门禁、执行前置、验收矩阵、统计口径均已改写。
- P1：`styles` 白名单、层序、1px 边界、dark/portal、6 处 hook 与 schema、`content.css` 比例、Phase 4/5 顺序、`[data-rac]`、风险、决策记录均已补齐。
- 新增 §10.1 preflight/种子/截图/axe/0 skip 前置，§11.2 屏幕与状态清单，§15 评审修订对照。
- 计划文档相对链接 0 悬空、26 张表列数一致、28 个代码围栏成对；未运行代码/构建/E2E。
- 待复审。

### 复审（2026-12-02）

复审 verdict：`approve with changes`。8 条 P0 已关闭；新增 8 条 P1 仍阻断 Phase 0/2。

- P0 关闭：版本治理、`styles`/`w-full`、44px 条件、`short-narrow`、`lib` 注入、`@utility` 门禁、验收前置、统计口径。
- P1-N1 层序因果写反：旧未分层 CSS 仍压过 utility，不能“先加 utility 后删”。
- P1-N2 Markdown 字号丢 `min()` 钳制：源正文 16px，计划示例 19px。
- P1-N3 短屏操作栏缺背景/内边距/负 margin，104px 未按 `form-footer` 条件化。
- P1-N4 `@layer base` 与 `editor-overrides` 例外未在门禁中锁死。
- P1-N5 客户端 `setTheme` 未同步 `<html data-color-scheme>`，portal 暗色不跟随。
- P1-N6 `.dome` 配方丢失 `button` 语义、点击和焦点。
- P1-N7 `content.css` 统计口径不可复现，`.visual-surface` 漏算。
- P1-N8 `.portrait` 固定 76px，丢动态尺寸。
- 另：`verify:tailwind` 范围、数字/行数、axe 降级、`[data-rac]` owner、Token 示例、`@keyframes`/字体变量、progress 旧结论、§15 历史表需收口。
- 结论：不能进入 Phase 0/2；先修 P1-N1～N8，再关闭用户/环境项。

### 第二轮修订（2026-12-02）

按复审 P1-N1～N8 修订计划，计划 1138 行，状态 `needs-review`，待最终复审/签收。

- N1：层序因果改为“旧未分层 CSS 优先，旧规则未删时 utility 不生效”；Phase 2/3 同 commit 删除旧规则，未分层自写规则 = 0 作为 utility 生效前置。
- N2：`@theme` 增加 `--text-ownword-body: min(var(--s2-font-size-200), 16px)`、`--text-ownword-heading: min(var(--s2-font-size-400), 20px)` 与 `--font-ownword-*`；Markdown 示例改用钳制变量，断言正文 16px、h1 24px、h2–h6 20px。
- N3：短屏操作栏补 `short:bg-*`、`short:py-3`、`short:-mb-4`、`short-narrow:px-8`、`short-narrow:py-3`、`short-narrow:mb-0`；104px 改为 `has-[.form-footer]` / `group-has` 条件；补 650×640 有/无 form-footer 断言。
- N4：`@layer base` 只允许元素选择器/`:root`/白名单伪类；`editor-overrides.css` 文件级例外，只由 `check-editor-boundary` 计数。
- N5：`setTheme` 同步 `document.documentElement.dataset.colorScheme`；补“打开 Popover 后切换主题”用例。
- N6：`.dome` 保留 `<button type="button">`、`aria-label`、`data-lit`、`focus-visible`、点击脉冲；禁止改 `div` 或 `pointer-events-none`。
- N7：`content.css` 固定三种统计口径；写入 273/793、219/695、13 media、markdown 27/71、editor 56/133、visual 20/45、并集 70/168、visual-surface 14/35、print 3；`.visual-surface` 归 overrides，20 条上限先维持。
- N8：`.portrait` 改 `size-[var(--portrait-size,76px)]`，保留 36/40/48/64/76 与短屏 56/52/42。
- P2：`verify:tailwind` 只串 4 个 `scripts/verify/check-*`；数字改 290/985、1047 行；axe 批准列为 Phase 0 前决策；`[data-rac]` 给 owner/退出条件；Token 示例改 `text-s2-*`；`@keyframes`/字体变量进 `@theme`。
- 校验：文档相对链接 0 悬空、27 张表列数一致、28 个代码围栏成对；未运行代码/构建/E2E。
- 待用户最终复审/签收；剩余阻塞为签收人、v0.2.0 环境、44px 是否本期补齐、axe 批准。

### 执行启动（2026-12-02）

用户批准按建议执行 Phase 0+1；先把 v0.1.0 Identity 重构合并到迁移分支。

- `feature/ownword-v0.2.0-custom-ui` 从 `6f9bcca` 快进到 `ebb9f6c`（`feature/identity-v0.1.0-on-v0.2.0` tip；含 `96959ea`、`ebb9f6c`），无冲突，工作区干净。
- 合并后基线变化：`globals.css` 819 行；`styles={fullWidth}` 636/648/667；`UNSAFE_className` 8 处（新增 `btn-soft` 两处）且新增 `UNSAFE_style`；`.eyebrow`/`.hint` 12px、`.flow-steps` 14px、边框 `gray-200`；计划的 706/497、6 hook、行号与映射示例需 Phase 0 重算。
- 环境：8080 Java API、5048 官方核心钱包、5041 前端、5432 PostgreSQL 可用；`.tmp/e2e-env` 为当前配置；`.local-state/frontend/ownword-v0.2.0/services.json` 的 5073/5078 不适用。
- 决议：44px 本期补齐；axe-core 批准；允许停/重启 5041；子代理执行 Phase 0+1，完成后回报，不进入 Phase 2。
- 实现权限：`npm ci`、build、start/stop 5041、改 `app/**`/`scripts/**`/`package.json`（仅 axe-core 与 `verify:tailwind`）、按阶段 commit；不改后端/钱包/领域，不 push。
- 待 Phase 0+1 结果。

### Phase 0+1 完成（2026-12-03）

- Phase 0：preflight 全 PASS；`npm ci` 683 包；class token 704（静态 659 / 模板 43 / 动态 2），自定义 208、utility 496；globals 819 行、content 1447 行；8 处 `UNSAFE_className`（7 唯一）+ 2 处 `UNSAFE_style` + 2 个 lib 注入类；48 张受控基线截图（welcome/identity/preview/review，setup/result 因钱包已有身份/禁止链上写入缺失）；axe 0；`npm test` 45/26 pass/19 既有 fail/0 skip。
- Phase 1：提交 `c01d275`；`@theme` S2 Token 桥、dark/zh/short/short-narrow/coarse 变体、`<html data-color-scheme>`、`setTheme` 同步、4 个 `check-*` + `verify:tailwind` + `axe-core@4.13.0`；typecheck/lint/build 通过；`verify:tailwind` 134 warning；axe 0；metrics 48/48 一致、截图 40/48 字节一致（8 张为 zh-CN CJK 栅格化差异，重复采集同样出现）。
- 5041 现运行本 worktree Phase 1 构建；未 push，未进入 Phase 2。
- 风险：19 个既有测试失败需在最终验收前用隔离环境或测试修正关闭；`setup` 需钱包 account 1 进入；嵌套 `@utility` 展平待 Phase 4 前验证。

### Phase 2 完成（2026-12-03）

- 提交 `db7e600`：欢迎页、setup、3D 身份卡迁 utility；删除试点旧未分层规则；`Heading` 试点开关、`Portrait` 可选 className、`data-*` 采集锚点。
- 验证：typecheck/lint/build 通过；`npm test` 45/26 pass/19 既有 fail/0 skip，无新增；`verify:tailwind` 134→115（check-tailwind 122→103、顶层声明 996→869、组件选择器 466→399、未分层 431→371、`!important` 6→5）；axe 16 次 0。
- 视觉：metrics 48/48 一致、截图 40/48 字节一致（8 张 zh-CN CJK 噪声）；setup 前后 12/12 一致；3D 拖拽/翻面/键盘/reduced-motion 通过；650/651 边界通过；CSS gzip 33.0 KB（+4.57%）。
- 5041 已重启为 Phase 2 构建（HTTP 200），钱包已恢复 account 0；未进入 Phase 3。
- 未覆盖：`result` 需链上写入；`edit` 未单独截图；200% zoom 用 640×400 等效验证。

### Phase 3 完成（2026-12-03）

- 提交 `d36cfe0`：identity/review/result/edit/preview 全量 utility；`Heading` utility 开关移除；`ownword-root` 登记 `@utility`；`UNSAFE_className` 8→4、`UNSAFE_style` 2→0；删除身份专属未分层规则。
- 验证：typecheck/lint/build 通过；`npm test` 45/26/19/0，与基线逐条一致；`verify:tailwind` 115→91（check-tailwind 103→79、声明 869→724、组件选择器 399→316、未分层 371→293、`!important` 5→1）；axe 16 次 0。
- 视觉：Phase 0 基线 metrics 48/48、截图 40/48（zh-CN CJK 噪声）；legacy 直采 60/60 metrics；28 场景计算样式 100 条差异全部归因，unexplained 0；650/651 边界、44px、复制/3D/内容门页与共享组件探针通过；CSS gzip 32.8 KB。
- 未覆盖：`result` 需链上写入；内容列表/阅读页无已发布内容（Phase 4 补种子）；200% zoom 未单独截图。
- 未进入 Phase 4。

### Phase 4 完成（2026-12-03）

- 提交 `b68f28c`（17 文件，+1948/−1528）：内容页迁 utility；`@utility markdown-body` 23/71、`reader-toc-item` 2/19、`ownword-root` 2/6（合计 96/160）；新增 `editor-overrides.css` 16 规则/41 声明；`content.css` 仅剩编辑器外层 35 规则/101 声明留 Phase 5。
- 验证：typecheck/lint/build 通过；`npm test` 45/26/19/0，无新增；`verify:tailwind` 91→28（check-tailwind 79→17、css-budget 10、layer 1、editor-boundary 0）；axe 12 次 0；非编辑器首屏 0/48 加载 editor-overrides，编辑器 28/28 加载；身份页回归 47/48 metrics（1 条 CJK 字体宽度 flake）。
- 种子：`seed-content.mjs` 固定测试密钥，authorBapId `sBuM85q3nuSd55ES5CgWDVHHjS2`；identity/post/revision 已写入；list 200/3 条；reader 因后端 live 调用 WhatsOnChain 返回 502，真实长文/TOC/打印未验证。
- 契约观察：前端 `lib/domain` sync 仍发送 `operationId`，后端只接受 `{bapId,txid,rawTx}`；记录，不在迁移内改契约。
- 未进入 Phase 5。

### Phase 5 完成（2026-12-03）

- 提交 `90afb9a`（13 文件，+1856/−331）：删除 `app/content.css`（289 行/35 规则/101 声明）；编辑器外层全量 utility；`content-editor.jsx` 类名改 `data-editor-slot` 锚点；`editor-overrides.css` 保持 16/20、41/80 未新增。
- 验证：typecheck/lint/build 通过；`npm test` 45/26/19/0，无新增；`verify:tailwind` 28→1（check-tailwind 17→0、css-budget 10→0、editor-boundary 0、layer 1）；axe 44 次 0。
- 视觉/边界：编辑器四模式 + 内容页 + 身份页 111/111 对齐，结构差异 0、未归因差异 0；en 62/62 字节一致，19 张 zh-CN 字体态差异；960/959、1280/768/360、明暗、中英；查找替换/标题菜单/表格/任务列表/离开未保存通过；非编辑器 0/111 加载 overrides，编辑器 51/51 加载。
- 未覆盖：reader 真实长文/TOC/打印仍受后端 502；内容工作区真实链路受限；200% zoom/forced-colors/data-rac 留 Phase 6；19 个既有测试失败。
- 未进入 Phase 6。

### Phase 6 完成（2026-12-03，验收有条件）

- 提交 `e024239`（11 文件，+2618/−108）：5 条未分层元素规则移入 `@layer base`；`verify:tailwind` 切 strict；新增完整矩阵/axe/data-rac/验收脚本；修复 inventory 在 content.css 删除后的崩溃。
- strict 门禁：0 warning/0 error；未登记语义类名 0、自写顶层声明 0/200、组件选择器 0、未分层规则 0、@utility 96/160、editor-overrides 16/20 & 41/80、CSS gzip 32,097 B（+1.57%）。
- 矩阵：348/348（13 状态 × 7 视口 × 明暗 × 中英，split 跳过 16）；边界 60/60；特殊 42/42；axe 48 次 0；data-rac 98 根/0 失败；200% zoom/forced-colors/reduced-motion/print 通过；Phase 5→6 受控对比 62/62 字节一致。
- 测试：45/26 pass/**19 fail**/0 skip；失败集合与迁移前逐条一致；live 与旧 mock 后端契约互不兼容，无单一后端满足；隔离 mock 试跑 32/13，未关闭，待用户裁决。
- reader：种子 tx 调 WhatsOnChain 404 → 502；失败态全矩阵验证，成功态外部阻塞；I-04 result 需真实链上写入。
- 最终：迁移实现完成；验收**不能标记全部通过**，需用户裁决测试契约、reader 成功态与 I-04 豁免。

### Phase 6b 受控夹具验收（2026-12-03）

- 提交 `abc7cc3`（4 个采集/axe/data-rac 脚本 + fixtures）与 `c2369a4`（reader 目次对比度修复）。
- reader 成功态：页面内 fetch 替身只拦 contents/versions 夹具；7 视口 × 明暗 × 中英 56 cell，924/924 断言、0 溢出；TOC/长文/表格/代码/print/44px/交互通过。
- result：IndexedDB journal 夹具写入真实状态机值；64 cell、1000/1000 断言、0 溢出。
- axe：22 runs 0 violation（reader 目次当前项 4.33:1 → `--s2-accent-color-1000` 5.67:1）；data-rac 52 断言 0 失败。
- 19 fail 契约三选项（更新测试到 live、后端加 mock、分套件豁免）见 `phase-6b/test-failures-contract-options.md`；当前仍 45/26/19/0。
- 真实 reader（主网 tx）与真实链上 result 仍外部阻塞；受控夹具视觉/a11y 缺口闭合。
- 最终：仍为有条件验收，不能标记全部通过。

### 最终验收报告与阻塞（2026-12-03）

- 报告：[Tailwind 迁移验收报告](spec/frontend/Tailwind迁移验收报告-20261203-080950.md)。
- 实现与受控验收完成：strict 0 warning、矩阵/axe/data-rac/特殊模式/视觉不变通过；迁移本身 P0 = 0。
- 验收阻塞（待用户裁决）：① 19 个 `npm test` 失败（live/mock 后端契约互不兼容；三选项见 phase-6b 契约建议）；② 真实 reader 成功态（需主网只读 txid 或接受外部阻塞）；③ I-04 真实 result（需真实链上写入或豁免）。
- 事项状态 blocked；裁决后再关闭门禁或登记例外。

## Content 前端设计归入 frontend/content（2026-12-02）

用户要求把 v0.2.0 Content 的集成核心认知与真实集成设计放到 content 中。

- `git mv` 两份文档到 [spec/frontend/content](spec/frontend/content/README.md)，新增目录入口。
- 更新 [spec 入口](spec/README.md)、[Content 入口](spec/domain/content/README.md)、[子域清单](spec/domain/子域清单.md)、[上下文映射](spec/domain/上下文映射-20261117-175100.md)、[前端 Identity 入口](spec/frontend/identity/README.md)与 feature_list 的 `output`/`cognition` 路径。
- 文档正文未改；Content 仍不在 v0.1.0 交付范围。
- 校验：`feature_list.json` 46 个事项 id 唯一、activeItem 存在；被改文档相对链接 0 悬空、表格列数一致。未运行代码或 E2E。

## v0.1.0 产品构成与冲突处理（2026-12-02）

用户要求：产品由设计文档与原型共同组成，两者冲突时向用户报告。

- `v0.1.0.yaml`（历史，Git 追溯）新增 `productBasis`：`sources` 为 `design-documents` 与 `prototype`，`conflictPolicy` 为 `report-to-user`。
- `notes` 写明设计文档与原型共同定义产品，冲突必须在实施前报告用户；删除“v0.4.0 清单保留”的旧说明。
- 未改设计正文、原型或代码；冲突处理仍以用户裁决为准。

## Identity 当前设计文档更新为 v0.1.0（2026-12-02）

用户要求把四份当前 Identity 设计从 v0.4.0 更新为 v0.1.0。

- `git mv` 四份文档并同步标题：[Identity 领域设计](spec/domain/identity/领域设计-Identity-v0.1.0-20261126-150643.md)、[Identity 代码结构设计](spec/backend/identity/代码结构设计-Identity-v0.1.0-20261126-163000.md)、[钱包与交易执行实现设计](spec/frontend/supporting/实现设计-钱包与交易执行-v0.1.0-20261118-164032.md)、[链与 Ordinal 查询实现设计](spec/backend/supporting/实现设计-链与Ordinal查询-v0.1.0-20261118-164032.md)。
- 20 份 spec 文档与 progress 的引用替换为新文件名；feature_list 的 `output` 路径同步，历史证据文字保留原文。
- `v0.1.0.yaml`（历史，Git 追溯）的 `identityDomain`、`identityBackend`、`supportingFrontend`、`supportingBackend` 路径全部有效。
- 历史 v0.4.0 文档（前端/后端领域设计、评审报告、存储分流设计）正文保留，仅路径随改名更新。
- 校验：`feature_list.json` 45 个事项 id 唯一、activeItem 存在；`versions/v0.1.0.yaml` 可解析；被改活跃文档相对链接 0 悬空、表格列数一致。未运行代码或 E2E。

## 移除 v0.4.0 版本目标（2026-12-02）

用户要求删除 `spec/versions/v0.4.0.yaml`，不再保留 v0.4.0 版本目标，当前专注 v0.1.0。

- 删除 v0.4.0 清单；[版本入口](spec/versions/README.md)改为只维护 v0.1.0。
- [spec 入口](spec/README.md)、[子域清单](spec/domain/子域清单.md)去掉 v0.4.0 目标与清单链接；子域状态表改为 v0.1.0 范围加历史模块。
- Content、Artifact、Relationship、Identity 入口改为“不属于当前 v0.1.0 目标”或去版本表述；contracts、上游接入依据、后端入口、ADR-001 的清单引用改指 v0.1.0。
- v0.4.0 命名的历史文档与 PRD 保留，只去掉目标与清单引用；评审报告中的清单链接改为“已删除”文字。
- 校验：`feature_list.json` 44 个事项 id 唯一、activeItem 存在；`versions/v0.1.0.yaml` 可解析；被改活跃文档相对链接 0 悬空、表格列数一致；历史评审报告保留既有 7 条失效链接。未运行代码或 E2E。

## Frontend Identity v0.1.0 创建/编辑/查询实现设计（2026-12-02）

用户指定前端仓库为 `frontend/ownword-web`，本期先完成身份创建、编辑、查询；设计文档放入 `spec/frontend/identity`；可用性/销毁门禁延期，Key Rotation 按 PRD 下放 v0.1.1。

- 前端 worktree：`_task/fronted-worktree/identity-v0.1.0`，分支 `feature/ownword-v0.1.0` @ `04bb127`，与 origin 同步；根仓库忽略规则已覆盖。依赖安装完成，`npm run build`、`npm run typecheck` 通过，`npm test` 10 通过 / 21 跳过 / 0 失败。构建需设置 `SWC_NATIVE_BINDING_CACHE` 与 `SWC_NATIVE_BINDING_CACHE_SKIP_SECURITY_CHECK=1`，属本机沙箱绕过。
- 新增 [Frontend Identity v0.1.0 实现设计](spec/frontend/identity/实现设计-Identity-v0.1.0-20261202-165946.md)，覆盖目标与范围、依据与冲突、路由与页面状态、端口与模块、HTTP 契约、本地对象与状态、创建/编辑/查询、账户切换与恢复、28 条 BDD 映射、现状差距和未决事项；入口 [Frontend / Identity](spec/frontend/identity/README.md) 已登记。
- 按后端 identity-refactor worktree 实际代码校准契约：`GET identities` 命中响应不含 `kind`、未命中返回 `kind=unknown`；`POST transactions/sync` 只接受 `bapId`/`txid`/`rawTx`，`Idempotency-Key` 必须等于 txid，200/201 已应用、202 未归属、409 冲突；`GET transactions/{txid}/proof` 尚未实现。
- 旧 v0.1.0 真实集成设计与生成态 OpenAPI 的 `broadcast-mock`、`operationId`、`identity-operations`、旧 `transactions/{txid}` 回执条款标记失效。当前前端 `04bb127` 的差距已列在文档 §10，包括首次创建被 `PUBLIC_IDENTITY_UNVERIFIED` 阻断。
- 原型基线按用户 2026-12-02 裁决以 `master` 为准：`dev` 的 12 个提交（v0.4.0-r1~r6）已合入 `master`（合并提交 `50d08e2`，树与 `9723962` 一致）；`v0.1.0.yaml`（历史，Git 追溯）的原型基线由 `50673d0` 更正为 `master` @ `9723962`。
- 校验：`feature_list.json` 43 个事项 id 唯一、activeItem 存在；新文档 19 条相对链接 0 悬空，表格列数一致。未运行代码、接口或 E2E。
- 按用户 2026-12-02 要求删除 4 份过时前端文档：v0.1.0 真实集成设计、v0.1.0 实现核心认知、v0.1.0 实现计划、v0.4.0 前端 Identity 实现设计。同步更新 `spec/README`、两个版本清单、子域清单、Identity 入口和两份 v0.2.0 文档中的引用；原文见 Git 历史。保留 v0.2.0 Content 设计与钱包实现设计。

## v0.1.0 Identity-only 产品目标（2026-12-02）

用户决定新建 v0.1.0 产品目标，只实现 Identity：复用 [PRD v0.1](spec/prd/v0.1/设计文档v0.1.md)，v0.4.0 保留为历史目标；简化设计文档版本固定为 v0.1.0；两个事项 id 保留 `-v050` 作为稳定标识。

- 新增 `v0.1.0.yaml`（历史，Git 追溯）：`specification` 只列共有/Identity/支撑域核心认知与 Identity 设计；`artifacts` 记录原型 `50673d0`、前端 `04bb127`、后端 `2fb0f46` 的观察基线与本地验证状态；`referenceEvidence` 沿用 v0.4.0 的 Yours/SDK 锁定证据；开放门禁只保留 Identity/支撑域与用户复核。
- [简化设计 v0.1.0](spec/domain/identity/实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md) 由 v0.5.0 重命名：标题、范围与版本口径同步，proof、PostgreSQL 与内容章节保留，内容同步不纳入本目标验收。
- 13 个引用文件的旧 `v0.5.0` 文档路径与指代改为 v0.1.0；`superseded-by-v050` 改为 `superseded-by-simplified-design`；`v0.4.0` 历史事实不改。
- [版本入口](spec/versions/README.md)与[设计入口](spec/README.md)的当前目标切到 v0.1.0，并保留 v0.4.0 历史入口；v0.4.0 manifest 与历史文档不删除。

## 公用领域文档去版本号（2026-12-02）

用户决定：`上下文映射` 与 `领域设计-支撑域` 属于跨版本公用部分，文件名去掉产品版本号；第三个公用部分尚未点名，保持原样。

- `上下文映射-v0.4.0-20261117-175100.md` → [上下文映射-20261117-175100.md](spec/domain/上下文映射-20261117-175100.md)；标题去掉 v0.4.0。
- `领域设计-支撑域-v0.4.0-20261118-141904.md` → [领域设计-支撑域-20261118-141904.md](spec/domain/supporting/领域设计-支撑域-20261118-141904.md)；标题、§2/§9/§11 改为跨版本公用表述，版本链接改到 `versions/README.md`。
- [支撑域入口](spec/domain/supporting/README.md) 同步去版本表述，并把 supporting.feature 场景数 16 修正为 18。
- 20 个引用文件、`versions/v0.1.0.yaml`、`versions/v0.4.0.yaml` 与 feature_list 的旧路径全部更新；活动文档旧文件名 0 处。
- 未改：Identity 领域设计、支撑域两份实现设计仍带 v0.4.0；第三个公用部分待用户点名。

## Identity 单一模式与简化存储（2026-12-01）

用户确认：只保留 live 一种模式；删除本地同步记录与操作查询/刷新恢复；只按 txid 幂等；删除 `projectionStatus/PENDING/202`；proof/观测实时查链；作者按 `bap_signer.address` 唯一命中；BAP ID 用 `identityKey`；删除 `identityTxids`；头像缺文件不回填；失败直接报错。

已更新文档：

- [核心认知-Identity](spec/domain/identity/核心认知-Identity.md) §6.6：BAP ID 以 `identityKey` 确定，签名地址全局唯一，删除地址歧义分支；§9.2 同步改为按 TxID 幂等。
- [简化设计 v0.1.0](spec/domain/identity/实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md)：单一 live、无同步记录、txid 幂等、实时 proof/观测、`bap_signer` 归属、删除 identityTxids。
- [领域设计](spec/domain/identity/领域设计-Identity-v0.1.0-20261126-150643.md) 删除地址歧义归属；旧 实现设计 v0.4.0（已删除，见 Git 历史） 与[代码结构设计](spec/backend/identity/代码结构设计-Identity-v0.1.0-20261126-163000.md)标记冲突条款失效。
- E2E 设计（已删除，见 Git 历史） 与验收报告标记失效/历史；用例待重写。

已确认：`/transactions/{txid}` 不恢复回执语义，改为只读 `/transactions/{txid}/proof`；proof 返回 rawTx 与链上证据，`status=unknown` 不表示未广播；前端 OperationJournal 保留。`operationId` 删除、未归属内容 202 不落库、`bap_signer.address` 唯一、旧集合直接删除。

## 平台 PostgreSQL 存储（2026-12-02）

按用户 2026-12-01 裁决把平台默认持久化切到 PostgreSQL 18.7：一个库 `bap_user`、8 张表，ownword 复用 `bap_id`/`bap_signer`/`bsocial_tx_record`；PG-only、不迁移数据、DDL 手工执行；Mongo 实现保留可选、不再默认。

- [实现设计-单一模式与简化存储 v0.1.0](spec/domain/identity/实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md)：头部标注存储引擎与 Mongo 不再默认；§2 集合/字段/索引改写为表/列/生成列/索引（`bap_id`、`bap_signer`、`bsocial_tx_record`，12 个生成列）；§2.2 作者归属与 current 地址改指 `bap_signer`；§3/§4 的集合与查询描述改为表与生成列；§6 补 E2E 已切 PG。单一 live、txid 幂等、作者归属、current 地址等行为条款不变。
- 新增[平台 PostgreSQL 存储实现设计](spec/backend/存储-PostgreSQL平台-v0.6.0-20261202-0055.md)：库表布局、ownword 映射、store-sql 窄仓储、`Postgres*` 服务与 `@Primary`、ownword 适配器、写语义（根/轮换/ALIAS、data JSON、AIP Base64）、运维（手工 DDL、无 Flyway、PG 18 `PGDATA`、库名）、兼容差异与验证证据。
- 实现与证据：ownword 141/141（1 skipped）+ Checkstyle 0；store-sql 单测 26/26 + PG 集成 23/23；component-bap 71/71；架构规则 15/15；全 reactor 23/23（`mvn -o clean package -DexcludedGroups=integration,external`，2026-12-02 06:12，04:38，HEAD `8e5f1bb`）；E2E Java HTTP 24/24、Python 18/18、Java DB 22/22；证据 `/home/haodev/ownword/.tmp/test-evidence/20261202-0045-pg-e2e-final/`；AIP 签名 Base64 修复 component `0e79644`。
- SQL 边界：用户 2026-12-02 要求“SQL 统一在 store 层收敛”，component `8e5f1bb` 已把 Mapper/Repository 收进 `metanet4j-store-sql`，`Postgres*` 服务与 ownword 只调 store 窄接口；ownword 健康探测改 `Connection.isValid(1)`，`ArchitectureRulesTest` 第 15 条禁止绕过 store 的 JDBC/MyBatis 依赖。
- 状态：两个设计文档均待人工复核（`needs-review`），事项见 `platform-postgresql-storage-design-v060` 与 `identity-single-mode-storage-simplification-v050`。

## 按 TxID 读取交易 proof（2026-12-02）

用户 2026-12-02 确认方案 A：保留前端 OperationJournal；交易证据不由前端查链，由 OwnWord 新增只读 `GET /api/v1/transactions/{txid}/proof`，按 txid 返回 rawTx、`applied` 与链上证据；不恢复旧 `/transactions/{txid}` 回执接口。

- [简化设计 v0.1.0](spec/domain/identity/实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md) §1/§4.5/§5/§6：新增 proof 路由、字段、`unknown`/502 语义、`applied` 派生与前端 journal 使用边界。
- [链查询实现设计](spec/backend/supporting/实现设计-链与Ordinal查询-v0.1.0-20261118-164032.md)：同步改为三字段；证据读取改为 proof；上游 404/无记录映射 `unknown`，不当未广播。
- [supporting.feature](spec/contracts/acceptance/supporting.feature)：新增 SUP-07 proof 场景 2 个；支撑域场景 16→18，[Acceptance README](spec/contracts/acceptance/README.md) 与 [Contracts README](spec/contracts/README.md) 同步。
- 未修改业务代码与生成态 OpenAPI；路由需在代码注解落地后由 springdoc 重新生成。待人工复核。

## Identity 存储统一与分流实现设计

实现设计-Identity-存储统一与分流（已删除，见 Git 历史）（16 章）：按设计文档模板组织，覆盖目的与代码取证、口径与 6 处计划差异、总体分流、模块拆分、开发规范、功能清单、集合/字段/索引/迁移、核心流程、接口全景、一致性/幂等/事务、9 条决策、影响面与 P0、验收映射、10 项待确认与阶段门槛。

- 装配：用户 2026-11-27 选择 V2（复用 `MongoStoreBapDtoHandler` 与 `MongoBsocialService`）；ES/MySQL 只做最小解耦——删 `BapDtoHandlerAbstract` 未使用的 ES 注入、`@Transactional` 移回 MySQL Handler、OwnWord POM 排除 `store-sql`/`store-search`，运行期只依赖 Mongo。
- 数据面：身份写 `bap_id`（根地址/签名者/ALIAS 资料），内容与头像写 `bsocial`（头像含 `asset` 子文档 + 本地文件 + `publicUrl`）；控制面回执、`chain_events`、操作记录保留。
- 幂等：所有数据面写入用字段级 upsert，禁止整文档 replace；根 ID 三步幂等、signer 单次 pipeline 去重、ALIAS upsert；`projectionStatus` 作为内部字段并加入 `INTERNAL_FIELDS`。
- 计划差异已登记：混合路线改 V2、`proof` 不落库、模式隔离改库级、`bap_record` 本期不写、内容只写已归属记录、去掉冗余唯一索引；每项写明理由与确认入口。
- 范围收敛：用户 2026-11-27 裁决“读只查本地，未命中也不查 live；live 只用于和链上数据交互，作为支撑域”；`OQ-S-03/04/05/06/08` 关闭（本地唯一数据源与写入方、live 不参与读路径、无 live 内容空窗、域名/TLS 延后）。保留待确认 `OQ-S-01`（依赖排除）、`OQ-S-02`（`bap_record`）、`OQ-S-07`（头像归口）、`OQ-S-09/10`。
- 验证：表格列数 0 不一致、围栏成对、相对链接 0 缺失、跨文档锚点 0 失效、`feature_list.json` 可解析；未运行代码、组件构建、契约快照、E2E 或主网验证。
- 唯一下一步：复核 `OQ-S-01/02/07`，同时开始 P1a 协议解析与分流实现（本地数据）。

历史事项 `identity-attribution-v040` 的证据保留如下。

历史事项为 `identity-attribution-v040`，状态 needs-review。已把“所有进入 OwnWord 业务模型的链上数据必须具备 identityKey 身份属性（协议显式字段或身份签名），并归属到唯一 BAP ID”写入核心认知，并明确 Identity 域是唯一的归属能力提供方；Content、Relationship、Artifact、Explorer 只消费归属结果。任务范围和证据见[feature_list.json](feature_list.json)。

## 设计文档四路评审（2026-11-27）

- 对照核心认知/领域设计/契约、代码与 MongoDB 规则、模板与写作规范、迁移与红队四路只读评审，共 40+ 条，去重后 P0 8 条、P1 10 条、P2 8 条。
- 已修：读只查本地与上游回退矛盾；未归属内容保留本地回执并 202；BAP 写入改单次 pipeline upsert（ALIAS 原始 JSON、identityEventTime、销毁序列 `"0"` 拒绝、轮换先到收敛）；`signers.address` 改非唯一索引；删除 `uk_identityKey`/`uk_asset`；live 17/18 基线；A27/A32 映射；L1–L6 图例；OQ 状态与分隔符。
- 新开：OQ-S-11~16（归属四值/签名时路径、isCurrent 一致性、sync 鉴权、契约重定基线、回滚 RPO、BAP 0.3.0 rootAddress 差异）。
- 用户 2026-11-30 裁决：读彻底不查 live；live 内容必须产出作者（OQ-S-11 成为阻塞项）；旧业务集合当作不存在。设计删除迁移、双写、影子读、回填与数据回滚，只保留单一本地集合，上线从空库开始，回滚只回代码。仍需拍板：`bap_record`、头像归口、live 作者与读本地化的契约重定基线。

## 当前产出

- [共有核心认知](spec/domain/核心认知-共有.md)与 [Identity 核心认知](spec/domain/identity/核心认知-Identity.md)：新增 `IdentityAttribution` 术语、目标 10、不变量 20/21、§5.2 归属能力、§6.4 身份属性一致性、§6.6 全链归属与 identityKey 身份属性、V-ID-06、ID-15、§10.6 责任、验收 25/26 与 §12.11。
- Identity 跨端契约（已删除，见 Git 历史）：ID-15 端责任、归属验收与 §12.11 映射。
- Identity 后端领域设计（已删除，见 Git 历史）：`AttributeChainData`、D-BE-13、§7.6 归属结果、`IdentityAttributionReader` 与 OQ-BE-07。
- 后端实现设计（已删除，见 Git 历史）：记录现有 AIP/ID/ALIAS/Post/ContentAuthors 能力与主网 `history-coverage-unknown`、协议覆盖缺口。
- [支撑域](spec/domain/supporting/领域设计-支撑域-20261118-141904.md)、[上下文映射](spec/domain/上下文映射-20261117-175100.md)：其他上下文只消费归属，不按地址/owner/creator 推断。
- OpenAPI（已删除，见 Git 历史）、[Identity BDD](spec/contracts/acceptance/identity.feature)：`attributionStatus`/`attributionBapId` 与 9 个归属场景（38 个），含显式字段一致、冲突与仅签名形式。
- [PRD v0.4.0](spec/prd/v0.4.0/设计文档v0.4.0-个人主页-20260918.md)、前端领域设计（已删除，见 Git 历史）：作者/端点只在归属通过后显示，未归属显示待核实。

## 代码现状

底层能力已有：`AipHelper.verifySign` 验签；`IdentityProtocol` 校验 BAP ID/ALIAS；`PostProtocol` 校验 Post AIP；`ContentAuthors` 从 ID 输出重建 root/轮换地址到 BapId 的映射，地址歧义返回 `null`；`ContentApi` 仅在 simulated 模式标为 verified，live 为 `history-coverage-unknown`。Social 记录的 MAP `bapID` 属显式字段，但尚未与签名归属比对；Post/Revision 无显式字段。

尚未统一：Follow/Friend 的显式 `bapID` 未与签名比对；Artifact/Binding 未接入归属；`metanet4j-component-bap` 的 `verifySig` 只按 root 地址验签，不是按签名时路径的通用验证。统一能力、显式字段一致性与主网历史覆盖登记为 §12.11/OQ-BE-07。

## 解决的问题

此前只有 OwnWord 发起的交易要求身份签名，且 Content/Relationship/Artifact 各自可能用签名地址、owner、creator 或自报 `bapId` 推断归属。现在统一为“一条链上业务数据最多一个 BapId 归属，无法验证就明确未归属”，并禁止用其他字段替代。

## 验证范围

- 修改文档相对链接与锚点可解析；OpenAPI YAML 可解析；`feature_list.json` 可解析且 30 个事项 id 唯一；Markdown 表格列数检查通过。
- 未运行真实交易向量、主网历史/checkpoint、Follow/Friend 与 Artifact 归属、浏览器或 Java/TS 运行时验证；本次仅文档。

## 文档收敛

`spec-identity-backend-doc-dedup`：删除 `spec/backend/领域设计-Identity-v0.1.0-20261117-165000.md`，后端 Identity 领域设计只保留后端领域设计（已删除，见 Git 历史）。旧草案把 TransactionSync、原交易持久化与 Profile 投影留在 Identity，与 v0.4.0 划给 Backend Transaction 的边界冲突，且缺 F-ID-06 可用性、ID-14 销毁、ID-15 全链归属，属并行结论而非历史记录。

旧草案独有内容核对后未另存：B01–B15 → [Identity BDD](spec/contracts/acceptance/identity.feature) 38 场景；INV-01~12 → 核心认知 §4/§6.6；R01–R06 → OQ-BE-01~07 与实现设计 §7；HTTP 表 → Contracts 与实现设计 §4；持久化 → 实现设计 §5；事件风暴与发布时序 → 支撑域设计 §4.2–4.4、§5、§6.1 与前端真实集成设计。原文保留于 Git 历史，`backend-identity-ddd-design-v010` 归档并指向取代文档。

## 后端领域设计重写

`backend-identity-domain-restructure`：Identity 后端领域设计（已删除，见 Git 历史）按七维模版重写，节序改为目的、结构、功能、关系、属性、状态、边界。

- 目的：`SD-01` 职责依据、支撑目标、与 Frontend Identity 分工、明确不追求。
- 结构：结构清单说明本上下文没有可写聚合，只有证据引用、可重建投影与只追加可用性记录；`D-BE-01~14`（新增 `IdentityAvailabilityView`）、稳定内核与可变策略、编号缺口。
- 功能：9 个命令、4 个查询、4 个无状态策略，每个命令含成功结果与失败分支（拒绝/取消/结果未知）。
- 关系：聚合内依附（不适用）、聚合间只读引用、上下文映射、13 个端口与分层依赖。
- 属性：识别方式、术语唯一性、8 条业务唯一约束、本地对象字段约束。
- 状态：8 层状态分开命名、证据状态图、20 条迁移责任、事件分类、操作状态与未知、归属结果四种取值。
- 边界：上下文边界、聚合边界与事务、模块归属与术语解释权、边界随六维变化。

同时修复原文档两处内部不一致：事件表补 `EV-ID-10`（端口已声明发布但事件表缺失）；`IdentityAvailabilityView` 补 `D-BE-14`。验收映射 32 条均引用 `identity.feature` 真实场景名。

## 子域清单

`subdomain-registry-v040`：新增[子域与上下文清单](spec/domain/子域清单.md)，作为 `SD-01~12` 的稳定索引。

- 子域索引：12 个子域各自的类型引用、承载上下文与设计承载；`SD-05` 无独立后端上下文，`SD-09~12` 不建 OwnWord 上下文，都写明理由。
- 上下文落点：12 个上下文逐行列出领域设计、实现设计与契约/BDD；Content、Artifact、Relationship、Reading 的前后端缺口显式登记。
- 跨域约束落点：身份签名、全链归属、可用性、销毁、编号与 Binding、模拟隔离、私钥边界、未知与不存在，只标执行与判定位置。
- 缺口：3 项待确认（`OQ-SD-01~03`）与 5 项文档缺口，均写拥有方与关闭证据。

入口同步：`spec/domain/README.md`、`spec/README.md`、上下文映射 §4 已加链接。

## 实施限制与下一步

已在 simulated 模式验证的作者归属不能提升为主网证明；主网归属在历史/checkpoint 覆盖关闭前保持 `history-coverage-unknown`。未归属数据不得进入个人主页、关系人数或身份时间线。

历史下一步：人工复核全链归属规则与 Identity 能力边界，再以各协议真实交易向量关闭 §12.11。

## Identity 领域设计合并前后端

`domain-merge-frontend-backend-v040`：[Identity 领域设计](spec/domain/identity/领域设计-Identity-v0.1.0-20261126-150643.md)由原跨端契约、前端领域设计、后端领域设计合并而成，按七维组织，一个领域一个上下文。

- 合并覆盖三份输入的全部 76 个编号与 21 个端口；本地对象统一为 `D-ID-01~21`、待确认统一为 `OQ-ID-01~13`，文末附迁移表；验收映射 A1–A46；运行位置用 `Wallet` / `OwnWord` / `Indexer` 表达，不再分前后端。
- [核心认知-共有](spec/domain/核心认知-共有.md) §5.1.2 改为 8 个领域上下文（Wallet、Identity、Content、Artifact、Relationship、Explorer、Transaction、Chain Query），§5.2 能力表按领域重写；[上下文映射](spec/domain/上下文映射-20261117-175100.md)、[子域清单](spec/domain/子域清单.md)、[Domain 入口](spec/domain/README.md)、[spec 入口](spec/README.md)同步。
- [职责结构](spec/职责结构.md) 新增“领域与代码仓库”：8 个领域由各自代码仓库实现；现有 `frontend/`、`backend/` 子仓库标为当前基线，领域仓库命名与拆分待确认。
- 原三份 Identity 设计保留原位并标注 superseded，避免断链并保留追溯；原 `核心认知.md` 标注已拆分，入口改指共有与领域核心认知。
- 验证：502 条相对链接与锚点可解析；合并文档 46 张表列数一致、6 个围栏成对；三份输入编号 0 缺失；`versions/v0.4.0.yaml` 可解析并移除前后端分册键。

历史下一步：人工评审合并后的 Identity 领域设计与 8 上下文模型，确认领域仓库命名与拆分方案。

## 文档收敛：旧 Identity 实现设计与手写 OpenAPI

`spec-remove-legacy-identity-impl-and-openapi`：按用户要求删除 `spec/backend/identity/实现设计-Identity-v0.4.0-20261117-175100.md` 与 `spec/contracts/openapi/ownword.yaml`，原文保留于 Git 历史 `cf7253f`。

- 活跃引用切到现行来源：`spec/backend/identity/README.md`、`spec/contracts/README.md`、`spec/contracts/openapi/README.md`、`spec/domain/子域清单.md`、Identity 领域设计、代码结构设计、`versions/v0.4.0.yaml`、`standard/engineering/api-design.md` 与 `standard/engineering/README.md`；契约唯一来源改为代码注解生成的 OpenAPI。
- 历史文档（Identity 20261117/20261120 领域设计、评审报告）与 `feature_list.json`、`progress.md` 及 backend-worktree 任务记录保留原文，未改写的悬空链接只存在于这些历史与过程记录中。
- 独有内容核对：可用性记录字段名 `operatorRef`、同步准入伪代码只在被删实现设计出现；概念由领域设计 `IdentityAvailabilityRecord` 与核心认知 §9.2.5/§9.2.6 覆盖，实现级细节需从 Git 历史取回。
- 验证：被改文档相对链接 0 处悬空，`versions/v0.4.0.yaml` 可解析，子域清单表格列数一致。

## 归档统一核心认知并明确协议互通性

`core-cognition-protocol-interop-v040`：原 `spec/核心认知.md` 已移入 `Archive/product/核心认知.md`，权限设为 0444，文首标记 2026-11-27 归档、过期只读；当前事实来源为共有与各领域核心认知。

- [共有核心认知](spec/domain/核心认知-共有.md)：新增 §5.5 链上协议与互通性、不变量 22、验收 27；§6.5 改为必须使用公开协议；§10.8、§13.2、§14 同步；§0 改为共有与领域分册共同构成 SSOT。Identity 核心认知 §6.4/§6.6 增加引用。
- 协议权威限定为 `reference/schema-master`、`reference/bap-master`、`reference/1sat-ordinals-master` 的文档、代码和测试数据；禁止私有前缀、MAP 字段、BAP keyword、inscription 字段；实现和测试须与上游一致，差异按缺陷处理。
- 活跃入口与引用切到新分册：AGENTS、CLAUDE、spec README、Domain 入口、上下文映射、子域清单、Contracts、Decisions、前后端 Identity 入口、v0.4.0 清单、reference README、设计总指南。
- 历史文档、评审报告、旧 PRD 与 prototype worktree 仍保留指向原路径的旧链接，未改写。

验证：被改文档新增的相对链接与锚点 0 个悬空（progress 仍保留 2 条指向已删除历史文档的旧链接）；表格列数与围栏一致；`feature_list.json` 与 `versions/v0.4.0.yaml` 可解析，事项 id 唯一。未运行代码、集成或链上验证；本次只改文档。

## 独立评审与整改

两路子代理评审：内容评审发现 1 个 P0；完整性评审未发现 P0，提出 4 个 P1。已修正：

- §5.5 补充 AIP、Sigma、BEEF、BRC-100 的适用边界；公开规范改为可核验的上游登记/定义，OwnWord 单方说明不构成公开规范；来源锁定状态改为“未登记或未重核不能称为已锁定版本”。
- 验收 27 改为可执行的独立解析器/test vector 验证；BDD Sources 改为按共有、Identity、Artifact、支撑域分册标注，并登记验收 27 尚无 BDD 场景。
- Contracts Binding 门禁改指 Artifact §12 第 4 条；交易构造边界改为“使用、委托或实现的协议相关代码”；不变量 22 去除与 §5.5 的重复；§13.2 的 Friend 引用改指 Relationship 分册。
- V6 旧链接改指核心认知分册；版本清单补 6 个领域分册；progress 当前事项与“唯一下一步”去重；技能模板旧路径同步。

Content Revision 私有 MAP 冲突已按用户裁决处理：`ownword.revision`、`ownword.rootTxid`、`ownword.previousTxid` 标记 legacy，不再扩展，不得作为新实现依据；§5.5、Content §7.5/§10.3/§12 写明迁移要求，v0.2.0 两份实现文档加 legacy 提示，ADR-002 同步标注。

Git index 仍含上一事项 staged 删除，3 份替代文档未跟踪，未做混合提交。

唯一下一步：复核 legacy 标记与迁移要求，再确定提交边界。

## Content 设计文档（2026-12-03）

- 按 Identity 当前文档集合补齐 Content：[领域设计](spec/domain/content/领域设计-Content-v0.1.0-20261203-1315.md)、[读取与投影实现设计](spec/domain/content/实现设计-Content-读取与投影-v0.1.0-20261203-1315.md)、[前端实现设计](spec/frontend/content/实现设计-Content-v0.1.0-20261203-1315.md)、[后端代码结构设计](spec/backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)。四份均 needs-review。
- 领域设计按七维组织，只引用核心认知、不复制字段；`ownword.*` 修订字段标 legacy，Revision 公开协议与媒体读取保留为待确认（OQ-01~OQ-10）。实现设计覆盖 `bsocial_tx_record`、同步投影、三条读侧路径与错误码。前端实现设计核实 `feature/ownword-v0.2.0 @ 6f9bcca`，记录四字段同步、`broadcast-mock`、已删除恢复路由等 12 项现状差距。
- 对齐 Identity 的代码结构约束：`web/app/domain/port/persist`、UseCase 一对一、`XxxReader`/`XxxRepository`、`ApiExceptionHandler`、DTO 静态 record、`ArchitectureRulesTest` 源码扫描与 `CONTEXT.md`；Identity 文档与实际实现的差异已登记。
- 更新 `domain/content`、`frontend/content`、`backend/content` 入口，`domain/README.md`、`子域清单` 与 `spec/README.md` 导航；`feature_list.json` 新增 `backend-content-code-structure-v010` 与 `content-design-docs-v010`（均 needs-review），49 个事项 id 唯一。
- 新增[评审报告](spec/domain/content/评审报告-Content-v0.1.0-20261203-1328.md)：记录 2 个 P0（前后端契约不一致、legacy Revision 仍可写入）、4 个 P1、2 个 P2 与未验证范围。
- 新增 [content.feature](spec/contracts/acceptance/content.feature)：7 个设计级 BDD 场景，覆盖核心认知 §11 第 7/8/9 项与 §7.5；`@requires-revision-protocol` 场景不作为通过证据。
- 校验：四份文档与评审报告相对链接 0 悬空，表格与代码围栏一致；未运行代码、前端测试或 E2E；不声称内容功能已实现或已验收。
- 下一步：人工复核 Content 设计文档；实现按 `content-revision-single-line` 排期。后端 P0–P4 已完成：183/0/1、快照 11/11、架构规则 18/18；E2E 64/64；证据 `.tmp/test-evidence/20261203-1437-content-p4b/`。实现符合性审计总评“有条件通过”：过程/设计符合、影响部分符合。
- 2026-12-03 修订规则裁决已落文档：单线（一个前版最多一个后继）、后到设备拒绝并保留草稿、前端打开编辑与签名前两次检查、检查失败停签、409 `REVISION_CONFLICT`、422 `REVISION_UNCHANGED`、历史并行冻结、legacy 三字段作为显式例外继续、正文页最新版、历史显示版本号与同步时间。后端实现设计、前端实现设计、领域设计、评审报告与 content.feature 已更新；实现未开始。
- v0.2.0 两份过时内容设计（真实集成设计、集成核心认知）已清理，feature_list 对应事项归档；活跃文档改指当前设计，历史追溯 Git。
- 新增[Content 修订单线与签名前检查验收清单](spec/contracts/acceptance/验收清单-Content修订单线与签名前检查-20261203-1813.md)：后端 12 项、前端 14 项、10 个 BDD 场景映射、验证命令、证据、不验收边界、影响面与回滚；当前只到设计，未执行。
- 2026-12-03 核心认知与领域设计同步：核心认知 §6.1/§7.5/§10.3/§11（新增第 10/11 项）/§12 登记单线、无变化、legacy 临时例外与并发边界；领域设计同步并保留 OQ-01~OQ-11。
- 后端与前端实现设计按 `design-doc-writing-standard` 重写：后端 692 行（总体/模块/功能/数据库/流程/接口/一致性/决策/影响/验收/待确认），前端 717 行（省略数据库与后端存储，保留本地状态、流程、接口、一致性、决策、影响、验收）；相对链接 0 悬空。
- 新增[Content 设计审查报告](spec/domain/content/评审报告-Content设计审查-20261204-0759.md)：三轴只读审查，合并为 4 个 P0、18 个 P1 与 P2；结论“部分符合”，当前不能作为实现验收基线。P0 为状态机不闭合、`incomplete`/202 前后端相反、核心 §11 第 7/8/9 项不可执行、BDD 阻塞标签与放行条件互斥。
- 2026-12-04 按审查报告修复文档：状态机闭合（`CANCELLED/FAILED→DRAFT`、`PUBLISHED` 不回退）、`incomplete`/202 统一放行、核心 §11 第 7/8/9 项补执行位、BDD 标签拆为协议验证与 legacy 例外、422/409 信封按入口拆分、事务/并发按代码事实改写、前端每次进入检查与 `readback-mismatch` 终态、验收清单重写（BE-01~16、FE-01~18、状态列、固定基线、E2E case）、技能补五类判据。未运行测试/构建/E2E/OpenAPI；仍阻塞 ACC-09 协议验证、受控 indexer、共有 §5.5 措辞、`OQ-07`、回读人工处置、前端基线失败裁决与测试工程执行 SHA。
