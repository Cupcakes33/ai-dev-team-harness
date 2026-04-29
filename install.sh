#!/usr/bin/env bash
# AI 개발팀 하네스 인스톨러
# 사용법: install.sh [옵션]
# macOS bash 3.2 호환

set -euo pipefail

REPO_URL="https://github.com/Cupcakes33/ai-dev-team-harness"
RAW_BASE="https://raw.githubusercontent.com/Cupcakes33/ai-dev-team-harness"
EXCLUDE_MARKER="# === AI 개발팀 하네스 (개인 작업 격리) ==="

TARGET="$(pwd)"
VERSION="main"
SOURCE=""
FORCE=0
DRY_RUN=0
SKIP_EXCLUDE=0

usage() {
  cat <<USAGE
사용법: install.sh [옵션]

옵션:
  --target <DIR>          설치 대상 디렉토리 (기본: 현재 디렉토리)
  --version <BRANCH/TAG>  GitHub ref (기본: main)
  --source <PATH>         로컬 하네스 경로 (디버깅용, --version 무시)
  --force                 충돌 감지 무시 덮어쓰기
  --dry-run               계획만 출력
  --skip-exclude          .git/info/exclude 자동 추가 스킵
  --help                  사용법 출력
USAGE
}

while [ $# -gt 0 ]; do
  case "$1" in
    --target) TARGET="$2"; shift 2 ;;
    --version) VERSION="$2"; shift 2 ;;
    --source) SOURCE="$2"; shift 2 ;;
    --force) FORCE=1; shift ;;
    --dry-run) DRY_RUN=1; shift ;;
    --skip-exclude) SKIP_EXCLUDE=1; shift ;;
    --help|-h) usage; exit 0 ;;
    *) echo "알 수 없는 옵션: $1" >&2; usage; exit 1 ;;
  esac
done

log() { echo "[install] $*"; }
err() { echo "[install] ERROR: $*" >&2; }

if [ ! -d "$TARGET" ]; then
  err "대상 디렉토리가 없습니다: $TARGET"
  exit 1
fi
TARGET="$(cd "$TARGET" && pwd)"

if [ ! -d "$TARGET/.git" ]; then
  err "git 저장소가 아닙니다: $TARGET"
  err "먼저 'git init' 을 실행하세요."
  exit 1
fi

TMPDIR=""
cleanup() {
  if [ -n "$TMPDIR" ] && [ -d "$TMPDIR" ]; then
    rm -rf "$TMPDIR"
  fi
}
trap cleanup EXIT

if [ -n "$SOURCE" ]; then
  if [ ! -d "$SOURCE" ]; then
    err "--source 경로가 디렉토리가 아닙니다: $SOURCE"
    exit 1
  fi
  SRC_ROOT="$(cd "$SOURCE" && pwd)"
  log "로컬 모드: $SRC_ROOT"
else
  TMPDIR="$(mktemp -d -t harness-install-XXXXXX)"
  TARBALL_URL="${REPO_URL}/archive/refs/heads/${VERSION}.tar.gz"
  if echo "$VERSION" | grep -qE '^v[0-9]'; then
    TARBALL_URL="${REPO_URL}/archive/refs/tags/${VERSION}.tar.gz"
  fi
  log "다운로드: $TARBALL_URL"
  if ! curl -sSL "$TARBALL_URL" | tar -xz -C "$TMPDIR"; then
    err "다운로드/압축 해제 실패"
    exit 1
  fi
  SRC_ROOT="$(find "$TMPDIR" -maxdepth 1 -mindepth 1 -type d | head -1)"
  if [ -z "$SRC_ROOT" ] || [ ! -d "$SRC_ROOT" ]; then
    err "압축 해제된 디렉토리를 찾을 수 없음"
    exit 1
  fi
fi

# 충돌 감지 대상 (핵심 자산)
ASSET_PATHS="
.claude/agents
.claude/commands
.claude/settings.json
scripts
skills/templates
CLAUDE.md
.gitignore
docs/meta/build-guide.md
docs/meta/CHANGELOG.md
"

CONFLICTS=""
for p in $ASSET_PATHS; do
  if [ -e "$TARGET/$p" ]; then
    CONFLICTS="$CONFLICTS  $p\n"
  fi
done

if [ -n "$CONFLICTS" ] && [ $FORCE -eq 0 ]; then
  err "다음 자산이 이미 존재합니다 (--force 로 덮어쓰기):"
  printf "%b" "$CONFLICTS" >&2
  exit 1
fi

run() {
  if [ $DRY_RUN -eq 1 ]; then
    echo "[DRY] $*"
  else
    eval "$@"
  fi
}

log "자산 복사 시작: $SRC_ROOT -> $TARGET"

run "mkdir -p '$TARGET/.claude'"
run "cp -R '$SRC_ROOT/.claude/agents' '$TARGET/.claude/'"
run "cp -R '$SRC_ROOT/.claude/commands' '$TARGET/.claude/'"
run "cp '$SRC_ROOT/.claude/settings.json' '$TARGET/.claude/settings.json'"

run "cp -R '$SRC_ROOT/scripts' '$TARGET/scripts'"

run "mkdir -p '$TARGET/skills'"
run "cp -R '$SRC_ROOT/skills/templates' '$TARGET/skills/'"

run "cp '$SRC_ROOT/CLAUDE.md' '$TARGET/CLAUDE.md'"
run "cp '$SRC_ROOT/.gitignore' '$TARGET/.gitignore'"

run "mkdir -p '$TARGET/docs/meta'"
run "cp '$SRC_ROOT/docs/meta/build-guide.md' '$TARGET/docs/meta/build-guide.md'"
run "cp '$SRC_ROOT/docs/meta/CHANGELOG.md' '$TARGET/docs/meta/CHANGELOG.md'"

# 빈 디렉토리 8개
EMPTY_DIRS="
.team-state/inbox
.team-state/metrics
codebase-map/conventions
codebase-map/patterns
docs/adr
docs/features
skills/stacks
skills/project-specific
"
for d in $EMPTY_DIRS; do
  run "mkdir -p '$TARGET/$d'"
done

run "find '$TARGET/scripts' -name '*.sh' -exec chmod +x {} \\;"

# .git/info/exclude 처리
if [ $SKIP_EXCLUDE -eq 0 ]; then
  EXCLUDE_FILE="$TARGET/.git/info/exclude"
  if [ ! -f "$EXCLUDE_FILE" ]; then
    run "mkdir -p '$TARGET/.git/info'"
    run "touch '$EXCLUDE_FILE'"
  fi
  if grep -qF "$EXCLUDE_MARKER" "$EXCLUDE_FILE" 2>/dev/null; then
    log "exclude 마커 이미 존재 — 스킵"
  else
    if [ $DRY_RUN -eq 1 ]; then
      echo "[DRY] append exclude block to $EXCLUDE_FILE"
    else
      cat >> "$EXCLUDE_FILE" <<EXCLUDE

$EXCLUDE_MARKER
.claude/
scripts/
skills/
docs/features/
docs/adr/
docs/meta/
codebase-map/
.team-state/
CLAUDE.md
EXCLUDE
    fi
  fi
fi

if [ $DRY_RUN -eq 1 ]; then
  log "DRY RUN 완료"
  exit 0
fi

# 검증 8개
log "검증 시작"
FAIL=0
check() {
  local desc="$1"; shift
  if eval "$@" >/dev/null 2>&1; then
    log "  [OK] $desc"
  else
    err "  [FAIL] $desc"
    FAIL=1
  fi
}

AGENTS_N=$(ls "$TARGET/.claude/agents/"*.md 2>/dev/null | wc -l | tr -d ' ')
COMMANDS_N=$(ls "$TARGET/.claude/commands/"*.md 2>/dev/null | wc -l | tr -d ' ')
SCRIPTS_N=$(find "$TARGET/scripts" -name '*.sh' 2>/dev/null | wc -l | tr -d ' ')
TEMPLATES_N=$(ls "$TARGET/skills/templates/"*.md 2>/dev/null | wc -l | tr -d ' ')

check "[1/8] Agents 7개 (현재 $AGENTS_N)" "[ '$AGENTS_N' -eq 7 ]"
check "[2/8] Commands 6개 (현재 $COMMANDS_N)" "[ '$COMMANDS_N' -eq 6 ]"
check "[3/8] Scripts 16개 (현재 $SCRIPTS_N)" "[ '$SCRIPTS_N' -eq 16 ]"
check "[4/8] Templates 4개 (현재 $TEMPLATES_N)" "[ '$TEMPLATES_N' -eq 4 ]"
check "[5/8] CLAUDE.md 존재" "[ -f '$TARGET/CLAUDE.md' ]"
check "[6/8] 가이드 2개 존재" "[ -f '$TARGET/docs/meta/build-guide.md' ] && [ -f '$TARGET/docs/meta/CHANGELOG.md' ]"
check "[7/8] scripts/loopback-record.sh 실행 권한" "[ -x '$TARGET/scripts/loopback-record.sh' ]"
if [ $SKIP_EXCLUDE -eq 0 ]; then
  check "[8/8] .git/info/exclude 마커 존재" "grep -qF '$EXCLUDE_MARKER' '$TARGET/.git/info/exclude'"
else
  log "  [SKIP] [8/8] --skip-exclude 모드"
fi

if [ $FAIL -eq 1 ]; then
  err "검증 실패"
  exit 1
fi

cat <<DONE

✅ AI 개발팀 하네스 설치 완료 (대상: $TARGET)

다음 단계:
  1. Claude Code 재시작 (custom agents 등록)
  2. codebase-map/hot-zones.md 작성
  3. /start-task 실행
DONE
