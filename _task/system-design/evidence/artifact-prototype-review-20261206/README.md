# Artifact 原型符合性评审证据（2026-12-06）

- [评审报告](../../spec/frontend/artifact/评审报告-Artifact原型符合性-20261206-113000.md)：结论“部分符合”，P0/P1/P2 与返工进展。
- 根目录图片：原型/实现工作台、详情、创建、Review、选择、查找、320px、深色中文截图。
- `rework/`：A01/A04/A02/A03/A06/A08 返工后的实现截图。

## 测试钱包为什么曾无法提供能力

`createAction` 的外层错误是 `WERR_INVALID_OPERATION`，补上 `outputDescription` 后真实原因是：

```text
Maximum BEEF depth exceeded. Limit is 12
```

隔离测试钱包累计了 13 条未确认 action，BEEF 深度超过 `wallet-toolbox` 上限，不是缺少 `createAction` 方法。重置 `.tmp/e2e-preview/wallet/03646…`（保留 `wallets.json` 的助记词/BAP，旧目录备份为 `.bak-20261207`）后：

- 同一 BAP ID/公钥不变；
- 重新 seed 测试资金，`createAction` 返回 200；
- 用 1-sat 输出 + `origin:<txid>_<vout>` 标签构造 held ready，工作台/选择页显示 Held=1 与 View artifact。

`inscribe`/`bindingSignature` 仍未接入，因此真实创建/Bind/Remove 签名仍不可用。
