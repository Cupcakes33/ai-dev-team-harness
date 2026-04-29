#!/usr/bin/env bash
set -euo pipefail

ARG1="${1:-}"
ARG2="${2:-}"

usage() {
  cat << EOF
Usage:
  start-task                     # 신규: inbox 최신 파일로 자동 NNN
  start-task <NNN>               # 재개: 기존 F{NNN} 활성화
  start-task <NNN> <inbox-file>  # 신규: NNN 지정 + inbox 파일 명시
EOF
}

if [ -z "$ARG1" ]; then
  MODE="new-auto"
elif [[ "$ARG1" =~ ^[0-9]{3}$ ]] && [ -z "$ARG2" ]; then
  MODE="resume"
elif [[ "$ARG1" =~ ^[0-9]{3}$ ]] && [ -n "$ARG2" ]; then
  MODE="new-explicit"
else
  usage
  exit 1
fi

case "$MODE" in
  new-auto)
    INBOX_FILE=$(ls -t .team-state/inbox/*.md 2>/dev/null | head -n 1 || echo "")
    if [ -z "$INBOX_FILE" ]; then
      echo "ERROR: .team-state/inbox/ 비어있음. /new-task <이름> 먼저." >&2
      exit 1
    fi

    EXISTING_COUNT=$(ls -1 docs/features/ 2>/dev/null | wc -l | tr -d ' ')
    NEXT_NNN=$(printf "%03d" $((EXISTING_COUNT + 1)))

    echo "신규 feature."
    echo "  Inbox: $INBOX_FILE"
    echo "  NNN: $NEXT_NNN"
    echo ""
    echo "다음: PM Agent를 Task tool로 호출."
    echo "  입력: $INBOX_FILE"
    echo "  NNN: $NEXT_NNN"
    echo "  feature-slug: PM이 결정"
    ;;

  resume)
    CANDIDATES=(docs/features/${ARG1}-*/)
    COUNT=${#CANDIDATES[@]}
    if [ "$COUNT" -eq 1 ] && [ ! -d "${CANDIDATES[0]}" ]; then
      echo "ERROR: F${ARG1} feature 없음." >&2
      exit 1
    fi

    if [ "$COUNT" -eq 1 ]; then
      SLUG=$(basename "${CANDIDATES[0]}")
      echo "$SLUG" > .team-state/current-feature
      echo "✅ Feature $SLUG 재개."
      echo ""
      echo "현재 상태:"
      bash scripts/status.sh
    else
      echo "여러 후보. 명시적 지정 필요:"
      for c in "${CANDIDATES[@]}"; do
        echo "  - $(basename "$c")"
      done
      exit 1
    fi
    ;;

  new-explicit)
    if ls docs/features/${ARG1}-* 2>/dev/null | grep -q .; then
      echo "ERROR: F${ARG1} 이미 존재." >&2
      exit 1
    fi

    INBOX_FILE=".team-state/inbox/$ARG2"
    if [ ! -f "$INBOX_FILE" ]; then
      echo "ERROR: $INBOX_FILE 없음." >&2
      exit 1
    fi

    echo "신규 feature (NNN 명시)."
    echo "  Inbox: $INBOX_FILE"
    echo "  NNN: $ARG1"
    echo ""
    echo "다음: PM Agent를 Task tool로 호출."
    echo "  입력: $INBOX_FILE"
    echo "  NNN: $ARG1"
    ;;
esac
