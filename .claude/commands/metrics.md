---
description: 이번 주 지표 요약 또는 템플릿 생성
---

Run in the Bash tool:

```
WEEK_FILE=".team-state/metrics/$(date +%Y-W%V).md"
if [ ! -f "$WEEK_FILE" ]; then
  mkdir -p .team-state/metrics
  cat > "$WEEK_FILE" << 'EOF'
# Week YYYY-WNN Metrics

## Completed Features
- F{NNN}: {이름}

## Quality
- Reviewer FP rate: X/Y (Z%)
- QA effective rate: N bugs
- 루프백 횟수 분포:

## Intervention
- 수동 개입: N회
- Blockers: M회

## Cost
- /cost 결과:

## Reflection
- 개선할 점:
- 잘된 점:
EOF
  echo "✅ 템플릿 생성: $WEEK_FILE"
else
  cat "$WEEK_FILE"
fi
```
