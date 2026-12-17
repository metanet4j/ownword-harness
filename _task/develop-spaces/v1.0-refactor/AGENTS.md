# AGENTS.md — v1.0-refactor

本目录是任务 harness，只放任务登记、状态与验证入口；代码工作副本仍在前端/后端/原型管理器里。

## 当前任务队列（2026-12-17）

当前目标：Artifact BAP 归属与转移。按以下顺序**一个一个**完成，不并行：

1. `artifact-bap-prototype`（原型）
2. `artifact-bap-backend`（完整后端）
3. `artifact-bap-frontend`（前端实现）
4. `artifact-bap-e2e`（真实前后端 E2E）

每个 feature 的依赖已在 `feature_list.json` 固定；只有前一个完成并提交后，才启动下一个。上一轮统一幂等、Content、Identity 任务保留为 `needs-review`，不与本轮并行。

## Startup Workflow

1. `pwd` 应为 `/home/haodev/ownword/_task/develop-spaces/v1.0-refactor`。
2. 完整读本文件。
3. 读当前 feature 的方案与契约：
   - 方案：`_task/system-design/spec/backend/artifact/改造方案-Artifact-BAP转移与归属-20261217-171608.md`
   - Contracts：`_task/system-design/spec/contracts/artifact/Contracts-Artifact-v0.3.0-20261217.md`
   - 核心认知/领域设计：`_task/system-design/spec/domain/artifact/核心认知-Artifact.md`、`领域设计-Artifact-v0.1.0-20261205-145354.md`
   - 原型任务另读原型仓库与 `prototype-versioning`；frontend 任务必须读 `artifact-bap-prototype` 的最终版本/提交，不按 10201c5 旧交互实现；后端任务另读现有 DDL/控制器；E2E 任务另读 `frontend/ownword-e2e`。
4. 读 `feature_list.json`、`progress.md`；跨会话再读 `session-handoff.md`。
5. 确认代码工作副本：
   - 后端 `../../backend-worktree/refactor-v1.0/metanet4j-component`，分支 `feature/v1.0-refactor`；
   - 前端 `../../fronted-worktree/refactor-v1.0/ownword-web`，分支 `feature/v1.0-refactor`；
   - 原型 `../../prototype-worktree/ownword-v0.1.0/ownword-prototype`，分支 `codex/prototype-v0.1.0`（本轮要改）；
   - E2E `../../frontend/ownword-e2e`，分支 `main`。
6. 运行 `./init.sh baseline` 校验当前代码基线；按当前 feature 运行 `./init.sh prototype|backend|frontend|e2e`。

## Working Rules

- **One feature at a time**：一次只做一个 feature，以 `feature_list.json` 与依赖顺序为准；禁止并行启动下一个。
- **Only the active feature**：`activeFeature` 是唯一当前任务；上一个 feature 未完成/未提交前不开始下一个。
- **Stay in scope**：只改当前 feature 的 `doneCriteria` 覆盖范围，不顺手重构无关模块。
- 代码只改管理器里的工作副本；本目录不复制源码、不放构建产物。
- 验证必须实际执行，不把跳过、设计级断言或未执行写成通过。
- 不修改无关模块，不 push，除非用户明确要求。
- 每完成一个功能项提交对应仓库；提交前 `git status` 与 `git diff --cached` 确认范围。

## Required Artifacts

- `feature_list.json`：任务登记与完成证据（唯一状态源）。
- `progress.md`：会话进展与风险。
- `session-handoff.md`：跨会话交接。
- `init.sh`：支持 `baseline|prototype|backend|frontend|e2e` 的分阶段验证入口；不把跳过的测试写成通过。
- `doc/`：补充材料，方案正文在 system-design，不在此复制。

## Definition of Done

- `feature_list.json` 的 `doneCriteria` 全部满足。
- 后端 `metanet4j-store-sql` 与 `metanet4j-ownword` 测试实际执行并通过（backend feature）。
- 前端 `typecheck`、`lint`、`test`（按范围）实际执行并通过（frontend feature）。
- 原型 `npm run build`、`npm run check` 实际执行并通过（prototype feature）。
- E2E `npm run e2e:ci` 实际执行，pass/fail/skip 计数与日志留存（e2e feature）。
- 命令、退出码、执行数写入 evidence 与 `progress.md`。
- 人工复核前保持 `needs-review`。

## End of Session

1. 更新 `progress.md` 的完成、风险与修改文件。
2. 更新 `feature_list.json` 的状态与证据。
3. 更新 `session-handoff.md` 的当前目标、验证证据与下一步。
4. 确认工作区只含本任务改动，记录未提交/未执行项。

## Verification Commands

```bash
./init.sh baseline     # 后端 + 前端基线
./init.sh prototype    # 原型 build + check
./init.sh backend      # 后端模块测试
./init.sh frontend     # 前端 typecheck + lint + test
./init.sh e2e          # E2E typecheck + e2e:ci（需要栈与种子）
```

单独执行：

```bash
# 后端
cd ../../backend-worktree/refactor-v1.0/metanet4j-component
JAVA_HOME=$HOME/.sdkman/candidates/java/25.0.4.1-tem \
  $HOME/.sdkman/candidates/maven/3.9.16/bin/mvn -o -s $HOME/.m2/metanet4j-settings.xml -B \
  -pl metanet4j-component-idempotency,metanet4j-store-sql,metanet4j-ownword clean test -DexcludedGroups=integration,external

# 前端
cd ../../fronted-worktree/refactor-v1.0/ownword-web
npm run typecheck && npm run lint && npm test

# 原型
cd ../../prototype-worktree/ownword-v0.1.0/ownword-prototype
npm run build && npm run check

# E2E
cd ../../frontend/ownword-e2e
npm run typecheck && npm run e2e:ci
```

## References

- 当前方案：`_task/system-design/spec/backend/artifact/改造方案-Artifact-BAP转移与归属-20261217-171608.md`
- 当前 Contracts：`_task/system-design/spec/contracts/artifact/Contracts-Artifact-v0.3.0-20261217.md`
- 历史幂等方案：`_task/system-design/spec/backend/artifact/改造方案-Artifact统一幂等-20261216-171527.md`
- Content 方案：`_task/system-design/spec/backend/content/改造方案-Content统一幂等-20261217-132934.md`
- Contracts：`_task/system-design/spec/contracts/artifact/Contracts-Artifact-v0.2.0-20261217.md`
- Content Contracts：`_task/system-design/spec/contracts/content/Contracts-Content-v0.2.0-20261217.md`
- 核心认知：`_task/system-design/spec/domain/artifact/核心认知-Artifact.md`
- Content 核心认知：`_task/system-design/spec/domain/content/核心认知-Content.md`
- 前端实现设计：`_task/system-design/spec/frontend/artifact/实现设计-Artifact-v0.2.0-20261217.md`
- Content 前端实现设计：`_task/system-design/spec/frontend/content/实现设计-Content-v0.2.0-20261217.md`
