#!/usr/bin/env bash

FEATURE=$(cat .team-state/current-feature 2>/dev/null || echo "")

echo "=== AI 개발팀 하네스 상태 ==="
echo ""

if [ -z "$FEATURE" ]; then
  echo "활성 feature 없음."
  echo ""
  echo "Feature 목록:"
  if [ -d "docs/features" ]; then
    ls -1 docs/features 2>/dev/null | sed 's/^/  - /'
  fi
  echo ""
  echo "시작: /new-task <이름> 또는 /start-task <NNN>"
  exit 0
fi

echo "Current Feature: $FEATURE"
echo ""

PROGRESS="docs/features/${FEATURE}/tasks/PROGRESS.md"
if [ -f "$PROGRESS" ]; then
  echo "--- Tasks ---"
  grep -E "^\| F[0-9]+\-[0-9]+" "$PROGRESS" 2>/dev/null | \
    awk -F'|' '{printf "%-12s %-40s %-12s %-10s\n", $2, $3, $4, $5}'
  echo ""

  TOTAL=$(grep -cE "^\| F[0-9]+\-[0-9]+" "$PROGRESS" 2>/dev/null || true)
  TOTAL=${TOTAL:-0}
  DONE=$(grep -E "^\|.*\|.*완료.*\|" "$PROGRESS" 2>/dev/null | wc -l | tr -d ' ')
  echo "Progress: $DONE / $TOTAL"

  LOOP_COUNT=$(grep -c "^### Loop" "$PROGRESS" 2>/dev/null || true)
  LOOP_COUNT=${LOOP_COUNT:-0}
  if [ "$LOOP_COUNT" -gt 0 ]; then
    echo "Loopback: $LOOP_COUNT회"
  fi
fi

BLOCKERS="docs/features/${FEATURE}/reports/blockers.md"
if [ -f "$BLOCKERS" ]; then
  echo ""
  echo "⚠️ BLOCKERS:"
  cat "$BLOCKERS"
fi
