# 当前进展

## 当前状态

- 当前事项：T7 E2E、截图与无障碍验收；T8 版本收口与交付。
- r17/r18 全模块视觉与交互对齐已完成，BAP identityKey challenge → 签名 → 验签 → JWT 已实现。
- 当前受控 E2E 数据完整保留，未执行 reset、drop schema 或资产/钱包/fixtures 清理；已补足至 100 条非回复内容和 100 条长文评论。
- 所有功能项保持 `needs-review`，等待胡先生人工验收；未 push、未打 tag、未新建分支。

## 已完成

- Media、Identity、Artifact、Content、个人主页、Tag、共享页头、ChainRecord、偏好控件完成 r17/r18 对齐。
- 修复 Published 结果态、失败 TxID、Media 身份/Blob 生命周期、Content 标签筛选、ContentModal、Identity 头像/结果文案、Homepage 评论/Share/关系焦点、Artifact Transfer 回执详情入口。
- 修复 Find 结果卡布局、复制按钮样式、工作区菜单不关闭、内容回执整页跳转、公开筛选/滚动返回、关系 Review 键盘与焦点、轮换后签名序号。
- BAP 鉴权：随机 hash、root BSM 签名、rootAddress 验签、HS256 JWT、公开 GET/首个身份交易匿名、写操作 preflight、内存 token 生命周期。
- 文件落盘并验证 `file.ownword.xyz` 头像与媒体归档 200。
- 对照页与最终报告：`evidence/t7-visual-alignment-20261226-214500/compare.html`、`doc/r17-r18视觉与BAP鉴权验收报告-20261227-080000.md`。

## 验证

- 前端：562 tests / 544 pass / 0 fail / 18 skip；typecheck、lint、build 通过。
- 后端：api-common 60/60；ownword 622 执行 / 0 failure / 0 error / 1 skip；package 15/15 SUCCESS。
- E2E：protocol 5/5；227 个用例已串行执行并通过，全量运行中失败均修复后逐项复跑通过。
- 最终数据验收：`tests/acceptance/final-volume.spec.ts` 6/6 通过；所有模块主要页面均有 1440/390/320 截图、axe 与横向溢出检查。
- 复制按钮实际写入、文件域名、鉴权弹窗、1440/390/320、键盘、焦点、axe 与横向溢出均已验证。
- `seed-final-volume` 已在不清空数据的前提下执行，数量证据为 `reports/final-volume-evidence.json`，截图证据为 `evidence/t7-final-volume-20261227/`。

## 风险与边界

- Challenge 为单实例内存存储，多实例需共享存储。
- Media Proof 硬编码、媒体使用量仅统计草稿、发布前 Tags 无编辑入口。
- Artifact Transfer inscriptionId 仅 sessionStorage 同会话恢复。
- 280/240px 公开页头溢出、真实 API 3 个未修改路径失败、store-sql PostgreSQL 存量集成测试环境问题已登记。
- 详细范围外问题见 `doc/视觉范围外问题清单-20261226-220000.md`。

## 下一步

胡先生基于当前保留的 100 内容 + 100 评论数据人工验收；验收后再决定是否处理范围外问题。
