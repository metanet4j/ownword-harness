# ADR：Artifact Transfer 协议族 v2 与受限私有例外

> 状态：**accepted（实施授权）**。2026-12-19 胡先生批准 v1.0.0 实施计划；本文在 D1 冻结协议治理取舍。
> 依据：[共有核心认知 §5.5](../domain/核心认知-共有.md#55-链上协议与互通性)、[Binding v1 决策](../domain/artifact/决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)、[Contracts v0.1.0 §6.1](../contracts/artifact/Contracts-Artifact-v0.1.0-20261205.md)、[ADR-002](ADR-002-交易执行归属钱包-20261119-140000.md)。

## 1. 背景

Artifact 的 BAP→BAP 转移需要同时证明两件事：当前 owner BAP 授权转移，以及 1-sat Artifact 输出被合法花费并重锁到接收方 BAP Artifact 地址。公开的 1Sat 协议只规定单聪输出转移，BAP 协议只规定 `ID/ATTEST/ALIAS/DATA/REVOKE`，BitcoinSchema 没有登记 Artifact 归属转移类型。

当前实现使用私有 `OWBAP1|ARTIFACT_TRANSFER|...` 管道载荷和私有 MAP `type=artifact-transfer/origin/toBapId`，超出既有 Binding v1 例外范围。D1 必须在上游注册与受限例外之间作出选择。

## 2. 决策

1. **不等待上游注册，采用同一 OwnWord Artifact 私有协议族的 v2 TRANSFER 动作。** Binding v1 的 `OWB1|` 编码保持不变；Transfer 使用 `OWB2|` canonical JSON，不新增独立协议族，仅在同一族内升版。
2. **登记第二个受限临时例外**，仅覆盖“某 Artifact 当前 1-sat 输出的 ownerBapId 从 fromBapId 变更为 toBapId”。不得承载内容、Profile、Relationship 或其他业务。
3. **载荷是唯一权威。** MAP `app=ownword/type=artifact-transfer` 仅可作为发现提示，不是校验前提；携带且与载荷冲突时返回 422。
4. **双签名保持不变。** BAP 身份签名覆盖 `OWB2|` 前缀加去除 `sig` 后的精确 canonical JSON，owner 花费签名覆盖整笔交易；缺少任一签名不得更新归属。
5. **fromBapId 由后端按当前归属推导并与签名载荷比对；toBapId 只取签名载荷。** 接收地址只表达链上控制，不用于反推 BAP ID；TRANSFER 输出只接受接收 BAP 当前可签名的 Artifact 地址，历史地址仅用于输入侧 fromBapId 的签名验证。
6. **接收方无需签名。** `toBapId` 由发送方声明，第三方无法仅凭协议区分对方同意或误转；Product UI 必须在 Review 中明确接收 BAP 与地址。
7. **版本兼容。** v2 解析器拒绝未知版本；Binding v1 保持独立解析。未来上游注册公开协议后，停止写入 v2、保留历史读取并发布迁移。

## 3. 编码边界

canonical JSON 字段顺序固定为：

```text
action,fromBapId,origin,outpoint,signer,toBapId,version,sig
```

- `version=2`、`action=TRANSFER`。
- UTF-8、无空白；字段值仅限十六进制、Base58 与 Base64 字符集，禁止控制字符、转义序列、重复键与 Unicode 归一化。
- 签名覆盖去掉 `sig` 字段后的精确 JSON 字节。
- `sig` 为 Base64 编码的 65 字节 BSM compact 签名。
- `signer` 为 BAP 有效签名地址；已确认交易以所在块高为锚点，未确认交易以校验时链尖为锚点，后端通过该锚点有效的 BAP ID record 链解析归属，不使用 `BapId.derive(signer)==fromBapId` 作为唯一依据。历史不足返回 `SIGNATURE_HISTORY_UNAVAILABLE`，不并入签名无效。
- 1-sat 输出锁到接收 BAP 的 Artifact 地址；不使用 rootAddress。

## 4. 互通声明

- OwnWord Artifact 协议族是私有扩展，不是公开标准。
- 不保证第三方理解，也不要求任何服务商适配 OwnWord 的私有字段。
- 字段、字节编码、canonical 规则与验证器随 Contracts、ADR 与 I1 的测试向量/独立解析脚本发布，任何读取方均可离线解析和验签。
- 上游注册公开类型后，本临时例外关闭，OwnWord 停止写入 v2 并迁移到公开协议。

## 5. 关闭条件

- BitcoinSchema 注册 Artifact transfer 类型，或 1Sat 注册相应 subType。
- 使用真实交易向量，并由不导入 OwnWord 代码的独立解析器完成读取、验签与归属重建。
- 完成 v1/v2 历史读取兼容与公开协议迁移方案。

## 6. 影响

- 后端 `BsvArtifactTransferVerifier` 从 `OWBAP1` 管道格式改为 `OWB2` canonical JSON，并增加 BAP ID record 链解析。
- 前端钱包适配器按同一 canonical 规则构造载荷；交易构造仍归 Yours Wallet。
- Contracts v0.3.0 冻结为目标编码；当前前后端已按 `OWB2|` 实现，生产主网与第三方互通仍按外部门槛保留。
- DDL 不因编码变化新增字段；如需持久化 signer/载荷版本，在 Contracts 明确后单独增列。
