# Explorer 领域入口

> Explorer 属于当前 v1.0.0 目标；本入口只做导航，产品事实以核心认知为准。评审前保持 `needs-review`。

## 当前依据

- [Explorer 核心认知](核心认知-Explorer.md)：精确查找、公开主页、公开详情、标签结果与偏好的产品事实。
- [Explorer 完整时序图](时序图-Explorer-完整流程/README.md)：当前实现的 BAP ID 查找、数字 ID 查找、编号格式、Find 结果、公开读取与偏好，含现状观察与待确认。
- [Explorer/Find 前端实现设计](../../frontend/explorer/实现设计-Explorer与Find-v1.0.0-20261219-124500.md)
- [E2E 数据几何与视觉设计](../../frontend/explorer/E2E设计-v1.0.0数据几何与视觉-20261219-124500.md)
- [Explorer BDD](../../contracts/acceptance/explorer.feature)
- [当前版本清单](../../versions/v1.0.0.yaml)

## 已核实的范围与实现缺口

完整 BAP ID 精确查找、Inscription Number 查找与关联解析、编号格式与超范围、Find 结果展示与偏好、公开主页/公开详情/标签结果读取均有当前代码与 E2E 用例依据。完整时序图记录了当前实现与核心认知/契约之间的差距，包括 BAP ID 查找读取 Artifact 库存结构与后端扁平结构不匹配、数字 ID 查找不检查关联身份可用性/销毁、默认 profile 编号源不可用，以及 `DESTROYED`/`UNAVAILABLE` 等结果的契约口径。

当前文档未运行浏览器、前端/后端测试或 E2E；验证范围为代码、DDL、生成态 OpenAPI 与用例文本核对。
