#!/usr/bin/env bash
# Usage: bash scripts/loopback-record.sh <trigger> <target> <task-id>
# 예: bash scripts/loopback-record.sh reviewer backend F003-02
#
# 동작:
# 1) PROGRESS.md의 Loopback History에 Loop N 블록 append
# 2) 해당 태스크 상태를 "대기"로 복귀
# 3) 3회 초과 시 blockers.md 생성 후 exit 2

set -euo pipefail

if [ "$#" -ne 3 ]; then
  cat >&2 << EOF
Usage: $0 <trigger> <target> <task-id>
  trigger: reviewer | qa
  target:  backend | frontend
  task-id: F{NNN}-{XX}

예: $0 reviewer backend F003-02
EOF
  exit 1
fi

TRIGGER="$1"
TARGET="$2"
TASK_ID="$3"

FEATURE=$(cat .team-state/current-feature 2>/dev/null || echo "")
if [ -z "$FEATURE" ]; then
  echo "ERROR: current-feature 없음." >&2
  exit 1
fi

PROGRESS="docs/features/${FEATURE}/tasks/PROGRESS.md"
REPORT_FILE="docs/features/${FEATURE}/reports/${TRIGGER}.md"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

if [ ! -f "$PROGRESS" ]; then
  echo "ERROR: $PROGRESS 없음." >&2
  exit 1
fi

if [ ! -f "$REPORT_FILE" ]; then
  echo "ERROR: $REPORT_FILE 없음. 먼저 report 작성." >&2
  exit 1
fi

# 1) Loop 번호 계산
LOOP_N=$(grep -c "^### Loop" "$PROGRESS" 2>/dev/null || true)
LOOP_N=${LOOP_N:-0}
LOOP_N=$((LOOP_N + 1))

# 2) report에서 Loopback Request 섹션 추출
#    awk: "## Loopback Request" 부터 다음 "## " 섹션 전까지
REASON=$(awk '/^## Loopback Request/{flag=1; next} /^## /{flag=0} flag' "$REPORT_FILE" | head -n 20)

if [ -z "$REASON" ]; then
  REASON="(상세는 ${REPORT_FILE} 참조)"
fi

# 3) PROGRESS.md에 Loop 블록 append
cat >> "$PROGRESS" << EOF

### Loop ${LOOP_N} (${TIMESTAMP})
- Target: ${TARGET}
- Tasks: ${TASK_ID}
- Trigger: ${TRIGGER} FAIL
- Reason:
${REASON}
EOF

# 4) 태스크 상태 "대기"로 복귀
#    BSD sed (macOS) 호환: -i '' 사용
#    각 현재 상태 → 대기 변환 시도 (어느 상태든 하나만 매칭)
for state in "plan-ready" "진행중" "완료" "차단됨"; do
  sed -i '' "s/\(| ${TASK_ID} |[^|]*|\) ${state} \(|\)/\1 대기 \2/" "$PROGRESS" 2>/dev/null || true
done

# 5) 3회 초과 체크
if [ "$LOOP_N" -ge 3 ]; then
  BLOCKERS="docs/features/${FEATURE}/reports/blockers.md"
  mkdir -p "$(dirname "$BLOCKERS")"
  cat >> "$BLOCKERS" << EOF

## ${TIMESTAMP}: ${TASK_ID} 루프백 ${LOOP_N}회 도달

${TRIGGER}이 ${LOOP_N}회 FAIL 판정. 사용자 개입 필요.

관련 파일:
- ${REPORT_FILE}
- ${PROGRESS} (Loopback History 섹션)
EOF
  echo "ESCALATED: blockers.md 생성됨 (${LOOP_N}회 루프백)."
  exit 2
fi

echo "✅ Loop ${LOOP_N} 기록 완료."
echo "   Task: ${TASK_ID} → 상태 '대기'로 복귀."
echo "   다음: ${TARGET} 에이전트 재호출."
