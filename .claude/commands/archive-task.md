---
description: 완료된 feature를 archive 상태로
---

Run in the Bash tool:

```
FEATURE=$(cat .team-state/current-feature 2>/dev/null)
if [ -z "$FEATURE" ]; then
  echo "활성 feature 없음."
  exit 0
fi

SPEC="docs/features/${FEATURE}/spec.md"
if ! grep -qE "^(Status.*Done|Done)" "$SPEC" 2>/dev/null; then
  echo "경고: spec.md Status가 Done이 아님."
  exit 1
fi

> .team-state/current-feature
echo "✅ Feature $FEATURE archive 처리."
echo "새 feature: /start-task"
```
