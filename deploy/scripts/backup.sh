#!/usr/bin/env bash
# DB 백업: pg_dump(-Fc) → 로컬 보관(7일) → rclone crypt 원격 업로드(30일)
set -euo pipefail
SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$SCRIPTS_DIR/lib.sh"

suffix="${1:-}"
BACKUP_DIR="${BACKUP_DIR:-$HOME/backups}"
RCLONE_REMOTE="${RCLONE_REMOTE:-gdrive-crypt:water-tracker-backups}"
LOCAL_KEEP_DAYS=7
REMOTE_KEEP_AGE=30d

mkdir -p "$BACKUP_DIR"
file="$BACKUP_DIR/watertracker-$(date +%Y%m%d-%H%M%S)${suffix:+-$suffix}.dump"
tmp="$file.partial"

log "백업 시작: $(basename "$file")"
if ! "${COMPOSE[@]}" exec -T postgres sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc' > "$tmp"; then
  rm -f "$tmp"
  log "백업 실패: pg_dump 오류"
  exit 1
fi
if [[ ! -s "$tmp" ]]; then
  rm -f "$tmp"
  log "백업 실패: 빈 파일"
  exit 1
fi
mv "$tmp" "$file"
log "백업 완료: $(basename "$file") ($(wc -c < "$file" | tr -d ' ') bytes)"

find "$BACKUP_DIR" -maxdepth 1 -name 'watertracker-*.dump' -mtime +"$LOCAL_KEEP_DAYS" -delete

# 업로드가 실패해도 로컬 백업은 이미 남아 있다. cron 로그에 실패를 남기고 종료 코드로 알린다
if [[ "${SKIP_UPLOAD:-0}" != "1" ]]; then
  if rclone copy "$file" "$RCLONE_REMOTE"; then
    rclone delete --min-age "$REMOTE_KEEP_AGE" --include 'watertracker-*.dump' "$RCLONE_REMOTE" \
      || log "원격 오래된 백업 정리 실패: $RCLONE_REMOTE"
    log "원격 업로드 완료: $RCLONE_REMOTE"
  else
    log "원격 업로드 실패: $RCLONE_REMOTE"
    echo "BACKUP_FILE=$file"
    exit 1
  fi
fi

echo "BACKUP_FILE=$file"
