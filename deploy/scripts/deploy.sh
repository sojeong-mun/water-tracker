#!/usr/bin/env bash
# 배포: (DB가 떠 있으면) 배포 직전 백업 → git pull → 서버 빌드 → 기동 → 헬스 확인
set -euo pipefail
SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$SCRIPTS_DIR/lib.sh"

# Flyway 마이그레이션은 되돌릴 수 없어서, 코드 되돌리기에 대비해 배포 직전 상태를 남긴다
if postgres_running && [[ -f "$SCRIPTS_DIR/backup.sh" ]]; then
  log "배포 직전 백업"
  bash "$SCRIPTS_DIR/backup.sh" predeploy
else
  log "postgres가 실행 중이 아니어서 배포 직전 백업 생략 (최초 배포)"
fi

if [[ "${SKIP_PULL:-0}" != "1" ]]; then
  log "git pull"
  git -C "$REPO_DIR" pull --ff-only
fi

log "서버 이미지 빌드"
"${COMPOSE[@]}" build server

log "컨테이너 기동"
"${COMPOSE[@]}" up -d

log "서버 헬스 대기"
if ! wait_healthy; then
  log "서버가 healthy 상태가 되지 않음. 최근 로그:"
  "${COMPOSE[@]}" logs --tail 100 server
  exit 1
fi
log "배포 완료"
