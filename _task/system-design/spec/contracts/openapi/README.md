# OwnWord OpenAPI

- [ownword-generated-v1.0.0-20261219.yaml](ownword-generated-v1.0.0-20261219.yaml)：由 `metanet4j-ownword` 代码注解运行期生成的当前 HTTP 表面，覆盖 **31 条 GET/POST/PUT 路由**。
- 事实源：`metanet4j-ownword` 的 `@Operation`、`@Parameter`、`@ApiResponses`、`@Tag` 与 `@OwnWordApi`；`common/api/OpenApiConfig.java` 负责 `x-*` 映射与根级 `x-api-panorama`。不手写契约字段。
- 生成命令：在 `backend/metanet4j-component` 使用 JDK 25 与隔离 Maven 设置运行 `OpenApiContractTest`，测试请求 `/v3/api-docs.yaml` 并写入 `metanet4j-ownword/target/openapi/ownword-api.yml`，再复制到本目录。
- 2026-12-26 验证：`OpenApiContractTest` 1 run / 0 fail / 0 error / 0 skip；生成物 31 条路径、31 条 `x-api-panorama`。
- 产品版本统一不改变 `/api/v1` HTTP 主版本路径；破坏性变更需单独兼容性评审。
