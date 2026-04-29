---
description: 현재 feature의 blockers 확인
---

Run in the Bash tool:

```
FEATURE=$(cat .team-state/current-feature 2>/dev/null)
if [ -z "$FEATURE" ]; then
  echo "활성 feature 없음."
else
  BLOCKERS="docs/features/${FEATURE}/reports/blockers.md"
  if [ -f "$BLOCKERS" ]; then
    cat "$BLOCKERS"
  else
    echo "blockers 없음"
  fi
fi
```
