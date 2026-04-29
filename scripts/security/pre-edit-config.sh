#!/usr/bin/env bash
INPUT=$(cat)
FILE_PATH=$(echo "$INPUT" | jq -r '.tool_input.file_path // .tool_input.path // ""')

FORBIDDEN='(\.eslintrc|biome\.json|\.ruff\.toml|application.*\.ya?ml|logback.*\.xml|build\.gradle|pom\.xml|package\.json|tsconfig\.json|pyproject\.toml|Cargo\.toml)'

if echo "$FILE_PATH" | grep -qE "$FORBIDDEN"; then
  if [ ! -f .team-state/allow-config-edit ]; then
    cat >&2 << EOF
BLOCKED: config/build 파일 직접 수정 금지.

파일: $FILE_PATH

실제 코드를 고쳐 warning/error 해결. 의도적 수정:
  touch .team-state/allow-config-edit
  # 작업 후
  rm .team-state/allow-config-edit
EOF
    exit 2
  fi
fi

exit 0
