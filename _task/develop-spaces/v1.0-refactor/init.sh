#!/usr/bin/env bash
set -euo pipefail

TASK_DIR="$(cd "$(dirname "$0")" && pwd)"
BACKEND="$TASK_DIR/../../backend-worktree/reviewfix-stateless/metanet4j-component"
FRONTEND="$TASK_DIR/../../fronted-worktree/refactor-v1.0/ownword-web"

export JAVA_HOME="$HOME/.sdkman/candidates/java/25.0.4.1-tem"
MVN="$HOME/.sdkman/candidates/maven/3.9.16/bin/mvn -o -s $HOME/.m2/metanet4j-settings.xml -B"

echo "=== v1.0-refactor harness check ==="
echo "task:     $TASK_DIR"
echo "backend:  $BACKEND"
echo "frontend: $FRONTEND"

echo
echo "=== backend: metanet4j-store-sql + metanet4j-ownword ==="
(cd "$BACKEND" && $MVN -pl metanet4j-component-idempotency,metanet4j-store-sql,metanet4j-ownword clean test -DexcludedGroups=integration,external)

echo
echo "=== frontend: typecheck + lint + test ==="
(cd "$FRONTEND" && npm run typecheck && npm run lint && npm test)

echo
echo "=== Verification complete ==="
echo "Next: read feature_list.json, pick one unfinished feature, implement only that."
