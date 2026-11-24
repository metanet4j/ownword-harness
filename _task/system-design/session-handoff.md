# 当前交接

当前事项 `identity-availability-v040` 已交付，状态 needs-review，无其他 in-progress 项。范围和证据见[feature_list.json](feature_list.json)及[progress.md](progress.md)。

用户裁决分两轮：① 停用/启用只留状态入口，后台管理功能暂不处理，通过修改数据生效，公开读取隐藏或标记不可用；② BAP 协议支持销毁身份，需独立状态与状态边界，不能与停用混同。

已落地：核心认知 §9.2.5（ENABLED/DISABLED、数据维护、审计）与 §9.2.6（DESTROYED、root 签名 `ID ... 0`、终态、证据门槛）、ID-A09/A10、F-ID-06、V-ID-05、EV-ID-09/10、ID-13/14、不变量 16~19、§11.21~24、§12.9/12.10；后端新增 VerifyIdentityDestruction、D-BE-11/12、§7.5，前端新增 DestructionView 与双状态门禁；Transaction 先查销毁再查可用性；OpenAPI 移除管理端路由并增加 `kind=destroyed`/`destroyedTxid`；BDD 29 个场景；PRD 区分停用与销毁。

参考实现：BAP PROTOCOL 定义销毁；bsv-bap 0.3.4 无实现；1sat-stack 对地址 0 解析失败；Yours/@1sat/actions 无销毁 Action。故销毁证明仍待 §12.10 关闭，关闭前保持 ACTIVE/UNKNOWN。

已通过：相对链接/锚点可解析；OpenAPI YAML 可解析（5 路径、24 schema，无管理端路由）；feature_list.json 可解析且 29 个 id 唯一；表格列数检查通过。未运行浏览器、原型、真实钱包、Java/TS 运行时、数据维护或主网验证。

唯一下一步：人工复核停用与销毁的状态边界、销毁证据门槛与公开页面表现。人工复核前维持 needs-review，`approvedForRelease=false`、`specSnapshot=null` 保持原值。
