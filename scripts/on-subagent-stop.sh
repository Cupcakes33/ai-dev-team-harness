#!/usr/bin/env bash
# SubagentStop 디스패처.
# stdin으로 JSON 받아 agent_name 추출 후 해당 gate + router 실행.

INPUT=$(cat)
AGENT=$(echo "$INPUT" | jq -r '.agent_name // "unknown"' 2>/dev/null)

if [ -z "$AGENT" ] || [ "$AGENT" = "unknown" ] || [ "$AGENT" = "null" ]; then
  echo "[subagent-stop] agent_name 불명. skip." >&2
  exit 0
fi

case "$AGENT" in
  pm)
    bash scripts/gates/pm-done.sh && bash scripts/router.sh pm
    ;;
  architect)
    bash scripts/gates/architect-done.sh && bash scripts/router.sh architect
    ;;
  backend)
    bash scripts/gates/backend-done.sh && bash scripts/router.sh backend
    ;;
  frontend)
    bash scripts/gates/frontend-done.sh && bash scripts/router.sh frontend
    ;;
  reviewer)
    bash scripts/gates/reviewer-done.sh && bash scripts/router.sh reviewer
    ;;
  qa)
    bash scripts/gates/qa-done.sh && bash scripts/router.sh qa
    ;;
  docs)
    bash scripts/gates/docs-done.sh && bash scripts/router.sh docs
    ;;
  *)
    echo "[subagent-stop] 알 수 없는 agent: $AGENT. skip." >&2
    ;;
esac
