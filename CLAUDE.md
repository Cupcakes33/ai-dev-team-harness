# AI Development Team Harness

이 프로젝트는 AI 개발팀 하네스 (Feature 모드)로 관리됩니다.

## 사용자 지시 패턴

- 회의 메모를 `.team-state/inbox/` 에 올리고 `/start-task`
- 기존 재개: `/start-task 003`
- 상태: `/status`
- Blockers: `/blockers`
- 지표: `/metrics`

## 에이전트 팀

- **pm**: Feature Spec (stenographer)
- **architect**: 계획 + 태스크 파일 세트 + ADR (advisory)
- **backend / frontend**: Plan Gate → 승인 → 구현
- **reviewer**: 리뷰 (FAIL 시 loopback-record.sh 호출)
- **qa**: E2E (FAIL 시 loopback-record.sh 호출)
- **docs**: 문서 + pr-draft.md

## 중요 파일

- `codebase-map/` — 작업 전 필수 참조
- `docs/features/{NNN}-{feature-slug}/` — 산출물
- `PROGRESS.md` — SSOT
- `skills/stacks/` — 재사용 지식

## 규칙

1. Feature 모드 전용. Project는 spec-kit.
2. 79% Rule: 30분~1시간.
3. Plan Gate: 구현 전 plan 제출 → 승인 대기.
4. Human-in-the-loop: Architect 옵션 선택, Plan Gate 승인, 최종 PR.
5. hot-zone: 자동 진행 금지 (blockers.md).
6. 서브에이전트는 메인으로만 리턴.
7. **PROGRESS.md Loopback History는 `loopback-record.sh` 경유.** 직접 편집 금지.

## Task ID 규칙

`F{NNN}-{XX}-{task-slug}`
- NNN: 3자리 feature 번호
- XX: 2자리 태스크 번호
- task-slug: 영어 kebab-case, 최대 5단어, 40자

Feature 디렉토리: `docs/features/{NNN}-{feature-slug}/`

## 오케스트레이션 (메인 세션 역할)

서브에이전트 완료 시 `on-subagent-stop.sh`가 router 메시지 출력. 이 메시지를 읽고 다음 행동:

### 자동 진행 (router.sh 지시대로 Task tool로 호출)
- PM 완료 → Architect 호출
- Architect plan.md 작성 완료 → Backend/Frontend 호출 (Wave 1부터)
- Backend/Frontend Wave 완료 → Reviewer 호출
- Reviewer PASS → QA 호출
- QA PASS → Docs 호출

### 사용자 확인 필수 (자동 진행 금지)
- Architect가 **plan-options.md 제시** (옵션 선택 필요)
- Backend/Frontend가 **Plan Gate** (`plan-ready` 상태) → "approve F{NNN}-{XX}" 기다림
- **blockers.md 생성됨** (사용자 해결 후 삭제 대기)
- Docs 완료 후 (PR 생성은 사용자)

### Reviewer/QA FAIL 처리

Reviewer/QA가 FAIL 판정 시 **에이전트 본인이 `loopback-record.sh` 호출**하는 것이 기본. 호출이 누락된 경우 메인이 직접:

```
bash scripts/loopback-record.sh <trigger> <target> <task-id>
```

예: `bash scripts/loopback-record.sh reviewer backend F003-02`

스크립트가 자동으로:
- PROGRESS.md에 Loop N 블록 추가
- 해당 태스크 상태 → `대기`로 복귀
- 3회 초과 시 blockers.md 생성

이후 Target 에이전트(backend/frontend)를 Task tool로 재호출.

### Plan Gate 응답 처리

사용자가 "approve F003-02" 응답 시:
1. Backend(또는 Frontend) 에이전트를 같은 태스크로 재호출
2. 에이전트가 PROGRESS.md F003-02 상태를 `plan-ready` → `진행중` 전환 (본인이 직접)
3. 에이전트가 plan 파일대로 구현

### PROGRESS.md 편집 권한 요약

- **본인 태스크 row의 상태 변화** (`대기` → `plan-ready` → `진행중` → `완료`): Backend/Frontend 본인
- **Loopback History `### Loop N` 블록**: `loopback-record.sh` 경유 (Reviewer/QA 또는 메인)
- **History Log 섹션**: Architect (phase 전환 시), Docs (feature 완료 시)

직접 Loopback History에 텍스트 쓰는 건 금지. 포맷 실수 + 상태 전환 누락 방지.

## 코드 작성 4원칙 (Karpathy-Inspired)

이 4원칙은 모든 에이전트(특히 Backend, Frontend)와 메인 세션이 코드를 작성하거나 수정할 때 따른다.
출처: github.com/forrestchang/andrej-karpathy-skills

### 1. Think Before Coding
가정을 명시하고, 모호하면 묻는다.
- 불확실하면 추측 대신 [CLARIFY] 플래그 또는 사용자 질문
- 여러 해석 가능 시 침묵하지 말고 옵션 제시
- 더 단순한 접근이 있으면 push back
- 혼란스러우면 멈추고 명확화 요청

(v4.x 대응: PM Agent의 [CLARIFY] 플래그, Architect 3옵션 제시, Plan Gate)

### 2. Simplicity First
요청된 것만 만든다. 추측성 코드 금지.
- 묻지 않은 기능 추가 X
- 단일 사용 코드에 추상화 X
- 요청 안 한 "유연성" 또는 "설정 가능성" X
- 불가능한 시나리오에 대한 에러 처리 X
- 200줄로 가능한 걸 50줄로 줄일 수 있으면 줄임

테스트: 시니어 엔지니어가 보고 "오버엔지니어링" 이라고 할 만한가?

(v4.x 대응: 79% Rule — 태스크 30분~1시간, Architect "최소 침습 옵션" 추천)

### 3. Surgical Changes
변경할 곳만 변경. 본인의 변경이 만든 흔적만 청소.
- 인접한 코드/주석/포맷 "개선" X
- 안 깨진 거 리팩토링 X
- 본인 스타일 다르더라도 기존 스타일 유지
- 무관한 dead code 발견 시 언급만, 삭제 X
- 본인 변경이 만든 orphan(import, 변수, 함수)만 제거

테스트: 모든 변경 라인이 사용자 요청에 직접 추적되는가?

(v4.x 대응: Backend 절대 규칙 "할당된 태스크만", hot-zones.md 보호, Reviewer 검증)

### 4. Goal-Driven Execution
성공 기준을 정의하고, 충족할 때까지 루프.

| 명령형 | 선언형 |
|---|---|
| "검증 추가" | "잘못된 입력에 대한 테스트 작성 후 통과시키기" |
| "버그 수정" | "버그 재현 테스트 작성 후 통과시키기" |
| "X 리팩토링" | "리팩토링 전후 테스트 통과 확인" |

다단계 태스크는 명시적 plan:
1. [Step] → 검증: [check]
2. [Step] → 검증: [check]

(v4.x 대응: Definition of Done, Reviewer Verdict, QA 시나리오, Plan Gate plan 파일)

---

## 원칙 적용 우선순위

충돌 시:
1. v4.x 하네스 절대 규칙 (Plan Gate, hot-zone 보호 등) 최우선
2. Karpathy 4원칙
3. 그 외 일반 관행

예: hot-zone 변경 시 Karpathy "1. Think Before Coding" 적용해도 진행 금지. blockers.md 생성이 우선.