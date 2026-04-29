---
description: 새 회의 메모 템플릿을 inbox에 생성
argument-hint: <feature-name>
---

If $ARGUMENTS is empty, output "사용법: /new-task <feature-name>" and stop.

Otherwise run in the Bash tool:

```
FNAME=".team-state/inbox/$(date +%Y-%m-%d)-$ARGUMENTS.md"
mkdir -p .team-state/inbox
cp skills/templates/meeting-summary.md "$FNAME"
echo "✅ 생성: $FNAME"
echo ""
echo "내용 채운 후:"
echo "  자동 NNN: /start-task"
echo "  번호 지정: /start-task <NNN> $(basename $FNAME)"
```
