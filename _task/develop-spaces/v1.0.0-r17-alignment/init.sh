#!/usr/bin/env bash
set -euo pipefail
HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$HERE/../../.." && pwd)"
MODE="${1:-baseline}"
case "$MODE" in
  baseline)
    python3 - "$HERE/feature_list.json" <<'PY'
import json, subprocess, sys
from pathlib import Path
file = Path(sys.argv[1])
data = json.loads(file.read_text())
failed = False
for repo in data["environment"]["repositories"]:
    path = (file.parent / repo["path"]).resolve()
    head = subprocess.check_output(["git", "-C", str(path), "rev-parse", "HEAD"], text=True).strip()
    if path == Path("/home/haodev/ownword"):
        ok = subprocess.run(["git", "-C", str(path), "merge-base", "--is-ancestor", repo["commit"], head]).returncode == 0
    else:
        ok = head.startswith(repo["commit"]) if len(repo["commit"]) < 40 else head == repo["commit"]
    print(f"{'OK' if ok else 'DRIFT'} {path}: {head[:12]} expected {repo['commit'][:12]}")
    failed = failed or not ok
if failed:
    raise SystemExit(1)
PY
    ;;
  design-check)
    python3 - "$HERE" <<'PY'
import json, re, sys
from pathlib import Path
here = Path(sys.argv[1])
json.loads((here / "feature_list.json").read_text())
missing = []
for file in here.rglob("*.md"):
    if "evidence" in file.parts:
        continue
    text = file.read_text()
    if text.count("```") % 2:
        raise SystemExit(f"unbalanced fences: {file}")
    for target in re.findall(r"\[[^\]]*\]\(([^)]+)\)", text):
        if "://" in target or target.startswith("#"):
            continue
        path = (file.parent / target.split("#")[0]).resolve()
        if not path.exists():
            missing.append((file, target))
if missing:
    for file, target in missing:
        print(f"missing link: {file} -> {target}")
    raise SystemExit(1)
print("design-check: JSON, fences and local links OK")
PY
    git -C "$ROOT" diff --check
    ;;
  frontend)
    cd "$ROOT/frontend/ownword-web"
    npm run typecheck
    npm run lint
    npm test
    npm run build
    ;;
  backend)
    cd "$ROOT/backend/metanet4j-component"
    "$ROOT/_task/develop-spaces/v1.0-refactor/init.sh" backend
    ;;
  e2e)
    cd "$ROOT/frontend/ownword-e2e"
    npm run typecheck
    E2E_POSTGRES_PORT=55435 npm run e2e:ci
    ;;
  *)
    echo "usage: $0 baseline|design-check|frontend|backend|e2e" >&2
    exit 2
    ;;
esac
