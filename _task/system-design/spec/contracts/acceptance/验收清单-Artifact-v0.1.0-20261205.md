# Artifact v0.1.0 验收清单
> 2026-12-19 状态：本文件是 v0.1.0 历史验收基线；Review 快照/恢复与 Transfer 关闭口径已失效。当前验收以 [artifact.feature](artifact.feature)、[Contracts v0.3.0](../artifact/Contracts-Artifact-v0.3.0-20261217.md) 与核心 §11 49–51 为准。
> 2026-12-18 superseded：Review 快照/Journal/恢复/unknown 场景由 [ADR-Review无快照](../../decisions/ADR-Review无快照-20261218-170000.md) 取代；待按新规则重写验收项。

> 2026-12-06 实施结果：自动化门禁、真实交易 HTTP/DB E2E、Yours parity 与浏览器只读路径见[验收报告](验收报告-Artifact-v0.1.0-20261205.md)；本清单仍是验收定义，执行结果不回填为设计事实。
> 状态：**needs-review**。本清单定义“应该验证什么、从哪里验证、需要什么前提”；实际执行结果与证据只写入测试报告与任务台账，状态列不预填通过。
> 基线：契约冻结稿 2026-12-05；后端 `feature/artifact-v0.1.0-component` @ `280ecfe`；前端 `feature/artifact-v0.1.0-web` @ `5892328`；根仓库契约落盘前 `55285bf`；原型 `7e093a0`。基线只表示文档与代码起点，不表示 Artifact 已实现。
> 依据：[Artifact 核心认知](../../domain/artifact/核心认知-Artifact.md) §11、[契约冻结稿](../artifact/Contracts-Artifact-v0.1.0-20261205.md)、[Artifact 领域设计](../../domain/artifact/领域设计-Artifact-v0.1.0-20261205-145354.md)、[后端实现设计](../../domain/artifact/实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md) §12、[后端代码结构设计](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md) §10.2、[前端实现设计](../../frontend/artifact/实现设计-Artifact-v0.1.0-20261205-145354.md) §9、[artifact.feature](artifact.feature)、[DDL](../../../../backend-worktree/artifact-v0.1.0/metanet4j-component/metanet4j-store-sql/src/main/resources/ddl/artifact-v0.1.0.sql)。

## 1. 验收目标与范围

### 1.1 验收目标

本轮交付后，Artifact 的读、写、观测与链上关联满足以下可观察结果：

1. 7 条 API 的方法、路径、请求字段、响应字段、信封、`meta`、状态码与错误码与冻结稿一致；OpenAPI 契约测试从 7 条增至 14 条并包含 `Artifact` tag。
2. 详情、库存与数字 ID 查找分别表达资产、编号、关联、ownership 与 proof；未知、未找到、服务错误与空结果互不替代。
3. `POST /artifact-operations/sync` 按 TxID 幂等，按 `kind` 分列 CREATE/BIND/REMOVE；`kind=TRANSFER` 返回 422 并指向 `/artifact-transfers/sync`。
4. OwnWord Binding v1 的载荷、canonical JSON、BAP 签名、owner 花费签名、最新顺序与 UNBIND 可按字节复现；验证失败按冻结稿区分 422 与 202。
5. 4 张 `artifact_*` 表可一次执行、可重复执行、可回滚；主键、唯一、部分唯一与 `CHECK` 能拒绝重复 `ACTIVE`、非法状态与非法标识。
6. 内容读取只允许静态 PNG/JPEG、≤ 2 MiB、文件头与解码检查通过，响应带 `nosniff`；其他类型与损坏内容不内联执行。
7. 编号源、创建签名 verifier 实现、钱包能力、Ordinal/内容源与主网未关闭时，按 202 降级并登记阻塞，不把夹具或模拟结果写成主网事实。

### 1.2 范围内

| 范围 | 内容 |
| --- | --- |
| 后端 | `artifact/domain`、`artifact/port`、`artifact/persist`、`artifact/web`、7 条路由、`OwnWordBindingVerifier`、内容读取 |
| 数据 | 4 张 `artifact_*` 表、索引、`CHECK`、README/DDL 手工执行与回滚 |
| 契约 | 信封、`meta`、错误码、`fid`、`error.details`、OpenAPI 注解产物 |
| 前端 | 7 条 API 的类型与分支、同源代理放行、`Idempotency-Key`、`details` 分支、内容读取头检查、A01–A09 页面路径 |
| 验收 | 单测、MockMvc、持久化测试、OpenAPI 契约测试、HTTP+DB E2E、前端测试与浏览器验证 |

### 1.3 范围外

| 不在本轮验收 | 处理 |
| --- | --- |
| Transfer（A07） | 由 v1.0.0 `artifact.feature` A3–A5/A10 承接；旧端点只验证 422 指引 |
| 真实钱包 `inscribe`、SIGMA 签名生成、BAP 签名与 owner 花费签名 | 钱包能力未接入；后端 SIGMA 验证用夹具验证，真实签名与主网另记 |
| Inscription Number 索引器（`SUP-10`）与真实编号 | 外部阻塞；NUMBER 观测按 202 降级 |
| 真实 Ordinal/OrdFS 内容源 | 外部阻塞；内容读取用本地夹具 |
| 主网广播、确认、重组与真实交易向量 | 未执行；不得以本地数据库或模拟结果替代 |
| 管理端、缓存刷新、分页、跨设备草稿 | 不定义、不验收 |
| 历史签名轮换、第三方客户端互通 | 只按 Identity 既有证据与夹具记录；不新增协议 |

### 1.4 状态口径

- `未执行`：本轮没有执行记录或证据；不因设计完成、代码合并或基线测试通过而改写。
- `由 v1.0.0 承接`：旧版本未交付，当前用例见 v1.0.0 `artifact.feature`。
- `未执行（外部阻塞）`：前置能力不可用；只记录阻塞与影响，不记通过。
- `未执行（需夹具）`：执行入口存在，但需要固定交易、BEEF、图片或种子数据；夹具未冻结前不执行。
- `未执行（可自动验证）`：入口与数据均可由测试工程构造，仍以实际命令与退出码为准。

本清单不使用“通过”作为预填值；执行后由测试报告给出通过层级与证据，不回写为设计事实。

## 2. 验收前提

### 2.1 固定基线

| 项 | 要求 | 当前 |
| --- | --- | --- |
| 后端 | `metanet4j-component` 分支 `feature/artifact-v0.1.0-component`，基线 `280ecfe`；JDK 25.0.4.1；Maven 3.9.16 | 基线已建 worktree；Artifact 代码未实现 |
| 前端 | `ownword-web` 分支 `feature/artifact-v0.1.0-web`，基线 `5892328` | 基线已建 worktree；Artifact 路由未实现 |
| 契约 | 冻结稿 2026-12-05；DDL 2026-12-05 | 文档已落盘；DDL 未在 `bap_user` 执行 |
| 数据库 | PostgreSQL 18.7，库 `bap_user`；测试实例与开发实例分离 | `infra-postgres` 可用；4 表未建 |
| 测试工程 | Java HTTP/DB 与前端测试按既有工程；证据写 `.tmp/artifact-v0.1.0/` | 未接入 |
| 钱包 | 模拟钱包或受控钱包；真实钱包能力未接入 | 未接入 |

### 2.2 数据与夹具

| 夹具 | 用途 | 要求 |
| --- | --- | --- |
| `projection` 种子 | 详情、库存、查找 | 至少 1 个 `CREATED` + `VERIFIED` 资产、1 个 `PENDING` ownership、1 个无编号、1 个 `NUMBER_STABLE` |
| `binding` 种子 | 当前/历史关联 | 同一 `bapId` 与不同 `bapId` 各一组；含 `HISTORICAL` 与 `INVALID` 行 |
| Binding 交易向量 | 验证器 | 合法 BIND、合法 UNBIND、字段顺序错误、字段缺失、版本不支持、签名缺失/损坏、`signer` 不匹配、owner 花费错误、非 1 sat、owner 改变、stale outpoint、顺序不可判定 |
| raw/EF/BEEF 交易 | 交易格式与 owner 花费验签 | 同一已签交易的 raw、EF（BRC-30）、BEEF（BRC-62）三种编码；EF/BEEF 带每个输入 prevout（金额 + scriptPubKey） |
| SIGMA 创建向量 | CREATE 身份签名 | 合法 tape（含 `OP_RETURN` 与不含 `OP_RETURN` 两种分隔符）、地址派生 `bapId`、vin；缺 tape/缺地址/签名篡改/地址不匹配/vin 越界/多段 tape/非 BSM |
| Yours parity | 1Sat 脚本一致性 | 锁定 `@1sat/actions` 0.0.235、`@1sat/templates` 0.0.44、`@bsv/sdk` 2.8.11 生成的 CREATE；归一化签名字段后逐字节比较，Node/Java 双向验签 |
| 图片 | 内容读取 | 合法 PNG、合法 JPEG、HTML、SVG、脚本、损坏 PNG、> 2 MiB PNG、无 `contentUri` |
| 编号观测 | 6 值状态 | 5 确认、6 确认、reorg、来源不可用、编号未分配/解析中 |
| 错误分支 | 信封/错误码 | 400/403/404/409/413/415/422/502/503 各至少一条 |

夹具中的 TxID、BAP ID、签名、地址必须标注“示例/夹具”，不得写成主网事实；不得手写伪造签名冒充真实交易。

### 2.3 执行入口

```bash
export JAVA_HOME=$HOME/.sdkman/candidates/java/25.0.4.1-tem
MVN="$HOME/.sdkman/candidates/maven/3.9.16/bin/mvn -o -s $HOME/.m2/metanet4j-settings.xml -B"
cd _task/backend-worktree/artifact-v0.1.0/metanet4j-component

# 后端主门禁
$MVN -pl metanet4j-ownword clean test
$MVN -pl metanet4j-ownword verify -DskipTests
$MVN -pl metanet4j-store-sql clean test -DexcludedGroups=integration,external

# DDL（先确认目标是 bap_user，不要在开发库外执行）
cd /home/haodev/ownword/_task/backend-worktree/artifact-v0.1.0
psql "postgresql://ownword:ownword123@127.0.0.1:5432/bap_user" \
  -v ON_ERROR_STOP=1 -f doc/DDL-Artifact-v0.1.0.sql
```

```bash
cd _task/fronted-worktree/artifact-v0.1.0/ownword-web
npm run typecheck
npm run lint
npm run build
npm test
npm run verify:test-gate
```

HTTP/DB E2E 与浏览器验证按既有测试工程执行；证据统一写 `.tmp/artifact-v0.1.0/`，不写入仓库。

### 2.4 证据归档

| 层 | 证据 |
| --- | --- |
| 单元/策略 | surefire XML、执行数、失败数、跳过数 |
| Web/契约 | MockMvc 响应快照、`target/openapi/ownword-api.yml`、`OpenApiContractTest` 结果 |
| 持久化 | `pg_indexes`、`information_schema.table_constraints`、约束拒绝的 SQL 与错误码 |
| E2E | 请求/响应日志、数据库行、case ID、退出码 |
| 前端 | typecheck/lint/build/test 输出、浏览器截图、控制台日志 |
| 外部 | 阻塞项、负责人、关闭证据；不得用“应该可用”代替 |

## 3. 覆盖矩阵

本节只做来源到用例编号的映射；“可自动验证/需夹具/外部阻塞”的依赖类型和未执行状态在 §4 的用例表中逐项标注，避免同一判断写两遍。

### 3.1 A01–A09 到用例

| PRD | 用例编号 | 覆盖内容 |
| --- | --- | --- |
| A01 | `AR-A01-A`、`AR-A01-B`、`AR-A01-C` | 工作台 Current/持有/历史分列、空白与错误、访客只读 |
| A02 | `AR-A02-A`、`AR-A02-B` | 草稿按 BAP 隔离、图片/名称恢复、失败保留 |
| A03 | `AR-A03-A`～`AR-A03-E` | Review、逐笔签名、创建与关联分列、取消/未知/账户切换 |
| A04 | `AR-A04-A`～`AR-A04-C` | 详情分层、无关联、HTML/SVG/损坏内容 |
| A05 | `AR-A05-A`～`AR-A05-D` | 5→6 确认、未解析、重组、查询失败 |
| A06 | `AR-A06-A`、`AR-A06-B` | 切换 Current、重复设置/资格未知/并发 |
| A07 | `AR-A07-A`～`AR-A07-C` | 由 v1.0.0 A3–A5/A10 承接 |
| A08 | `AR-A08-A`、`AR-A08-B` | 失效恢复、临时不可用 |
| A09 | `AR-A09-A`～`AR-A09-D` | 编号查找、无关联、错误、精度与旧响应 |

### 3.2 核心 §11 到用例

| 核心条目 | 判定摘要 | 用例 |
| --- | --- | --- |
| 2 | `165` 与 `#165` 同一资产；有效 Binding 返回同一身份 | `AR-A09-A`、`AR-READ-05` |
| 4 | 未确认编号为 `null`，UI 显示 Pending，不显示猜测编号 | `AR-A05-B`、`AR-READ-07` |
| 5 | reorg 后重解析编号，不改 Inscription ID，不伪造删除 | `AR-A05-C`、`AR-OBS-01` |
| 12 | owner、creator、signer、Binding 任一单独存在不推导其余三者 | `AR-A04-A`、`AR-READ-03` |
| 13 | 5 确认显示未稳定，第 6 个确认稳定；首次查询已超阈值可直接稳定 | `AR-A05-A`、`AR-OBS-01` |
| 14 | 未解析/未知/查询失败不显示稳定；转移确认数不参与编号稳定 | `AR-A05-D`、`AR-OBS-02` |
| 15 | 同一 Origin 只有一个当前 BAP ID；最新有效 Binding 胜出；转移后旧关联历史 | `AR-SYNC-10`、`AR-SYNC-12`、`AR-A06-A` |
| 28 | 库存三组分别计数；读取失败不是空库存；无资产时其他功能可用 | `AR-A01-A`、`AR-A01-B`、`AR-READ-04` |
| 29 | 草稿按 BAP 隔离；保存后刷新可恢复；保存失败不提交 | `AR-A02-A`、`AR-A02-B` |
| 30 | Review 固定内容/操作 BAP/目标；创建与默认关联分别反馈；关联失败不重复创建 | `AR-A03-A`、`AR-A03-C` |
| 31 | 逐笔身份签名与验证；只有花费签名不广播；多笔各有 BAP ID；历史密钥有效 | `AR-A03-A`、`AR-SYNC-06`、`AR-SYNC-07`、`AR-X04` |
| 32 | Review 后改内容/目标/账户使旧 Review 与授权失效 | `AR-A03-E` |
| 33 | 详情分层展示数字 ID、编号、关联、内容、持有与 Proof | `AR-A04-A`、`AR-READ-01` |
| 34 | HTML/SVG/脚本/损坏图片不执行；预览失败不改 Origin/资格 | `AR-A04-C`、`AR-CONTENT-03`、`AR-CONTENT-04` |
| 35 | Current 需 Origin/ownership/双向唯一；编号不阻塞；成功才替换；重复设置不授权 | `AR-SYNC-04`、`AR-A06-A`、`AR-A06-B` |
| 36 | 转移前新鲜输出与当前接收地址校验；过期/无效/仅花费签名/未知时阻止 | `AR-A07-B`；v1.0.0 A3–A5/A10 |
| 37 | 移除只改关联；资产/Identity/历史/Proof 保留；临时不可用待核实 | `AR-SYNC-12`、`AR-A08-A`、`AR-A08-B` |
| 38 | 查找按字符串；`165`/`#165` 一致；前导零等提示；超范围不丢精度；旧响应不覆盖 | `AR-A09-A`、`AR-A09-D`、`AR-READ-05` |
| 39 | 找到且有关联/找到无关联/待核实/未找到/输入无效/服务错误分开 | `AR-A09-C`、`AR-READ-06` |
| 40 | 操作记录保存失败不提交；未知只查原操作；冲突写入被阻止 | `AR-SYNC-14`、`AR-SYNC-17`、`AR-A03-D` |
| 41 | 语言/主题切换不改变快照、内容、编号、关联与授权状态 | `AR-X01` |
| 42 | 已确认未回填显示解析中；等待不自动加确认数；失败保留上次；重组与失败分开 | `AR-OBS-01`、`AR-OBS-02`、`AR-A05-B`、`AR-A05-C` |
| 43 | Binding 花费并重锁 1-sat；BAP 签名覆盖载荷、owner 签名覆盖整笔交易；缺一不 ACTIVE；转移/UNBIND 转历史 | `AR-SYNC-04`、`AR-SYNC-06`、`AR-SYNC-07`、`AR-SYNC-12` |
| 44 | 编号未分配/解析中/重组/待核实仍可建立 Current；编号只影响展示/查找/稳定性 | `AR-SYNC-04`、`AR-A05-B` |
| 45 | CREATE SIGMA 正反例；201 投影字段与 202/422 边界 | `AR-SYNC-20`、`AR-SYNC-21`、`AR-E2E-02` |
| 46 | raw/EF/BEEF 格式识别；EF/BEEF prevout 使 BIND/REMOVE 201；raw 仍 202 | `AR-SYNC-22`、`AR-SYNC-25`、`AR-E2E-03` |
| 47 | Yours 1Sat 脚本一致性与 Node/Java 双向验签；Binding 无 Yours 对照 | `AR-SYNC-23`、`AR-SYNC-24`、`AR-E2E-01` |

### 3.3 `artifact.feature` 到用例

| 场景 | 用例 | 说明 |
| --- | --- | --- |
| Inscription number has not been assigned | `AR-SYNC-04`、`AR-A05-B` | 编号未分配不阻止 `BIND`；`data.number` 仍为 `NUMBER_PENDING` |
| Current binding cannot be inferred from asset ownership alone | `AR-READ-03`、`AR-A04-A` | 无有效 Binding 时 `association=null`，不用 owner/creator 填充 |
| Transfer invalidates the previous Current binding | `AR-OBS-07`、`AR-A07-A` | v1.0.0 A5 承接；验证广播即生效与旧 Current 失效 |

`artifact.feature` 的 3 个场景均为设计级；场景文件不写通过标记，执行状态只在本清单与测试报告记录。

## 4. 用例清单

### 4.1 API 契约与信封

| 编号 | 验收项（可观察判据） | 来源 | 验证入口 | 依赖类型 | 状态 |
| --- | --- | --- | --- | --- | --- |
| `AR-API-01` | 7 条路由注册；method/path 与冻结稿一致；`Artifact` tag 存在；`fid=F-API-AR-01..07`；`OpenApiContractTest` 的 `EXPECTED_PATHS` 14 条 | 冻结稿 §3；[后端代码结构设计](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md) §8.5 | `OpenApiContractTest`、`target/openapi/ownword-api.yml` | 可自动验证 | 未执行 |
| `AR-API-02` | 成功 `{data,meta}`、错误 `{error,meta}`；`meta` 键序 `requestId,network,respondedAt,source,observedAt,scope,coverage`；null 字段保留 | 冻结稿 §2.3、§2.4 | MockMvc 响应快照 | 可自动验证 | 未执行 |
| `AR-API-03` | 400/404/409/413/415/422/502/503 在对应端点按冻结稿返回，不串码 | 冻结稿 §5.1 | MockMvc 参数化用例 | 可自动验证 | 未执行 |
| `AR-API-04` | 202 为成功信封；`data.status`/`data.result`/`written=false` 表达待核实；不以 `error.code` 表达 202 | 冻结稿 §5.2 | MockMvc + 前端分支测试 | 可自动验证 | 未执行 |
| `AR-API-05` | 409/422 的 `error.details` 有 `reason`；409 有完整 `conflict` 五键；其他状态无 `details` 键 | 冻结稿 §5.3、§5.4 | MockMvc 响应快照 | 可自动验证 | 未执行 |
| `AR-API-06` | 过滤器 403/413 的响应不含 `field`/`details`/`scope`/`coverage`，前端可容忍缺失键 | 冻结稿 §5.6 | 过滤器测试、代理测试 | 可自动验证 | 未执行 |
| `AR-API-07` | 同 `operationId` 同内容 200 `replayed`；换内容 409；同 `txid` 不同 `operationId` 允许；同 BIND tx 不同键按 `authorization_ref` 去重 | 冻结稿 §2.6、§6.9 | MockMvc + DB 断言 | 需夹具 | 未执行 |
| `AR-API-08` | 响应与日志不含 `rawTx`、授权原文、密钥、账户标识、内部堆栈 | 冻结稿 §5.3、核心 §10.4.1 | 日志抓取、响应快照扫描 | 可自动验证 | 未执行 |

### 4.2 读侧

| 编号 | 验收项（可观察判据） | 来源 | 验证入口 | 依赖类型 | 状态 |
| --- | --- | --- | --- | --- | --- |
| `AR-READ-01` | 详情 200 含 `artifactRef`、`number`、`association`、`content`、`ownership`、`proofRefs`、`history`、`observation`；未知字段为 `null`；不触达上游 | 冻结稿 §4.1、§4.0.8 | MockMvc、端口 stub | 可自动验证 | 未执行 |
| `AR-READ-02` | 详情 400/404/503 与冻结稿一致；404 文案不宣称链上不存在；503 不返回空对象 | 冻结稿 §4.1、核心 §10.4.5 | MockMvc | 可自动验证 | 未执行 |
| `AR-READ-03` | 无 `ACTIVE` 时 `association=null`；`history` 保留历史；creator/owner/signer 不填充关联身份 | 核心 §7.12、§11 12/33；冻结稿 §4.0.8 | 种子数据 + MockMvc | 需夹具 | 未执行 |
| `AR-READ-04` | 库存 `current` 与 `associationHistory` 分开；空数组=已核实为空；503 不返回空库存；无 `held` 字段 | 冻结稿 §4.2、§4.0.9 | 种子数据 + MockMvc | 需夹具 | 未执行 |
| `AR-READ-05` | 查找 `FOUND`/`UNASSOCIATED`；`165` 与 `#165` 同结果；`normalizedNumber` 不带 `#`；`UNVERIFIED` 无身份跳转 | 核心 §11 2/38/39；冻结稿 §4.3 | MockMvc + 前端查找测试 | 需夹具 | 未执行 |
| `AR-READ-06` | 查找 202 用 `data.result=UNVERIFIED`；400/404/502/503 用错误信封，`error.code` 分别为 `INVALID_NUMBER`/`ARTIFACT_NOT_FOUND`/`UPSTREAM_UNAVAILABLE`；前端映射本地结果，错误分支无 `data` | 冻结稿 §4.3 | MockMvc 参数化 | 需夹具 | 未执行 |
| `AR-READ-07` | 详情 `number.result` 取 6 值；`inscriptionNumber` 缺失为 `null`；`coverage` 按 §2.4 派生；`NUMBER_STABLE` 只由 6 确认产生 | 核心 §9.4.2、§11 4/13/14/42 | 领域单测 + MockMvc | 需夹具 | 未执行 |
| `AR-READ-08` | `history` 按 `startedAt` 降序（`NULLS LAST`）、`bindingId` 降序；结束原因与时点原样返回；空数组与读取失败分开 | 冻结稿 §4.0.8、§7.3 | 种子数据 + MockMvc | 需夹具 | 未执行 |
| `AR-READ-09` | 操作查询 200 返回 `OperationView`；GET 不返回 `replayed`；400/404/503 与冻结稿一致；不触发重签、不广播 | 冻结稿 §4.5 | MockMvc + DB | 可自动验证 | 未执行 |

### 4.3 同步与 Binding

| 编号 | 验收项（可观察判据） | 来源 | 验证入口 | 依赖类型 | 状态 |
| --- | --- | --- | --- | --- | --- |
| `AR-SYNC-01` | CREATE 的 SIGMA tape 完整、验签与地址派生通过时 201 `registered` 并写 `artifact_projection`；材料缺失/不完整时 202 `evidence-pending`，不写投影；材料齐全但确定不成立时 422，不写投影 | 冻结稿 §4.4、§6.11.3、§9 `DEP-AR-02` | MockMvc + 端口 stub + DB | 需夹具 | 未执行 |
| `AR-SYNC-02` | 请求只允许 8 个键；必填项按 `kind` 生效；`Idempotency-Key` 必须等于 `operationId`；非 CREATE 缺 `inscriptionId` 400；多键 400 | 冻结稿 §4.4 | MockMvc 参数化 | 可自动验证 | 未执行 |
| `AR-SYNC-03` | `rawTx` 不可解析 422 `RAW_TX_INVALID`；重算 txid 不一致 422 `TXID_MISMATCH`；不写业务投影 | 冻结稿 §6.7 S2 | 单元 + MockMvc | 可自动验证 | 未执行 |
| `AR-SYNC-04` | 合法 BIND 花费当前 1-sat 输出并重锁同地址；双签通过；写 `ACTIVE`；编号 `NUMBER_PENDING` 不阻塞；返回 201 `registered` | 核心 §11 43/44；冻结稿 §6.2、§6.7 | 验证器单测 + MockMvc + DB | 需夹具 | 未执行 |
| `AR-SYNC-05` | 载荷前缀 `OWB1\|`、版本 1、字段顺序与集合固定；重排/缺失/多余/重复键/未知版本 422；载荷 > 512 字节 422 | 冻结稿 §6.3、§6.4 | 验证器单测 | 可自动验证 | 未执行 |
| `AR-SYNC-06` | BAP 签名合法通过；缺失/损坏/非 65 字节/头越界/`signer` 不匹配 422；`BapId.derive(signer)==bapId` | 冻结稿 §6.5 | 验证器单测 + `AipHelper` | 需夹具 | 未执行 |
| `AR-SYNC-07` | owner 花费签名合法通过；缺失 prevout/BEEF 202；确定无效 422 `OWNER_SPEND_INVALID`；签名覆盖整笔交易 | 冻结稿 §6.6、§6.7 S8 | 验证器单测 + 夹具交易 | 需夹具 | 未执行 |
| `AR-SYNC-08` | 1-sat 输出数量不为 1、owner 改变、载荷 `outpoint` 与花费输入不一致分别 422；找零恰为 1 sat 被拒；新 outpoint 由交易派生 | 冻结稿 §6.2、§6.7 S4/S5 | 验证器单测 | 需夹具 | 未执行 |
| `AR-SYNC-09` | 投影/outpoint 未知 202；已知 stale outpoint 422 `STALE_OUTPOINT`；Origin 失效 422 `ORIGIN_INVALID`；确定不持有 422 `NOT_OWNER` | 冻结稿 §5.5、§6.7 S4/S9 | MockMvc + 种子数据 | 需夹具 | 未执行 |
| `AR-SYNC-10` | 最新顺序按 `(blockHeight,txIndex,txid)`；较新替换旧 `ACTIVE` 为 `HISTORICAL/REPLACED`；较早写 `HISTORICAL` 不改当前 | 核心 §7.14、§11 15；冻结稿 §6.8 | 验证器单测 + DB | 需夹具 | 未执行 |
| `AR-SYNC-11` | 区块位置缺失时按 `(证据时点,txid)` 回退；两端都无法判定 202，不写 `ACTIVE`；区块位置可用后重建纠正 | 冻结稿 §6.8 | 验证器单测 | 需夹具 | 未执行 |
| `AR-SYNC-12` | `UNBIND` 较晚结束当前（`REMOVED`）；无当前关联仍登记；较早不结束；关联历史保留 | 核心 §11 37/43；冻结稿 §6.8 | 验证器单测 + DB | 需夹具 | 未执行 |
| `AR-SYNC-13` | 并发写入触发 `ACTIVE` 部分唯一索引冲突 → 409 `ARTIFACT_BINDING_CONFLICT`，`details.reason=DUPLICATE_ACTIVE`，保留已有行 | 冻结稿 §5.3、§7.2 | 并发测试 + DB | 需夹具 | 未执行 |
| `AR-SYNC-14` | 同一资产/BAP 有未终结操作时新冲突写 409 `ARTIFACT_OPERATION_CONFLICT`，`reason=UNRESOLVED_OPERATION`；不覆盖 | 冻结稿 §5.4、§6.7 S9 | MockMvc + DB | 需夹具 | 未执行 |
| `AR-SYNC-15` | `kind=TRANSFER` 422 `ARTIFACT_OPERATION_UNSUPPORTED`；不写 owner、不结束关联；`target` 额外键 400 | 冻结稿 §1.2、§4.4 | MockMvc | 可自动验证 | 未执行 |
| `AR-SYNC-16` | 同键同内容 200 `replayed`，不重复写；同键换 txid/内容 409 `IDEMPOTENCY_KEY_REUSED`；同 BIND tx 不同键 200 去重 | 冻结稿 §2.6、§6.9 | MockMvc + DB | 需夹具 | 未执行 |
| `AR-SYNC-17` | 存储失败 503 不显示完成；上游失败 502 归未知；失败后保留恢复材料 | 冻结稿 §4.4、§9 `DEP-AR-04` | 端口 stub + MockMvc | 可自动验证 | 未执行 |
| `AR-SYNC-18` | POST 体 > 6 MiB 403/413 过滤器分支；跨源 403 `ORIGIN_MISMATCH`；无 `field`/`details` | 冻结稿 §2.7、§5.6 | 过滤器测试 | 可自动验证 | 未执行 |
| `AR-SYNC-19` | `REMOVE` 时无当前关联：登记操作 201，不改关联，返回可回读的状态 | 冻结稿 §6.8 | MockMvc + DB | 需夹具 | 未执行 |
| `AR-SYNC-20` | CREATE（raw/EF/BEEF）携带完整 SIGMA tape，签名地址派生 `bapId` 等于请求值，BSM 验签通过，创建投影写入成功：201 `registered`；投影 `inscriptionId=origin=currentOutpoint=txid_vout`、`owner` 为 1-sat 输出 P2PKH、`creatorBapId` 为 SIGMA 地址派生、`ownership_status=PENDING`、`coverage=PARTIAL`、`contentUri` 为 Inscription ID | 核心 §11 45；冻结稿 §4.4、§6.11.4 | `SigmaArtifactSignatureVerifierTest`、`SyncArtifactOperationUseCaseImplTest`、MockMvc + DB | 需夹具 | 未执行 |
| `AR-SYNC-21` | CREATE 的 SIGMA tape/地址/签名/vin 缺失或不完整 → 202 `evidence-pending`，不写投影；材料齐全但签名无效、地址派生不匹配、vin 越界、多段 tape、非 BSM → 422 `ARTIFACT_SIGNATURE_INVALID` 或 `ARTIFACT_PROTOCOL_INVALID` | 核心 §11 45；冻结稿 §6.11.3 | 验证器单测 + MockMvc + DB | 需夹具 | 未执行 |
| `AR-SYNC-22` | `rawTx` 识别 raw/EF/BEEF；同一交易三格式重算 txid 一致；EF/BEEF 提供每个输入 prevout；解析失败 422；raw 无 prevout 不判失败 | 核心 §11 46；冻结稿 §2.2、§4.4 | `ArtifactTransactionDecoderTest`、MockMvc | 需夹具 | 未执行 |
| `AR-SYNC-23` | Yours 锁定版本生成的 CREATE 与本仓 Java 生成的 CREATE：归一化签名字段后铭文输出脚本逐字节一致；输入 outpoint、输出顺序/金额/脚本、OP_RETURN 位置与 1-sat 输出一致；Node/Java 双向验签通过 | 核心 §11 47；冻结稿 §6.11.5 | test-java parity + Node 脚本 | 需夹具 | 未执行 |
| `AR-SYNC-24` | Binding 没有 Yours 对照物：只验证 P2PKH 花费、1 sat 重锁与 OP_RETURN 位置符合 1Sat 形态；不声称 Binding 与 Yours 互通，不要求 Yours 解析 `OWB1\|` | 核心 §11 47；冻结稿 §6.11.5 | 契约断言 + 文档检查 | 可自动验证 | 未执行 |
| `AR-SYNC-25` | BIND/REMOVE 使用 EF/BEEF prevout 验证 owner 花费签名与 Binding 双签：写 `ACTIVE`/`HISTORICAL`、旧 `ACTIVE` 转 `HISTORICAL`、投影 `currentOutpoint` 更新为 `O'`，返回 201（重放 200）；raw 同交易仍 202 | 核心 §11 46；冻结稿 §6.2.2、§6.8 | `OwnWordBindingVerifierTest`、MockMvc + DB | 需夹具 | 未执行 |

### 4.4 观测

| 编号 | 验收项（可观察判据） | 来源 | 验证入口 | 依赖类型 | 状态 |
| --- | --- | --- | --- | --- | --- |
| `AR-OBS-01` | NUMBER 成功 200，6 值之一；当前结论取 `observation_success=1` 且 `observed_at` 最近一行；5/6 确认阈值正确 | 核心 §9.4.2、§11 13/42 | 领域单测 + MockMvc + DB | 需夹具 | 未执行 |
| `AR-OBS-02` | NUMBER 来源不可用 202：`written=false`、`NUMBER_UNVERIFIED`、`previous` 为上次成功、`coverage=UNKNOWN`；不覆盖当前结论 | 核心 §11 14/42；冻结稿 §4.6 | MockMvc + DB | 需夹具 | 未执行 |
| `AR-OBS-03` | OWNERSHIP 成功 200，4 值之一；`owner` 只在 `VERIFIED` 时写投影；`PENDING` 保留上次观测 | 核心 §9.4.5；冻结稿 §4.6 | MockMvc + DB | 需夹具 | 未执行 |
| `AR-OBS-04` | OWNERSHIP 来源不可用 202：`PENDING`、`previous` 保留、`written=false`；不当作不持有 | 冻结稿 §4.6 | MockMvc + DB | 需夹具 | 未执行 |
| `AR-OBS-05` | 观测不改变 Origin、Inscription ID 或 Binding 记录；观测失败不撤销既有 `ACTIVE` | 核心 §9.4.2、§10.4.3 | DB 断言 | 需夹具 | 未执行 |
| `AR-OBS-06` | 400/404/502/503 与冻结稿一致；`kind` 非枚举 400；投影未登记 404；上游硬失败 502；写入失败 503 | 冻结稿 §4.6 | MockMvc | 可自动验证 | 未执行 |
| `AR-OBS-07` | 转移被 ownership 观测发现后，旧 `ACTIVE` 转 `HISTORICAL/TRANSFERRED`；资产与身份不删除；转移本身不验收 | 核心 §7.14、§11 15；冻结稿 §6.8 | 种子数据 + DB | 需夹具 | 未执行 |

### 4.5 内容读取

| 编号 | 验收项（可观察判据） | 来源 | 验证入口 | 依赖类型 | 状态 |
| --- | --- | --- | --- | --- | --- |
| `AR-CONTENT-01` | PNG 与 JPEG 200；`Content-Type` 精确、`Content-Length` 正确、`X-Content-Type-Options: nosniff`、`Cache-Control` 符合冻结稿 | 冻结稿 §4.7、§8 | MockMvc | 需夹具 | 未执行 |
| `AR-CONTENT-02` | 2,097,153 字节 413 `CONTENT_TOO_LARGE`；2,097,152 字节可 200 | 冻结稿 §4.7、§8 | MockMvc | 需夹具 | 未执行 |
| `AR-CONTENT-03` | HTML、SVG、脚本、动图 415 `UNSUPPORTED_CONTENT_TYPE`；不返回可执行内容 | 核心 §10.4.3；冻结稿 §8 | MockMvc + 浏览器 | 需夹具 | 未执行 |
| `AR-CONTENT-04` | 损坏 PNG、错误文件头、解码失败 415；不返回原字节作为图片 | 冻结稿 §8 | MockMvc | 需夹具 | 未执行 |
| `AR-CONTENT-05` | 投影/`contentUri` 缺失 404；路径非法 400 `INVALID_IDENTIFIER`；内容源失败 502；内容存储失败 503 | 冻结稿 §4.7 | MockMvc + stub | 可自动验证 | 未执行 |
| `AR-CONTENT-06` | 不跟随外部重定向、不把 `contentUri` 暴露为浏览器请求地址；内容失败不改 Origin/编号/ownership/Binding | 冻结稿 §8 | 端口 stub + 浏览器 | 需夹具 | 未执行 |

### 4.6 持久化与 DDL

| 编号 | 验收项（可观察判据） | 来源 | 验证入口 | 依赖类型 | 状态 |
| --- | --- | --- | --- | --- | --- |
| `AR-DDL-01` | 4 张 `artifact_*` 表存在；主键分别为 `inscription_id`、`observation_id`、`binding_id`、`operation_id` | DDL §1–§4 | `information_schema`、`pg_indexes` | 可自动验证 | 未执行 |
| `AR-DDL-02` | `artifact_projection` 的 `origin` 唯一、`current_outpoint` 部分唯一；插入重复值失败 | DDL 注释 | psql 正反用例 | 可自动验证 | 未执行 |
| `AR-DDL-03` | `artifact_number_observation` 的 `(inscription_id,observed_at,source)` 唯一；成功观测部分索引存在 | DDL §2 | psql 正反用例 | 可自动验证 | 未执行 |
| `AR-DDL-04` | 两个 `ACTIVE` 部分唯一索引：同 `bapId` 或同 `origin` 第二个 `ACTIVE` 被拒；`HISTORICAL` 可重复 | DDL §4 | psql 正反用例 | 可自动验证 | 未执行 |
| `AR-DDL-05` | `CHECK`：`ACTIVE` 必须 `evidence_verified=1` 且无结束字段；`HISTORICAL` 必须有结束时点与原因；状态/证据/注册状态枚举非法被拒 | DDL §1–§4 | psql 正反用例 | 可自动验证 | 未执行 |
| `AR-DDL-06` | 无外键；既有 8 表未被修改；`pg_indexes` 与 `table_constraints` 与 DDL 一致 | 冻结稿 §7.5 | `information_schema`、`pg_dump --schema-only` | 可自动验证 | 未执行 |
| `AR-DDL-07` | 重复执行 DDL 不新增对象、不报错；表/列注释存在 | DDL 文件头 | psql 两次执行 | 可自动验证 | 未执行 |
| `AR-DDL-08` | 回滚只删除 4 张 `artifact_*` 表；既有 8 表与数据保留 | DDL 文件头 | psql 回滚脚本 | 可自动验证 | 未执行 |

### 4.7 A01–A09 页面与流程

| 编号 | 验收项（可观察判据） | 来源 | 验证入口 | 依赖类型 | 状态 |
| --- | --- | --- | --- | --- | --- |
| `AR-A01-A` | 工作台 Current、持有、关联历史分组；数字 ID 与 BAP ID 分别可见 | PRD A01-A；核心 §11 28 | 浏览器 + 模拟钱包 | 需夹具 | 未执行 |
| `AR-A01-B` | 无资产显示创建入口；服务错误显示重试；无资产仍可进入内容与身份查找 | PRD A01-B | 浏览器 + 路由 stub | 需夹具 | 未执行 |
| `AR-A01-C` | 访客详情只读；创建入口引导连接/设置，不产生授权 | PRD A01-C | 浏览器 | 需夹具 | 未执行 |
| `AR-A02-A` | 选择有效图片并输入名称；保存后刷新恢复；Review 使用最新完整内容 | PRD A02-A；核心 §11 29 | 浏览器 + IndexedDB 断言 | 需夹具 | 未执行 |
| `AR-A02-B` | 损坏/超限文件或保存失败不覆盖原内容；未保存不宣称已保存 | PRD A02-B | 浏览器 + 存储失败 stub | 需夹具 | 未执行 |
| `AR-A03-A` | Review 显示当前 BAP、公开影响；逐笔显示身份签名；创建与默认关联分别反馈；编号未分配不预发号 | PRD A03-A；核心 §11 30/31 | 浏览器 + 模拟钱包 | 需夹具 | 未执行 |
| `AR-A03-B` | 钱包取消、签名无效或归属不匹配：显示取消/失败，保留草稿，不广播 | PRD A03-B | 浏览器 + 钱包 outcome | 需夹具 | 未执行 |
| `AR-A03-C` | 创建成功但默认关联失败：用同一 Artifact 只重试关联，不重复创建 | PRD A03-C；核心 §11 30 | 浏览器 + 后端夹具 | 需夹具 | 未执行 |
| `AR-A03-D` | 广播回执丢失或提交后刷新：只查询原操作；未确认未接收前不重复提交 | PRD A03-D；核心 §11 40 | 浏览器 + 操作查询 | 需夹具 | 未执行 |
| `AR-A03-E` | Review 后改内容、换目标或切账户：旧 Review/授权失效；已提交结果留原身份 | PRD A03-E；核心 §11 32 | 浏览器 + 账户切换 | 需夹具 | 未执行 |
| `AR-A04-A` | creator、signer、owner、关联身份分别标注；复制值完整；样例验证不冒充真实验证 | PRD A04-A；核心 §11 12/33 | 浏览器 + 详情夹具 | 需夹具 | 未执行 |
| `AR-A04-B` | 无有效 Binding 或内容加载失败：显示提示与占位，不推导关联身份 | PRD A04-B | 浏览器 | 需夹具 | 未执行 |
| `AR-A04-C` | HTML、SVG、损坏图片、含标记元数据：不执行、不注入；只显示类型与占位 | PRD A04-C；核心 §11 34 | 浏览器 + 内容夹具 | 需夹具 | 未执行 |
| `AR-A05-A` | 5 确认显示尚未稳定；第 6 个确认变稳定；签名与 Binding 状态不随之改变 | PRD A05-A；核心 §11 13 | 观测夹具 + 浏览器 | 需夹具 | 未执行 |
| `AR-A05-B` | 未入块显示待确认；已确认未回填显示解析中；不显示假编号；编号未分配仍可设 Current | PRD A05-B；核心 §11 4/42/44 | 观测夹具 + 浏览器 | 需夹具 | 未执行 |
| `AR-A05-C` | 重组后先待核实，再按新事实降级或更新；Inscription ID 不变 | PRD A05-C；核心 §11 5 | 观测夹具 + 浏览器 | 需夹具 | 未执行 |
| `AR-A05-D` | 查询失败不用缓存宣称稳定；转移确认数不覆盖铭文确认数 | PRD A05-D；核心 §11 14 | 观测夹具 + 浏览器 | 需夹具 | 未执行 |
| `AR-A06-A` | 设置另一 Artifact 为 Current：成功才替换，旧关联进历史；数字查找只有一个当前结果 | PRD A06-A；核心 §11 15/35 | 浏览器 + BIND 夹具 | 需夹具 | 未执行 |
| `AR-A06-B` | 已是 Current 不重复授权；资格未知要求核实；并发变化重新 Review；失败保留原 Current | PRD A06-B；核心 §11 35 | 浏览器 + 并发夹具 | 需夹具 | 未执行 |
| `AR-A07-A` | 转移广播即生效；旧 Current 失效；接收方重新 BIND 后才 Current | v1.0.0 A5 | artifact.feature A5 | 真实栈 | 由 v1.0.0 承接 |
| `AR-A07-B` | 接收 BAP 当前地址、双签名、OWB2 载荷与错误码 | v1.0.0 A3/A4/A10 | artifact.feature A3/A4/A10 | 真实栈 | 由 v1.0.0 承接 |
| `AR-A07-C` | 切账户清空未提交 Review；失败不恢复、不重复广播 | v1.0.0 A9 | artifact.feature A9 | 浏览器 | 由 v1.0.0 承接 |
| `AR-A08-A` | 所有权或 Origin 失效：恢复有效 Current 或无 Current；资产与 Identity 不删除 | PRD A08-A；核心 §11 37 | 浏览器 + 失效夹具 | 需夹具 | 未执行 |
| `AR-A08-B` | 仅服务临时不可用：显示待核实与重试，不冒充永久失效 | PRD A08-B；核心 §11 37 | 浏览器 + 503 stub | 需夹具 | 未执行 |
| `AR-A09-A` | `165` 与 `#165` 得到同一 Artifact 与 BAP ID；复制编号为完整数字串 | PRD A09-A；核心 §11 2/38 | 浏览器 + 查找夹具 | 需夹具 | 未执行 |
| `AR-A09-B` | 资产存在但无有效关联：只返回资产和无关联说明，不用 creator/owner 填充 | PRD A09-B | 浏览器 + 查找夹具 | 需夹具 | 未执行 |
| `AR-A09-C` | 未找到、服务故障、重组、输入无效分别反馈；待核实无错误身份跳转 | PRD A09-C；核心 §11 39 | 浏览器 + 错误夹具 | 需夹具 | 未执行 |
| `AR-A09-D` | 超出安全整数范围不丢精度；快速更换查询时旧响应不覆盖新结果 | PRD A09-D；核心 §11 38 | 浏览器 + 网络延迟 stub | 需夹具 | 未执行 |

### 4.8 跨切面

| 编号 | 验收项（可观察判据） | 来源 | 验证入口 | 依赖类型 | 状态 |
| --- | --- | --- | --- | --- | --- |
| `AR-X01` | 语言/主题切换不改变 Review 快照、内容、编号、确认数、关联身份与授权状态；状态不只靠颜色 | 核心 §11 41 | 浏览器截图 + 文案断言 | 需夹具 | 未执行 |
| `AR-X02` | 320px 布局与键盘操作可用；焦点顺序与错误提示可读 | 前端设计 §9 | 浏览器 | 需夹具 | 未执行 |
| `AR-X03` | 多标签页写锁互斥；存储失败保留草稿；不显示假成功 | 前端设计 §4 | 浏览器 + 存储 stub | 需夹具 | 未执行 |
| `AR-X04` | 一次操作拆成多笔时逐笔有独立 `operationId` 与证据；历史签名按签名时有效密钥验证 | 核心 §11 31；冻结稿 §4.0.7 | 单测 + DB 夹具 | 需夹具 | 未执行 |
| `AR-X05` | 未保存不进入 Review；结果未知只查询；刷新/切账户先查询 | 核心 §11 40 | 浏览器 + 恢复夹具 | 需夹具 | 未执行 |

### 4.9 test-java `artifact_v010` 执行

本组用例的执行计划见[测试计划-Artifact-1Sat与Binding](../../../../iteration-tests-java/tasks/artifact_v010/docs/测试计划-Artifact-1Sat与Binding-20261205.md)；任务包与脚本尚未落地，状态一律未执行，不预填通过。

| 编号 | 验收项（可观察判据） | 来源 | 验证入口 | 依赖类型 | 状态 |
| --- | --- | --- | --- | --- | --- |
| `AR-E2E-01` | `artifact_v010` 生成真实 CREATE（ord+SIGMA）、BIND/REMOVE（OwnWord Binding）fixture；raw/EF/BEEF 同交易 txid 一致；Yours parity 夹具与 Node/Java 双向验签可复现 | 测试计划 §5、§8 | `tasks/artifact_v010/scripts/gen-fixtures.sh`、fixture 单测、Node parity 脚本 | 需夹具 | 未执行 |
| `AR-E2E-02` | CREATE 的 raw/EF/BEEF 均 201 `registered`；投影字段符合 `AR-SYNC-20`；SIGMA 202/422 负例不写投影 | 测试计划 §6 | `HttpFixtureRunner` + DB 断言 | 需夹具 | 未执行 |
| `AR-E2E-03` | BIND/REMOVE 的 EF/BEEF 201：`artifact_binding` 新 `ACTIVE`、旧 `ACTIVE` 转 `HISTORICAL`（`REPLACED`/`REMOVED`），投影 `currentOutpoint` 更新；raw 同交易 202 不写 | 测试计划 §6 | `HttpFixtureRunner` + DB 断言 | 需夹具 | 未执行 |
| `AR-E2E-04` | 负向矩阵：SIGMA 篡改/地址不匹配/vin 越界/多段 tape、EF/BEEF 解析失败、owner 花费错误、stale outpoint、重复 `ACTIVE`、TRANSFER 分别按 422/409 返回，且目标表无越界写入 | 测试计划 §7 | HTTP 用例 + `pg-find` 无写入断言 | 需夹具 | 未执行 |
| `AR-E2E-05` | PostgreSQL 断言：`artifact_projection`、`artifact_operation`、`artifact_binding` 的字段、状态、计数与唯一索引符合契约；负例不写 | 测试计划 §8 | `common/scripts/run.sh` + `pg-find` | 可自动验证 | 未执行 |
| `AR-E2E-06` | 读侧回归与浏览器复核：详情、库存、查找、内容、操作查询仍按原契约返回；浏览器只读路径无回归，写入口仍受钱包能力门禁 | 测试计划 §9 | 真实 HTTP + 浏览器截图 | 需夹具 | 未执行 |

## 5. 判定与放行

### 5.1 判定口径

- 单元/策略：断言失败、异常或跳过关键用例即不通过；执行数看 surefire，不看 `BUILD SUCCESS`。
- Web/契约：状态码、响应键集、键序、null 行为与冻结稿逐项比对；快照差异必须解释。
- 持久化：正例写入成功，反例被对应约束拒绝；约束名与 DDL 一致。
- E2E：同一 `bapId`/`txid`/`inscriptionId` 在请求、响应、数据库三层一致；幂等与错误分支分别有 case ID。
- 前端：typecheck/lint/build/test 全绿；浏览器场景按 A01–A09 子项记录，不以单测替代页面证据。
- 外部阻塞：只记录阻塞条件、影响用例与关闭责任，不把夹具结果写成外部通过。

### 5.2 放行条件

1. `AR-API-01`～`AR-API-08`、`AR-READ-01`～`AR-READ-09`、`AR-SYNC-01`～`AR-SYNC-25`、`AR-OBS-01`～`AR-OBS-07`、`AR-CONTENT-01`～`AR-CONTENT-06`、`AR-DDL-01`～`AR-DDL-08`、`AR-E2E-01`～`AR-E2E-06` 中标记“可自动验证/需夹具”的用例全部执行并有证据。
2. `AR-A01`～`AR-A09` 中可执行的页面路径有浏览器证据；A07 由 v1.0.0 `artifact.feature` 验收。
3. 核心 §11 的 2、4、5、12～15、28～47 均有对应用例结论；无“未映射”条目。
4. 外部阻塞项按 §6 登记；主网、真实钱包、编号源、内容源未验证时，交付说明必须写明。
5. 后端 `clean test` 0 失败、Checkstyle 0、`ArchitectureRulesTest` 全绿、`OpenApiContractTest` 7→14；前端 typecheck/lint/build/test 0 失败。
6. test-java `artifact_v010` 的 CREATE SIGMA、raw/EF/BEEF、BIND/REMOVE 201、负向矩阵与 DB 断言执行通过，证据写入 `.tmp/test-evidence/<run-id>/`。
7. 人工复核契约、DDL 与验收结果后，才可把任务状态从 `needs-review` 改为 `done`；代理不自行标记 `done`。

## 6. 外部依赖与阻塞

| 编号 | 依赖 | 影响用例 | 关闭责任 |
| --- | --- | --- | --- |
| `DEP-AR-01` | Inscription Number 源（`SUP-10`） | `AR-READ-05`、`AR-READ-06`、`AR-OBS-01`、`AR-A05-*`、`AR-A09-*` | metanet4j Indexer；`OQ-BE-AR-03` |
| `DEP-AR-02` | 创建签名 verifier：`SigmaArtifactSignatureVerifier`（SIGMA tape + creator 派生）；设计已关闭，实现待完成 | `AR-SYNC-01`、`AR-SYNC-20`、`AR-SYNC-21`、`AR-A03-A`、`AR-E2E-02` | 本仓 + 测试工程；`OQ-BE-AR-11` |
| `DEP-AR-03` | 钱包 `inscribe`、SIGMA 签名生成、BAP 签名、owner 花费签名 | `AR-SYNC-04`、`AR-SYNC-06`、`AR-SYNC-07`、`AR-SYNC-20`、`AR-A03-*`、`AR-A06-*` | 前端/Wallet Adapter；决策记录 §5 |
| `DEP-AR-04` | Ordinal 查询上游（OrdFS/1sat 等） | `AR-SYNC-08`～`AR-SYNC-13`、`AR-OBS-03`、`AR-OBS-04` | Chain Query/运维；`OQ-BE-AR-12` |
| `DEP-AR-05` | 内容源（OrdFS/1Sat） | `AR-CONTENT-01`～`AR-CONTENT-06` | 本仓 + 前端；`OQ-BE-AR-08` |
| `DEP-AR-06` | 主网 | A07、真实交易向量、确认/重组 | 发布前联调 |
| `DEP-AR-07` | OwnWord Binding 真实交易向量 | `AR-SYNC-05`～`AR-SYNC-13`、`AR-SYNC-25` | 本仓 + Contracts；`OQ-BE-AR-04` |
| `DEP-AR-08` | 4 张表 DDL 评审与执行 | `AR-DDL-01`～`AR-DDL-08`、全部写侧 | 平台存储负责人；`OQ-BE-AR-01` |
| `DEP-AR-09` | Identity 可用性/销毁门禁 | `AR-SYNC-01`、`AR-READ-03` | Identity；`OQ-BE-AR-06` |
| `DEP-AR-10` | Yours 1Sat 对照基线（`@1sat/actions` 0.0.235、`@1sat/templates` 0.0.44、`@bsv/sdk` 2.8.11）与 parity 夹具 | `AR-SYNC-23`、`AR-SYNC-24`、`AR-E2E-01` | 测试工程 + Contracts；`OQ-BE-AR-14` |

阻塞项只改变执行状态，不改变验收标准；关闭后必须补执行并更新证据，不能把“阻塞解除”本身当作通过。

## 7. 依据

- 产品与领域：[Artifact 核心认知](../../domain/artifact/核心认知-Artifact.md) §6.1、§7.14、§9.4、§11、§12；[决策记录：OwnWord Binding 协议](../../domain/artifact/决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)；[决策记录：交易格式与 SIGMA](../../domain/artifact/决策记录-Artifact交易格式与SIGMA-v0.1.0-20261205.md)。
- 契约与数据：[契约冻结稿](../artifact/Contracts-Artifact-v0.1.0-20261205.md)；[DDL](../../../../backend-worktree/artifact-v0.1.0/metanet4j-component/metanet4j-store-sql/src/main/resources/ddl/artifact-v0.1.0.sql)；[artifact.feature](artifact.feature)。
- 设计与实现：[Artifact 领域设计](../../domain/artifact/领域设计-Artifact-v0.1.0-20261205-145354.md)；[后端实现设计](../../domain/artifact/实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md)；[后端代码结构设计](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md)；[前端实现设计](../../frontend/artifact/实现设计-Artifact-v0.1.0-20261205-145354.md)。
- 任务与基线：[后端任务计划](../../../../backend-worktree/artifact-v0.1.0/doc/计划-Artifact后端实现-20261205.md)；[后端任务状态](../../../../backend-worktree/artifact-v0.1.0/feature_list.json)；[test-java 测试计划](../../../../iteration-tests-java/tasks/artifact_v010/docs/测试计划-Artifact-1Sat与Binding-20261205.md)。

文档同步项：核心认知 §7.14、[冻结稿 §6.2.1](../artifact/Contracts-Artifact-v0.1.0-20261205.md)、[实现设计](../../domain/artifact/实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md) 已统一为“载荷 `outpoint` 是本次交易花费的当前输出”；新 outpoint 由交易唯一 1-sat 输出派生，不写入载荷。
