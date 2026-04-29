#!/usr/bin/env bash
set -euo pipefail

FEATURE=$(cat .team-state/current-feature)
PR_DRAFT="docs/features/${FEATURE}/pr-draft.md"
SPEC="docs/features/${FEATURE}/spec.md"

if [ ! -f "$PR_DRAFT" ]; then
  echo "BLOCKED: pr-draft.md 없음" >&2
  exit 2
fi

for section in "^# PR:" "^## Summary" "^## Changes" "^## Testing" "^## Checklist"; do
  if ! grep -q "$section" "$PR_DRAFT"; then
    echo "BLOCKED: pr-draft.md 섹션 누락: $section" >&2
    exit 2
  fi
done

if ! grep -qE "^(Status.*Done|Done)" "$SPEC" 2>/dev/null; then
  echo "NOTICE: spec.md Status가 Done이 아님."
fi

echo "Docs done. pr-draft.md 준비 완료. 사용자 검토 후 PR."
