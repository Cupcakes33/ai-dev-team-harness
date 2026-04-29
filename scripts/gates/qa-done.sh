#!/usr/bin/env bash
set -euo pipefail

FEATURE=$(cat .team-state/current-feature)
REPORT="docs/features/${FEATURE}/reports/qa.md"

if [ ! -f "$REPORT" ]; then
  echo "BLOCKED: qa.md 없음" >&2
  exit 2
fi

FIRST_LINE=$(head -n 1 "$REPORT")

for section in "^# QA Report" "^## Scenarios Covered" "^## Coverage Summary"; do
  if ! grep -q "$section" "$REPORT"; then
    echo "BLOCKED: qa.md 섹션 누락: $section" >&2
    exit 2
  fi
done

case "$FIRST_LINE" in
  "Verdict: PASS")
    echo "QA PASS. Next: Docs"
    ;;
  "Verdict: FAIL")
    echo "QA FAIL. 재호출 필요."
    ;;
  *)
    echo "BLOCKED: qa.md 최상단 Verdict 선언 오류. 첫 줄: '$FIRST_LINE'" >&2
    exit 2
    ;;
esac
