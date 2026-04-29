# Changelog

[Keep a Changelog](https://keepachangelog.com/) 형식 따름.

## [Unreleased]

다음 패치 후보 시드:
- 시드 #001: PM 서브에이전트 plan mode 첫 응답 — system prompt에 명시적 Write 액션 강조
- 시드 #002: §3.4 Frontend Agent placeholder 형태 — 풀 텍스트로 전환
- 시드 #003: Plan Mode (Shift+Tab UI) vs Plan Gate (파일 기반) 구분 명확화
- 시드 #004: .claude/agents/*.md Task tool 등록 시 Claude Code 재시작 필요 — 트러블슈팅에 명시

## [v4.4] - 2026-04-25

### Fixed
- grep -c BSD/GNU 0건 매칭 시 stdout `0` + exit 1 반환 처리 (4파일 5라인)
  - scripts/loopback-record.sh L49
  - scripts/gates/backend-done.sh L12
  - scripts/gates/frontend-done.sh L13
  - scripts/status.sh L30, L35
  - 패치: `|| echo 0` → `|| true` + `${VAR:-0}`

### Added
- §4.9 자가 테스트에 헤더 정확성 검증 (조건 C, C-neg)

## [v4.3] - 2026-04-24

### Added
- scripts/loopback-record.sh: PROGRESS.md Loop 기록 + 상태 전환 + 3회 에스컬레이션 원자 처리
- Reviewer/QA tools에 Bash 추가 (FAIL 시 직접 호출 가능)

### Changed
- CLAUDE.md 오케스트레이션 간소화 (메인 PROGRESS.md 직접 편집 제거)
- gate hook 단순화

### v4.2 → v4.3 철학
- 권한은 넓게, 규율은 엄격하게 (ECC 스타일)
- 상태 관리는 유틸 스크립트가 담당

## [v4.2] - 2026-04-24

### Fixed
- SubagentStop matcher가 tool name이지 agent name이 아님 — 단일 hook + scripts/on-subagent-stop.sh 디스패처로 분기

### Changed
- Reviewer/QA Write 권한을 reports/ 에만 제한
- PROGRESS.md 갱신은 메인 세션이 담당
- frontend-done.sh 전문 명시

### Added
- scripts/start-task.sh (slash command 로직 분리)
- §2.3 feature-slug / task-slug 구분 명시
- §2.4 PROGRESS.md 5개 상태값 (대기 | plan-ready | 진행중 | 완료 | 차단됨)

## [v4.1] - 2026-04-23

### Fixed
- Critical 6개 수정
- /start-task <NNN> 인자 확장 (3가지 모드)

## [v4.0] - 2026-04-22

### Added
- 5층 레이어 아키텍처
- Feature 모드 전용 (Project는 spec-kit/universe 위임)
- PROGRESS.md SSOT
- 79% Rule (태스크 30분~1시간)
- file-based state
