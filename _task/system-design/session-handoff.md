# 当前交接

当前事项 `core-cognition-doc-position-v040` 已交付，状态 needs-review，无其他 in-progress 项。本次在[核心认知 §0](spec/核心认知.md)新增 §0.1“跨端共享的产品事实”判据；范围和证据见[feature_list.json](feature_list.json)及[progress.md](progress.md)。

§0.1 明确三道判据（消费范围、稳定范围、语义层级）、反事实测试、事实与决策分界及五类定义归属。既有 SSOT 声明、编号和产品事实未变；§7.2–7.3 属性表和 §9.2 状态图未迁移。

已通过：`feature_list.json` 可解析、`git diff --check` 通过；未运行产品代码、原型或真实钱包/主网验证。

唯一下一步：人工复核 §0.1，再按判据核对 §5.2 端口命名、§7.2 钱包路径字段和 §9.2.4 恢复步骤的归属。人工复核前维持 needs-review，`approvedForRelease=false`、`specSnapshot=null` 保持原值。
