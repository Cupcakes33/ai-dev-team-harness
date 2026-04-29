#!/usr/bin/env bash
# Backend-done과 동일 로직. 메시지만 차이.
set -euo pipefail

FEATURE=$(cat .team-state/current-feature)
PROGRESS="docs/features/${FEATURE}/tasks/PROGRESS.md"

if [ ! -f "$PROGRESS" ]; then
  echo "BLOCKED: PROGRESS.md 없음" >&2
  exit 2
fi

LOOP_COUNT=$(grep -c "^### Loop" "$PROGRESS" 2>/dev/null || true)
LOOP_COUNT=${LOOP_COUNT:-0}
if [ "$LOOP_COUNT" -ge 3 ]; then
  echo "NOTICE: 3회 루프백 도달. blockers.md 확인 필요."
fi

if grep -q "plan-ready" "$PROGRESS"; then
  echo "NOTICE: plan-ready 태스크 존재. 사용자 승인 후 재호출."
  exit 0
fi

echo "Frontend done. Next: Reviewer"
