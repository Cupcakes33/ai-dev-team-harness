#!/usr/bin/env bash
set -euo pipefail

FEATURE=$(cat .team-state/current-feature 2>/dev/null || echo "")
if [ -z "$FEATURE" ]; then
  echo "BLOCKED: current-feature 파일 없음" >&2
  exit 2
fi

SPEC_FILE="docs/features/${FEATURE}/spec.md"
if [ ! -f "$SPEC_FILE" ]; then
  echo "BLOCKED: spec.md 없음 at $SPEC_FILE" >&2
  exit 2
fi

for section in "^## Motivation" "^## Goals" "^## Current Behavior" "^## Proposed Behavior"; do
  if ! grep -q "$section" "$SPEC_FILE"; then
    echo "BLOCKED: spec.md 섹션 누락: $section" >&2
    exit 2
  fi
done

echo "PM done. spec.md OK. Next: Architect"
