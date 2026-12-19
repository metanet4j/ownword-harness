# Artifact v0.1.0 验收报告

> 2026-12-19 状态：本报告是 v0.1.0 历史证据；Transfer 关闭、`TRANSFER_NOT_IN_V010` 与 A07 延期口径已失效，当前以 v1.0.0 `artifact.feature` 与 Contracts v0.3.0 为准。

> 日期：2026-12-06。状态：**实现与自动化验收通过，待人工复核**；不标记产品 `done`。
> 范围：OwnWord v0.1.0 Artifact 后端 7 条 API、4 张表、OwnWord Binding 验证器、CREATE SIGMA 验证器、raw/EF/BEEF 交易格式、受限内容读取；前端 10 条路由与 A01–A09（Transfer 关闭）；test-java 真实交易 E2E 与 Yours 1Sat parity。
> 事实来源：[契约冻结稿](../artifact/Contracts-Artifact-v0.1.0-20261205.md)、[验收清单](验收清单-Artifact-v0.1.0-20261205.md)、[核心认知](../../domain/artifact/核心认知-Artifact.md)、[后端实现设计](../../domain/artifact/实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md)、[前端实现设计](../../frontend/artifact/实现设计-Artifact-v0.1.0-20261205-145354.md)、[交易格式与 SIGMA 决策](../../domain/artifact/决策记录-Artifact交易格式与SIGMA-v0.1.0-20261205.md)。

## 1. 基线与环境

| 项 | 值 |
| --- | --- |
| 后端 | `metanet4j-component` 分支 `feature/artifact-v0.1.0-component`，实现提交 `c7999f0`，基线 `280ecfe` |
| 前端 | `ownword-web` 分支 `feature/artifact-v0.1.0-web`，实现提交 `534b950`，基线 `5892328` |
| 测试工程 | `iteration-tests-java` 分支 `feature/artifact-v010-e2e`，提交 `d519e08`（本地，不推送） |
| 契约 | `Contracts-Artifact-v0.1.0-20261205.md`；`outpoint` 自引用已修正；raw/EF/BEEF 与 SIGMA 已冻结 |
| 数据库 | PostgreSQL 18.7 `bap_user`；4 张 `artifact_*` 表已执行 DDL |
| 后端运行 | 新构建 `metanet4j-ownword-0.2.0.jar`，`127.0.0.1:18081`，`/health` 200 |
| 前端运行 | 生产构建 `next start` `127.0.0.1:5051`，`OWNWORD_API_URL=http://127.0.0.1:18081` |
| 内容夹具 | 本地受控内容源 `127.0.0.1:18082`，PNG 96×96 |
| Yours 参考 | `@1sat/actions` 0.0.235、`@1sat/templates` 0.0.44、`@bsv/sdk` 2.8.11（Yours `bun.lock`） |
| 工具链 | JDK 25.0.4.1、Maven 3.9.16、Node 24、隔离仓库 `~/.m2/metanet4j` |

## 2. 自动化门禁

| 检查 | 命令 | 结果 | 证据 |
| --- | --- | --- | --- |
| 后端全量单测 | `mvn -o -pl metanet4j-ownword clean test` | **416 / 0 失败 / 0 错误 / 1 跳过** | [backend-test.log](../../../evidence/artifact-v010-sigma-20261206/backend-test.log) |
| 基线对照 | 实现前 | 202/0/0/1；新增 214 条实际执行 | 任务台账 |
| Checkstyle | `mvn -o -pl metanet4j-ownword verify -DskipTests` | **0 违规** | [checkstyle.log](../../../evidence/artifact-v010-sigma-20261206/checkstyle.log) |
| 架构规则 | `ArchitectureRulesTest` | **24/24**（含 Artifact 6 条） | 后端测试日志 |
| OpenAPI 契约 | `OpenApiContractTest` | 7→14 路由、Artifact tag、14 行 panorama，通过 | 后端测试日志 |
| store-sql 单测 / PG 集成 | `clean test` / `-Dgroups=integration` | **56/56**、**30/30** | 后端任务台账 |
| HTTP E2E（真实交易） | test-java `artifact_v010`，raw/EF/BEEF | **18/18 通过** | [http-results.json](../../../evidence/artifact-v010-sigma-20261206/http-results.json) |
| DB 断言 | `pg-find` 7 条 | **7/7 通过** | [db-results.json](../../../evidence/artifact-v010-sigma-20261206/db-results.json) |
| Java 自检 | `./init.sh`（含 parity Java 验签） | **65 / 0 失败 / 0 跳过** | 测试工程 |
| Yours parity | `tools/reference-compare/run-artifact.sh` | **1/1 PASS，19/19 checks**；脚本/结构/双向验签通过 | [parity-report.json](../../../evidence/artifact-v010-sigma-20261206/parity-report.json) |
| DDL | `bap_user` 执行 `DDL-Artifact-v0.1.0.sql` | 4 表、16 索引、0 外键；重复执行无新增 | `metanet4j-store-sql/src/main/resources/ddl/` |
| 前端类型 / lint / 构建 | 三条命令 | 全部 exit 0 | 前端任务台账 |
| 前端单测 | `npm test` | **305 / 282 通过 / 23 跳过 / 0 失败** | 前端任务台账 |
| 真实 API Artifact | `OWNWORD_API_TEST_URL=... npm test` | **144/144，0 跳过** | 前端任务台账 |
| 前端测试门禁 | `verify:test-gate` | **270/270，0 失败 / 0 跳过** | 前端任务台账 |
| Tailwind 门禁 | `OWNWORD_ACCEPTANCE_URL=5051 npm run verify:tailwind` | exit 0，0 warning | 前端任务台账 |
| data-rac | `check-data-rac.mjs --base-url 5051` | **exit 1**：8/8 屏因 sandbox socket 目录只读失败；脚本未覆盖 `/artifacts`；未写成通过 | 前端任务台账 |

## 3. test-java 真实交易 E2E

`tasks/artifact_v010` 用 `metanet4j-sdk` 构造真实签名交易，不 mock 签名/哈希：

| 场景 | 结果 |
| --- | --- |
| CREATE raw / EF / BEEF | 三种编码均 **201 registered**；同键重放 200；投影写入且幂等 |
| CREATE 无 SIGMA | **202 evidence-pending**，不写投影 |
| CREATE 签名篡改 / 地址不匹配 / vin 越界 / 多段 tape | **422**，原因分别为 `SIGMA_SIGNATURE_INVALID`、`SIGMA_ADDRESS_MISMATCH`、`SIGMA_VIN_MISMATCH`、`SIGMA_TAPE_COUNT`，不写投影 |
| BIND raw | **202 evidence-pending**（无 prevout），不写 ACTIVE |
| BIND EF / BEEF | **201 registered**；新 ACTIVE、旧 ACTIVE 转 `HISTORICAL/REPLACED`；投影 outpoint 更新 |
| BIND 错误 owner 花费签名 | **422 `OWNER_SPEND_INVALID`** |
| BIND stale outpoint | **422 `STALE_OUTPOINT`** |
| BIND 并发重复 ACTIVE | 一个 **201**、一个 **409 `DUPLICATE_ACTIVE`** |
| REMOVE raw | **202 evidence-pending**，关联不变 |
| REMOVE EF / BEEF | **201 registered**；当前关联转 `HISTORICAL/REMOVED`，资产不删除 |
| TRANSFER | **422 `TRANSFER_NOT_IN_V010`**，不写 owner/关联 |

DB 断言覆盖：CREATE 投影字段（`inscriptionId=origin=currentOutpoint`、contentUri=Inscription ID、owner/creator、PENDING/PARTIAL）、operation 的 `registered`/`evidence-pending`/`signature_verified`、binding 的 ACTIVE/HISTORICAL/REPLACED/REMOVED、`replaced_by`、当前 outpoint、双向唯一索引、负例零写入与既有 8 表不变。

## 4. Yours 1Sat parity

- 版本按 Yours `bun.lock` 锁定：`@1sat/templates` 0.0.44、`@bsv/sdk` 2.8.11；原 11 项 Identity/Content 对照仍 **11/11 IDENTICAL**。
- CREATE 铭文输出脚本：签名字段归一化后，脚本前缀 199 B 与完整脚本 314 B **逐字节一致**。
- 交易结构：输入 outpoint、输出顺序/金额/脚本、OP_RETURN 位置、1-sat 输出一致。
- 双向验签：Node 用 Java 的 `messageHash`/签名验证通过；Java `ArtifactParityNodeSignatureTest` 用 `ArtifactSigma.verify` 验证 Node 签名通过。
- Binding 是 OwnWord 独有协议，Yours 无对照物；只对齐 P2PKH 花费、1 sat 重锁、OP_RETURN 位置，不声称 Binding 与 Yours 互通。

## 5. A01–A09

| 场景 | 状态 | 证据 / 说明 |
| --- | --- | --- |
| A01 工作台 | 已实现 | `/artifacts` 门禁、三组计数、空/错/覆盖分支；`held` 依赖钱包 `listOutputs` 能力门禁 |
| A02 创建草稿 | 已实现 | 草稿按 bapId 隔离、保存代数、图片校验、Review 快照；真实钱包 `inscribe` 未接入 |
| A03 Review/签名/创建 | **后端 201 已闭环；前端钱包门禁** | test-java CREATE raw/EF/BEEF 201；前端钱包缺 `inscribe`/SIGMA，入口显示暂不可用 |
| A04 详情与 Proof | 已实现 | 四标签、creator、PNG 预览、PENDING ownership、404≠链上不存在；320px/深色/中文截图 |
| A05 编号追踪 | 已实现、202 降级 | 6 值组件、5/6 文案、上次结果；编号源 pending，仅 `NUMBER_UNVERIFIED` 可达 |
| A06 Current/Bind | **后端 201 已闭环；前端钱包门禁** | BIND EF/BEEF 201、替换历史、409 重复；前端 Bind Review 受钱包能力门禁 |
| A07 转移 | v1.0.0 A3–A5/A10 | 由 v1.0.0 `artifact.feature` 承接 |
| A08 无效关联 | **后端 REMOVE 201 已闭环；前端钱包门禁** | REMOVE EF/BEEF 201、`HISTORICAL/REMOVED`；前端 Remove Review 受钱包能力门禁 |
| A09 数字 ID 查找 | 已实现 | `165`/`#165` 规范化、202 待核实、六类结果、旧代次丢弃；浏览器验证 |

## 6. 浏览器证据

- [11-create-detail-sigma.png](../../../evidence/artifact-v010-sigma-20261206/shots/11-create-detail-sigma.png)：CREATE 201 后的详情，creator/BAP ID、PNG 预览、编号待核实。
- [12-ownership-pending.png](../../../evidence/artifact-v010-sigma-20261206/shots/12-ownership-pending.png)：Ownership 标签显示待核实。
- [14-artifacts-connected.png](../../../evidence/artifact-v010-sigma-20261206/shots/14-artifacts-connected.png)：测试钱包连接后的工作台；空库存返回 200 而不是服务不可用。
- 上一轮：`01-artifacts-gate.png`、`06-detail-image.png`、`07-lookup-unverified.png`、`08-detail-320.png`、`10-artifacts-dark-zh.png` 在 [artifact-v010-20261205](../../../evidence/artifact-v010-20261205/shots/)。

## 7. 外部阻塞与未验证

- 真实钱包 UI 的 `inscribe`/SIGMA 与 BAP/owner 双签能力未接入：前端创建/Bind/Remove 入口按能力门禁关闭；test-java 已用固定测试密钥闭环后端。
- 编号源（SUP-10）无生产接口：编号 6 值仅 `NUMBER_UNVERIFIED` 可达，查找恒 202。
- Ordinal 与内容生产源未配置：ownership 与 BIND 的 prevout 由 EF/BEEF 夹具提供；真实上游可用性未验证。
- 主网广播、确认、重组与真实交易向量未执行。
- `artifact_transfer`、重铭刻/Burn、OpNS 名称、市场与 Explorer 不在本轮范围。
- `verify:data-rac` 因 sandbox socket 目录只读失败，且脚本未覆盖 `/artifacts`，不能记为通过。

## 8. 结论

7 条 API、4 张表、OwnWord Binding、CREATE SIGMA、raw/EF/BEEF 与前端 A01–A09 可执行路径已实现；后端 413/0/0/1、Checkstyle 0、HTTP E2E 18/18、DB 7/7、Java 65/65、前端 270/0、真实 API 144/144、test-gate 270/270、Yours parity 1/1（19 checks）均通过。真实钱包 UI、编号源、Ordinal/内容生产源与主网未闭环，按阻塞登记。下一步：人工复核代码、契约、parity 与证据；通过后按仓库提交/推送策略收口，并更新 `v0.1.0` 清单。
