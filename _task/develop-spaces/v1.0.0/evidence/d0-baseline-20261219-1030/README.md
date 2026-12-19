# D0 基线证据（2026-12-19）

## 基线

| 仓库 | 分支 | 提交 |
| --- | --- | --- |
| 根仓库 | `dev` | `3cc4759ce01d8372dcdb5b28d4e53fe40d17abc4` |
| 前端 | `dev` | `d0860bd2055cb692bcc93652925310bce1518d52` |
| 后端 | `dev` | `6af5d1a765455dbe2fc3a9327443ed617fda5f70` |
| 原型 | `codex/prototype-v0.1.0` | `cafdbfd3286ddcfe0837a93e40c72191b93b4eb1` |
| E2E | `main` | `affe467f0c309e2308787b1f4ac98cd47734be76` |

## 预览与命令

- 原型：`python3 -m http.server 4311 --bind 127.0.0.1 --directory _task/prototype-worktree/ownword-v0.1.0/ownword-prototype`，HTTP 200。
- Production 基线：`http://127.0.0.1:5090/`，HTTP 200。
- 后端健康检查：`http://127.0.0.1:18181/health`，HTTP 200。
- 浏览器：`agent-browser 0.39.1`，独立 session 记录在 `browser-session.txt`。
- 视口：1440×1000、390×844；英文、浅色；原型公开页和详情等待 `data-homepage-state=ready` 后截图。

## 截图清单

### 原型 `v1.0.0-r7`

- `prototype-home-1440.png` / `prototype-home-390.png`
- `prototype-identity-1440.png` / `prototype-identity-390.png`
- `prototype-content-1440.png` / `prototype-content-390.png`
- `prototype-artifacts-1440.png` / `prototype-artifacts-390.png`
- `prototype-media-1440.png` / `prototype-media-390.png`
- `prototype-public-1440.png` / `prototype-public-390.png`
- `prototype-detail-1440.png` / `prototype-detail-390.png`
- `prototype-public-390-snapshot.txt`：公开页无障碍树摘要。

### Production 当前实现

- `production-home-1440.png` / `production-home-390.png`
- `production-identity-1440.png` / `production-identity-390.png`
- `production-content-1440.png` / `production-content-390.png`
- `production-artifacts-1440.png` / `production-artifacts-390.png`

## 观察

- Production 首页仍为旧版 Hero，与 r7 原型首页布局不一致，后续按模块高保真整改。
- 原型 Content/Media 在未连接钱包时显示统一身份门禁；这不是媒体库缺失，而是当前会话未连接。
- 原型公开页和详情已确认 `data-homepage-state=ready`；390px 详情 `scrollWidth=390`，无横向溢出。
- 本轮只保存实现前证据，未修改业务代码，未执行构建或测试。
