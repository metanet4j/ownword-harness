# Ownword 核心认知 · Relationship

> 拆分说明：本文件由原统一核心认知（已归档只读）按领域拆出，只保留 Relationship 子域章节（原 §6.2、§7.8、§8、§9.5、§10.7、§11、§12）；章节编号与原文一致。Review 只确认当前输入，前端不保存快照、Journal 或恢复材料，关系状态由后端统一维护。跨领域通用部分见[共有核心认知](../核心认知-共有.md)。

## 6. 功能

### 6.2 公开主页与关系

- 个人主页以 BAP Identity 为主体，展示公开 Profile、身份标识及该 Identity 的已发布内容。访问主页、内容、关注列表和粉丝列表均不要求连接 Wallet；Draft 不进入公开展示。
- 公开内容读取支持 Markdown 博客，以及独立的图片、视频、音频 Post；博客中也可以包含媒体。展示分类依据内容的 `mediaType`，不为图片、视频或音频新建私有 Post 类型。第 6.1 节的文字编辑与发布范围仍为 Markdown。
- Follow 是单向关系；Unfollow 取消该方向的关注。关注列表由当前主页 Identity 的有效出向 Follow 派生，粉丝列表由有效入向 Follow 派生，两者及其人数对所有访客公开。Follow 不自动产生 Friend，Friend 也不自动产生 Follow。
- Friend 需要发出申请并由对方接受，好友成立必须有双方的身份授权。申请和接受沿用 BitcoinSchema 的 `friend` 记录，包含目标 `bapID` 和用于通信的 `publicKey`，以 AIP 表达身份签名；单方申请不能显示为已是好友。
- Ownword 将两个方向的有效 Friend 记录归并为双向关系，以单方记录表达等待接受。这是落实申请流程的产品解释；官方 Social Schema 未单独规定申请、接受或撤销类型。具体归并、通信公钥派生和钱包适配契约按第 12 节验证，禁止自行添加 `friend_request`、`friend_accept` 或 `unfriend` 私有协议。
- 关系操作由当前操作 Identity 授权，对象始终为目标 BAP ID，遵循第 6.3、6.4 节。公开浏览的主页 Identity 不得替代操作 Identity。

## 7. 实体与属性

### 7.8 `Relationship`

以 `fromBapId + toBapId + type` 定位某一方向的关系语义；Inscription Number 不得保存为关系端点。链上关系事件保留原始交易和身份签名引用；Friend 还保留协议通信公钥。通信公钥与身份签名地址分别处理，不得互相替代。

同一方向、同一类型的重复记录不能重复增加人数；当前关系由有效事件派生，不能以数据库布尔值替代链上记录。Follow 的两个方向独立，Friend 按第 6.2 节归并；查询失败或签名尚未核实时是未知，不能推断不存在关系或接受成功。

## 8. 关系

| 编号 | 主体 | 关系 | 客体 | 基数及唯一定位 |
| --- | --- | --- | --- | --- |
| REL-05 | BAP Identity | relates to | BAP Identity | N : N；端点始终为 BAP ID |

## 9. 状态

### 9.5 Relationship

Follow 的业务状态为 `NOT_FOLLOWING / FOLLOWING / UNKNOWN`。Friend 的业务状态为 `NONE / REQUEST_SENT / REQUEST_RECEIVED / FRIENDS / UNKNOWN`，均相对于当前操作 Identity 和目标 Identity 派生。Wallet 授权、交易处理中、取消与失败属于操作状态；业务操作状态由后端统一维护，不替代已知关系状态。

首次查询前状态为未知；只有查询证据才能确定不存在关系或申请。关系状态中的 `UNKNOWN` 表示查询证据不足，由后端返回；它不是操作结果未知，不用于保留或恢复已提交操作。操作结果不使用 `OUTCOME_UNKNOWN`，失败直接显示错误。

```plantuml
@startuml
[*] --> UNKNOWN
UNKNOWN --> NOT_FOLLOWING : 查询确认无有效关注
UNKNOWN --> FOLLOWING : 查询确认有效关注
NOT_FOLLOWING --> FOLLOWING : 关注记录有效
FOLLOWING --> NOT_FOLLOWING : 取消关注记录有效
NOT_FOLLOWING --> UNKNOWN : 无法核实
FOLLOWING --> UNKNOWN : 无法核实或发生重组
@enduml
```

```plantuml
@startuml
[*] --> UNKNOWN
NONE --> REQUEST_SENT : 当前 Identity 的申请记录有效
NONE --> REQUEST_RECEIVED : 对方申请记录有效
REQUEST_SENT --> FRIENDS : 对方接受，双方记录有效
REQUEST_RECEIVED --> FRIENDS : 当前 Identity 接受，双方记录有效
NONE --> UNKNOWN : 无法核实
REQUEST_SENT --> UNKNOWN : 无法核实
REQUEST_RECEIVED --> UNKNOWN : 无法核实
FRIENDS --> UNKNOWN : 无法核实或发生重组
UNKNOWN --> NONE : 查询确认无申请
UNKNOWN --> REQUEST_SENT : 查询确认只有发出申请
UNKNOWN --> REQUEST_RECEIVED : 查询确认只有收到申请
UNKNOWN --> FRIENDS : 查询确认双方记录有效
@enduml
```

取消 Wallet 授权或提交失败时保留原关系，并直接显示错误；用户重新操作。关系与操作状态由后端统一维护，前端不查询或恢复旧提交。历史交易和双方记录需按签名发生时的 BAP 密钥历史验证。拒绝、撤销申请及解除好友的公开协议未形成契约前，不以新增私有类型实现这些迁移。

## 10. 界限

### 10.7 公开主页与关系

- 公开内容和关系列表不以 Wallet 连接、关注或好友关系作为读取门槛。
- 建立关系要求连接 Wallet、当前操作 Identity 已发布且完成设置；禁止关注或申请添加自己，禁止由路由参数、名称或数字 ID 授予权限。
- Review 展示当前操作方、目标方、动作与公开影响（名称仅辅助识别），Friend 另展示协议通信公钥，并分别给出双方完整可复制的 BAP ID。确认后直接提交当前值；不保存 Review 快照，不比较前后值，不判断过期或失效，也不提供操作恢复入口。
- 切换操作 Identity 或钱包时清空当前输入与 Review，重新查询关系并重新填写；已经提交的交易继续归属于原 Identity。提交失败直接显示钱包或后端错误，用户重新操作。
- 不以加载失败伪装零人数或空列表，不将待核实的关系显示为已生效；内容载荷、媒体资源和归属证明独立反馈读取与验证结果。

## 11. 可验证验收

| 编号 | 验收项 |
| --- | --- |
| 3 | Relationship 最终保存 BAP ID，不保存 Inscription Number。 |
| 18 | 未连接 Wallet 的访客可以浏览公开主页、独立媒体、关注列表和粉丝列表；Draft 不会出现在公开主页。 |
| 19 | 发出申请后显示等待接受；仅有 Follow 或单方 Friend 记录时不会显示已是好友，双方授权有效后才成立。 |
| 20 | Follow/Unfollow 只改变相应方向的有效关系，列表和人数按 BAP ID 去重；读取失败不显示伪造的零值。 |

## 12. 待确认

> 编号与原文一致；引言见[共有核心认知 §12](../核心认知-共有.md#12-待确认)。

| 编号 | 待确认事项 |
| --- | --- |
| 5 | **关系协议与钱包适配**：由 Relationship、钱包适配与 metanet4j 实施任务核实 Friend 通信公钥派生、AIP 与 BAP 密钥历史验证、双向记录归并、重复事件、事件顺序及重组核实，以双方申请和接受的实际交易关闭。官方文档未规定完整申请生命周期，Unfollow 示例的目标占位符也存在歧义，不能直接将示例当作可运行契约。好友拒绝、撤销和解除需先确认既有协议支持，不擅自添加类型；本期原型演示已确认的申请与接受。 |
