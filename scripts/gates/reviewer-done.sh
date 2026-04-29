#!/usr/bin/env bash
set -euo pipefail

FEATURE=$(cat .team-state/current-feature)
REPORT="docs/features/${FEATURE}/reports/reviewer.md"

if [ ! -f "$REPORT" ]; then
  echo "BLOCKED: reviewer.md 없음" >&2
  exit 2
fi

FIRST_LINE=$(head -n 1 "$REPORT")

for section in "^# Reviewer Report" "^## Reviewed Files" "^## Issues"; do
  if ! grep -q "$section" "$REPORT"; then
    echo "BLOCKED: reviewer.md 섹션 누락: $section" >&2
    exit 2
  fi
done

case "$FIRST_LINE" in
  "Verdict: PASS")
    echo "Reviewer PASS. Next: QA"
    ;;
  "Verdict: FAIL")
    echo "Reviewer FAIL. Backend/Frontend 재호출 필요 (loopback-record.sh 이미 실행됐는지 확인)."
    ;;
  "Verdict: PASS WITH REMARKS")
    echo "Reviewer PASS WITH REMARKS. Next: QA"
    ;;
  *)
    echo "BLOCKED: reviewer.md 최상단 Verdict 선언 오류. 첫 줄: '$FIRST_LINE'" >&2
    exit 2
    ;;
esac
