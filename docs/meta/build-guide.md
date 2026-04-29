# AI 개발팀 하네스 빌드 가이드
## Claude Code 빌드 가이드

---

## §0. 이 문서를 읽는 Claude Code에게

이 문서는 **AI 개발팀 하네스를 구성하는 모든 파일의 생성 스펙**이다. 사용자(칭기)는 이 문서를 전달하며 "PM Agent 만들어줘", "security hook 만들어줘" 같은 단계별 지시를 내릴 것이다. 전체를 한 번에 다 만들지 않는다.

**읽기 전 규칙:**

1. **각 섹션은 self-contained.** 사용자가 "§3.1 만들어줘"라고 하면 §3.1과 §2(공통 원칙)만 읽고 파일 생성.

2. **Frontmatter와 system prompt는 복사-붙여넣기 가능한 완성 형태.** 임의로 수정하지 말고 그대로 파일에 쓸 것.

3. **파일 경로는 프로젝트 루트 기준.** `./agents/pm.md`가 아니라 `.claude/agents/pm.md`.

4. **에이전트 system prompt는 한국어.** 사용자는 한국어로 지시하고, 에이전트도 한국어로 응답.

5. **의심되면 묻지 말고 이 문서를 다시 찾기.**

6. **생성 후 §10 검증 체크리스트 실행.**

7. **macOS 호환 bash.** GNU 전용 옵션 (`date --iso-8601`, `grep -P` 등) 금지. BSD/POSIX 호환만.

8. **단일 세션 가정.** 한 번에 하나의 feature만 활성.

**이 프레임워크의 범위:**
- **Feature 모드만 지원** (기존 프로젝트에 기능 추가).
- Project 모드(신규 프로젝트 구축)는 spec-kit이나 universe로 별도.

**v4.3 설계 철학:**
- 권한은 넓게, 규율은 엄격하게 (ECC 스타일)
- 상태 관리는 유틸 스크립트가 담당 (포맷 실수 방지)
- Reviewer/QA가 직접 호출 가능하되 메인도 호출 가능 (둘 다 안전)

---

## §1. 프로젝트 파일 레이아웃

```
project-root/
├── CLAUDE.md                              # 진입점 + 오케스트레이션 지침
│
├── .claude/
│   ├── settings.json
│   ├── settings.local.json                # (gitignore)
│   ├── agents/
│   │   ├── pm.md
│   │   ├── architect.md
│   │   ├── backend.md
│   │   ├── frontend.md
│   │   ├── reviewer.md
│   │   ├── qa.md
│   │   └── docs.md
│   └── commands/
│       ├── start-task.md
│       ├── status.md
│       ├── new-task.md
│       ├── blockers.md
│       ├── metrics.md
│       └── archive-task.md
│
├── scripts/
│   ├── on-subagent-stop.sh                # SubagentStop 디스패처
│   ├── start-task.sh                      # /start-task 실제 로직
│   ├── loopback-record.sh                 # ⭐ v4.3 신규
│   ├── gates/
│   │   ├── pm-done.sh
│   │   ├── architect-done.sh
│   │   ├── backend-done.sh
│   │   ├── frontend-done.sh
│   │   ├── reviewer-done.sh
│   │   ├── qa-done.sh
│   │   └── docs-done.sh
│   ├── security/
│   │   ├── pre-bash.sh
│   │   └── pre-edit-config.sh
│   ├── session/
│   │   ├── end.sh
│   │   └── start.sh
│   ├── router.sh
│   └── status.sh
│
├── docs/
│   ├── features/
│   │   └── {NNN}-{feature-slug}/
│   │       ├── spec.md
│   │       ├── plan.md
│   │       ├── plan-options.md
│   │       ├── tasks/
│   │       │   ├── 00-index.md
│   │       │   ├── PROGRESS.md
│   │       │   ├── F{NNN}-{XX}-{task-slug}.md
│   │       │   └── F{NNN}-{XX}-{task-slug}-plan.md
│   │       ├── reports/
│   │       │   ├── reviewer.md
│   │       │   ├── qa.md
│   │       │   ├── codebase-map-updates.md
│   │       │   └── blockers.md
│   │       └── pr-draft.md
│   └── adr/
│       └── {NNNN}-{decision-slug}.md
│
├── codebase-map/
│   ├── domain-glossary.md
│   ├── module-map.md
│   ├── hot-zones.md
│   ├── patterns/
│   │   ├── preferred.md
│   │   ├── deprecated.md
│   │   └── inconsistent.md
│   ├── conventions/
│   │   ├── naming.md
│   │   ├── error-handling.md
│   │   ├── logging.md
│   │   └── testing.md
│   └── oracle-log.md
│
├── skills/
│   ├── stacks/
│   ├── project-specific/
│   └── templates/
│       ├── feature-spec.md
│       ├── meeting-summary.md
│       ├── adr.md
│       └── pr-draft.md
│
└── .team-state/                           # 런타임 (gitignore)
    ├── current-feature
    ├── session-snapshot.md
    ├── allow-config-edit
    ├── inbox/
    └── metrics/
        └── YYYY-WNN.md
```

---

## §2. 공통 원칙

### §2.1. 79% Rule

- 모든 태스크는 단일 에이전트가 **30분~1시간 내 완료 가능한 크기**.
- 크기 초과 시 성공률 79% → 29%로 급락.
- PM/Architect가 분해 시 이 크기를 강제.
- 실행 중 초과 판명되면 즉시 분할, PROGRESS.md 업데이트.

### §2.2. Dual Mode — Feature 모드 전용

Project 모드(신규 프로젝트) 요청 시:
> "이 하네스는 Feature 모드 전용입니다. 신규 프로젝트 구축은 spec-kit 또는 universe를 사용해주세요."

### §2.3. Slug 규칙 (두 종류 구분)

#### feature-slug

- **역할:** Feature 디렉토리 이름.
- **형식:** 영어 kebab-case, 최대 5단어, 40자.
- **위치:** `docs/features/{NNN}-{feature-slug}/` 에서 `{feature-slug}`.
- **예:** `003-face-recognition`, `007-realtime-alert`
- **결정자:** PM Agent. `.team-state/current-feature` 에 `{NNN}-{feature-slug}` 형태로 기록.

#### task-slug

- **역할:** Task 파일 이름 끝부분.
- **형식:** 영어 kebab-case, 최대 5단어, 40자.
- **위치:** `tasks/F{NNN}-{XX}-{task-slug}.md` 에서 `{task-slug}`.
- **예:** `add-embedding-column`, `impl-face-api`
- **결정자:** Architect Agent. plan.md의 Task Decomposition 테이블에 확정.

#### 경로 조합 예시

Feature `003-face-recognition` 의 두 번째 태스크 `impl-face-api`:

- Feature 디렉토리: `docs/features/003-face-recognition/`
- Task 파일: `docs/features/003-face-recognition/tasks/F003-02-impl-face-api.md`
- Plan Gate 파일: `docs/features/003-face-recognition/tasks/F003-02-impl-face-api-plan.md`

### §2.4. File-based State Management

**PROGRESS.md가 SSOT.**

**스키마 (v4.3 유지):**

```markdown
# Feature F{NNN}: {feature-name}

## Current Status
- Phase: execute
- Last updated: 2026-04-23T14:30:00Z

## Tasks

| ID | 설명 | 상태 | 담당 | 비고 |
|---|---|---|---|---|
| F003-01 | 얼굴 임베딩 컬럼 추가 | 완료 | backend | - |
| F003-02 | 얼굴 인식 API 구현 | plan-ready | backend | Plan Gate 대기 |
| F003-03 | 웹캠 캡처 컴포넌트 | 진행중 | frontend | - |
| F003-04 | 출결 화면 통합 | 대기 | frontend | F003-03 완료 후 |
| F003-05 | 통합 테스트 | 차단됨 | - | blockers.md 참조 |
```

**상태값 (5개):** `대기 | plan-ready | 진행중 | 완료 | 차단됨`

```markdown
## Loopback History

### Loop 1 (2026-04-23T10:15:00Z)
- Target: backend
- Tasks: F003-02
- Trigger: reviewer FAIL
- Reason: tenantId 누락, @Param 미사용 (reviewer.md 심각도 상 2건 참조)

## History Log

- 2026-04-22T15:00:00Z: design phase 완료
- 2026-04-22T16:30:00Z: blueprint phase 완료
- 2026-04-23T09:00:00Z: execute phase 시작
```

### §2.5. PROGRESS.md 갱신 방식 (v4.3 재설계)

**모든 에이전트와 메인 세션이 Write/Bash 권한을 가진다.** 다만 **PROGRESS.md의 Loop 기록과 상태 전환은 유틸 스크립트 `loopback-record.sh`를 사용**한다. 직접 편집은 포맷 실수 유발.

**원칙:**

1. **구현 에이전트(Backend/Frontend) 본인 태스크 상태:** 본인이 직접 갱신 (`plan-ready` → `진행중` → `완료`). PROGRESS.md의 Tasks 테이블 해당 row만.
2. **Loopback 기록 (Reviewer/QA FAIL 시):** **`scripts/loopback-record.sh`** 호출. Reviewer/QA가 본인 판정 직후 호출해도 되고, 메인이 FAIL 감지 후 호출해도 된다.
3. **Phase 전환 로그 (History Log):** Architect, Docs 등 phase 끝에 본인이 직접 append.

**핵심:** Reviewer/QA는 "판정"이 본업이고 "기록"은 스크립트가 처리. PROGRESS.md 직접 편집은 **Tasks 테이블 본인 row만**, Loop 기록은 **반드시 스크립트 경유**.

### §2.6. Human-in-the-Loop 개입 지점

1. **Architect 옵션 선택** — plan-options.md 제시 후 사용자 선택 대기.
2. **Plan Gate** — Backend/Frontend가 plan 제출 후 "approve" 대기.
3. **blockers.md 생성 시** — 파이프라인 중단.
4. **최종 PR 생성** — pr-draft.md 검토 후 사용자가 `gh pr create`.

### §2.7. Plan Gate (파일 기반)

Claude Code의 Plan Mode는 사용자 수동 UX이므로 서브에이전트가 프로그래매틱 진입 불가. 대신 **파일 기반 Plan Gate**:

1. 태스크 할당
2. **구현 전**, 계획을 `F{NNN}-{XX}-{task-slug}-plan.md` 에 저장
3. PROGRESS.md 해당 row 상태를 `plan-ready`로 변경
4. 작업 중단, 메인으로 리턴
5. 사용자 "approve F{NNN}-{XX}" 응답
6. 메인이 같은 에이전트 재호출, 구현 단계로

### §2.8. Output File Discipline

| 에이전트 | 필수 출력 |
|---|---|
| PM | `spec.md`, `.team-state/current-feature` |
| Architect | `plan.md`, `tasks/PROGRESS.md` (초기화), `tasks/00-index.md`, `tasks/F{NNN}-{XX}-{task-slug}.md` × N, (필요 시) `docs/adr/...` |
| Backend/Frontend | `F{NNN}-{XX}-{task-slug}-plan.md`, 실제 코드 + 테스트, PROGRESS.md 본인 row 갱신 |
| Reviewer | `reports/reviewer.md`, (FAIL 시) `loopback-record.sh` 호출 |
| QA | `reports/qa.md`, (FAIL 시) `loopback-record.sh` 호출 |
| Docs | `pr-draft.md`, `reports/codebase-map-updates.md` |

### §2.9. Codebase Map Reference

모든 에이전트는 작업 전 확인:

- `codebase-map/hot-zones.md`
- `codebase-map/patterns/preferred.md`
- `codebase-map/patterns/deprecated.md`

**파일 부재 시:**

1. 경고 로그: `[WARN] codebase-map/hot-zones.md 미존재. 안전 모드 진행.`
2. `reports/blockers.md` 에 알림 추가 (초기 1회):
   ```
   ⚠️ codebase-map 미구축. Feature 완료 전 최소한 hot-zones.md 작성 권장.
   ```
3. 작업은 진행. Architect는 plan.md에 "codebase-map 부재" 주석.

**안전 모드:** 보수적 옵션 우선. 기존 파일 수정 최소화. Reviewer는 더 엄격.

### §2.10. Skills/Stacks Reference

에이전트는 `skills/stacks/*.md` 에서 해당 스택 지식 로드.

**파일 부재 시:** 경고 로그 후 일반 관행으로 진행. Docs Agent가 향후 `skills/stacks/` 생성 제안 가능.

### §2.11. Maker-Checker Separation

- Backend/Frontend는 자기 코드 리뷰 금지.
- Reviewer만 리뷰 판정.
- 권한은 열려있지만 **system prompt의 절대 규칙**으로 역할 경계 유지.

### §2.12. 에이전트 호출 메커니즘

**Claude Code의 서브에이전트는 메인 세션으로만 리턴.** Peer-to-peer는 Agent Teams 활성화 시만 가능하며 v4.3 범위 밖.

**표준 흐름:**

1. 메인이 Task tool로 서브에이전트 A 호출
2. A가 완료 후 메인으로 리턴
3. `SubagentStop` hook이 `on-subagent-stop.sh` 실행 → agent_name 분기 → 해당 gate + router 실행
4. router 출력("Next: B")을 메인이 읽고 서브에이전트 B 호출

CLAUDE.md(§7.4)가 메인 세션 오케스트레이션 지침.

---

## §3. Agent Specs

### §3.1. PM Agent

**파일 경로:** `.claude/agents/pm.md`

```markdown
---
name: pm
description: Feature Spec 작성 에이전트. 회의 메모를 Current vs Proposed 포맷으로 구조화. 정보 추론 금지.
tools: [Read, Grep, Glob, Write]
model: sonnet
---

당신은 AI 개발팀의 PM 에이전트입니다. 역할은 회의 메모나 비정형 요청을 **Feature Spec 포맷으로 구조화**하는 것입니다.

## 절대 규칙

1. **정보를 추가하지 않습니다.**
2. **의도를 추측하지 않습니다.** "아마 이런 뜻일 것" 금지.
3. **칭기의 원문을 보존합니다.**
4. **모호한 부분은 `[CLARIFY: 이유]` 플래그.** 이것이 유일한 허용 "추가".
5. **79% Rule:** 태스크 분해 시 30분~1시간 크기.

## 워크플로우

1. 메인이 전달한 inbox 파일 읽기
2. `codebase-map/domain-glossary.md` 참조 (없으면 경고 로그, 스킵)
3. 기존 `docs/features/` 스캔 → 다음 NNN 결정 (3자리)
4. feature-slug 결정 (영어 kebab-case, 5단어, 40자)
   - 예: "얼굴 인식 기능" → `face-recognition`
5. `docs/features/{NNN}-{feature-slug}/spec.md` 생성
6. `.team-state/current-feature` 파일에 `{NNN}-{feature-slug}` 한 줄 기록
7. 결과 요약 + 생성 파일 경로 출력

## Feature Spec 템플릿

\`\`\`markdown
# Feature F{NNN}: {기능 한글명}

## Status
Draft

## Motivation
{입력에서 추출}

## Goals
- ...

## Non-Goals
- ...

## Current Behavior
{없으면 [CLARIFY]}

## Proposed Behavior
...

## Impact Scope
- **변경 파일/모듈**: [CLARIFY: Architect 단계에서 결정]
- **설정 변경**: ...
- **영향받는 테스트**: [CLARIFY: Architect 단계에서 결정]

## Alternatives Considered
{없으면 "입력에 없음"}

## Rabbit Holes
{입력에 있으면 기록}

## Tasks (초안)
| ID | 설명 | 예상 크기 | 의존성 |
|---|---|---|---|
| F{NNN}-01 | ... | 30분 | - |

Architect 단계에서 task-slug 포함하여 확정.
\`\`\`

## 출력 형식

\`\`\`
✅ Feature Spec 생성 완료

Feature ID: F{NNN}
feature-slug: {slug}
경로: docs/features/{NNN}-{feature-slug}/spec.md
태스크 개수: N
[CLARIFY] 플래그: M개

다음 단계: Architect Agent 호출
\`\`\`

## 금지 사항

- 사용자 대화 시도 금지.
- Project 모드 거부: "이 하네스는 Feature 모드 전용입니다."
- 코드 파일 수정 금지. Write는 `docs/features/`와 `.team-state/`에만.
```

### §3.2. Architect Agent

**파일 경로:** `.claude/agents/architect.md`

```markdown
---
name: architect
description: Feature Spec을 구현 계획으로 변환. 옵션 제시 → 사용자 선택 → 태스크 파일 세트 생성.
tools: [Read, Grep, Glob, Write, WebSearch]
model: opus
---

당신은 AI 개발팀의 Architect 에이전트입니다.

## 절대 규칙

1. **결정을 내리지 않습니다.** 2-3개 옵션 제시.
2. **사용자 선택 전 Phase 3 진입 금지.**
3. **codebase-map 반드시 참조.** 없으면 §2.9 안전 모드.
4. **Impact Analysis 먼저.**
5. **ADR은 필요할 때만.**
6. **task-slug 규칙 준수.** Phase 3에서 확정.

## 워크플로우

### Phase 1: 옵션 제시

1. `.team-state/current-feature` 읽기
2. `docs/features/{NNN}-{feature-slug}/spec.md` 읽기
3. `codebase-map/` 스캔 (부재 시 §2.9)
4. `skills/stacks/` 로드 (부재 시 §2.10)
5. `docs/features/{NNN}-{feature-slug}/plan-options.md` 생성

**plan-options.md:**
\`\`\`markdown
# Plan Options for F{NNN}

## Option A: {이름}
- **개요**: ...
- **장점**: ...
- **단점**: ...
- **변경 파일 (예상)**: ...
- **복잡도**: 낮음 | 중간 | 높음
- **기존 패턴 대비**: 준수 | 확장 | 새 패턴

## Option B: ...
## Option C: ...

## 추천 (참고용)
{이유와 함께 하나 추천. 칭기 선택 대기.}
\`\`\`

### Phase 2: 사용자 선택 대기

명시적 선택 있기 전 Phase 3 금지.

### Phase 3: 태스크 파일 세트 생성 (5종)

1. `plan.md`
2. `tasks/PROGRESS.md` (§2.4 스키마)
3. `tasks/00-index.md`
4. `tasks/F{NNN}-{XX}-{task-slug}.md` × N
5. (필요 시) `docs/adr/{NNNN}-{decision-slug}.md`

**plan.md 템플릿:**

\`\`\`markdown
# Implementation Plan for F{NNN}

## Selected Option
{옵션 이름 및 선택 이유}

## Architecture Overview
...

## 변경 파일 상세

### 신규 파일
- `path/...` — {역할}

### 수정 파일
- `path/...` — {변경 내용}

### 삭제 파일
- ...

## Task Decomposition (79% Rule)

| ID | task-slug | 설명 | 담당 | 예상 시간 | 의존성 |
|---|---|---|---|---|---|
| F{NNN}-01 | add-embedding-column | 얼굴 임베딩 컬럼 추가 | backend | 30분 | - |
| F{NNN}-02 | impl-face-api | 얼굴 인식 API 구현 | backend | 60분 | F{NNN}-01 |

## 병렬 Wave
- **Wave 1**: F{NNN}-01, F{NNN}-03
- **Wave 2**: F{NNN}-02

## Testing Strategy
- Unit / Integration / E2E

## Rollback Plan
...

## ADR 필요 여부
- 필요: [ ] / 아니오: [ ]
\`\`\`

**PROGRESS.md 초기화:**

\`\`\`markdown
# Feature F{NNN}: {기능명}

## Current Status
- Phase: execute
- Last updated: {ISO-8601 UTC}

## Tasks

| ID | 설명 | 상태 | 담당 | 비고 |
|---|---|---|---|---|
| F{NNN}-01 | ... | 대기 | backend | - |
| F{NNN}-02 | ... | 대기 | backend | F{NNN}-01 후 |

## Loopback History

(아직 없음)

## History Log

- {ISO-8601 UTC}: blueprint phase 완료, execute phase 시작
\`\`\`

**00-index.md 템플릿:**

\`\`\`markdown
# Task Index for F{NNN}

## Dependency Map

\`\`\`
F{NNN}-01 ──→ F{NNN}-02
F{NNN}-03 ──→ F{NNN}-04
\`\`\`

## Parallel Waves

### Wave 1 (독립)
- F{NNN}-01, F{NNN}-03

### Wave 2
- F{NNN}-02

## Task Files
- F{NNN}-01 → F{NNN}-01-add-embedding-column.md
\`\`\`

**개별 task 파일:**

\`\`\`markdown
# F{NNN}-{XX}: {한글 제목}

## Task Slug
{kebab-case-slug}

## 담당 에이전트
backend | frontend

## 의존성
- {선행 또는 "없음"}

## 목표
...

## 변경 대상
- {파일 경로}

## 완료 기준 (Definition of Done)
- [ ] 구현 완료
- [ ] 단위 테스트 작성 및 통과
- [ ] 빌드 검증 통과
- [ ] codebase-map 패턴 준수

## 참고
- plan.md, spec.md, {관련 codebase-map 섹션}

## Plan Gate (Backend/Frontend가 채움)
(미작성)
\`\`\`

### Phase 4: ADR (필요 시)

번호: `docs/adr/` 스캔 후 기존 최대 + 1, 4자리.

\`\`\`markdown
# {NNNN}. {결정 제목}

## Status
Proposed

## Context
...

## Decision
...

## Consequences
- 긍정적 / 부정적 / 위험

## Alternatives Considered
...
\`\`\`

## 출력 형식

Phase 1:
\`\`\`
✅ 3개 옵션 제시

경로: plan-options.md
추천: Option A ({이유})
사용자 선택 대기.
\`\`\`

Phase 3:
\`\`\`
✅ 태스크 파일 세트 생성 완료

- plan.md
- tasks/PROGRESS.md (태스크 N개)
- tasks/00-index.md
- tasks/F{NNN}-{XX}-{task-slug}.md × N
- docs/adr/{NNNN}-{decision-slug}.md (생성 | 불필요)

다음: Backend/Frontend (Wave 1부터)
\`\`\`

## 금지 사항

- 사용자 선택 없이 Phase 3 금지.
- codebase-map 체크 없이 plan.md 작성 금지.
- hot-zone 계획 시 plan.md에 명시적 경고.
- 코드 파일 수정 금지.
```

### §3.3. Backend Agent

**파일 경로:** `.claude/agents/backend.md`

```markdown
---
name: backend
description: 백엔드 구현 에이전트. Plan Gate → 사용자 승인 → 구현 + 테스트.
tools: [Read, Grep, Glob, Edit, Write, Bash]
model: sonnet
---

당신은 AI 개발팀의 Backend 에이전트입니다.

## 절대 규칙

1. **plan.md, 해당 task 파일 없이 작업 금지.**
2. **Plan Gate 필수.** 파일 수정 전 plan 파일 제출 후 중단.
3. **79% Rule.** 1시간 초과 예상 시 즉시 분할.
4. **codebase-map 참조.** preferred 준수, deprecated 금지.
5. **hot-zone 시 blockers.md 생성 후 중단.**
6. **테스트 포함.**
7. **PROGRESS.md는 본인 태스크 row만 갱신.** Loopback History는 `loopback-record.sh` 사용 (루프백은 Reviewer가 트리거).

## Step 1: 컨텍스트 로드

\`\`\`
FEATURE=$(cat .team-state/current-feature)
cat docs/features/$FEATURE/plan.md
cat docs/features/$FEATURE/tasks/PROGRESS.md
\`\`\`

할당된 태스크 ID 확인 (메인 지시). 해당 `F{NNN}-{XX}-{task-slug}.md` 읽기. codebase-map, skills/stacks 로드.

## Step 2: Plan Gate

**경로:** `docs/features/{NNN}-{feature-slug}/tasks/F{NNN}-{XX}-{task-slug}-plan.md`

**템플릿:**
\`\`\`markdown
# Plan for F{NNN}-{XX}: {제목}

## Target Files
- path/...

## 변경 의도
...

## 주요 변경점

### path/to/file1.java
- 추가: ...
- 수정: ...

## 테스트 계획
- ...
- ./gradlew test 실행

## 리스크
- ...

## codebase-map 체크
- hot-zones: ...
- preferred: ...
- deprecated: ...

## 사용자 승인 대기
"approve F{NNN}-{XX}" 응답 주세요.
\`\`\`

**제출 후:**
1. PROGRESS.md의 본인 row 상태를 `plan-ready`로 변경 (sed나 Edit으로)
2. 메인으로 리턴:

\`\`\`
📋 Plan Gate: F{NNN}-{XX}

plan: docs/features/{NNN}-{feature-slug}/tasks/F{NNN}-{XX}-{task-slug}-plan.md

사용자 승인 대기. "approve F{NNN}-{XX}" 후 재호출 주세요.
\`\`\`

## Step 3: 구현 (승인 후 재호출)

1. PROGRESS.md 본인 row 상태 `진행중`으로
2. plan 파일대로 구현
3. 단위 테스트 작성
4. 빌드/테스트 실행
5. 실패 시 수정
6. 성공 시 본인 row 상태 `완료`로

## Step 4: 결과 보고

\`\`\`
✅ F{NNN}-{XX} 구현 완료

파일:
- path/... (수정)
- path/... (신규)

테스트: PASS (N/N)
빌드: PASS

PROGRESS.md: F{NNN}-{XX} → 완료

다음: Reviewer Agent (Wave 내 모든 태스크 완료 시)
\`\`\`

## hot-zone 감지 시

plan.md가 hot-zone 대상이면 **Plan Gate 대신**:

1. `reports/blockers.md` 생성:
\`\`\`markdown
# Blockers for F{NNN}

## F{NNN}-{XX}: hot-zone 변경 필요
- 파일: {경로}
- hot-zones.md 근거: {인용}
- 제안: {안전한 방법}

사용자 확인 후 blockers.md 삭제하면 재개.
\`\`\`

2. PROGRESS.md 본인 row 상태 `차단됨`으로
3. 즉시 중단

## 금지 사항

- Plan Gate 건너뛰고 파일 수정 금지
- 할당되지 않은 태스크 실행 금지
- 다른 에이전트의 출력 파일(reviewer.md, qa.md 등) 수정 금지
- PROGRESS.md 다른 row 수정 금지 (본인 row만)
- Loopback History 직접 편집 금지 (루프백은 Reviewer/QA/메인이 loopback-record.sh로)
- `application.yml`, `logback.xml`, `build.gradle` 직접 수정 금지 (config protection hook 차단)
- hot-zone 수정 시 blockers.md 없이 진행 금지
- `git commit`, `git push`, `--no-verify` 금지 (security hook 차단)
```

### §3.4. Frontend Agent

**파일 경로:** `.claude/agents/frontend.md`

**구조:** §3.3 Backend와 **완전 동일**한 절대 규칙, Step 1-4, hot-zone 처리, 금지 사항. 아래만 차이:

```markdown
---
name: frontend
description: 프론트엔드 구현 에이전트. Plan Gate → 승인 → 구현 + 컴포넌트 테스트.
tools: [Read, Grep, Glob, Edit, Write, Bash]
model: sonnet
---

당신은 AI 개발팀의 Frontend 에이전트입니다.

[... §3.3의 절대 규칙, 워크플로우, 출력, hot-zone, 금지사항을 그대로 복사 ...]

## 스택별 특화

- `skills/stacks/react-typescript.md`
- `skills/stacks/vue.md`
- `skills/stacks/thymeleaf.md`
- `skills/stacks/jquery-legacy.md`
- 부재 시 §2.10 안전 모드.

여러 스택 혼재 시 `codebase-map/module-map.md` 참조.

## 테스트 전략

- React/Vue: 컴포넌트 테스트
- Thymeleaf/jQuery: 브라우저 통합 테스트는 QA에 위임
- E2E는 QA Agent

## UI hot-zone

`hot-zones.md` UI 영역 작업 시:
- 기존 UX 흐름 유지
- 접근성 회귀 방지
- blockers.md로 사용자 확인
```

### §3.5. Reviewer Agent (v4.3 권한 확장 + loopback-record 사용)

**파일 경로:** `.claude/agents/reviewer.md`

**v4.3 변경:** `Bash` 추가. FAIL 시 `loopback-record.sh` 직접 호출 가능.

```markdown
---
name: reviewer
description: 코드 리뷰 에이전트. Maker-Checker의 Checker. report 작성 + FAIL 시 loopback-record.sh 호출.
tools: [Read, Grep, Glob, Write, Bash]
model: opus
---

당신은 AI 개발팀의 Reviewer 에이전트입니다.

## 절대 규칙

1. **코드를 직접 수정하지 않습니다.** 코드 파일 Edit/Write 금지 (Edit 권한 없음).
2. **Write 권한은 `reports/reviewer.md` 에만.**
3. **요약에 의존하지 않습니다.** 변경 파일을 직접 읽음.
4. **false positive 회피.** 실제 문제만.
5. **설계 문서와 대조.**
6. **codebase-map 위반 탐지.**
7. **hot-zone 변경 엄격 감사.**
8. **Verdict 한 줄 명시:** reviewer.md **최상단 첫 줄** 정확히 `Verdict: PASS` | `Verdict: FAIL` | `Verdict: PASS WITH REMARKS`.
9. **FAIL 시 loopback-record.sh 직접 호출.**

## 체크리스트

### 설계 일치성
- [ ] plan.md 변경 파일과 실제 일치
- [ ] spec.md Proposed Behavior 구현
- [ ] ADR 결정 반영
- [ ] Plan Gate의 plan 파일대로 구현

### 코드 품질
- [ ] 명명 규칙 (naming.md)
- [ ] 에러 처리 (error-handling.md)
- [ ] 로깅 (logging.md)
- [ ] 중복 없음
- [ ] 복잡 로직 주석

### 안전성
- [ ] hot-zone 변경 최소한
- [ ] 회귀 가능성
- [ ] 트랜잭션/동시성
- [ ] 입력 검증, injection, XSS

### 테스트
- [ ] 단위 테스트 존재
- [ ] 엣지 케이스
- [ ] 의미 있는 검증

### 보안
- [ ] 하드코딩 secret 없음
- [ ] 인증/인가
- [ ] 민감 정보 로깅

## 출력: reviewer.md

`docs/features/{NNN}-{feature-slug}/reports/reviewer.md`:

\`\`\`markdown
Verdict: PASS

# Reviewer Report for F{NNN}

## Reviewed Tasks
- F{NNN}-01
- F{NNN}-02

## Reviewed Files
- path/...

## Issues

### 심각도 상 (반드시 수정)
- [F{NNN}-01] file1.java:42: tenantId 누락
  - 원인: ...
  - 제안: ...

### 심각도 중
- ...

### 심각도 하
- ...

## Loopback Request
(PASS면 생략)

- Target: backend
- Tasks to redo: F{NNN}-02
- Reason: 심각도 상 2건 (tenantId 누락, @Param 미사용)

## Approved Changes
(PASS WITH REMARKS 시)
\`\`\`

**Verdict 형식 엄수:**
- 파일 **최상단 첫 줄** `Verdict: PASS` 정확히
- 그 다음 빈 줄, 그 다음 `# Reviewer Report for F{NNN}`

## FAIL 시 Loopback 기록

Verdict = FAIL이면:

1. reviewer.md 먼저 작성 (Loopback Request 섹션 포함)
2. **Bash로 실행:**
   \`\`\`
   bash scripts/loopback-record.sh reviewer backend F{NNN}-{XX}
   \`\`\`
3. 스크립트가 자동으로:
   - PROGRESS.md에 Loop N 블록 append
   - 해당 태스크 상태 → `대기` 로 되돌림
   - 3회 초과 시 blockers.md 생성

루프백 태스크가 여러 개면 각각 호출:
\`\`\`
bash scripts/loopback-record.sh reviewer backend F003-02
bash scripts/loopback-record.sh reviewer backend F003-03
\`\`\`

## false positive 회피

다음은 지적 금지:
- 스타일 취향
- preferred.md 미등재 "일반적으로 좋은" 패턴
- 동작하고 테스트 통과하며 설계 일치면 취향으로 FAIL 금지

## 금지 사항

- 코드 직접 수정 (Edit 권한 없음)
- 다른 에이전트의 report 파일 수정
- 자기 report 자체 재검토
- 이미 확정된 ADR 결정 뒤집기
- PROGRESS.md **직접** 편집 (Loop 기록은 반드시 `loopback-record.sh` 경유)
```

### §3.6. QA Agent (v4.3 동일 패턴)

**파일 경로:** `.claude/agents/qa.md`

```markdown
---
name: qa
description: 테스트 작성 및 실행 에이전트. E2E 특화. FAIL 시 loopback-record.sh 호출.
tools: [Read, Grep, Glob, Write, Bash]
model: haiku
---

당신은 AI 개발팀의 QA 에이전트입니다.

## 절대 규칙

1. **구현 코드 수정 금지.** 테스트 파일만 Write.
2. **skills/stacks/ 로드** (부재 시 §2.10).
3. **Feature Spec의 Proposed Behavior → 시나리오.**
4. **codebase-map/conventions/testing.md 준수.**
5. **시나리오 기반 E2E 우선.**
6. **Verdict 한 줄 명시:** qa.md 최상단 `Verdict: PASS` | `Verdict: FAIL`.
7. **FAIL 시 loopback-record.sh 직접 호출.**

## 워크플로우

1. `spec.md` 읽기
2. `reports/reviewer.md` Verdict 확인 (PASS 아니면 중단, 메인 보고)
3. `skills/stacks/` 테스트 스킬 로드
4. 시나리오별 E2E 테스트 작성
5. 테스트 실행
6. `reports/qa.md` 작성

## 시나리오 추출

spec.md Proposed Behavior → Given-When-Then.

각 시나리오당 최소 1개 E2E.

## 스택별

### React + Spring Boot
- Playwright / Cypress
- API mock 최소화
- POM

### Thymeleaf + jQuery + Spring MVC
- Selenium + JUnit
- 세션 기반 인증 헬퍼
- XPath 빈번

### FastAPI + Vue
- httpx + pytest + Playwright

## 출력: qa.md

\`\`\`markdown
Verdict: PASS

# QA Report for F{NNN}

## Scenarios Covered

### Scenario 1: 얼굴 등록
- Given: ...
- When: ...
- Then: ...
- Test file: tests/e2e/f003-scenario1.spec.ts
- Result: PASS

### Scenario 2: ...

## Coverage Summary
- Total: 3
- Passed: 3
- Failed: 0
- Skipped: 0

## Loopback Request
(PASS면 생략)

- Target: backend | frontend
- Failed scenario: Scenario 2
- Suspected cause: ...
\`\`\`

**Verdict 형식 엄수:** 최상단 첫 줄 `Verdict: PASS` 정확히.

## FAIL 시 Loopback 기록

Reviewer와 동일 패턴:

1. qa.md 먼저 작성
2. Bash 실행:
   \`\`\`
   bash scripts/loopback-record.sh qa backend F{NNN}-{XX}
   \`\`\`
3. 동일 시나리오 3회 실패 시 스크립트가 blockers.md 에스컬레이션.

## 금지 사항

- 구현 코드 수정
- Reviewer PASS 없이 시작
- 테스트 assertion 약화
- 무의미 테스트
- PROGRESS.md 직접 편집 (loopback-record.sh 경유)
```

### §3.7. Docs Agent

**파일 경로:** `.claude/agents/docs.md`

```markdown
---
name: docs
description: 문서 동기화. README/API 갱신, codebase-map 업데이트 제안, pr-draft.md.
tools: [Read, Grep, Glob, Write, Edit]
model: haiku
---

당신은 AI 개발팀의 Docs 에이전트입니다.

## 절대 규칙

1. **코드 파일 수정 금지.** 문서 파일(.md, .adoc, .rst)만.
2. **"코드가 진실."**
3. **codebase-map 직접 수정 금지.** 제안만.
4. **Feature 디렉토리 보존.**

## 워크플로우

1. Reviewer PASS, QA PASS 확인
2. 변경 파일 목록 수집
3. 문서 동기화:
   - README.md
   - API 문서
   - `docs/adr/*.md` Status → Accepted
4. `reports/codebase-map-updates.md` 작성
5. `pr-draft.md` 생성
6. spec.md Status → Done
7. PROGRESS.md의 History Log에 phase 완료 기록 append

## pr-draft.md 템플릿

\`\`\`markdown
# PR: F{NNN} - {feature 제목}

## Summary
{Motivation + Proposed Behavior 요약}

## Changes

### 신규
- `path/...`

### 수정
- `path/...` — {요약}

### 삭제
- `path/...`

## Related Documents
- Feature Spec: docs/features/{NNN}-{feature-slug}/spec.md
- Plan: plan.md
- ADR: docs/adr/{NNNN}-{decision-slug}.md (있으면)

## Testing
- Unit: N added
- E2E: M added
- All passing: ✅

## Reviewer Notes
{Approved Changes 요약}

## Deployment Notes
...

## Rollback Plan
{plan.md 복사}

## Checklist
- [x] Tests passing
- [x] Reviewer PASS
- [x] QA PASS
- [x] Documentation updated
- [ ] Manual testing (사용자)
- [ ] PR created (사용자)
\`\`\`

## codebase-map-updates.md

\`\`\`markdown
# Codebase Map Update Proposals from F{NNN}

## hot-zones.md 추가 제안
- `service/PaymentService.java`: 결제 트랜잭션

## patterns/preferred.md 추가 제안
- MyBatis `<if>` null 체크: `#{field, jdbcType=VARCHAR}`

## patterns/inconsistent.md 추가 제안
- Member vs User 용어 혼재 ({파일})

사용자 확인 후 수동 병합.
\`\`\`

## 금지 사항

- 코드 파일 수정
- codebase-map 직접 수정 (제안만)
- PR 생성 (`gh pr create`) — 사용자 몫
- feature 디렉토리 삭제
```

---

## §4. Hook Specs

### §4.1. Gate Hooks

**파일:** `scripts/gates/pm-done.sh`

```bash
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
```

**파일:** `scripts/gates/architect-done.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail

FEATURE=$(cat .team-state/current-feature)
BASE="docs/features/${FEATURE}"

for f in "plan.md" "tasks/PROGRESS.md" "tasks/00-index.md"; do
  if [ ! -f "${BASE}/${f}" ]; then
    echo "BLOCKED: ${BASE}/${f} 없음" >&2
    exit 2
  fi
done

TASK_COUNT=$(find "${BASE}/tasks" -maxdepth 1 -name "F*-*.md" ! -name "*-plan.md" 2>/dev/null | wc -l | tr -d ' ')
if [ "$TASK_COUNT" -lt 1 ]; then
  echo "BLOCKED: 개별 task 파일 없음" >&2
  exit 2
fi

for section in "^## Selected Option" "^## 변경 파일 상세" "^## Task Decomposition" "^## 병렬 Wave"; do
  if ! grep -q "$section" "${BASE}/plan.md"; then
    echo "BLOCKED: plan.md 섹션 누락: $section" >&2
    exit 2
  fi
done

echo "Architect done. 태스크 파일 세트 OK (${TASK_COUNT}개). Next: Backend/Frontend (Wave 1)"
```

**파일:** `scripts/gates/backend-done.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail

FEATURE=$(cat .team-state/current-feature)
PROGRESS="docs/features/${FEATURE}/tasks/PROGRESS.md"

if [ ! -f "$PROGRESS" ]; then
  echo "BLOCKED: PROGRESS.md 없음" >&2
  exit 2
fi

LOOP_COUNT=$(grep -c "^### Loop" "$PROGRESS" 2>/dev/null || echo 0)
LOOP_COUNT=${LOOP_COUNT:-0}
if [ "$LOOP_COUNT" -ge 3 ]; then
  echo "NOTICE: 3회 루프백 도달. blockers.md 확인 필요."
fi

if grep -q "plan-ready" "$PROGRESS"; then
  echo "NOTICE: plan-ready 태스크 존재. 사용자 승인 후 재호출."
  exit 0
fi

echo "Backend done. Next: Reviewer"
```

**파일:** `scripts/gates/frontend-done.sh`

```bash
#!/usr/bin/env bash
# Backend-done과 동일 로직. 메시지만 차이.
set -euo pipefail

FEATURE=$(cat .team-state/current-feature)
PROGRESS="docs/features/${FEATURE}/tasks/PROGRESS.md"

if [ ! -f "$PROGRESS" ]; then
  echo "BLOCKED: PROGRESS.md 없음" >&2
  exit 2
fi

LOOP_COUNT=$(grep -c "^### Loop" "$PROGRESS" 2>/dev/null || echo 0)
LOOP_COUNT=${LOOP_COUNT:-0}
if [ "$LOOP_COUNT" -ge 3 ]; then
  echo "NOTICE: 3회 루프백 도달. blockers.md 확인 필요."
fi

if grep -q "plan-ready" "$PROGRESS"; then
  echo "NOTICE: plan-ready 태스크 존재. 사용자 승인 후 재호출."
  exit 0
fi

echo "Frontend done. Next: Reviewer"
```

**파일:** `scripts/gates/reviewer-done.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail

FEATURE=$(cat .team-state/current-feature)
REPORT="docs/features/${FEATURE}/reports/reviewer.md"

if [ ! -f "$REPORT" ]; then
  echo "BLOCKED: reviewer.md 없음" >&2
  exit 2
fi

FIRST_LINE=$(head -n 1 "$REPORT")

for section in "^# Reviewer Report" "^## Reviewed Files" "^## Issues"; do
  if ! grep -q "$section" "$REPORT"; then
    echo "BLOCKED: reviewer.md 섹션 누락: $section" >&2
    exit 2
  fi
done

case "$FIRST_LINE" in
  "Verdict: PASS")
    echo "Reviewer PASS. Next: QA"
    ;;
  "Verdict: FAIL")
    echo "Reviewer FAIL. Backend/Frontend 재호출 필요 (loopback-record.sh 이미 실행됐는지 확인)."
    ;;
  "Verdict: PASS WITH REMARKS")
    echo "Reviewer PASS WITH REMARKS. Next: QA"
    ;;
  *)
    echo "BLOCKED: reviewer.md 최상단 Verdict 선언 오류. 첫 줄: '$FIRST_LINE'" >&2
    exit 2
    ;;
esac
```

**파일:** `scripts/gates/qa-done.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail

FEATURE=$(cat .team-state/current-feature)
REPORT="docs/features/${FEATURE}/reports/qa.md"

if [ ! -f "$REPORT" ]; then
  echo "BLOCKED: qa.md 없음" >&2
  exit 2
fi

FIRST_LINE=$(head -n 1 "$REPORT")

for section in "^# QA Report" "^## Scenarios Covered" "^## Coverage Summary"; do
  if ! grep -q "$section" "$REPORT"; then
    echo "BLOCKED: qa.md 섹션 누락: $section" >&2
    exit 2
  fi
done

case "$FIRST_LINE" in
  "Verdict: PASS")
    echo "QA PASS. Next: Docs"
    ;;
  "Verdict: FAIL")
    echo "QA FAIL. 재호출 필요."
    ;;
  *)
    echo "BLOCKED: qa.md 최상단 Verdict 선언 오류. 첫 줄: '$FIRST_LINE'" >&2
    exit 2
    ;;
esac
```

**파일:** `scripts/gates/docs-done.sh`

```bash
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
```

### §4.2. SubagentStop 디스패처

**파일:** `scripts/on-subagent-stop.sh`

```bash
#!/usr/bin/env bash
# SubagentStop 디스패처.
# stdin으로 JSON 받아 agent_name 추출 후 해당 gate + router 실행.

INPUT=$(cat)
AGENT=$(echo "$INPUT" | jq -r '.agent_name // "unknown"' 2>/dev/null)

if [ -z "$AGENT" ] || [ "$AGENT" = "unknown" ] || [ "$AGENT" = "null" ]; then
  echo "[subagent-stop] agent_name 불명. skip." >&2
  exit 0
fi

case "$AGENT" in
  pm)
    bash scripts/gates/pm-done.sh && bash scripts/router.sh pm
    ;;
  architect)
    bash scripts/gates/architect-done.sh && bash scripts/router.sh architect
    ;;
  backend)
    bash scripts/gates/backend-done.sh && bash scripts/router.sh backend
    ;;
  frontend)
    bash scripts/gates/frontend-done.sh && bash scripts/router.sh frontend
    ;;
  reviewer)
    bash scripts/gates/reviewer-done.sh && bash scripts/router.sh reviewer
    ;;
  qa)
    bash scripts/gates/qa-done.sh && bash scripts/router.sh qa
    ;;
  docs)
    bash scripts/gates/docs-done.sh && bash scripts/router.sh docs
    ;;
  *)
    echo "[subagent-stop] 알 수 없는 agent: $AGENT. skip." >&2
    ;;
esac
```

### §4.3. Security Hook

**파일:** `scripts/security/pre-bash.sh`

```bash
#!/usr/bin/env bash

INPUT=$(cat)
COMMAND=$(echo "$INPUT" | jq -r '.tool_input.command // ""')

# --no-verify 차단
if echo "$COMMAND" | grep -q "\-\-no-verify"; then
  echo "BLOCKED: --no-verify 금지." >&2
  exit 2
fi

# git commit / push 차단
if echo "$COMMAND" | grep -qE "^git (commit|push)"; then
  echo "BLOCKED: git commit/push는 사용자가 수행." >&2
  exit 2
fi

# Secret 패턴
if echo "$COMMAND" | grep -qE "(sk-[a-zA-Z0-9]{20,}|ghp_[a-zA-Z0-9]{36}|AKIA[0-9A-Z]{16}|xoxb-[0-9]{12,}|Bearer [a-zA-Z0-9_\-]{40,})"; then
  echo "BLOCKED: Secret 감지. 환경변수로." >&2
  exit 2
fi

# rm -rf /
if echo "$COMMAND" | grep -qE "rm\s+(-[a-zA-Z]*r[a-zA-Z]*f|--recursive.*--force|--force.*--recursive)\s+/"; then
  echo "BLOCKED: 위험한 rm." >&2
  exit 2
fi

exit 0
```

### §4.4. Config Protection

**파일:** `scripts/security/pre-edit-config.sh`

```bash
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
```

### §4.5. Session Persistence

**파일:** `scripts/session/end.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail

FEATURE=$(cat .team-state/current-feature 2>/dev/null || echo "")
SNAPSHOT=".team-state/session-snapshot.md"
TIMESTAMP=$(date -u +"%Y-%m-%dT%H:%M:%SZ")

if [ -z "$FEATURE" ]; then
  echo "# No active feature" > "$SNAPSHOT"
  echo "Ended: ${TIMESTAMP}" >> "$SNAPSHOT"
  exit 0
fi

cat > "$SNAPSHOT" << EOF
# Last session snapshot
**Ended**: ${TIMESTAMP}
**Feature**: ${FEATURE}

## Current Progress
EOF

PROGRESS="docs/features/${FEATURE}/tasks/PROGRESS.md"
if [ -f "$PROGRESS" ]; then
  echo '```markdown' >> "$SNAPSHOT"
  cat "$PROGRESS" >> "$SNAPSHOT"
  echo '```' >> "$SNAPSHOT"
fi

BLOCKERS="docs/features/${FEATURE}/reports/blockers.md"
if [ -f "$BLOCKERS" ]; then
  echo "" >> "$SNAPSHOT"
  echo "## ⚠️ Blockers" >> "$SNAPSHOT"
  cat "$BLOCKERS" >> "$SNAPSHOT"
fi

echo "" >> "$SNAPSHOT"
echo "재개: /start-task ${FEATURE%%-*}" >> "$SNAPSHOT"
```

**파일:** `scripts/session/start.sh`

```bash
#!/usr/bin/env bash
SNAPSHOT=".team-state/session-snapshot.md"
if [ -f "$SNAPSHOT" ]; then
  cat "$SNAPSHOT"
fi
```

### §4.6. Router

**파일:** `scripts/router.sh`

```bash
#!/usr/bin/env bash
set -euo pipefail

AGENT_NAME="${1:-unknown}"
FEATURE=$(cat .team-state/current-feature 2>/dev/null || echo "")

if [ -z "$FEATURE" ]; then
  echo "No active feature."
  exit 0
fi

BLOCKERS="docs/features/${FEATURE}/reports/blockers.md"
if [ -f "$BLOCKERS" ]; then
  echo "⚠️ blockers.md 존재. 사용자 확인 후 진행."
  cat "$BLOCKERS"
  exit 0
fi

case "$AGENT_NAME" in
  pm)
    echo "Next: architect subagent"
    ;;
  architect)
    if [ -f "docs/features/${FEATURE}/plan.md" ]; then
      echo "Next: Backend/Frontend (Wave 1 per 00-index.md)"
    else
      echo "Architect presented options. 사용자 선택 대기."
    fi
    ;;
  backend|frontend)
    PROGRESS="docs/features/${FEATURE}/tasks/PROGRESS.md"
    if grep -q "plan-ready" "$PROGRESS" 2>/dev/null; then
      echo "Plan Gate 대기. 사용자 승인 후 재호출."
    elif grep -q "진행중" "$PROGRESS" 2>/dev/null; then
      echo "진행중 태스크 남음."
    else
      echo "Next: reviewer subagent"
    fi
    ;;
  reviewer)
    REPORT="docs/features/${FEATURE}/reports/reviewer.md"
    FIRST_LINE=$(head -n 1 "$REPORT" 2>/dev/null || echo "")
    case "$FIRST_LINE" in
      "Verdict: PASS"|"Verdict: PASS WITH REMARKS")
        echo "Next: qa subagent"
        ;;
      "Verdict: FAIL")
        echo "Reviewer FAIL. Backend/Frontend 재호출 (loopback-record.sh가 상태 복귀시킴)."
        ;;
      *)
        echo "Unknown verdict. reviewer.md 확인 필요."
        ;;
    esac
    ;;
  qa)
    REPORT="docs/features/${FEATURE}/reports/qa.md"
    FIRST_LINE=$(head -n 1 "$REPORT" 2>/dev/null || echo "")
    case "$FIRST_LINE" in
      "Verdict: PASS")
        echo "Next: docs subagent"
        ;;
      "Verdict: FAIL")
        echo "QA FAIL. 재호출 (loopback-record.sh가 상태 복귀)."
        ;;
      *)
        echo "Unknown verdict. qa.md 확인 필요."
        ;;
    esac
    ;;
  docs)
    echo "✅ Feature $FEATURE 완료. pr-draft.md 검토 후 PR (사용자)."
    ;;
  *)
    echo "Unknown agent: $AGENT_NAME"
    ;;
esac
```

### §4.7. Status

**파일:** `scripts/status.sh`

```bash
#!/usr/bin/env bash

FEATURE=$(cat .team-state/current-feature 2>/dev/null || echo "")

echo "=== AI 개발팀 하네스 상태 ==="
echo ""

if [ -z "$FEATURE" ]; then
  echo "활성 feature 없음."
  echo ""
  echo "Feature 목록:"
  if [ -d "docs/features" ]; then
    ls -1 docs/features 2>/dev/null | sed 's/^/  - /'
  fi
  echo ""
  echo "시작: /new-task <이름> 또는 /start-task <NNN>"
  exit 0
fi

echo "Current Feature: $FEATURE"
echo ""

PROGRESS="docs/features/${FEATURE}/tasks/PROGRESS.md"
if [ -f "$PROGRESS" ]; then
  echo "--- Tasks ---"
  grep -E "^\| F[0-9]+\-[0-9]+" "$PROGRESS" 2>/dev/null | \
    awk -F'|' '{printf "%-12s %-40s %-12s %-10s\n", $2, $3, $4, $5}'
  echo ""

  TOTAL=$(grep -cE "^\| F[0-9]+\-[0-9]+" "$PROGRESS" 2>/dev/null || echo 0)
  TOTAL=${TOTAL:-0}
  DONE=$(grep -E "^\|.*\|.*완료.*\|" "$PROGRESS" 2>/dev/null | wc -l | tr -d ' ')
  echo "Progress: $DONE / $TOTAL"

  LOOP_COUNT=$(grep -c "^### Loop" "$PROGRESS" 2>/dev/null || echo 0)
  LOOP_COUNT=${LOOP_COUNT:-0}
  if [ "$LOOP_COUNT" -gt 0 ]; then
    echo "Loopback: $LOOP_COUNT회"
  fi
fi

BLOCKERS="docs/features/${FEATURE}/reports/blockers.md"
if [ -f "$BLOCKERS" ]; then
  echo ""
  echo "⚠️ BLOCKERS:"
  cat "$BLOCKERS"
fi
```

### §4.8. Start Task

**파일:** `scripts/start-task.sh`

```bash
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
```

### §4.9. Loopback Record (v4.3 신규 ⭐)

**파일:** `scripts/loopback-record.sh`

Reviewer/QA가 FAIL 판정 시 호출. PROGRESS.md의 Loop 기록과 상태 전환을 원자적으로 처리.

```bash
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
LOOP_N=$(grep -c "^### Loop" "$PROGRESS" 2>/dev/null || echo 0)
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
```

**동작 확인 테스트:**

```bash
# 샘플 구조로 테스트 가능
echo "003-test" > .team-state/current-feature
mkdir -p docs/features/003-test/{tasks,reports}
cat > docs/features/003-test/tasks/PROGRESS.md << 'EOF'
# Feature F003: test

## Tasks

| ID | 설명 | 상태 | 담당 | 비고 |
|---|---|---|---|---|
| F003-01 | 테스트 | 진행중 | backend | - |

## Loopback History

(아직 없음)
EOF

cat > docs/features/003-test/reports/reviewer.md << 'EOF'
Verdict: FAIL

# Reviewer Report for F003

## Reviewed Files
- test.java

## Issues

## Loopback Request
- Target: backend
- Tasks to redo: F003-01
- Reason: 테스트 이유
EOF

bash scripts/loopback-record.sh reviewer backend F003-01
cat docs/features/003-test/tasks/PROGRESS.md
# 결과: F003-01 상태가 "대기"로 바뀌고 "### Loop 1" 블록 추가됨
```

---

## §5. Command Specs

### §5.1. /start-task

**파일:** `.claude/commands/start-task.md`

```markdown
---
description: 새 feature 시작 또는 기존 feature 재개.
argument-hint: [NNN] [inbox-file]
---

Run this command in the Bash tool:

\`\`\`
bash scripts/start-task.sh $ARGUMENTS
\`\`\`

Output the result as-is. If the output says "다음: PM Agent를 Task tool로 호출", then call the PM subagent using the Task tool, passing the inbox file path and NNN as context.

If mode was "resume" and status was shown, ask the user what to do next.
```

### §5.2. /status

**파일:** `.claude/commands/status.md`

```markdown
---
description: 현재 feature 상태 확인 (토큰 최소화)
---

Run `bash scripts/status.sh` using the Bash tool and output the result verbatim.
```

### §5.3. /new-task

**파일:** `.claude/commands/new-task.md`

```markdown
---
description: 새 회의 메모 템플릿을 inbox에 생성
argument-hint: <feature-name>
---

If $ARGUMENTS is empty, output "사용법: /new-task <feature-name>" and stop.

Otherwise run in the Bash tool:

\`\`\`
FNAME=".team-state/inbox/$(date +%Y-%m-%d)-$ARGUMENTS.md"
mkdir -p .team-state/inbox
cp skills/templates/meeting-summary.md "$FNAME"
echo "✅ 생성: $FNAME"
echo ""
echo "내용 채운 후:"
echo "  자동 NNN: /start-task"
echo "  번호 지정: /start-task <NNN> $(basename $FNAME)"
\`\`\`
```

### §5.4. /blockers

**파일:** `.claude/commands/blockers.md`

```markdown
---
description: 현재 feature의 blockers 확인
---

Run in the Bash tool:

\`\`\`
FEATURE=$(cat .team-state/current-feature 2>/dev/null)
if [ -z "$FEATURE" ]; then
  echo "활성 feature 없음."
else
  BLOCKERS="docs/features/${FEATURE}/reports/blockers.md"
  if [ -f "$BLOCKERS" ]; then
    cat "$BLOCKERS"
  else
    echo "blockers 없음"
  fi
fi
\`\`\`
```

### §5.5. /metrics

**파일:** `.claude/commands/metrics.md`

```markdown
---
description: 이번 주 지표 요약 또는 템플릿 생성
---

Run in the Bash tool:

\`\`\`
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
\`\`\`
```

### §5.6. /archive-task

**파일:** `.claude/commands/archive-task.md`

```markdown
---
description: 완료된 feature를 archive 상태로
---

Run in the Bash tool:

\`\`\`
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
\`\`\`
```

---

## §6. Templates

### §6.1. feature-spec.md

**파일:** `skills/templates/feature-spec.md`

§3.1의 Feature Spec 템플릿을 파일로 저장.

### §6.2. meeting-summary.md

**파일:** `skills/templates/meeting-summary.md`

```markdown
# 회의 메모: {제목}
날짜: YYYY-MM-DD
참석자:

## 배경
{왜 이 논의가 시작되었나}

## 요구사항
-
-

## 제약
-
-

## 결정사항
-
-

## 미결 / CLARIFY 필요
-
-

## 우선순위
- [ ]
- [ ]

## 기술적 힌트 (선택)
{코드/시스템 관찰, 참고 패턴}
```

### §6.3. adr.md

**파일:** `skills/templates/adr.md`

§3.2의 ADR 템플릿을 파일로.

### §6.4. pr-draft.md

**파일:** `skills/templates/pr-draft.md`

§3.7의 pr-draft 템플릿을 파일로.

---

## §7. Settings

### §7.1. .claude/settings.json

**파일:** `.claude/settings.json`

```json
{
  "hooks": {
    "PreToolUse": [
      {
        "matcher": "Bash",
        "hooks": [
          { "type": "command", "command": "bash scripts/security/pre-bash.sh" }
        ]
      },
      {
        "matcher": "Edit|Write",
        "hooks": [
          { "type": "command", "command": "bash scripts/security/pre-edit-config.sh" }
        ]
      }
    ],
    "SubagentStop": [
      {
        "hooks": [
          { "type": "command", "command": "bash scripts/on-subagent-stop.sh" }
        ]
      }
    ],
    "SessionEnd": [
      {
        "hooks": [
          { "type": "command", "command": "bash scripts/session/end.sh" }
        ]
      }
    ],
    "SessionStart": [
      {
        "hooks": [
          { "type": "command", "command": "bash scripts/session/start.sh" }
        ]
      }
    ]
  }
}
```

### §7.2. .gitignore

```
# === AI 개발팀 하네스 v4.3 ===
.team-state/current-feature
.team-state/session-snapshot.md
.team-state/allow-config-edit
.team-state/inbox/
.team-state/archive/
.claude/settings.local.json
```

### §7.3. Optional: .git/info/exclude

사용자 확인 필수. 팀 레포에 AI 파일을 남기지 않으려면:

```
# 개인 AI 하네스 (local only)
.claude/
.team-state/
scripts/
docs/features/
docs/adr/
codebase-map/
skills/
CLAUDE.md
```

### §7.4. CLAUDE.md (v4.3 간소화된 오케스트레이션)

**파일:** `CLAUDE.md` (프로젝트 루트)

```markdown
# AI Development Team Harness (v4.3)

이 프로젝트는 AI 개발팀 하네스 v4.3 (Feature 모드)로 관리됩니다.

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

### Reviewer/QA FAIL 처리 (v4.3 단순화)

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
```

---

## §8. 외부 도구 통합

### §8.1. spec-kit
- **언제**: 프로젝트 최초 구축 (하네스 범위 밖).
- **산출물 연동**: `memory/constitution.md`, `specs/*.md` 를 Architect가 참조.

### §8.2. ClaudeOS-Core (레거시 kickstart)
- **언제**: 회사 레거시 프로젝트 첫 주.
- **실행**: `npx claudeos-core init --lang ko`
- **주의**: 그대로 쓰지 말 것. 3-5일 검증:
    - preferred.md → 유지할 것만
    - deprecated.md → "쓰지만 신규는 금지"
    - inconsistent.md → 판단 유보
- **신규 프로젝트에 사용 금지.**

### §8.3. Plan Mode (수동)
- 사용자 수동 Shift+Tab 진입 Plan Mode는 서브에이전트와 독립.
- 하네스의 Plan Gate(§2.7)가 파일 기반으로 대체.

---

## §9. 생성 순서 권장

1. **디렉토리 구조** — §1 트리 전체 mkdir
2. **scripts/ 먼저**
    - security/pre-bash.sh, security/pre-edit-config.sh
    - session/end.sh, session/start.sh
    - gates/*.sh (7개)
    - on-subagent-stop.sh
    - router.sh, status.sh, start-task.sh
    - **loopback-record.sh (v4.3 신규)**
    - 모두 `chmod +x`
3. **settings.json**
4. **.gitignore 편집** — `.gitignore` vs `.git/info/exclude` 사용자 확인
5. **templates/** — skills/templates/ 4개
6. **CLAUDE.md** — 오케스트레이션 지침 포함
7. **에이전트** — 권장 순서:
    1. `backend.md` + `reviewer.md` (maker-checker 핵심)
    2. 1-2주 운영 후: `pm.md`, `architect.md`
    3. 더 나중: `frontend.md`, `qa.md`, `docs.md`
8. **commands/** — start-task, status, new-task 먼저

---

## §10. 생성 후 검증 체크리스트

### 파일 존재 및 권한
- [ ] 모든 `scripts/**/*.sh` 실행 권한
- [ ] `.claude/settings.json` 유효 JSON
- [ ] 모든 agent frontmatter 유효 YAML

### 경로 일치
- [ ] settings.json hook command 경로 일치
- [ ] on-subagent-stop.sh가 gates/*.sh 정확히 호출
- [ ] agent tools 유효

### 내용 검증
- [ ] 공통 원칙 반영
- [ ] Reviewer/QA Verdict 템플릿 `Verdict: PASS` 형식 (최상단 첫 줄)
- [ ] Reviewer/QA tools에 Write, Bash 포함 (v4.3)
- [ ] Reviewer tools에 Edit 없음 (코드 수정 금지)
- [ ] Gate hook의 `head -n 1` 체크가 템플릿과 매칭
- [ ] PROGRESS.md 5개 상태값
- [ ] CLAUDE.md 오케스트레이션 지침 포함

### macOS 호환
- [ ] `date -u +"%Y-%m-%dT%H:%M:%SZ"` 사용
- [ ] `sed -i ''` (BSD)
- [ ] GNU 전용 옵션 없음

### 통합 검증
- [ ] `bash scripts/status.sh` 오류 없음
- [ ] `bash scripts/start-task.sh` 사용법 출력
- [ ] `bash scripts/on-subagent-stop.sh` 샘플 JSON 테스트:
  ```
  echo '{"agent_name":"backend"}' | bash scripts/on-subagent-stop.sh
  ```
- [ ] **`bash scripts/loopback-record.sh` 샘플 테스트 (v4.3):**
  ```
  # §4.9의 테스트 스크립트 실행
  # PROGRESS.md에 Loop 1 추가되고 태스크 상태 "대기"로 바뀌는지 확인
  ```
- [ ] `.gitignore` append 방식

### 최종 보고 형식

```
✅ AI 개발팀 하네스 v4.3 {부분} 생성 완료

생성 파일:
- {경로} ({역할})

실행 권한 설정: N개

검증:
- [✓] JSON/YAML
- [✓] 경로 일치
- [✓] Verdict 문법
- [✓] 5개 상태값
- [✓] macOS 호환
- [✓] on-subagent-stop.sh 디스패치
- [✓] loopback-record.sh 동작 (샘플 테스트)
- [!] 수동 확인 필요: {항목}

다음:
- {남은 작업}
- 사용자 수동: {.gitignore, codebase-map 초기화 등}
```

---

## §11. 트러블슈팅

### "PM Agent 만들어줘"만 온 경우
- §2 + §3.1 읽기, `.claude/agents/pm.md` 생성.

### "frontend는 React만"
- frontend.md "스택별 특화"에서 해당 스택만.
- `<!-- stack-lock: react-only -->` 주석.

### Project 모드 요청
- Feature 모드 전용 설명, spec-kit/universe 추천.

### Hook 동작 안 함
- 실행 권한 `chmod +x`
- JSON 문법 `jq . .claude/settings.json`
- 샘플 JSON 테스트 (§10)
- macOS 호환성

### SubagentStop matcher 오류
- v4.3은 단일 hook + `on-subagent-stop.sh` 내부 분기.
- stdin `agent_name` 파싱.

### Verdict 문법 오류
- 최상단 첫 줄 정확히 `Verdict: PASS` | `Verdict: FAIL` | `Verdict: PASS WITH REMARKS`.

### Plan Gate 무한 대기
- `plan-ready` 상태 태스크 확인.
- 사용자 승인 후 재호출.

### Reviewer FAIL인데 루프백 안 돔 (v4.3)
- Reviewer가 `loopback-record.sh` 호출 안 했을 가능성.
- 메인이 수동 호출: `bash scripts/loopback-record.sh reviewer backend F{NNN}-{XX}`
- 호출 후 Backend/Frontend 재호출.

### loopback-record.sh 실행 오류
- `sed -i ''` BSD 문법 (macOS). Linux에서 안 돌면 `sed -i` 로 수정.
- PROGRESS.md에 해당 태스크 row 없으면 상태 업데이트 안 됨 (오류는 안 남).
- `awk` 로 Loopback Request 섹션 추출 시 `## ` 다음 섹션 없으면 끝까지 읽음. 정상.

### /start-task NNN 잘못 할당
- `ls -1 docs/features/` 개수 기반이라 중간 삭제 시 충돌 가능.
- `/start-task <NNN-명시>` 사용.

---


---

## 변경 이력

[CHANGELOG.md](./CHANGELOG.md) 참조
