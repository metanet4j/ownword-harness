# Frontend / Artifact v0.3.0（BAP 归属与转移增量）

> 状态取代（2026-12-19）：本文转移 Review 的快照、失败保留材料与重试上报分支已由[Review 与本地状态改造说明](改造说明-Review无快照-20261218-170000.md)取代；ownerBapId 归属、BAP 选择与地址解析仍适用。协议 v2、库存 held、迁移与轮换验签见 [Artifact v1.0.0 实现设计](实现设计-Artifact-v1.0.0-20261219-112000.md)。
> 状态：**实现设计增量**（2026-12-17）。替换 v0.2.0 中与 Artifact 归属、转移、Current 相关的部分；
> 详情/库存/查找/内容读取的其余行为仍按 [v0.2.0](实现设计-Artifact-v0.2.0-20261217.md) 与
> [v0.1.0](实现设计-Artifact-v0.1.0-20261205-145354.md)。
> 接口以 [Contracts v0.3.0](../../contracts/artifact/Contracts-Artifact-v0.3.0-20261217.md) 为准。

## 1. 产品模型

- 归属只看 `ownerBapId`：CREATE 创建者 BAP 为初始 owner；TRANSFER 后为新 BAP。
- 转移是 BAP → BAP：用户只选择接收 BAP，不输入接收地址。
- 接收地址由 `GET /api/v1/identities/{bapId}/artifact-address` 解析；默认 signing address，不使用 root。
- CREATE 不自动 BIND；BIND 只做 Current，且仅 `ownerBapId` 可执行。
- 转移广播成功即生效；页面不显示“归属待确认”，旧 Current 失效。

## 2. 路由与页面

| 路由/页面 | 变化 |
| --- | --- |
| `/artifacts/new` | 不变；结果页显示创建者 BAP 为 owner，不出现“Set as Current after creation” |
| `/artifacts/new/review` | 删除 `setCurrent`/“创建后设为 Current”字段与文案 |
| Artifact 详情 | 展示 `ownerBapId`、当前 outpoint、Current；owner 地址只作链上控制展示 |
| 库存 | 保留 Current/关联历史；接收但未 BIND 的资产如后端未返回，不伪造 |
| 转移入口 | 从详情/持有资产进入；只选接收 BAP，显示解析出的 Artifact 地址 |
| `/artifacts/operations/{txid}` | 保留只读回执；转移成功也按 txid 可读 |

## 3. 端口与 API

`ArtifactTransferPort`（扩展 `lib/artifact/api.ts`）：

- `GET /api/v1/identities/{bapId}/artifact-address`
  - 200 `{ data: { bapId, address, source } }`；`source` 为 `signing` 或 `dedicated`。
  - 422 `BAP_ADDRESS_UNAVAILABLE`：不进入 Review，提示接收 BAP 无可用地址。
- `POST /api/v1/artifact-transfers/sync`
  - 请求：`{ origin, rawTx, toBapId }`，键集精确。
  - 200 `{ data: { txid, origin, fromBapId, toBapId, ownerBapId, currentOutpoint, bindingState } }`。
  - 409 `ARTIFACT_TRANSFER_CONFLICT`；422 `ARTIFACT_TRANSFER_INVALID`/`BAP_SIGNATURE_REQUIRED`/`BAP_ADDRESS_UNAVAILABLE`。
- `POST /api/v1/artifact-operations/sync` 仅 CREATE/BIND/REMOVE；不再发送 TRANSFER。
- 代理白名单：新增 `artifact-transfers/sync`（POST）与 `identities/{bapId}/artifact-address`（GET）。

## 4. 转移流程

1. 选择持有资产，读取当前 `ownerBapId` 与 outpoint。
2. 搜索/选择接收 BAP；调用地址接口；显示默认 signing 地址。
3. Review 展示当前值：资产、origin、当前 outpoint、接收 BAP、解析地址、双签名要求；不冻结、不比较、不判断失效。
4. 钱包构造并广播：1-sat 输出锁到接收 BAP 当前 signing 地址；`OWB2|` canonical JSON 声明归属变更；MAP 可选且仅作一致性提示；BAP 身份签名 + owner 花费签名。
5. 广播成功后 `POST /artifact-transfers/sync`；成功直接显示“已转移给 `<BAP>`”，跳结果页/刷新详情。
6. 旧 Current 失效；接收方重新 BIND 后才能设为 Current。
7. 失败显示真实错误；不保存 Review 材料、rawTx 或恢复入口，不重新广播。

## 5. 状态与文案

- 删除：`setCurrent`、`artifactAssociateCurrent`、“归属待确认”、未决恢复/operationId 旧分支。
- 错误：
  - `BAP_ADDRESS_UNAVAILABLE`：接收 BAP 暂无可签名 Artifact 地址，不能发起。
  - `BAP_SIGNATURE_REQUIRED`：钱包未提供 BAP 身份签名，不能提交。
  - `ARTIFACT_TRANSFER_CONFLICT`：同 txid 换内容或 outpoint 已消费，不自动重试。
- 成功：显示新 `ownerBapId` 与 txid；不显示旧 owner 地址为归属。

## 6. 验收

| 检查 | 期望 |
| --- | --- |
| CREATE | 显示创建者 BAP 为 owner，未关联；无自动 Current |
| BIND | 仅 ownerBap；成功新 Current，旧 Current 历史 |
| 转移入口 | 只选 BAP，不出现地址输入/root 文案 |
| 地址接口 | 显示 signing 地址；缺失 422 阻止 |
| 广播 | 双签名；成功即显示新 ownerBap；无待确认 |
| 旧 Current | 转移后失效 |
| 错误 | 404/409/422 按码展示；保留材料 |
| 验证 | typecheck/lint/test 通过；E2E 另做 |
