#!/usr/bin/env bash
set -euo pipefail

FEATURE=$(cat .team-state/current-feature)
BASE="docs/features/${FEATURE}"

for f in "plan.md" "tasks/PROGRESS.md" "tasks/00-index.md"; do
  if [ ! -f "${BASE}/${f}" ]; then
    echo "BLOCKED: ${BASE}/${f} 없음" >&2
    exit 2
  fi
done

TASK_COUNT=$(find "${BASE}/tasks" -maxdepth 1 -name "F*-*.md" ! -name "*-plan.md" 2>/dev/null | wc -l | tr -d ' ')
if [ "$TASK_COUNT" -lt 1 ]; then
  echo "BLOCKED: 개별 task 파일 없음" >&2
  exit 2
fi

for section in "^## Selected Option" "^## 변경 파일 상세" "^## Task Decomposition" "^## 병렬 Wave"; do
  if ! grep -q "$section" "${BASE}/plan.md"; then
    echo "BLOCKED: plan.md 섹션 누락: $section" >&2
    exit 2
  fi
done

echo "Architect done. 태스크 파일 세트 OK (${TASK_COUNT}개). Next: Backend/Frontend (Wave 1)"
