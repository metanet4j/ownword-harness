# OwnWord v1.0.0 产品范围与版本设计入口

> 状态：**needs-review**。本文是 v1.0.0 的 PRD 入口与范围索引，不替代各模块设计正文。
> 产品事实以[共有核心认知](../../domain/核心认知-共有.md)与各领域核心认知为准；页面、流程和视觉以绑定 Spectrum S2 的[当前原型](../../../../_task/prototype-worktree/ownword-v0.1.0/ownword-prototype/version.json)和模块设计为准。
> 原型基线：`4ae7e88 / v1.0.0-r18`；内容版本：`v1.0.0`。

## 1. 版本目标

OwnWord v1.0.0 将已有的 Identity、Artifact、Content、Relationship 与公开主页能力整合为完整产品版本，并新增：

1. Content 媒体库、上传、独立媒体发布、文章媒体插入与统一公开阅读。
2. 标准 BitcoinSchema Tags 的编辑、签名、展示、筛选与结果页。
3. Like/Unlike、Reply、Repost 与最多三层评论列表。
4. Identity 视觉与交互按原型高保真落地，以及公开页面评论整改。
5. Artifact BAP 归属与 BAP→BAP 转移的生产收口。
6. Review 无快照、后端状态权威与 Content 草稿例外的全模块统一。

## 2. 范围

| 模块 | v1.0.0 范围 | 设计入口 |
| --- | --- | --- |
| Identity | My Identity/公开身份/Review/Ready/Security 视觉与交互按原型、Review 当前值、密钥轮换与状态门禁 | [原型 v1.0.0-r18](../../../../prototype-worktree/ownword-v0.1.0/ownword-prototype/version.json) |
| Content | Markdown、媒体库、独立媒体 Post、Tags、Revision、Reader/History/Share | [Content v1.0.0 设计](content/设计文档-Content多媒体管理-v1.0.0-20261211-101700.md) |
| Social/Comment | Like/Unlike、Reply、Repost、三层评论、旧 Reply 兼容、公开计数与分页 | [Content v1.0.0 设计](content/设计文档-Content多媒体管理-v1.0.0-20261211-101700.md) |
| Artifact | CREATE、BIND、REMOVE、BAP 归属、BAP→BAP 转移、双签名、库存与迁移 | [Artifact 核心认知](../../domain/artifact/核心认知-Artifact.md)与[后端 v1.0.0 设计](../../backend/artifact/实现设计-Artifact-v1.0.0-20261219-112000.md) |
| Relationship | Follow/Unfollow、Friend 申请/接受、公开名单与 Review 当前值 | [Relationship 核心认知](../../domain/relationship/核心认知-Relationship.md) |
| Explorer | 公开主页、公开内容/媒体/标签、Find、评论与社交整合、返回链路 | [Explorer 核心认知](../../domain/explorer/核心认知-Explorer.md) |
| Supporting | Yours Wallet 交易执行、AIP/归属验证、内容同步、链与 Ordinal 查询 | [支撑域](../../domain/supporting/README.md) |

## 3. 跨模块规则

- Review 只确认当前值；前端不保存 Review 快照、Journal、已签恢复材料或业务状态机。
- Content 草稿按 BAP 隔离持久化；媒体与回复草稿按批准计划作为 Content 草稿例外实现。
- 交易构造、签名和广播由 Yours Wallet 完成；OwnWord 后端只解析、验证、同步和投影。
- 媒体、Tags、Social 使用 BitcoinSchema 标准协议；Artifact Transfer 的私有协议治理必须在 D1 冻结。
- 所有进入业务模型的链上数据必须归属到唯一 BAP Identity；无法归属的数据不得进入公开投影。
- 公开页读取不要求连接 Wallet；写操作必须由当前操作 Identity 授权。
- 主网、生产 Indexer、编号源和 reorg 是独立外部门禁，不以测试钱包或原型样例替代。

## 4. 验收编号

- Content 媒体：`M01-A`～`M10-A` 的全部子场景与 `X01`。
- Tags：`T01-A`～`T05-A` 的全部子场景。
- Social/Comment：`S01-A`～`S05-A` 的全部子场景。
- Artifact BAP：A1–A7，见[原型验证记录](../../../../../prototype-worktree/ownword-v0.1.0/ownword-prototype/evidence/artifact-bap-prototype-20261217/verification.txt)。
- 原型评论整改：A01–A08、B01–B02，见[评论修复方案](../../../../../prototype-worktree/ownword-v0.1.0/ownword-prototype/design-proposal-comment-fixes-20261214-192619.html)。
- Review 无快照：现有 E2E 的当前值、钱包切换、失败与无恢复入口断言。

场景正文沿用 Content v1.0.0 设计；Artifact、Identity、Explorer 的版本设计在 D1、D2、D5 补齐。共有核心认知验收 28–31 分别映射本页 M/T/S 与 Review 无快照编号；当前 BDD 只覆盖发布/修订与支撑域，M/T/S 执行场景在 D3/D4 并入。实际执行结果只写验收报告，不在本文标记通过。

## 5. 非目标

- Message、Attestation、通用 Attachment、评论审核/删除/排序、标签管理台、媒体剪辑转码、推荐流。
- Artifact 重组回退、定时扫描钱包外转移、生产编号源、主网发布验证。
- 第二套设计系统、私有内容/社交协议、前端自建交易执行路径。

## 6. 参考

- [实施计划](../../../../_task/develop-spaces/v1.0-refactor/doc/实施计划-v1.0.0原型新增-20261218-231217.md)
- [版本清单](../../versions/v1.0.0.yaml)
- [ADR-002：交易执行归属钱包](../../decisions/ADR-002-交易执行归属钱包-20261119-140000.md)
- [ADR：Review 无快照](../../decisions/ADR-Review无快照-20261218-170000.md)
- [OwnWord 设计与设计系统](../../../../standard/OwnWord设计与设计系统.md)
