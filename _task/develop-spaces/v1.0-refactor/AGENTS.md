# AGENTS.md — v1.0-refactor

本目录是任务 harness，只放任务登记、状态与验证入口；代码工作副本仍在前端/后端/原型管理器里。

任务目标：用平台统一幂等表与组件替换 Artifact 操作台账，并复用到 Content 内容写侧；同步收敛为 200 成功或 4xx 失败；前端只组装与提交（Content 只保留草稿），结果页按 txid 保留。

## Startup Workflow

1. `pwd` 应为 `/home/haodev/ownword/_task/develop-spaces/v1.0-refactor`。
2. 完整读本文件。
3. 读改造方案：Artifact `_task/system-design/spec/backend/artifact/改造方案-Artifact统一幂等-20261216-171527.md`；Content `_task/system-design/spec/backend/content/改造方案-Content统一幂等-20261217-132934.md`。
4. 读 `feature_list.json`、`progress.md`；跨会话再读 `session-handoff.md`。
5. 确认代码工作副本：
   - 后端 `../../backend-worktree/refactor-v1.0/metanet4j-component`，分支 `feature/v1.0-refactor`；
   - 前端 `../../fronted-worktree/refactor-v1.0/ownword-web`，分支 `feature/v1.0-refactor`；
   - 原型 `../../prototype-worktree/ownword-v0.1.0/ownword-prototype`，分支 `codex/prototype-v0.1.0`（本任务不改原型）。
6. 运行 `./init.sh` 校验基线和测试。

## Working Rules

- **One feature at a time**：一次只做一个 feature，以 `feature_list.json` 为准。
- **Stay in scope**：只改当前 feature 的 `doneCriteria` 覆盖范围，不顺手重构无关模块。
- 代码只改管理器里的工作副本；本目录不复制源码、不放构建产物。
- 验证必须实际执行，不把跳过、设计级断言或未执行写成通过。
- 不修改无关模块，不 push，除非用户明确要求。
- 每完成一个功能项提交对应仓库；提交前 `git status` 与 `git diff --cached` 确认范围。

## Required Artifacts

- `feature_list.json`：任务登记与完成证据（唯一状态源）。
- `progress.md`：会话进展与风险。
- `session-handoff.md`：跨会话交接。
- `init.sh`：后端与前端标准验证入口。
- `doc/`：补充材料，方案正文在 system-design，不在此复制。

## Definition of Done

- `feature_list.json` 的 `doneCriteria` 全部满足。
- 后端 `metanet4j-store-sql` 与 `metanet4j-ownword` 测试实际执行并通过。
- 前端 `typecheck`、`lint`、`test`（按范围）实际执行并通过。
- 命令、退出码、执行数写入 evidence 与 `progress.md`。
- 人工复核前保持 `needs-review`。

## End of Session

1. 更新 `progress.md` 的完成、风险与修改文件。
2. 更新 `feature_list.json` 的状态与证据。
3. 更新 `session-handoff.md` 的当前目标、验证证据与下一步。
4. 确认工作区只含本任务改动，记录未提交/未执行项。

## Verification Commands

```bash
./init.sh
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
```

## References

- 改造方案：`_task/system-design/spec/backend/artifact/改造方案-Artifact统一幂等-20261216-171527.md`
- Content 方案：`_task/system-design/spec/backend/content/改造方案-Content统一幂等-20261217-132934.md`
- Contracts：`_task/system-design/spec/contracts/artifact/Contracts-Artifact-v0.2.0-20261217.md`
- Content Contracts：`_task/system-design/spec/contracts/content/Contracts-Content-v0.2.0-20261217.md`
- 核心认知：`_task/system-design/spec/domain/artifact/核心认知-Artifact.md`
- Content 核心认知：`_task/system-design/spec/domain/content/核心认知-Content.md`
- 前端实现设计：`_task/system-design/spec/frontend/artifact/实现设计-Artifact-v0.2.0-20261217.md`
- Content 前端实现设计：`_task/system-design/spec/frontend/content/实现设计-Content-v0.2.0-20261217.md`
