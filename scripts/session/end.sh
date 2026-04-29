#!/usr/bin/env bash
set -euo pipefail

FEATURE=$(cat .team-state/current-feature 2>/dev/null || echo "")
SNAPSHOT=".team-state/session-snapshot.md"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

if [ -z "$FEATURE" ]; then
  echo "# No active feature" > "$SNAPSHOT"
  echo "Ended: ${TIMESTAMP}" >> "$SNAPSHOT"
  exit 0
fi

cat > "$SNAPSHOT" << EOF
# Last session snapshot
**Ended**: ${TIMESTAMP}
**Feature**: ${FEATURE}

## Current Progress
EOF

PROGRESS="docs/features/${FEATURE}/tasks/PROGRESS.md"
if [ -f "$PROGRESS" ]; then
  echo '```markdown' >> "$SNAPSHOT"
  cat "$PROGRESS" >> "$SNAPSHOT"
  echo '```' >> "$SNAPSHOT"
fi

BLOCKERS="docs/features/${FEATURE}/reports/blockers.md"
if [ -f "$BLOCKERS" ]; then
  echo "" >> "$SNAPSHOT"
  echo "## ⚠️ Blockers" >> "$SNAPSHOT"
  cat "$BLOCKERS" >> "$SNAPSHOT"
fi

echo "" >> "$SNAPSHOT"
echo "재개: /start-task ${FEATURE%%-*}" >> "$SNAPSHOT"
