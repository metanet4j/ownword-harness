# OwnWord 生成态 OpenAPI（v0.4.0，代码注解为唯一事实源）

- 生成物：[ownword-generated-v0.4.0-20261126-1800.yaml](ownword-generated-v0.4.0-20261126-1800.yaml)
  （`/v3/api-docs.yaml` 原样落盘，未手工编辑；653 行，sha256 `9a4828e8022cea51d7131d71347016a91edc4539457628c1787f202bc42279ff`）。
- 事实源：`metanet4j-ownword` 的代码注解——`@Operation`/`@Parameter`/`@ApiResponses`/`@Tag`
  与 `@OwnWordApi`（`common/api/OwnWordApi.java`）；由 springdoc 3.1.1 在运行期生成，
  `common/api/OpenApiConfig.java` 负责 `x-*` 映射与根级 `x-api-panorama`。**不手写契约字段。**
- OpenAPI 版本：`3.1.0`（springdoc 3.1.1 默认 `OPENAPI_3_1`，配置中显式固定）；
  `info.title` = `OwnWord Identity and Transaction Sync API`，`info.version` = `0.4.0`。
- 契约地位：本文件是 v0.4.0 当前唯一的契约快照，只反映当前分支代码的真实 HTTP 表面；不保留手写 OpenAPI 对照件，契约变更只通过代码注解与重新生成完成。

## 重新生成

```bash
export JAVA_HOME=$HOME/.sdkman/candidates/java/25.0.4.1-tem
MVN="$HOME/.sdkman/candidates/maven/3.9.16/bin/mvn -s $HOME/.m2/metanet4j-settings.xml -B"
TASK_ROOT=/home/haodev/ownword/_task/backend-worktree/ownword-identity-refactor

cd "$TASK_ROOT/metanet4j-component"
$MVN -o -B -pl metanet4j-ownword test -Dtest=OpenApiContractTest
cp metanet4j-ownword/target/openapi/ownword-api.yml \
   "$TASK_ROOT/../../system-design/spec/contracts/openapi/ownword-generated-v0.4.0-20261126-1800.yaml"
```

`springdoc-src` worktree 是 S6 的隔离起点，`2c8072f`/`7f4ed71` 已进入主重构分支后以
`metanet4j-component` 为准重新生成；两个 worktree 的代码注解一致时产物应逐字节相同。

也可以直接请求运行中的应用：`GET /v3/api-docs`（JSON）或 `GET /v3/api-docs.yaml`（YAML）；
Swagger UI 默认在 `/swagger-ui.html`（生产可按需设置 `springdoc.swagger-ui.enabled=false`）。

## 覆盖范围（10 条路径，全部带注解）

| # | Method | Path | operationId | x-fid | 状态码 | 说明 |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | GET | `/health` | `getHealth` | `F-API-05` | 200/503 | health 视图；Mongo 异常映射 503 |
| 2 | GET | `/api/v1/identities/{bapId}` | `getPublicIdentity` | `F-ID-05` | 200/400/502/503 | 公共身份解析与来源覆盖 |
| 3 | GET | `/api/v1/identity-operations/{id}` | `getLegacyIdentityOperation` | `F-API-01` | 200/404/503 | 操作回执读取（历史兼容路径） |
| 4 | GET | `/api/v1/operations/{id}` | `getPublicOperation` | `F-API-02` | 200/404/503 | 白名单操作字段 |
| 5 | GET | `/api/v1/assets/{id}` | `getIdentityAsset` | `F-API-03` | 200/400/404/503 | 头像资产字节与契约响应头 |
| 6 | GET | `/api/v1/transactions/{txid}` | `getTransactionEvidence` | `F-API-04` | 200/400/404/502/503 | 交易证据读取 |
| 7 | POST | `/api/v1/transactions/sync` | `syncSignedTransaction` | `F-ID-02` | 200/201/202/400/409/422/429/502/503 | 同步钱包已广播签名交易；写回执、`chain_events`、头像资产 |
| 8 | GET | `/api/v1/contents` | `listContents` | `F-API-07` | 200/400/503 | 按作者分页读取内容 |
| 9 | GET | `/api/v1/contents/{txid}` | `readContent` | `F-API-06` | 200/202/400/404/422/502/503 | 单条内容投影；live 回读并缓存来源 |
| 10 | GET | `/api/v1/contents/{txid}/versions` | `readContentVersions` | `F-API-08` | 200/400/404/503 | 同一作品的修订分页 |

- 10 条操作均为 `@Operation`（operationId/summary/description）+ `@OwnWordApi`，带
  `x-fid`/`x-module`/`x-side-effect`/`x-idempotency`/`x-compatibility` 五个扩展；
  `x-api-panorama` 10 行全部有 `function/module/sideEffect/idempotency/compatibility`。
- 根 `tags` 为 Identity/Transaction/Content/Health，10 条操作各自挂且只挂一个 tag；
  operationId 全局唯一（契约测试断言）。
- 状态码只登记控制器与异常映射实际可达的分支：通用 `400 INVALID_REQUEST`、Mongo/文件异常
  `503 STORAGE_UNAVAILABLE`/`ASSET_STORAGE_UNAVAILABLE` 由各控制器的 `@ExceptionHandler` 兜底；
  POST 的 403 `ORIGIN_MISMATCH`/413 `REQUEST_TOO_LARGE` 由 `common/web/RequestBoundary` 过滤器直写，
  不经过控制器，未登记为操作响应（已知差异，见 §已知缺口）。

### `x-fid` 取值约定

- `F-ID-02`：产品功能编号（PublishIdentity，同步写侧身份验签与回执编排）。
- `F-ID-05`：产品功能编号（GetPublicIdentity），来自 Identity 领域设计。
- `F-API-01`～`F-API-08`：为「尚无产品功能编号的读侧/health 端点」引入的 **API 面编号**，
  不是新产品功能点；待领域设计登记功能编号后替换。约定写在 `OwnWordApi` 的 Javadoc 中。

## 已知缺口与后续

1. **响应/请求 schema 粒度**：控制器返回 `ResponseEntity<Map<String, Object>>` 或 `byte[]`，
   生成结果为 `object`（`additionalProperties: {}`）或 `string`（`format: byte`）级 schema；
   信封字段（`data`/`meta`/`error.code` 等）与 `TransactionSyncRequest` 未逐字段建模。
   本任务不手写契约，后续应由类型化 DTO + 注解驱动细化，而不是回填手写 YAML。
2. **错误响应**：`@ApiResponses` 只登记状态码与错误码文本；错误信封
   （`error{code, retryable, field}`）未在 schema 中建模，运行时以 `common/api/ApiError` 与
   `common/web/ApiResponses` 为准。
3. **过滤器级错误**：`RequestBoundary` 直写的 403/413 响应无 `field` 键且不进入控制器契约，
   作为已知差异保留，由后续 P5 契约快照回归覆盖。
4. **契约唯一来源**：手写 OpenAPI 已删除，契约只由代码注解生成；新增字段或错误先补注解与类型化 DTO，再重新生成，不回填手写 YAML。
5. **运行期暴露面**：`/v3/api-docs` 与 `/swagger-ui.html` 默认随 springdoc starter 暴露，
   生产部署需显式关闭或加访问控制（`springdoc.api-docs.enabled`/`springdoc.swagger-ui.enabled`）。

## 校验

- `OpenApiContractTest`（`metanet4j-ownword/src/test/java/com/metanet4j/ownword/contract/`）：
  真实启动 Spring Boot（随机端口）→ 请求 `/v3/api-docs` 与 `/v3/api-docs.yaml`，断言
  10 条路径、10 条操作 operationId 非空且唯一、tag 属于 Identity/Transaction/Content/Health、
  5 个 `x-*` 齐全、`x-api-panorama` 10 行且字段齐全、YAML 落盘
  `target/openapi/ownword-api.yml`。
- 验证命令与结果（2026-11-26，主重构 worktree `metanet4j-component`）：
  `mvn -o -B -pl metanet4j-ownword clean test` → **95/95**（errors=0/skipped=0/failures=0）；
  `mvn -o -B -pl metanet4j-ownword verify -DskipTests` → Checkstyle **43 条**（与基线一致，无新增）。
- 离线依赖：`org.springdoc:springdoc-openapi-starter-webmvc-ui:3.1.1`
  （含 `springdoc-openapi-starter-webmvc-api/common`、`swagger-core-jakarta 2.2.55`、
  `swagger-ui 5.32.14`）已从隔离仓库 `~/.m2/metanet4j` 解析，无需联网。
