#!/usr/bin/env bash
# DB 복원: 현재 상태 백업 → 서버 중지 → pg_restore(단일 트랜잭션) → 서버 시작 → 헬스 확인
set -euo pipefail
SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$SCRIPTS_DIR/lib.sh"

dump="${1:-}"
if [[ -z "$dump" || ! -s "$dump" ]]; then
  echo "사용법: restore.sh <백업 파일(.dump)>" >&2
  exit 2
fi

log "복원 전 현재 상태 백업"
backup_out=$(SKIP_UPLOAD=1 bash "$SCRIPTS_DIR/backup.sh" prerestore)
printf '%s\n' "$backup_out"
prerestore_file=$(printf '%s\n' "$backup_out" | sed -n 's/^BACKUP_FILE=//p' | tail -n 1)

log "서버 중지"
"${COMPOSE[@]}" stop server

log "복원: $(basename "$dump")"
if ! "${COMPOSE[@]}" exec -T postgres sh -c \
  'pg_restore --no-owner -f /tmp/restore.sql && psql -v ON_ERROR_STOP=1 --single-transaction -q -U "$POSTGRES_USER" -d "$POSTGRES_DB" -c "DROP SCHEMA public CASCADE; CREATE SCHEMA public;" -f /tmp/restore.sql; rc=$?; rm -f /tmp/restore.sql; exit $rc' < "$dump"; then
  log "복원 실패: DB는 단일 트랜잭션으로 변경되지 않음"
  "${COMPOSE[@]}" start server
  log "복원 전 백업: $prerestore_file"
  exit 1
fi

# 코드 되돌리기에서는 이전 코드 이미지를 deploy.sh가 새로 띄워야 하므로, 새 코드로 재기동하지 않는다
if [[ "${NO_START:-0}" == "1" ]]; then
  log "복원 완료 (NO_START=1: 서버는 중지 상태로 둠)"
  exit 0
fi

log "서버 시작"
"${COMPOSE[@]}" start server
if ! wait_healthy; then
  log "복원 후 서버가 healthy 상태가 되지 않음. 최근 로그:"
  "${COMPOSE[@]}" logs --tail 100 server
  exit 1
fi
log "복원 완료"
