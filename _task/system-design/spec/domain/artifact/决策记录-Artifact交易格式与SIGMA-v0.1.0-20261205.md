# 决策记录：Artifact 交易格式与 SIGMA 创建签名

> 状态：已由用户确认（2026-12-05）。本文记录决策及其影响，不替代核心认知、Contracts 或实现设计正文；具体规则以所引章节为准。
> 范围：Artifact v0.1.0 的 `rawTx` 格式、CREATE 身份签名、BIND/REMOVE 的 prevout 成功路径、Yours 1Sat 对照边界。

## 1. 决策清单

| 编号 | 问题 | 决策 |
| --- | --- | --- |
| D1 | `POST /api/v1/artifact-operations/sync` 的 `rawTx` 接受哪些编码 | 接受 raw、EF（BRC-30）、BEEF（BRC-62）；请求键集不增加 `format`，服务端按字节前缀识别；解析失败 422 |
| D2 | CREATE 的身份签名用什么 | 用 SIGMA：铭文输出脚本尾部 tape，`inputHash`/`dataHash`/`messageHash` 三段哈希，BSM compact 验签；`creatorBapId` 只由 SIGMA 签名地址经 `BapId.derive` 取得；201/202/422 按材料是否齐全与是否确定不成立分流 |
| D3 | BIND/REMOVE 何时能 201 | 从 EF/BEEF 的输入 `sourceTransaction` 取 prevout，验证 owner 花费签名与 Binding 双签后写 `ACTIVE`/`HISTORICAL`；raw 无 prevout 仍 202 |
| D4 | 与 Yours 的一致性范围 | 锁定 Yours 参考版本，CREATE 脚本与交易结构做对照，Node/Java 双向验签；Binding 是 OwnWord 独有协议，没有 Yours 对照物，只要求 1Sat 形态一致，不声称互通 |

## 2. 影响范围

| 文档 | 受影响内容 |
| --- | --- |
| [核心认知-Artifact](核心认知-Artifact.md) | §6.1 F-AR-02；§7.6 AR-A14/A15；§7.12 V-AR-05；§9.4.5；§10.4；§11 第 12、45–47 条；§12 第 9 条 |
| [Contracts-Artifact](../../contracts/artifact/Contracts-Artifact-v0.1.0-20261205.md) | §1 冻结边界；§2.2 raw/EF/BEEF 识别；§4.4 请求与状态；§5.4 原因；§6.2.2 prevout；§6.11 CREATE SIGMA；§7.3 投影；§9 依赖 |
| [实现设计-Artifact-读写与投影](实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md) | §4.1–§4.3、§4.6、新增 §4.7、§5.3、§12、§13 |
| [代码结构设计-Artifact](../../backend/artifact/代码结构设计-Artifact-v0.1.0-20261205-145354.md) | `SigmaArtifactSignatureVerifier`、`ArtifactTransactionDecoder`、端口/测试 seam 与状态 |
| [前端实现设计-Artifact](../../frontend/artifact/实现设计-Artifact-v0.1.0-20261205-145354.md) | §1.3 创建签名依赖；§9 后端 SIGMA/parity 由后端承接，前端门禁不变 |
| [验收清单-Artifact](../../contracts/acceptance/验收清单-Artifact-v0.1.0-20261205.md) | 新增 SIGMA、raw/EF/BEEF、Yours parity、BIND/REMOVE 201 与 test-java 执行行 |
| [测试计划-Artifact-1Sat与Binding](../../../../iteration-tests-java/tasks/artifact_v010/docs/测试计划-Artifact-1Sat与Binding-20261205.md) | 新建任务包计划：fixture、raw/EF/BEEF、正反矩阵、DB 断言、parity、读侧与浏览器复核 |

## 3. 参考事实

- Yours 锁定版本：`@1sat/actions` 0.0.235、`@1sat/templates` 0.0.44、`@bsv/sdk` 2.8.11；依据 `reference/yours-wallet-main/yours-wallet-main/package.json` 与 `bun.lock`。
- 交易格式：Yours `TransactionFormat = 'tx' | 'beef' | 'ef'`；解析入口 `getTxFromRawTxFormat`。Java 侧 `Transaction.toEF/fromEF/fromHexBEEF` 可提供输入 prevout。
- SIGMA：`@1sat/templates` 的 `Sigma.computeInputHash/computeDataHash/computeMessageHash`、`@1sat/actions` 的 `sigma.ts`、`metanet4j-sdk` 的 `Sigma` 与 `AipHelper`。
- 参考版本只用于对照，不表示 OwnWord 运行时已接入；真实交易向量与 parity 夹具仍待 test-java 生成。

## 4. 未关闭事项

- 钱包 `inscribe`、SIGMA 签名生成与 owner 花费签名仍未接入 OwnWord，创建/Binding 前端入口保持门禁。
- `SigmaArtifactSignatureVerifier`、`ArtifactTransactionDecoder` 与 CREATE 201 写路径尚未实现；实现前 CREATE 仍按 202 降级。
- Yours parity 夹具、Node/Java 双向验签与 EF/BEEF 真实交易向量尚未执行；执行证据由 test-java `artifact_v010` 产出。
- 这些事项由 `OQ-BE-AR-11`、`OQ-BE-AR-14` 与 test-java 任务承接；关闭前不得把设计口径写成已实现或已通过。

## 5. 依据

- [Artifact 核心认知](核心认知-Artifact.md) §6.1、§7.6、§7.12、§9.4、§11、§12。
- [Contracts-Artifact](../../contracts/artifact/Contracts-Artifact-v0.1.0-20261205.md) §2.2、§4.4、§6.2.2、§6.11。
- [后端实现设计](实现设计-Artifact-读写与投影-v0.1.0-20261205-170000.md) §4、§5、§12、§13。
- [决策记录：OwnWord Binding 协议](决策记录-OwnWord-Binding协议-v0.1.0-20261205-174000.md)。
- 参考：[1Sat Sigma 模板](../../../../../reference/1sat-sdk/packages/templates/src/bitcom/sigma.ts)、[1Sat SIGMA action](../../../../../reference/1sat-sdk/packages/actions/src/signing/sigma.ts)、[Java Sigma](../../../../../backend/metanet4j-sdk/src/main/java/com/metanet4j/sdk/sigma/Sigma.java)、[Yours 交易格式解析](../../../../../reference/yours-wallet-main/yours-wallet-main/src/utils/tools.ts)。
