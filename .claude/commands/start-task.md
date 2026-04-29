---
description: 새 feature 시작 또는 기존 feature 재개.
argument-hint: [NNN] [inbox-file]
---

Run this command in the Bash tool:

```
bash scripts/start-task.sh $ARGUMENTS
```

Output the result as-is. If the output says "다음: PM Agent를 Task tool로 호출", then call the PM subagent using the Task tool, passing the inbox file path and NNN as context.

If mode was "resume" and status was shown, ask the user what to do next.
