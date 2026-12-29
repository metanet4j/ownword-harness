#!/usr/bin/env bash
set -euo pipefail

HERE="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd -- "$HERE/../../.." && pwd)"
FRONTEND="$ROOT/_task/fronted-worktree/frontend-dry-yagni-v1.0.0/ownword-web"
MODE="${1:-baseline}"

export SWC_NATIVE_BINDING_CACHE="${SWC_NATIVE_BINDING_CACHE:-$FRONTEND/.tmp/swc}"
export SWC_NATIVE_BINDING_CACHE_SKIP_SECURITY_CHECK="${SWC_NATIVE_BINDING_CACHE_SKIP_SECURITY_CHECK:-1}"

case "$MODE" in
  baseline)
    python3 - "$HERE/feature_list.json" "$ROOT" <<'PY'
import json, subprocess, sys
from pathlib import Path
feature_file = Path(sys.argv[1])
root = Path(sys.argv[2]).resolve()
data = json.loads(feature_file.read_text())
failed = False
for repo in data["environment"]["repositories"]:
    path = (feature_file.parent / repo["path"]).resolve()
    head = subprocess.check_output(["git", "-C", str(path), "rev-parse", "HEAD"], text=True).strip()
    branch = subprocess.check_output(["git", "-C", str(path), "rev-parse", "--abbrev-ref", "HEAD"], text=True).strip()
    dirty = subprocess.check_output(["git", "-C", str(path), "status", "--porcelain", "--untracked-files=no"], text=True).strip()
    if path == root:
        ok = subprocess.run(["git", "-C", str(path), "merge-base", "--is-ancestor", repo["commit"], head]).returncode == 0
    else:
        ok = branch == repo["branch"] and head == repo["commit"]
    print(f"{'OK' if ok else 'DRIFT'} {path}: {branch} {head[:12]} expected {repo['branch']} {repo['commit'][:12]}")
    if dirty:
        print(f"  tracked changes present in {path}")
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
    git -C "$ROOT" diff --check -- "$HERE"
    ;;
  frontend)
    if [ ! -d "$FRONTEND/node_modules" ]; then
      echo "=== Installing frontend dependencies (npm ci) ==="
      (cd "$FRONTEND" && npm ci)
    fi
    (
      cd "$FRONTEND"
      npm run typecheck
      npm run lint
      npm run verify:tailwind
      npm test
      npm run build
    )
    ;;
  *)
    echo "usage: $0 baseline|design-check|frontend" >&2
    exit 2
    ;;
esac
