# 决策记录：OwnWord Binding 协议与 v0.1.0 Artifact 范围

> 状态：已由用户确认（2026-12-05）；本文记录决策及其对设计文档的影响，不替代核心认知正文。人物、BAP ID、编号、文件名均为示例。

## 1. 决策清单

| 编号 | 问题 | 决策 |
| --- | --- | --- |
| D1 | v0.1.0 中 Artifact 的完成判据 | 当前里程碑接受设计完成；版本整体完成前 Artifact 实现必须通过 |
| D2 | Binding 是否等待公开协议 | 不等待；Binding 是 OwnWord 定义、必须实现的独有设计 |
| D3 | Binding 是否上链 | 是；链上写入 OwnWord 自定义 Binding 载荷 |
| D4 | 载荷载体 | 独立 OP_RETURN 交易，不把 Binding 写进 Asset 内容或 MAP |
| D5 | 私有协议与核心 §5.5 | 在共有核心 §5.5 登记唯一例外：仅 OwnWord Binding 可用自定义链上协议，版本化、可公开阅读、不得扩展其他业务 |
| D6 | 授权证据 | BAP 身份签名 + 当前 Artifact 输出控制权，两者同时满足 |
| D7 | Artifact 转移后的旧 Binding | 自动转历史；新持有人必须重新绑定 |
| D8 | Binding 交易与 Artifact 输出 | 花费当前 Artifact 1-sat 输出并重锁给同一 owner；outpoint 改变，Origin 保留 |
| D9 | v0.1.0 实现范围 | 创建、读取、详情、编号、查找、Current/Bind/Remove；**Transfer 下放 v0.1.1** |
| D10 | 换 Current 的覆盖规则 | 最新有效 Binding 按链上顺序胜出；不要求引用旧 Binding |
| D11 | BAP 签名覆盖范围 | 覆盖 canonical Binding 内容；owner 花费签名覆盖整笔交易 |
| D12 | 编号未分配时能否设 Current | 可以；编号只影响展示与按编号查找，不阻塞 Binding |
| D13 | 详情链上图片 | 增加受限内容读取；仅静态 PNG/JPEG 内联预览，其他类型仍 TYPE_ONLY |

## 2. Binding 协议语义（设计口径）

- **交易形态**：输入花费 Artifact 当前 1-sat 输出；输出重新锁定同额 1-sat 给同一 owner；另含 OP_RETURN Binding 载荷与找零。资产内容与 Inscription 不改写。
- **载荷字段（逻辑）**：协议标识与版本、动作 `BIND` / `UNBIND`、`bapId`、`origin`、`inscriptionId`、新 `outpoint`、BAP 身份签名；具体字节编码由实现设计/Contracts 冻结。
- **签名**：BAP 签名覆盖 canonical payload；owner 花费签名覆盖整笔交易。两者都由 OwnWord 验证。
- **当前归属**：同一 BAP ID 的有效 `BIND` 按链上顺序最新者胜出；旧记录转 `HISTORICAL`。`UNBIND` 或转给其他 owner 使当前关联失效。
- **失效**：Artifact 输出被其他交易花费、Origin 失效或出现更新的有效 Binding 时，旧 Binding 不再作为当前结果；历史保留。
- **编号**：Binding 不要求 Inscription Number；编号只用于展示、按编号查找与稳定性提示。
- **互通边界**：协议是 OwnWord 独有设计，不是公开标准；其他客户端不保证理解。核心 §5.5 的例外仅覆盖此协议。

## 3. v0.1.0 范围

| 能力 | v0.1.0 |
| --- | --- |
| 创建 Artifact | 纳入；依赖钱包 inscribe 能力，能力未接入时门禁关闭 |
| 读取/详情/Proof | 纳入 |
| Inscription Number 观测/展示 | 纳入；索引器未接入时显示待核实/待分配 |
| 数字 ID 查找 | 纳入；依赖编号源 |
| 设置 Current / 移除关联 | 纳入；使用 OwnWord Binding 协议 |
| 转移 Artifact | 不纳入；下放 v0.1.1（普通转移身份签名未闭环） |
| 详情图片预览 | 纳入；新增受限内容读取，仅静态 PNG/JPEG |

## 4. 对上游规则的影响

- 共有核心 §5.5：新增 OwnWord Binding 唯一例外。
- 核心 §7.12 `V-AR-02`、§9.4.4：移除“编号未分配即不可关联”的资格原因；编号不阻塞 Binding。
- 核心 §11：调整 Current 验收项；新增 OwnWord Binding 协议验收。
- 核心 §12：将原“Binding 公开验证契约”改为“OwnWord Binding 协议版本/编码/验证器”，不再等待外部公开标准。
- 领域/后端/前端：Binding 由 deferred 改为 active；Transfer 标 v0.1.1；内容读取由 deferred 改为 v0.1.0。

## 5. 仍需实现的依赖

- 钱包：ineluctable 高层 `inscribe`、SIGMA/AIP 身份签名、BAP 签名、owner 花费签名；能力未接入时对应入口门禁关闭。
- 索引器：Inscription Number 观测仍依赖 SUP-10；不阻塞 Binding。
- 内容读取：OrdFS/1Sat 内容源可用性；仅静态 PNG/JPEG，其他类型 TYPE_ONLY。
- 协议编码：OP_RETURN 字节格式、版本、签名封装、验证器与真实交易向量；实现前由 Contracts 冻结。
