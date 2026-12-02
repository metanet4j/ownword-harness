# OwnWord OpenAPI

- [ownword-generated-v0.4.0-20261126-1800.yaml](ownword-generated-v0.4.0-20261126-1800.yaml)：**由代码注解运行期生成（springdoc 3.1.1）的当前 HTTP 表面**，覆盖 10 条路由。v0.5.0 设计新增 `GET /api/v1/transactions/{txid}/proof`；当前生成态尚未包含，代码注解落地后重新生成，不手写 YAML。
- 事实源：`metanet4j-ownword` 的 `@Operation`／`@Parameter`／`@ApiResponses`／`@Tag` 与 `@OwnWordApi`（`common/api/OwnWordApi.java`）；`common/api/OpenApiConfig.java` 负责 `x-*` 映射与根级 `x-api-panorama`。**不手写契约字段**，本目录不保留第二份手写 OpenAPI。
- 生成方式、10 条路径映射、`x-fid` 取值约定与已知差异（schema 粒度、错误信封、过滤器级 403/413、运行期暴露面、重新生成命令）见 [ownword-generated-v0.4.0-README.md](ownword-generated-v0.4.0-README.md)。
- 对照前端：[ownword-web/lib/domain/types.ts](https://github.com/metanet4j/ownword-web/blob/feature/ownword-v0.2.0/lib/domain/types.ts)、[publish.ts](https://github.com/metanet4j/ownword-web/blob/feature/ownword-v0.2.0/lib/domain/publish.ts)。

产品版本的统一不改变已有 `/api/v1` HTTP 主版本路径，后续破坏性变更需单独兼容性评审。
