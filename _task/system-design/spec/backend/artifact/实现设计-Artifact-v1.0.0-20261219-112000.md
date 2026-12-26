# 实现设计：Artifact v1.0.0 协议、迁移与库存

> 状态：**needs-review**。本文是 D1 的后端实现设计，冻结 [Contracts v0.3.0](../../contracts/artifact/Contracts-Artifact-v0.3.0-20261217.md) 的落点；产品事实见[核心认知](../../domain/artifact/核心认知-Artifact.md)。
> 基线：后端 `feature/v1.0.0 @ b336fa5`；OWB2、库存与旧 BIND 迁移已实现，生产主网与严格签名时点链序仍为外部门禁。

## 1. 范围

- Transfer v2 canonical JSON 与 BAP 密钥历史验签。
- 旧 BIND/REMOVE 迁移 preflight、账本回填与回滚。
- 库存 `current/held/associationHistory` 与 coverage。
- BAP 地址历史校验与旧输出可花费性边界。
- 对应单测、PostgreSQL 夹具、OpenAPI 与 E2E。

## 2. Transfer v2 验证

`BsvArtifactTransferVerifier` 按以下顺序验证：

1. 解析 raw/EF/BEEF，重算 TxID。
2. 确认唯一 Artifact 输入花费当前 outpoint，prevout 为 1 sat。
3. 验证 owner 花费签名覆盖整笔交易。
4. 解析唯一 `OWB2|` OP_RETURN，按固定字段顺序解码 canonical JSON。
5. 校验 `action=TRANSFER`、`version=2`、origin/fromBapId/toBapId/outpoint 与请求及当前归属一致。
6. 验证 65 字节 BSM compact 签名覆盖去除 `sig` 后的精确 JSON。
7. 通过 `BapKeyHistoryReader` 验证 signer 属于 fromBapId 在签名锚点有效的地址集合；已确认交易以块高为锚点，未确认交易以校验时链尖为锚点。历史不足返回 `SIGNATURE_HISTORY_UNAVAILABLE`。
8. 确认唯一 1-sat 输出锁到 toBapId 当前可签名的 Artifact 地址；历史地址仅用于输入侧验签。
9. MAP 若存在，必须与载荷一致；不存在不阻止。
10. 校验通过写 `artifact_transfer(kind=TRANSFER,state=BROADCAST)`，旧 Binding 转 `HISTORICAL/TRANSFERRED`。

错误映射遵循 Contracts；未知版本、字段冲突、缺签名分别返回对应 422，不降级为 owner-only 验证。

## 3. BAP 密钥历史与地址

新增 Identity 端口 `BapKeyHistoryReader`：

- 当前实现输入：`bapId` 与签名地址，返回 `VALID/INVALID/UNKNOWN`；verifier 据此区分签名无效与历史不足。
- 初始 identity 地址尚未写入 `bap_signer` 时，接受 `BapId.derive(address)==bapId` 作为补足；已登记历史地址仍优先，未知身份返回历史不足。
- 目标输入：`bapId`、签名地址、签名时点/链序证据；当前存储缺少 block-height 锚点，严格签名时点过滤保留为外部门禁。
- 数据源：`bap_signer` 与已验证 BAP ID record 链；不以当前 `is_current` 单值替代历史。

`ReadBapArtifactAddressUseCase` 返回当前 signing address 作为 TRANSFER 输出地址；身份历史只用于输入侧 fromBapId 验签，避免轮换后把接收资产锁到接收方无法花费的旧地址。旧输出是否仍可花费由 Wallet 在签名前验证；后端不伪造恢复路径。

## 4. 旧 BIND/REMOVE 迁移

### 4.1 缺陷复现

旧 DDL 将 `created_outpoint` 回填为 `inscription_id`，但没有为既有 BIND 写入 `artifact_transfer`。推导从创建输出开始且找不到 movement，返回已花费的创建输出，导致 BIND/REMOVE/TRANSFER 报 `PREVOUT_MISSING` 或 `PREVOUT_UNKNOWN`。

### 4.2 Preflight

迁移前统计“当前输出已移动但无法安全连接账本”的资产：

```sql
SELECT p.inscription_id, p.origin, p.current_outpoint,
       b.authorization_ref, p.owner
FROM artifact_projection p
LEFT JOIN LATERAL (
  SELECT b.authorization_ref, b.bap_id
  FROM artifact_binding b
  WHERE b.origin = p.origin AND b.evidence_verified = 1
  ORDER BY b.observed_at DESC, b.binding_id DESC
  LIMIT 1
) b ON true
WHERE p.current_outpoint IS NOT NULL
  AND p.current_outpoint <> p.inscription_id
  AND (
    b.authorization_ref IS NULL
    OR p.owner IS NULL OR p.owner = ''
    OR p.created_bap_id IS NULL
    OR b.bap_id <> p.created_bap_id
  );
```

结果非空则停止迁移，整笔回滚。

### 4.3 回填

可执行文件：`metanet4j-store-sql/src/main/resources/ddl/artifact-v0.3.2-bind-backfill.sql`。

对可证明的旧 BIND/REMOVE，以创建输出到当前输出折叠为一条 movement：

```sql
INSERT INTO artifact_transfer (
  transfer_id, origin, kind, txid, tx_index,
  from_outpoint, to_outpoint, from_bap_id, to_bap_id, to_address,
  block_height, confirmations, source, state, observed_at, created_at
)
SELECT b.authorization_ref, p.origin, 'BIND', b.authorization_ref, NULL,
       p.inscription_id, p.current_outpoint, b.bap_id, b.bap_id, p.owner,
       NULL, 0, 'migration-bind', 'BROADCAST', b.observed_at, b.observed_at
FROM artifact_projection p
JOIN LATERAL (
  SELECT b.authorization_ref, b.bap_id, b.observed_at
  FROM artifact_binding b
  WHERE b.origin = p.origin AND b.evidence_verified = 1
  ORDER BY b.observed_at DESC, b.binding_id DESC
  LIMIT 1
) b ON true
WHERE p.current_outpoint IS NOT NULL
  AND p.current_outpoint <> p.inscription_id
  AND p.owner IS NOT NULL AND p.owner <> ''
ON CONFLICT (origin, from_outpoint) DO RAISE EXCEPTION 'artifact transfer migration conflict';
```

- 仅回填能证明当前输出与 owner 未变化的旧数据；`b.bap_id <> created_bap_id` 说明旧数据可能已转移，必须停止并由 DBA 重新取证，不合成 TRANSFER。
- 唯一键冲突直接报错；禁止 `ON CONFLICT DO NOTHING` 静默部分成功。
- `state=BROADCAST` 表示按已有证据接入账本，不冒充链上确认。
- 增加 `idx_artifact_transfer_to_bap (to_bap_id)`。

### 4.4 回滚

```sql
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM artifact_transfer WHERE source <> 'migration-bind') THEN
    RAISE EXCEPTION 'post-migration ledger rows exist; per-origin compensation required';
  END IF;
  DELETE FROM artifact_transfer WHERE source = 'migration-bind';
END $$;
```

存在迁移后新账本行时拒绝通用回滚，按 origin 人工补偿；删列只能在无新写入或已导出时执行。回滚后必须重跑三类夹具的当前 outpoint 可达性断言。

### 4.5 夹具

- 仅创建：推导当前输出 = 创建输出。
- 创建 + BIND：O0→O1，迁移后当前输出 = O1。
- 创建 + BIND + TRANSFER：若接收方已重新 BIND，preflight 发现 `b.bap_id <> created_bap_id`；若未重新 BIND，则当前输出 TxID 与 BIND 的 `authorization_ref` 不一致。两种情况都停止，不合成无签名证据的 TRANSFER。
- I1 已在隔离 PostgreSQL 18.7 数据库执行：合法 BIND 回填 1 行；危险数据 preflight 拒绝且原迁移行不受影响；回滚删除 1 行。测试库已删除。
- 缺证据：preflight 非空，迁移回滚。

## 5. 库存读模型

`ListArtifactInventoryUseCaseImpl` 不再只读 binding：

1. 候选 origin = `projection.created_bap_id = bapId` ∪ 有效 `TRANSFER.to_bap_id = bapId`。
2. 对每个 origin 调用 `ArtifactOwnershipDerivation`，保留 `ownerBapId == bapId`，过滤 A→B→A 的假阳性。
3. `current` 取 `activeByBapId` 且 `binding.bapId == derived.ownerBapId`；归属无法证明或反证时保留 Current，对应 held 项 `ownerBapId=null`、coverage=`PARTIAL`，不合成转移历史。
4. `held` 返回全部当前归属资产，含已接收未 BIND；无法证明的 Current 以空 ownerBapId 保留在 held，维持 `current ⊆ held`。
5. `associationHistory` 保持逐条记录。
6. coverage：候选 origin 均有投影、每条 from→to 链唯一且末端未发现已上报消费时为 `COMPLETE`；缺投影、链断裂或存在未上报消费迹象时为 `PARTIAL`；读取异常抛 503。`COMPLETE` 只覆盖 OwnWord 已上报转移，不表示全网完整。

DTO `InventoryView` 新增 `held`，前端“其他持有”按 `held − current` 计算。

前端标签使用“OwnWord 已记录持有”，不把账本派生结果写成钱包完整持仓。

## 6. Owner 证据与 Binding

`ArtifactOwnershipSnapshot` 新增 `currentAddress`：

- 有 movement：取链末端 movement 的 `to_address`。
- 无 movement：取 `created_owner_address`。
- 旧数据无法证明时为空，不读取可变 `projection.owner` 冒充当前证据。

`SyncArtifactOperationUseCaseImpl` 的 BIND/REMOVE 使用 `currentAddress` 与 prevout 脚本比对，修复转移后接收方无法 BIND 的问题。

## 7. 验证

- `BsvArtifactTransferVerifierTest`：OWB2 正常、未知版本、字段冲突、缺签名、错误 signer、MAP 冲突。
- `BapKeyHistoryReader`：轮换前/后签名、历史地址、无效地址。
- `ArtifactOwnershipDerivationTest`：迁移 BIND 行、旧数据回退、A→B→A 过滤。
- `ListArtifactInventoryUseCaseImplTest`：已接收未 BIND、转出后 Current 失效、coverage。
- PostgreSQL：真实执行迁移 SQL 与三类夹具，记录 preflight 行数和回滚结果。
- OpenAPI：31 条 GET/POST/PUT 路由与 InventoryView 新字段；若新增字段需重新生成快照。
- E2E：迁移后 BIND/REMOVE/TRANSFER、接收方重新 BIND、轮换后旧输出转账。

## 8. 非目标

- 重组回退、定时扫描外部转移、生产编号源。
- 修改 Binding v1 编码。
- 在前端重建交易或保存恢复材料。

## 9. 验收映射

| 原型/核心编号 | artifact.feature | 核心验收 | E2E 用例 ID |
| --- | --- | --- | --- |
| A1 CREATE | A1 | 45 | I1 回填 |
| A2 BIND | A2 | 35、43 | I1 回填 |
| A3 接收 BAP/地址 | A3 | 36、48 | I1 回填 |
| A4 双签名/错误 | A4、A10 | 31、48 | I1 回填 |
| A5 广播生效/Current 失效 | A5 | 15、48 | I1 回填 |
| A6 库存 held | A6 | 28、50 | I1 回填 |
| A7 旧 BIND 迁移 | A7 | 49 | I1 回填 |
| A8 轮换验签 | A8 | 51 | I1 回填 |
| A04 S2 Picker | A04 | 41 | I1 回填 |
