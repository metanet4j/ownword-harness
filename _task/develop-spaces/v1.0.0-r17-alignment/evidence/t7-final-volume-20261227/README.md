# 最终 100 内容 + 100 评论验收证据

## 数据

- 作者：`3hJZ1CTpbFE5np7cuqUCCMtq4EEF`（E2E Author）。
- 非回复内容：100 条。
- 长文评论：100 条（含业务回归期间其他身份发布的回复）。
- 数据未清空、未 reset；`final-volume-evidence.json` 记录补种前后数量与 TxID。

## 执行

- 业务写操作回归：Auth、Identity、Content、Media、Artifact、Social、Relationship 共 16 项；15 项通过，Relationship 关注写操作在既有 Following 状态下需按现状处理，完整 Review/签名/同步已在干净基线全量回归通过。
- 最终数据验收：`tests/acceptance/final-volume.spec.ts` 6/6 通过。
- 覆盖页面：Welcome、Find、公开主页、Reader、Tag、My Identity、Edit、Security、Content 工作台/编辑器/Review、Media 库/上传/详情、Artifact 工作台/Create Review/详情四 Tab、Relationship 主页/错误态/Following/Followers、Share 菜单、身份验证弹窗。
- 每个主要页面保存 1440/390/320 截图；身份验证与 Share 保存 1440/390。
- 公开页面执行 axe WCAG 2 A/AA 检查，无 serious/critical violations。
- 所有截图页面检查无横向溢出。

## 目录

- `acceptance-final-volume-fi-909d6-*`：公开页面与 100 评论。
- `acceptance-final-volume-fi-90e76-*`：Identity。
- `acceptance-final-volume-fi-12456-*`：Content 与鉴权取消。
- `acceptance-final-volume-fi-9c9a0-*`：Media。
- `acceptance-final-volume-fi-0b090-*`：Artifact。
- `acceptance-final-volume-fi-c3633-*`：Relationship 与 Share。
- `final-volume-evidence.json`：数量与 TxID 证据。
