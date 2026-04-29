#!/usr/bin/env bash
set -euo pipefail

AGENT_NAME="${1:-unknown}"
FEATURE=$(cat .team-state/current-feature 2>/dev/null || echo "")

if [ -z "$FEATURE" ]; then
  echo "No active feature."
  exit 0
fi

BLOCKERS="docs/features/${FEATURE}/reports/blockers.md"
if [ -f "$BLOCKERS" ]; then
  echo "⚠️ blockers.md 존재. 사용자 확인 후 진행."
  cat "$BLOCKERS"
  exit 0
fi

case "$AGENT_NAME" in
  pm)
    echo "Next: architect subagent"
    ;;
  architect)
    if [ -f "docs/features/${FEATURE}/plan.md" ]; then
      echo "Next: Backend/Frontend (Wave 1 per 00-index.md)"
    else
      echo "Architect presented options. 사용자 선택 대기."
    fi
    ;;
  backend|frontend)
    PROGRESS="docs/features/${FEATURE}/tasks/PROGRESS.md"
    if grep -q "plan-ready" "$PROGRESS" 2>/dev/null; then
      echo "Plan Gate 대기. 사용자 승인 후 재호출."
    elif grep -q "진행중" "$PROGRESS" 2>/dev/null; then
      echo "진행중 태스크 남음."
    else
      echo "Next: reviewer subagent"
    fi
    ;;
  reviewer)
    REPORT="docs/features/${FEATURE}/reports/reviewer.md"
    FIRST_LINE=$(head -n 1 "$REPORT" 2>/dev/null || echo "")
    case "$FIRST_LINE" in
      "Verdict: PASS"|"Verdict: PASS WITH REMARKS")
        echo "Next: qa subagent"
        ;;
      "Verdict: FAIL")
        echo "Reviewer FAIL. Backend/Frontend 재호출 (loopback-record.sh가 상태 복귀시킴)."
        ;;
      *)
        echo "Unknown verdict. reviewer.md 확인 필요."
        ;;
    esac
    ;;
  qa)
    REPORT="docs/features/${FEATURE}/reports/qa.md"
    FIRST_LINE=$(head -n 1 "$REPORT" 2>/dev/null || echo "")
    case "$FIRST_LINE" in
      "Verdict: PASS")
        echo "Next: docs subagent"
        ;;
      "Verdict: FAIL")
        echo "QA FAIL. 재호출 (loopback-record.sh가 상태 복귀)."
        ;;
      *)
        echo "Unknown verdict. qa.md 확인 필요."
        ;;
    esac
    ;;
  docs)
    echo "✅ Feature $FEATURE 완료. pr-draft.md 검토 후 PR (사용자)."
    ;;
  *)
    echo "Unknown agent: $AGENT_NAME"
    ;;
esac
