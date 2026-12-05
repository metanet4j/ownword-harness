# OwnWord 生成态 OpenAPI（Artifact v0.1.0，2026-12-05）

- 生成物：[ownword-generated-v0.1.0-artifact-20261205.yaml](ownword-generated-v0.1.0-artifact-20261205.yaml)
  （`/v3/api-docs.yaml` 原样落盘，未手工编辑；954 行，sha256 `f4499f6409f7315847082224991f8b502c1099d935d7b9ca3e514f63a89ebc29`）。
- 事实源：`metanet4j-ownword` 的代码注解（`@Operation`/`@Parameter`/`@ApiResponses`/`@Tag` 与
  `@OwnWordApi`），由 springdoc 3.1.1 在运行期生成；`common/api/OpenApiConfig.java` 负责 `x-*` 映射与
  `x-api-panorama`。**不手写契约字段。**
- 规模：14 条路由（既有 7 条 + Artifact 7 条），`Artifact` tag 新增；`x-api-panorama` 14 行。
- 语义契约：[Artifact 契约冻结稿](../artifact/Contracts-Artifact-v0.1.0-20261205.md)；本快照只反映代码
  生成的真实 HTTP 表面，字段语义以冻结稿为准。
- 生成命令：`mvn -o -pl metanet4j-ownword test -Dtest=OpenApiContractTest`，产物在
  `metanet4j-ownword/target/openapi/ownword-api.yml`。
