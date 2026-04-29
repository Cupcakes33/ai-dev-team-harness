#!/usr/bin/env bash

INPUT=$(cat)
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // ""')

# --no-verify 차단
if echo "$COMMAND" | grep -q "\-\-no-verify"; then
  echo "BLOCKED: --no-verify 금지." >&2
  exit 2
fi

# git commit / push 차단
if echo "$COMMAND" | grep -qE "^git (commit|push)"; then
  echo "BLOCKED: git commit/push는 사용자가 수행." >&2
  exit 2
fi

# Secret 패턴
if echo "$COMMAND" | grep -qE "(sk-[a-zA-Z0-9]{20,}|ghp_[a-zA-Z0-9]{36}|AKIA[0-9A-Z]{16}|xoxb-[0-9]{12,}|Bearer [a-zA-Z0-9_\-]{40,})"; then
  echo "BLOCKED: Secret 감지. 환경변수로." >&2
  exit 2
fi

# rm -rf /
if echo "$COMMAND" | grep -qE "rm\s+(-[a-zA-Z]*r[a-zA-Z]*f|--recursive.*--force|--force.*--recursive)\s+/"; then
  echo "BLOCKED: 위험한 rm." >&2
  exit 2
fi

exit 0
