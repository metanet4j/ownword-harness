# r17/r18 视觉、交互与鉴权验收证据

## 基线

- 原型：`codex/prototype-v0.1.0`，本轮开始为 `v1.0.0-r17 @ 4eb07d8`；用户确认保留 Artifact 移除关联入口后递增为 `v1.0.0-r18 @ 4ae7e88`。
- 改前生产：前端 `feature/v1.0.0 @ 50f4947` 加会话开始时已有的 `SocialActionBar` 文本槽修复，独立构建后从 `http://127.0.0.1:5091` 采集。
- 改后生产：当前工作区最终构建，`http://127.0.0.1:5092`。
- 原型参考：`http://127.0.0.1:4315`。
- 改前生产与原型均采集 Media、Identity、Artifact、Content、个人主页的 1440/390/320 截图。

## 无效旧证据

以下交接证据不再作为对照基线：

- `evidence/t7-module-review/identity/prototype/identity-{1440,390,320}.png`：实际误采为 My content / Media 页面。
- `evidence/t7-module-review/artifact/prototype/artifacts-{1440,390,320}.png`：停留在 Artifact skeleton。
- `evidence/t7-module-review/artifact/production/artifacts-{1440,390,320}.png`：来自旧 served build，与当前源码结构不一致。
- `after/invalid-5091-baseline/` 与 `after/invalid-5092-pre-header-fix/`：分别来自改前基线和页头修复前构建，不作为改后证据。

## 目录

- `prototype/`：本轮重新采集的 r17/r18 原型参考截图。
- `before/`：本轮独立构建的改前生产截图。
- `after/`：改后生产截图，包含全模块主页面、关键弹窗、Artifact Remove Review 与 BAP 身份验证弹窗。
- `compare.html`：修复前后对照页。
- `../../doc/视觉范围外问题清单-20261226-220000.md`：状态、数据、Proof 等范围外问题。

## 文件服务器

- 头像与媒体归档已写入受控 E2E 资产目录：`frontend/ownword-e2e/.tmp/assets/`。
- 本地域名 `file.ownword.xyz` 解析到 `127.0.0.1`，由容器 `ownword-file-server` 在 80 端口提供静态读取。
- 已验证头像 `http://file.ownword.xyz/<txid>` 与媒体归档 `http://file.ownword.xyz/media-archive/content-media/<txid>` 均返回 200，字节数与落盘文件一致。

## 鉴权

- 依据 `BapCrateVerify.puml` 的 `verify bap identityKey` 段实现：随机 hash → BAP root 私钥 BSM 签名 → rootAddress 验签 → JWT。
- 公开 GET 与 `transactions/sync` 匿名；Content、Media、Social、Artifact、Relationship 写操作要求 Bearer JWT。
- 首次写操作在钱包签名/广播前显示一次性身份验证说明；取消验证不会产生链上交易。
- 验证弹窗截图：`after/auth-verify-dialog-1440.png`。

## 验收边界

本轮只处理视觉与交互，并按用户追加要求实现 BAP 鉴权。状态、数据、Proof 真值、身份竞态、Blob URL 生命周期、媒体使用量统计等问题单独记录；仅当直接阻塞视觉或交互验收时，才做最小接线修改并注明原因。

## 最终验证

- 前端：562 tests / 544 pass / 0 fail / 18 skip；typecheck、lint、build 通过。
- 后端：api-common 60/60；ownword 622 执行 / 0 failure / 0 error / 1 skip；package 15/15 SUCCESS。
- E2E：协议测试 5/5；227 个用例已串行执行并通过。全量运行中出现的失败均修复后逐项复跑通过。
- 数据：当前受控 E2E 数据保留，未执行 reset、drop schema 或清空资产/钱包/fixtures；已补足至 100 条非回复内容和 100 条长文评论。最终证据见 `../t7-final-volume-20261227/`。
