#!/usr/bin/env bash
set -euo pipefail

TASK_DIR="$(cd "$(dirname "$0")" && pwd)"
BACKEND="$TASK_DIR/../../backend-worktree/refactor-v1.0/metanet4j-component"
FRONTEND="$TASK_DIR/../../fronted-worktree/refactor-v1.0/ownword-web"
PROTOTYPE="$TASK_DIR/../../prototype-worktree/ownword-v0.1.0/ownword-prototype"
E2E="$TASK_DIR/../../frontend/ownword-e2e"

MODE="${1:-baseline}"

export JAVA_HOME="$HOME/.sdkman/candidates/java/25.0.4.1-tem"
MVN="$HOME/.sdkman/candidates/maven/3.9.16/bin/mvn -o -s $HOME/.m2/metanet4j-settings.xml -B"

usage() {
  echo "Usage: $0 [baseline|prototype|backend|frontend|e2e]"
  echo "  baseline   backend + frontend baseline (default)"
  echo "  prototype  npm run build && npm run check"
  echo "  backend    metanet4j-component-idempotency + store-sql + ownword tests"
  echo "  frontend   typecheck + lint + test"
  echo "  e2e        typecheck + e2e:ci (requires stack/seed)"
}

run_backend() {
  echo "=== backend: metanet4j-component-idempotency + store-sql + ownword ==="
  (cd "$BACKEND" && $MVN -pl metanet4j-component-idempotency,metanet4j-store-sql,metanet4j-ownword clean test -DexcludedGroups=integration,external)
}

run_frontend() {
  echo "=== frontend: typecheck + lint + test ==="
  (cd "$FRONTEND" && npm run typecheck && npm run lint && npm test)
}

run_prototype() {
  echo "=== prototype: build + check ==="
  (cd "$PROTOTYPE" && npm run build && npm run check)
}

run_e2e() {
  echo "=== e2e: typecheck + e2e:ci ==="
  echo "Note: run 'npm run e2e:reset' first if the shared wallet/DB is not at baseline."
  (cd "$E2E" && npm run typecheck && npm run e2e:ci)
}

case "$MODE" in
  baseline)
    echo "=== v1.0-refactor baseline check ==="
    echo "backend:   $BACKEND"
    echo "frontend:  $FRONTEND"
    run_backend
    run_frontend
    ;;
  prototype)
    run_prototype
    ;;
  backend)
    run_backend
    ;;
  frontend)
    run_frontend
    ;;
  e2e)
    run_e2e
    ;;
  -h|--help|help)
    usage
    exit 0
    ;;
  *)
    usage
    exit 2
    ;;
esac

echo
echo "=== Verification complete ($MODE) ==="
echo "Next: read feature_list.json and continue only the active feature."
