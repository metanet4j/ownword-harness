# Artifact BAP 原型验证记录（2026-12-17）

## 交付

- 原型提交：`cafdbfd`
- 原型版本：`v1.0.0-r7`
- 内容版本：`v1.0.0`
- 状态：已实现并验证，待胡先生验收
- 方案页：`_task/prototype-worktree/ownword-v0.1.0/ownword-prototype/design-proposal-artifact-bap-20261217-183000.html`
- 对照页：`_task/prototype-worktree/ownword-v0.1.0/ownword-prototype/visual-review-artifact-bap-20261217-185000.html`
- 原始证据：`_task/prototype-worktree/ownword-v0.1.0/ownword-prototype/evidence/artifact-bap-prototype-20261217/`

## 命令与结果

| 检查 | 命令 | 结果 |
| --- | --- | --- |
| 基线 | `./init.sh baseline` | exit 0；后端 9 / 54 / 484 run，前端 typecheck、lint、499 tests 通过（19 skip） |
| 原型构建与检查 | `SWC_NATIVE_BINDING_CACHE=/home/haodev/ownword/.cache/swc SWC_NATIVE_BINDING_CACHE_SKIP_SECURITY_CHECK=1 ./init.sh prototype` | exit 0；146 模型断言、13 Artifact 模型组、1011 双语 key、组件边界通过 |
| 浏览器 | agent-browser 实机操作 | CREATE、BIND、TRANSFER、接收 BAP 库存、两类错误态通过 |
| 手机布局 | 390×844 转移页 | `document.documentElement.scrollWidth <= window.innerWidth` 返回 true |

## 验收结果

- A1 CREATE：创建者 BAP 显示为初始 owner，结果页显示未关联，不自动 BIND。
- A2 转移输入：只选择接收 BAP，显示解析出的 BAP Artifact 地址，无地址输入框。
- A3 Review：明确 BAP 身份签名与 owner 花费签名；缺签名显示 `BAP_SIGNATURE_REQUIRED`。
- A4 转移结果：交易接受后立即显示新 ownerBapId 与 current outpoint，旧 Current 转历史。
- A5 详情/库存：显示 ownerBapId、current outpoint、Current 状态与链上控制地址。
- A6 地址错误：无 BAP Artifact 地址时显示 `BAP_ADDRESS_UNAVAILABLE`。
- A7 交付门禁：en/zh copy、build/check、版本与提交记录完成。

## 未验证范围

真实钱包签名、真实链上交易、中文与深色主题逐页截图、全量浏览器回归未执行。
