# AI 개발팀 하네스

Claude Code용 다중 에이전트 개발 워크플로우 프레임워크.

## 구성

- 7 agents: pm, architect, backend, frontend, reviewer, qa, docs
- 6 commands: start-task, status, new-task, blockers, metrics, archive-task
- 16 scripts: gates, security, session, router, status, start-task, loopback-record
- 4 templates: feature-spec, meeting-summary, adr, pr-draft
- Karpathy 4원칙 통합 (CLAUDE.md)

## 빠른 시작

대상 프로젝트 디렉토리에서:

```bash
git init  # 미리
curl -sSL https://raw.githubusercontent.com/Cupcakes33/ai-dev-team-harness/main/install.sh | bash
```

설치 후:
1. Claude Code 재시작 (custom agents 등록)
2. codebase-map/hot-zones.md 작성
3. /start-task 로 첫 feature 시작

## 핵심 특징: git log 격리

대상 프로젝트의 git log에 하네스 파일이 절대 찍히지 않음.
- 방법: .git/info/exclude (로컬 전용)
- 단독 프로젝트: 자산 분리
- 팀 레포: 동료 PR diff 노이즈 제거

## 옵션

- `--target <DIR>`: 설치 대상 (기본: 현재 디렉토리)
- `--version <BRANCH/TAG>`: 하네스 버전 (기본: main)
- `--source <PATH>`: 로컬 하네스 경로 (디버깅용)
- `--force`: 충돌 무시 덮어쓰기
- `--dry-run`: 계획만 출력
- `--skip-exclude`: .git/info/exclude 자동 추가 스킵

## 가이드

- 빌드 가이드: [docs/meta/build-guide.md](docs/meta/build-guide.md)
- 변경 이력: [docs/meta/CHANGELOG.md](docs/meta/CHANGELOG.md)

## 업데이트

새 버전 받으려면:

```bash
cd <대상-프로젝트>
curl -sSL https://raw.githubusercontent.com/Cupcakes33/ai-dev-team-harness/main/install.sh | bash -s -- --force
```

특정 버전 고정:

```bash
curl -sSL .../install.sh | bash -s -- --version v4.4
```
