# 当前交接

当前事项 `domain-merge-frontend-backend-v040` 已交付，状态 needs-review，无其他 in-progress 项。范围和证据见[feature_list.json](feature_list.json)及[progress.md](progress.md)。

用户要求：领域设计把前端、后端合并，不再区分；职责结构说明不同领域由各自代码仓库实现。

已落地：

- [Identity 领域设计](spec/domain/identity/领域设计-Identity-v0.4.0-20261126-150643.md)：原跨端契约、前端领域设计、后端领域设计合并为一份，按七维组织；三份输入 76 个编号与 21 个端口 0 缺失；本地对象 `D-ID-01~21`、待确认 `OQ-ID-01~13` 附迁移表；验收 A1–A46。
- [核心认知-共有](spec/domain/核心认知-共有.md)：§5.1.2 改为 8 个领域上下文（Wallet、Identity、Content、Artifact、Relationship、Explorer、Transaction、Chain Query）；§5.2 能力表按领域重写；共有分册与 Identity 分册去除前后端指代。
- 上下文映射、子域清单、[Domain 入口](spec/domain/README.md)、[spec 入口](spec/README.md)同步为 8 上下文；[职责结构](spec/职责结构.md)新增“领域与代码仓库”，现有 `frontend/`、`backend/` 子仓库标为当前基线，领域仓库命名与拆分待确认。
- 原三份 Identity 设计保留原位并标注 superseded，避免断链并保留追溯；原[核心认知](spec/核心认知.md)标注已拆分，入口改指共有与领域核心认知。

验证：502 条相对链接与锚点可解析；合并文档 46 张表列数一致、围栏成对；YAML/JSON 可解析；源核心认知未改业务内容（仅增加拆分状态说明）。

未验证：合并文档的业务完整性只做了编号与格式覆盖，未逐条评审语义；领域仓库命名与拆分方案未定；真实钱包、主网与历史验签门禁未变。

唯一下一步：人工评审合并后的 Identity 领域设计与 8 上下文模型，确认领域仓库命名与拆分方案。
