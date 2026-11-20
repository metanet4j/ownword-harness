# 当前交接

当前事项 `identity-domain-role-separation-v040` 已交付，状态 needs-review，无其他 in-progress 项。已按方案 A 完成核心认知与 Identity 领域的角色分离；范围和证据见[feature_list.json](feature_list.json)及[progress.md](progress.md)。

核心认知保留共享产品实体、属性、状态、不变量和集成事件；Identity 领域新增聚合结构、D-ID-01~03 本地对象、钱包路径字段、§6.3 分流表、§7 领域事件定义和 §8 端口映射。核心已删除 Domain、Frontend、Contracts 三个下游链接，端口名与失败语义归 Domain，API 形状归 Contracts。

已通过：`feature_list.json` 可解析且 24 个事项 id 唯一；修改文件相对链接与锚点 0 缺失、围栏成对；`git diff --check` 通过。未运行产品代码、原型、真实钱包、Java/TS 运行时或主网验证。

唯一下一步：人工复核方案 A 的职责切分；通过后再评估 Content、Artifact、Relationship、Explorer 的端口迁移与 ID-A02~A04 缺口登记。人工复核前维持 needs-review，`approvedForRelease=false`、`specSnapshot=null` 保持原值。
