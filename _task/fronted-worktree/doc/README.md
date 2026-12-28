# OwnWord Web

OwnWord 前端，技术栈为 Next.js App Router、React、TypeScript、Tailwind CSS 4 和 Spectrum S2 1.6.0。

样式实施遵循 [STYLING.md](../../../standard/STYLING.md)：Tailwind-first、S2 官方组件、CSS 债务只减不增。

## 当前基线

- 产品目标：OwnWord `v1.0.0`。
- 原型：`_task/prototype-worktree/ownword-v0.1.0/ownword-prototype`，`codex/prototype-v0.1.0 @ cafdbfd`，`v1.0.0-r7`。
- 前端分支：`dev @ d0860bd`，已合入 Artifact BAP 归属/转移、统一幂等和 Review 无快照。
- 权威任务：[v1.0.0 harness](../../develop-spaces/v1.0.0/feature_list.json)。

## 已实现

- Identity 创建、编辑、公开读取、Security/Rotation；Review 当前值，无快照/Journal/恢复。
- Content Markdown 发布、Revision、Reader/History/Share、`/contents/sync` 与 txid 回执。
- Artifact CREATE/BIND/REMOVE、BAP 归属、BAP→BAP 转移与只读回执。
- Relationship Follow/Unfollow、Friend 申请/接受与公开名单。
- Explorer 公开主页、内容流、类型筛选、Following/Followers。

## v1.0.0 待实现

- Content 媒体库、上传、独立媒体发布、文章插入、Tags。
- Like/Unlike、Reply、Repost、三层评论。
- Identity 方案 C 与 r6 A01–A03 视觉整改。
- 公开主页/Find/Relationship 的 r6 A06–A08、B01–B02 整合。

## 交易执行边界

按 [ADR-002](../../system-design/spec/decisions/ADR-002-交易执行归属钱包-20261119-140000.md)，交易构造、签名和广播由 Yours Wallet 完成；前端只调用钱包端口，不使用 `@bsv/sdk` 构造业务输出。当前自定义 B/MAP/AIP 能力仍需实际取证，不支持时停止扩展并裁决。

Review 无快照；仅 Content 草稿及其经确认的媒体/回复草稿持久化。钱包切换清空当前 Review 和未提交输入。

## 本地运行

- `npm run dev`：Next.js 开发服务。
- `npm run build` / `npm start`：生产构建与预览。
- 本机构建需要 `SWC_NATIVE_BINDING_CACHE` 与 `SWC_NATIVE_BINDING_CACHE_SKIP_SECURITY_CHECK=1`。
- 真实 API 用例通过 `OWNWORD_API_TEST_URL` 显式启用；跳过不计通过。
- 浏览器验收使用 `agent-browser`，实现前后截图保存到 v1.0.0 任务证据目录。

## 验证

```bash
npm run typecheck
npm run lint
npm test
OWNWORD_API_TEST_URL=http://127.0.0.1:8080 npm test
npm run verify:tailwind
```

主网、生产 Indexer、编号源、真实钱包扩展与 reorg 未闭环前，不声称生产验收完成。
