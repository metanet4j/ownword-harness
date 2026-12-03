# Content 设计评审报告（v0.1.0）

> 状态：needs-review。评审对象为 2026-12-03 新增的四份 Content 设计文档；本文记录事实核对、问题分级与遗留门禁，不声称内容功能已实现或已验收。
> 评审方式：设计文档交叉核对核心认知、现有后端/前端代码、契约快照与任务证据；实现侧 E2E 64/64 已跑，前端测试与产品验收未跑。
> 依据：[核心认知 · Content](核心认知-Content.md)、[共有核心认知](../核心认知-共有.md)、[Content 领域设计](领域设计-Content-v0.1.0-20261203-1315.md)、[读取与投影实现设计](实现设计-Content-读取与投影-v0.1.0-20261203-1315.md)、[前端实现设计](../../frontend/content/实现设计-Content-v0.1.0-20261203-1315.md)、[后端代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)、[Content 重构计划](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md)。

## 1. 结论

四份文档已形成与 Identity 对应的当前文档集合：领域设计、读取与投影实现设计、前端实现设计、后端代码结构设计。文档结构、核心认知引用和相对链接可用，可以进入人工评审；内容功能本身仍未验收。

评审发现 2 个实现阻塞项、5 个设计待决项和 3 个文档维护项。阻塞项来自前端/后端契约不一致与 legacy Revision 仍可写入，不是文档结构问题；待决项已登记在领域设计 `OQ-01`~`OQ-10` 与前端实现设计 §12。

## 2. 文档集合对照

| Content 文档 | Identity 对照 | 状态 | 说明 |
| --- | --- | --- | --- |
| [领域设计](领域设计-Content-v0.1.0-20261203-1315.md) | [领域设计-Identity](../identity/领域设计-Identity-v0.1.0-20261126-150643.md) | needs-review | 七维；只引用核心认知，不复制字段表 |
| [读取与投影实现设计](实现设计-Content-读取与投影-v0.1.0-20261203-1315.md) | [实现设计-Identity 单一模式与简化存储](../identity/实现设计-Identity-单一模式与简化存储-v0.1.0-20261201-124500.md) | needs-review | 存储、写侧投影、读侧、错误码；P0–P4 已实现，E2E 已通过（`20261203-1437-content-p4b`） |
| [前端实现设计](../../frontend/content/实现设计-Content-v0.1.0-20261203-1315.md) | [前端实现设计-Identity](../../frontend/identity/实现设计-Identity-v0.1.0-20261202-165946.md) | needs-review | 路由、端口、HTTP 使用、本地对象、流程与现状差距 |
| [后端代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md) | [代码结构设计-Identity](../../backend/identity/代码结构设计-Identity-v0.1.0-20261126-163000.md) | needs-review | 分层、端口、DTO、测试 seam、Identity 约束对齐 |
| [Content BDD 草案](../../contracts/acceptance/content.feature) | [identity.feature](../../contracts/acceptance/identity.feature) | needs-review | 7 个设计级场景；`@requires-revision-protocol` 阻塞项不作为通过证据 |
| [领域入口](README.md) / [前端入口](../../frontend/content/README.md) / [后端入口](../../backend/content/README.md) | 对应 Identity 入口 | 已更新 | 历史 v0.2.0 文档保留并标历史 |

## 3. 阻塞项（P0）

| 编号 | 位置 | 问题 | 影响 | 建议 |
| --- | --- | --- | --- | --- |
| P0-01 | 前端实现设计 §5.2、§10；`lib/content/publish.ts`、`app/api/[...path]/route.ts` | 前端同步仍发送 `{operationId,bapId,txid,rawTx}` 四字段，校验 `broadcastMode/profile/profileDigest`，恢复仍调 `/identity-operations/{id}` 与 `/transactions/{txid}`；后端只接受三字段且两路由已删除 | live 模式发布在请求校验阶段即 400；恢复路径 404；内容写作在真实后端不可用 | 前端按[后端契约](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md) §8 与计划 §6.4 改三字段与响应判定；恢复改为 Journal + 原交易；单独立前端事项并补联调 |
| P0-02 | 实现设计 §5.2；`PostProtocol.decode` | 当前后端仍接受 22 字段 `ownword.revision` 新交易并写入投影；核心认知 §7.5、§12 明确 legacy 不得作为新实现或新发布依据 | 新 Revision 可继续依赖私有字段，违反协议的公开互通约束；迁移关闭前无法禁止 | 在 Revision 公开协议迁移设计关闭前，至少阻止新发布链路使用 22 字段；是否当下拒绝存量格式需用户裁决，不得静默扩展 |

## 4. 设计待决项（P1）

| 编号 | 位置 | 问题 | 影响 | 建议 |
| --- | --- | --- | --- | --- |
| P1-01 | 领域设计 §2.2、`OQ-02`；共有核心认知 §5.1.2 规则 3；上下文映射 | 规则 3 写“Draft 与 Revision 分属不同领域”，上下文映射与 Content §7.5 写“Content 内分属不同语义”；两处字面冲突 | 下游可能拆出两个领域或两份模型，破坏“一个领域一份模型” | 由核心认知维护人统一措辞并同步三处；关闭前按 Content §7.5 执行，不新增第二份模型 |
| P1-02 | 领域设计 §6.5、`OQ-07`；实现设计 §5.3 | 修订关系存在 `valid/invalid/incomplete/unverified/conflict` 与 `complete/incomplete/conflict/unverified` 两套命名，且都未登记产品编号 | 同一分支在不同实现中可能出现不同状态名，前端门禁与文案难以统一 | 先统一对外取值表；在核心认知或契约登记后再改实现与前端 |
| P1-03 | 领域设计 §6.2、`OQ-05`；前端实现设计 §5.1 | `PUBLISHED` 是否因 reorg 或证据失效回退未定义；后端 `coverage` 固定 `incomplete`，前端 `revisionProblem` 要求 `historyComplete && recentWindowComplete` | 观测降级时页面只能保持/标注未知；修订入口被覆盖门禁阻塞 | 由核心认知明确 `PUBLISHED` 回退规则；后端给出覆盖信号或前端按“不确定”表达，不能伪造完整 |
| P1-04 | 领域设计 §6.2、`OQ-06`；实现设计 §2.2、§4.2 | 发布时间、首次观测时间、区块时间语义未分工；`firstObservedAt` 取同步 `timestamp`，`blockTime` 恒 `null` | 页面可能把观测时间当签署时间；proof 时间字段不完整 | 核心认知补时间语义；实现设计保持 `blockTime=null` 直到证据模型扩展 |
| P1-05 | 领域设计 §7.5；实现设计 §3.5；`ContentRelations.requireValid` | 核心认知与领域设计要求发生分支时保留各版本并停止继续追加；当前只拦 `invalid`，`conflict` 仍可写入。基线同行为，本次未改 | 分支可能继续追加，违背“保留各版本并停止” | 由核心认知裁决；若按核心认知，写侧补“父版已有后继则拒绝追加”判定，明确 422/409 语义并补测试 |

## 5. 文档维护项（P2）

| 编号 | 位置 | 问题 | 建议 |
| --- | --- | --- | --- |
| P2-01 | 实现设计 §1.2 | P2/P3/P4 均已实现（`2c60ead`、`99c56c2`、`614c78c`、`05669a5`、`ee7c690`），实现设计 §1.2 与 §7.4 已登记状态与 E2E 证据（`20261203-1437-content-p4b`） | 已关闭；后续只更新状态与证据，不重复变更历史 |
| P2-02 | 领域设计 §2.4、`OQ-01`~`OQ-10` | 文档用 `OQ-*` 作本文索引，不是产品编号 | 在评审与契约中明确“本文索引”，避免被下游当作正式编号；正式编号由核心认知维护人登记 |
| P2-03 | `ContentController` / `代码结构设计` §3 | 控制器为校验 `authorBapId` 直接 import SDK `ProtocolCodec`，与“web 只依赖 app/common”存在张力；架构规则只黑名单 persist/adapter/domain/BSON，未拦 SDK | 将标识校验下沉到 app，或把 SDK 纳入 web 规则并同步设计口径 |

## 6. 已核实证据

| 项 | 结果 |
| --- | --- |
| 文档结构 | 领域设计 396 行、实现设计 342 行、前端实现设计 407 行；章节与 Identity 对照覆盖 |
| 链接 | 三份文档 54/19/24 个相对链接全部可解析；入口与 `spec/README.md` 更新后 0 悬空 |
| 核心认知引用 | 领域设计只引用 §6.1、§7.4、§7.5、§8、§9.3、§10.3、§11、§12；未复制字段表 |
| 后端测试 | `metanet4j-ownword` 150 执行、0 失败、0 错误、1 skipped；`PostProtocolTest` 6/6；`ContentContractSnapshotTest` 10/10；golden 未重录 |
| 前端基线 | `ownword-web` `feature/ownword-v0.2.0 @ 6f9bcca`；`lib/content` 与 `app/content-*` 已核实 |
| 契约快照 | 10 份 `content-contract` 覆盖 200/202/404/422/400、列表、versions、游标与 authorDisplay |

## 7. 未验证范围

- 未运行前端 `npm test`、`typecheck`、`lint` 或浏览器检查；前端文档的差距来自静态代码核对。
- 内容 E2E 已跑（Java HTTP 24/24、Python 18/18、Java DB 22/22，证据 `20261203-1437-content-p4b`）；本机无链服务，`/contents/{txid}` 200 的正常链上 proof 未验证，502 分支由 RD-11 覆盖。
- 未验证主网发布、确认数、reorg、媒体读取、Revision 迁移；这些仍是待确认门禁。
- 已新增 [content.feature](../../contracts/acceptance/content.feature) 7 个设计级 BDD 场景；未接入执行器，`@requires-revision-protocol` 场景不作为通过证据。

## 8. 下一步

1. 人工评审四份文档，重点确认 `OQ-02`、`OQ-05`、`OQ-06`、`OQ-07` 与 P0-02 的处理方式。
2. 后端 P2–P4 已完成；P4 收口时已更新实现设计的实现状态、架构规则与 E2E 证据（`ee7c690`、`20261203-1437-content-p4b`）。
3. 前端按 P0-01 立独立事项，先对齐同步三字段与恢复路径，再补联调；不把当前 v0.2.0 行为当作 v0.1.0 契约。
4. Revision 公开协议迁移与媒体读取分别立设计事项；关闭前不扩展 `ownword.*`。

## 9. 依据

- [核心认知 · Content](核心认知-Content.md)、[共有核心认知](../核心认知-共有.md)、[上下文映射](../上下文映射-20261117-175100.md)、[子域清单](../子域清单.md)。
- [Content 领域设计](领域设计-Content-v0.1.0-20261203-1315.md)、[读取与投影实现设计](实现设计-Content-读取与投影-v0.1.0-20261203-1315.md)、[前端实现设计](../../frontend/content/实现设计-Content-v0.1.0-20261203-1315.md)、[后端代码结构设计](../../backend/content/代码结构设计-Content-v0.1.0-20261203-122935.md)。
- [Content 重构计划](../../../../backend-worktree/ownword-identity-refactor/doc/计划-Content代码结构重构-20261203-1209.md) §6、§7；[平台 PostgreSQL 存储实现](../../backend/存储-PostgreSQL平台-v0.6.0-20261202-0055.md)。
- 前端代码：`/home/haodev/ownword/frontend/ownword-web`，`feature/ownword-v0.2.0 @ 6f9bcca`。
