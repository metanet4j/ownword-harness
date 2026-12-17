# 当前交接

## Artifact BAP 归属与转移方案（2026-12-17）

- 交付[Artifact BAP 归属与转移改造方案](spec/backend/artifact/改造方案-Artifact-BAP转移与归属-20261217-171608.md)，状态 needs-review：CREATE 创建者 BAP 为初始 owner；TRANSFER 为 BAP → BAP，复用 MAP `toBapId`；BIND 只选 Current；广播即生效，前端事件 + 后端实时确认；不做定时任务，重组待办。
- 核心认知已更新 `ownerBapId`、§7.15 转移协议、§9.4.5 BAP 归属、§11/§12；领域设计已更新 `D-AR-17`、端口、事件、`OQ-AR-13/14`。
- 下一步：胡先生复核方案、DDL、转移协议与待办，确认后再实施。

## Artifact 统一幂等与 v1.0-refactor 工作区（2026-12-16）

- 任务 harness：`_task/develop-spaces/v1.0-refactor`（AGENTS、feature_list、progress、session-handoff、init.sh、doc）。代码 worktree 保留在 `_task/backend-worktree/refactor-v1.0/metanet4j-component`、`_task/fronted-worktree/refactor-v1.0/ownword-web`、`_task/prototype-worktree/ownword-v0.1.0/ownword-prototype`。
- 交付[改造方案](spec/backend/artifact/改造方案-Artifact统一幂等-20261216-171527.md)，状态 needs-review：统一幂等表/组件、Artifact 去 `artifact_operation`、同步 200、前端只组装提交、结果页按 txid。
- 已合入 dev：后端 artifact 最新分支 + reviewfix，前端 reviewfix；后端 reactor 513 run/0 fail/1 skip，前端 486 pass/0 fail/23 skip。
- 从合并后的 dev 建 `feature/v1.0-refactor`：backend `532bacb`、frontend `c4104f9`；原型保持 `10201c5`，未合入 dev。
- 下一步：胡先生复核方案后，在 `feature/v1.0-refactor` 上实施幂等组件与 store-sql 表，再改 Artifact 与前端。

## Artifact 创建与绑定时序梳理（2026-12-16）

- 交付[时序图文档](spec/backend/artifact/时序图-Artifact-创建与绑定-20261216-141513.md)，状态 needs-review；覆盖创建（写入门禁与 Review、钱包铭文与 SIGMA、sync 校验、观测回读）与绑定（资格、钱包双签、sync 校验与唯一约束、刷新），并列出 11 条现状观察。
- 基线：前端 `30a2820`、后端 `0d0a0a7`；PlantUML 1.2024.7 无头渲染 10/10 通过，文档相对链接 6/6 可解析；未修改代码、契约、设计文档与原型。
- 下一步：胡先生确定优化目标（一致性、交互步数或 live 广播闭环）与优先级，再决定是否调整流程。

## Content 多媒体管理 1.0.0 方案（2026-12-11）

- 已交付[设计方案](spec/prd/v1.0.0/content/设计文档-Content多媒体管理-v1.0.0-20261211-101700.md)与[高保真方案页](../prototype-worktree/ownword-v0.1.0/ownword-prototype/design-proposal-media-management-v1.0.0-20261211-101700.html)，状态 needs-review；业务原型和核心认知未修改。
- 方案推荐：媒体作为标准 Content Post 独立发布，文章引用已发布媒体；库标题/备注仅本地；图片内联，音视频链接独立媒体页。
- 待胡先生确认：1.0.0 产品范围、媒体先发布的非原子流程、公开元数据边界、格式与 20 MiB 原型上限。
- 确认后先修改 Content 核心认知 §6.1/§10.3/§12 和版本清单，再实施原型。方案页与证据位于原型 worktree 的 `evidence/media-design-20261211/`。

## Content Tags 1.0.0 方案（2026-12-11）

- 已在[1.0.0 Content 设计文档](spec/prd/v1.0.0/content/设计文档-Content多媒体管理-v1.0.0-20261211-101700.md)补充标签协议边界、编辑器/Review/公开阅读/标签结果与 T01–T05，并交付[高保真方案页](../prototype-worktree/ownword-v0.1.0/ownword-prototype/design-proposal-content-tags-v1.0.0-20261211-121833.html)，状态 needs-review；业务原型未修改。
- 待胡先生确认：最多 5 个标签/每个 24 个 Unicode 字符、公开只读 `#/tag/:tag` 结果页、标签建议仅从当前 Identity 已发布内容提取。
- 确认后实施 Content Tags 原型。证据位于原型 worktree 的 `evidence/content-tags-design-20261211/`。

## 公开主页社交动作 1.0.0 实现（2026-12-11）

- 已实现 Like/Unlike、Reply、Repost，覆盖公开主页、内容详情和媒体详情；原型提交 `a5b9e33`（`v1.0.0-r1`），状态 needs-review。
- 交付[方案页](../prototype-worktree/ownword-v0.1.0/ownword-prototype/design-proposal-social-actions-v1.0.0-20261211-132123.html)与[验收对照页](../prototype-worktree/ownword-v0.1.0/ownword-prototype/visual-review-social-actions-v1.0.0-20261211-140200.html)。
- 构建、模型、组件边界、浏览器主流程、390/320px 与浅深色 axe 均已通过；真实钱包与主网未验证。
- 下一步：胡先生按 S01–S05 验收社交动作。

## Identity 姓名字号收敛方案（2026-12-11）

- 已交付[Identity 字号方案页](../prototype-worktree/ownword-v0.1.0/ownword-prototype/design-proposal-identity-name-scale-v1.0.0-20261211-215054.html)，状态 needs-review；业务原型未修改。
- 胡先生已选择方案 C 并实施：桌面 20px Sans/500、手机 18px、头像 48px，Review/Ready 姓名 18px Sans/500；原型提交 `764eeff`（v1.0.0-r2）。
- 下一步：胡先生按 Identity 方案 C 对照页验收；内容多媒体与标签原型继续实现。

## Content 媒体库与标签 1.0.0 实现（2026-12-12）

- 已实现媒体库、多文件上传、IndexedDB Blob、媒体发布、公开阅读、Markdown 媒体插入，以及 Tags 编辑、Review、公开展示与标签结果；原型提交 `8d95976`（v1.0.0-r3），状态 needs-review。
- 交付[验收对照页](../prototype-worktree/ownword-v0.1.0/ownword-prototype/visual-review-content-media-tags-v1.0.0-20261212-160100.html)。
- 构建、模型、组件边界、浏览器主流程、390/320px 与无障碍检查已完成；真实钱包、广播、主网与第三方 Indexer 未验证。
- 下一步：胡先生按 Content 对照页验收。

## 三层评论列表 1.0.0 实现（2026-12-12）

- 已按后端 BsocialReply 的 3 层兼容模型实现评论树、主页展开入口、详情完整列表、三级只读与旧 Reply 迁移；实现提交 `50ea111`，复核证据提交 `66784f8`（v1.0.0-r4），状态 needs-review。
- 交付[验收对照页](../prototype-worktree/ownword-v0.1.0/ownword-prototype/visual-review-comment-list-v1.0.0-20261212-213500.html)。
- 构建、模型、浏览器主流程、390/320px 与评论列表 axe 均已通过。
- 下一步：胡先生按三层评论列表对照页验收。

## Content 与评论 Review 修复（2026-12-12）

- 已修复媒体、标签、社交与评论 review 缺陷；原型提交 `5985f61`（v1.0.0-r5），状态 needs-review。
- 交付[修复验收对照页](../prototype-worktree/ownword-v0.1.0/ownword-prototype/visual-review-content-fixes-v1.0.0-20261212-230634.html)。
- 构建、模型、copy 契约与浏览器回归通过；blob 预览、私有阅读、Media axe 三项失败已复测通过。
- 下一步：胡先生按 Review 修复对照页验收。

## 当前状态

当前事项 `artifact-v010-implementation`，状态 needs-review：2026-12-06 完成 CREATE SIGMA、raw/EF/BEEF、BIND/REMOVE 201 与 Yours 1Sat parity；原型符合性评审结论 **部分符合**，P0 菜单崩溃已修复；A01/A04/A02/A03 已按原型返工（前端 `f1251d8`、`9597cb8`，后端 `d270544`），A06/A08 首轮 UI 完成；A08 已由 history INVALID 验证，A01 名称已从 MAP 解析；Held 已接入 listOutputs/1sat origin 映射并补映射测试（274 tests）；A06 ready UI、关联身份姓名、inscribe 真实 201（txid 51e21f08…2005）；BIND/REMOVE 真实 201（`b2a53b6`）；Held 去重/CI origin（`8ee5e93`，305 tests）；Held ready 已用重置后的测试钱包验证（Held=1）；P1 见[评审报告](spec/frontend/artifact/评审报告-Artifact原型符合性-20261206-113000.md)。后端 413/0/0/1、Checkstyle 0；test-java HTTP 18/18、DB 7/7、自检 65/65；parity 1/1（19/19 checks，脚本/结构/双向验签）；前端 270（247/23/0）、live 144/144、test-gate 270/270；读侧与浏览器复验通过。真实钱包 UI inscribe/SIGMA、编号源、Ordinal/内容生产源与主网仍未闭环；实现待人工复核后推送。证据见[验收报告](spec/contracts/acceptance/验收报告-Artifact-v0.1.0-20261205.md)、[SIGMA 证据](evidence/artifact-v010-sigma-20261206/README.md)、[feature_list.json](feature_list.json)与[progress.md](progress.md)。此前 `frontend-tailwind-first-migration-plan` 仍为 needs-review/blocked，最终验收阻塞于 19 个测试契约、真实 reader 与 I-04 链上写入，见[Tailwind 迁移验收报告](spec/frontend/Tailwind迁移验收报告-20261203-080950.md)。

## Artifact 设计状态（2026-12-05）

- 交付：核心认知 `spec/domain/artifact/核心认知-Artifact.md`（498 行）；领域设计 `spec/domain/artifact/领域设计-Artifact-v0.1.0-20261205-145354.md`（991 行）；后端实现设计 `spec/domain/artifact/实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md`（520 行）；后端代码结构 `spec/backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md`（575 行）；前端实现设计 `spec/frontend/artifact/实现设计-Artifact-v0.1.0-20261205-145354.md`（981 行）；评审报告 `spec/domain/artifact/评审报告-Artifact设计-20261205-163449.md`。
- 基线：四仓均在 `dev`：根 `5dd7ce6`、原型 `7e093a0`、前端 `5892328`、后端 `280ecfe`；最新 dev 无 Artifact 业务代码、路由、表、测试。产品目标为当前 `v0.1.0`，Artifact 属于 v0.1.0 设计范围；行为依据为历史 PRD（原 v0.3.0 命名）。
- 结论：本域没有可写业务聚合；OwnWord Binding 是用户 2026-12-05 裁决的自定义链上协议（独立 OP_RETURN、花费重锁、BAP+owner 双签、最新胜出、转移失效），由验证器写入投影；编号不阻塞 Current；v0.1.0 不含 Transfer。7 条 API、4 张 active 表、全部路由/组件/端口均为 proposed/设计级。
- 复核：一致性 4 P0/12 P1，工程可行性 4 P0/9 P1；P0 8/8 已修，P1 已修或登记；P2 部分处理。未执行构建、测试、E2E、浏览器、OpenAPI 生成或真实链上调用。
- 未决：OwnWord Binding 编码/版本/验证器、编号 API（SUP-10）、创建签名/creator、内容读取安全、Transfer v0.1.1、Ordinal 上游可用性、4 张 active 表 DDL、`artifact.feature` 共 3 个设计级场景。
- 唯一下一步：用户复核六份设计文档、决策记录与评审报告；通过后进入 OwnWord Binding 编码/验证器 Contracts 冻结与实施评审；Transfer 按 v0.1.1 排期。未复核前保持 needs-review。


## Content 实现状态（2026-12-04）

Content 修订单线与签名前检查已落地并完成 E2E，文档已按最终证据同步：

- 后端 component `b9aa262`：四步单线校验、409 `REVISION_CONFLICT`/422 `REVISION_UNCHANGED`、读侧去链与本地快照 proof、TxID 重复键收敛 200/409。ownword 202/0/0/1、Checkstyle 0、`component-bsocial` 78/78、reactor 14 模块全绿；`read-ok` 因读侧去链重录、其余 10 份 golden 未变。
- E2E：run `20261204-2005-content-revision-final`，11 批 81/81 通过、0 失败 0 跳过（另播种 4 条数据准备）；测试工程 `iteration-tests-java` @ `cd756e9`、`iteration-tests-python` @ `34583e4`；被测 jar sha256 `6f0a956d…`；证据 `.tmp/test-evidence/20261204-2005-content-revision-final/`。
- 前端 `ownword-web` @ `0506ad2`（含 `532b43a`、`7fb08e5`，`dev`）：检查/发布/同步重试/本地 proof/Bitails/正文与历史。typecheck/lint/build 退出 0；真实 API test-gate 61/61；无 live 环境 38 通过/23 跳过；final 截图见 `.tmp/e2e-content-run/shots/final-*.png`，使用隔离测试钱包（页脚“广播模拟”）。
- 仍未验证：真实主网广播/确认、OpenAPI 持久化生成、不同作者并发固定 201+409、并行 conflict/同步失败/取消浏览器场景、第三方 Revision 协议、真实链上 proof 字段。
- 文档落点：后端实现设计 §1.3/§10.2/§11、前端实现设计 §1.6/§10.2/§10.3/§11、[验收清单](spec/contracts/acceptance/验收清单-Content修订单线与签名前检查-20261203-1813.md) §3～§9、[content.feature](spec/contracts/acceptance/content.feature) 注释、[设计审查报告 §9.1](spec/domain/content/评审报告-Content设计审查-20261204-0759.md) 与 [progress.md](progress.md)。
- Content 下一步：人工复核实现、E2E 证据与文档；未复核前保持 needs-review。

## 已完成

- Content 设计与验收文档按 2026-12-04 决定同步：共有 §5.5 正式登记三字段 legacy 临时例外；发布以钱包广播成功为准；读取与 Proof 改本地快照、不实时查链、无 502；删除回读比较与第二套状态；TxID 全局幂等目标 200/409；页面不显示内部关系名称、`OQ-07` 关闭为内部枚举；19 个前端既有失败修到 live 契约并要求 0 失败全绿；`content.feature` 15 场景、验收 `BE-01`～`BE-17`、`FE-01`～`FE-22`。该阶段只同步文档；后续实现与 E2E 见上节。
- 删除 `spec/versions/v0.4.0.yaml`；[版本入口](spec/versions/README.md)改为只维护 v0.1.0。
- [v0.1.0 清单](spec/versions/v0.1.0.yaml)新增 `productBasis`：设计文档与原型共同组成产品，冲突时报告用户（`conflictPolicy: report-to-user`）。
- v0.2.0 Content 两份前端设计移至 [frontend/content](spec/frontend/content/README.md)：集成核心认知与真实集成设计；spec、领域入口、子域清单、上下文映射与前端 Identity 入口引用同步。
- [spec 入口](spec/README.md)、[子域清单](spec/domain/子域清单.md)、Content/Artifact/Relationship/Identity 入口、contracts、上游接入依据、后端入口与 ADR-001 的 v0.4.0 目标表述和清单引用已改指 v0.1.0。
- `git mv` 四份当前设计并同步标题：[Identity 领域设计](spec/domain/identity/领域设计-Identity-v0.1.0-20261126-150643.md)、[Identity 代码结构设计](spec/backend/identity/代码结构设计-Identity-v0.1.0-20261126-163000.md)、[钱包与交易执行实现设计](spec/frontend/supporting/实现设计-钱包与交易执行-v0.1.0-20261118-164032.md)、[链与 Ordinal 查询实现设计](spec/backend/supporting/实现设计-链与Ordinal查询-v0.1.0-20261118-164032.md)；20 份文档与 v0.1.0 清单引用同步。
- v0.4.0 命名的历史文档与 PRD 保留，只去掉目标与清单引用，正文与路径之外的内容未改。
- 前端 worktree：`_task/fronted-worktree/identity-v0.1.0`，分支 `feature/ownword-v0.1.0` @ `04bb127`，与 origin 同步。`npm ci`、`npm run build`、`npm run typecheck` 通过，`npm test` 10 通过 / 21 跳过 / 0 失败。
- 新增 [Frontend Identity v0.1.0 实现设计](spec/frontend/identity/实现设计-Identity-v0.1.0-20261202-165946.md)：范围、依据与冲突、路由与解析分流、端口、HTTP 契约、本地状态、创建/编辑/查询、账户切换与恢复、28 条 BDD 映射、现状差距。
- 契约按后端 identity-refactor worktree 实际代码校准：`GET identities` 命中响应不含 `kind`，未命中返回 `kind=unknown`；`POST transactions/sync` 只接受 `bapId`/`txid`/`rawTx`，幂等键必须等于 txid，200/201 已应用、202 未归属、409 冲突；proof 接口尚未实现。
- 删除 4 份过时前端文档：v0.1.0 真实集成设计、v0.1.0 实现核心认知、v0.1.0 实现计划、v0.4.0 前端 Identity 实现设计；引用已同步，原文见 Git 历史。v0.2.0 Content 设计与钱包实现设计保留。
- 用户 2026-12-02 决定：可用性/销毁门禁本期延期；Key Rotation 按 PRD v0.1 下放 v0.1.1。
- 新增 [Tailwind 迁移计划](spec/frontend/Tailwind迁移计划-20261202-180433.md)：目标与边界、现状统计、Token/变体、复杂视觉配方、内容页与编辑器例外、分阶段实施、验收和风险。
- 新 worktree `_task/fronted-worktree/ownword-v0.2.0-custom-ui`，分支 `feature/ownword-v0.2.0-custom-ui`；2026-12-02 从 `6f9bcca` 快进合并 `feature/identity-v0.1.0-on-v0.2.0` @ `ebb9f6c`（含 `96959ea`、`ebb9f6c`），无冲突，当前基线 `ebb9f6c`。
- Phase 0+1 完成：Phase 0 基线/清单/截图/axe 证据在 `_task/evidence/tailwind-migration-20261202/phase-0/`；Phase 1 commit `c01d275`（`@theme`、变体、门禁 warning、html 暗色同步）；typecheck/lint/build 通过，metrics 48/48 一致，axe 0，`verify:tailwind` 134 warning。

## 未决

- 待用户裁决：① 19 个测试失败（三选项见 phase-6b 契约建议）；② 真实 reader 成功态（需主网只读 txid 或接受外部阻塞；受控夹具已补）；③ I-04 result 真实链上写入是否豁免。
- 19 个既有测试失败需在最终验收前用隔离环境或测试修正关闭；`setup`/`result` 基线截图缺失原因已记录。
- `GET /transactions/{txid}/proof` 落地前，缺广播回执的恢复只能保持 `UNKNOWN`。
- 可用性/销毁字段需后端补充后才能设计门禁与展示。

## 验证边界

本机构建需设置 `SWC_NATIVE_BINDING_CACHE` 与 `SWC_NATIVE_BINDING_CACHE_SKIP_SECURITY_CHECK=1`，属于沙箱目录权限绕过，不写入仓库。未运行真实钱包、后端联调或 E2E。

唯一下一步：等待用户对 19 fail、真实 reader、I-04 三项裁决；裁决后再关闭测试门禁或登记例外并完成验收。
