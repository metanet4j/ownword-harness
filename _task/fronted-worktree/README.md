# 前端任务工作区

OwnWord 根仓库只跟踪本目录第一级文件；所有任务子目录均由根 `.gitignore` 忽略，新的任务目录自动适用。

本目录当前有任务目录 `identity-v0.1.0`：`feature/ownword-v0.1.0` 的 worktree，用于 v0.1.0 身份的创建、编辑、查询实现。v0.1.0 和 v0.2.0 的验收报告、任务状态快照及已有环境登记已迁入[前端知识库](../../知识库/前端/README.md)，旧任务脚本、证据与构建缓存已清理。

## 代码与本地数据

- 完整前端仓库及 Git 数据库位于根目录 `frontend/ownword-web/`，远端为 `https://github.com/metanet4j/ownword-web.git`。
- 主仓库检出 `feature/ownword-v0.2.0`，提交 `6f9bcca`，与远端一致；任务 worktree `identity-v0.1.0/` 检出 `feature/ownword-v0.1.0`，提交 `04bb127`，与远端一致。两个版本分支尚未合并到 `master`（`34353ef` 脚手架）。
- worktree 首次构建需在 `identity-v0.1.0/` 执行 `npm ci`；本机 SWC 原生缓存受沙箱目录权限限制，构建命令为 `SWC_NATIVE_BINDING_CACHE=$PWD/.swc-cache SWC_NATIVE_BINDING_CACHE_SKIP_SECURITY_CHECK=1 npm run build`。
- 私有钱包、服务配置和头像数据保存在 `.local-state/frontend/ownword-v0.1.0/` 与 `.local-state/frontend/ownword-v0.2.0/`，已逐文件核对，继续在本地保留并由根 Git 忽略。
- 原任务启动脚本已清理，知识库中的旧启动命令属于实施记录；重新启动服务时需按当前目录准备环境。

## 约定

- 源码在独立前端仓库提交和推送；根仓库管理知识库与工作区说明。
- 临时任务资料保存在本地任务目录，需长期保存的文档迁入知识库。
- 清理任务目录前，先保存文档、代码引用与私有持久化数据。
