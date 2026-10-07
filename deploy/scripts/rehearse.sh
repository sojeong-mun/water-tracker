#!/usr/bin/env bash
# PC 리허설: 운영 compose를 localhost(Caddy 내부 인증서)로 띄워 검증하고, 끝나면 볼륨까지 지운다.
set -euo pipefail

SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REHEARSAL_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)/.rehearsal"
mkdir -p "$REHEARSAL_DIR/backups"

export COMPOSE_PROJECT=wt-rehearsal
export COMPOSE_ENV_FILE="$REHEARSAL_DIR/rehearsal.env"
export BACKUP_DIR="$REHEARSAL_DIR/backups"
export SKIP_PULL=1
export SKIP_UPLOAD=1

cat > "$COMPOSE_ENV_FILE" <<ENVEOF
DOMAIN=localhost
HTTP_PORT=18080
HTTPS_PORT=18443
DUCKDNS_TOKEN=unused
POSTGRES_DB=watertracker
POSTGRES_USER=watertracker
POSTGRES_PASSWORD=$(openssl rand -hex 24)
JWT_SECRET=$(openssl rand -base64 48 | tr -d '\n')
MAIL_FROM=rehearsal@example.com
SMTP_HOST=localhost
SMTP_PORT=25
SMTP_USERNAME=unused
SMTP_PASSWORD=unused
GOOGLE_CLIENT_IDS=
KAKAO_APP_ID=0
ENVEOF

# shellcheck source=lib.sh
source "$SCRIPTS_DIR/lib.sh"

cleanup() {
  "${COMPOSE[@]}" down -v --remove-orphans > /dev/null 2>&1 || true
  rm -rf "$REHEARSAL_DIR"
}
trap cleanup EXIT

fail() { echo "FAIL: $*" >&2; exit 1; }
http_code() { curl -sk -o /dev/null -w '%{http_code}' "$@"; }
BASE="https://localhost:18443"

log "리허설: 배포"
bash "$SCRIPTS_DIR/deploy.sh" || fail "deploy.sh 실패"

log "리허설: 프록시 경로 확인"
code=$(http_code -X POST "$BASE/api/v1/auth/login" -H 'Content-Type: application/json' \
  -d '{"email":"nobody@example.com","password":"wrong-password"}')
[[ "$code" == "401" ]] || fail "/api/* 프록시 기대 401, 실제 $code"
code=$(http_code "$BASE/actuator/health")
[[ "$code" == "404" ]] || fail "/actuator/health 외부 기대 404, 실제 $code"
code=$(http_code "$BASE/")
[[ "$code" == "404" ]] || fail "/ 기대 404, 실제 $code"
log "PASS: 프록시"

psql_value() {
  "${COMPOSE[@]}" exec -T postgres sh -c 'psql -U "$POSTGRES_USER" -d "$POSTGRES_DB" -tA -c "$1"' sh "$1" | tr -d '\r'
}

psql_value "insert into users (email) values ('kept@example.com')" > /dev/null

log "리허설: 백업"
out=$(bash "$SCRIPTS_DIR/backup.sh") || fail "backup.sh 실패"
dump=$(printf '%s\n' "$out" | sed -n 's/^BACKUP_FILE=//p' | tail -n 1)
[[ -s "$dump" ]] || fail "백업 파일이 없거나 비어 있음: $dump"

log "리허설: 백업 후 데이터 변경"
psql_value "insert into users (email) values ('rehearsal@example.com')" > /dev/null
[[ "$(psql_value 'select count(*) from users')" == "2" ]] || fail "테스트 사용자 삽입 실패"
psql_value "create table extra_t (id int)" > /dev/null

log "리허설: 복원"
bash "$SCRIPTS_DIR/restore.sh" "$dump" || fail "restore.sh 실패"
[[ "$(psql_value "select count(*) from users where email = 'rehearsal@example.com'")" == "0" ]] || fail "복원 후에도 백업 이후 데이터가 남아 있음"
[[ "$(psql_value "select count(*) from users where email = 'kept@example.com'")" == "1" ]] || fail "복원 후 백업 시점 데이터가 돌아오지 않음"
[[ "$(psql_value "select count(*) from information_schema.tables where table_schema='public' and table_name='extra_t'")" == "0" ]] || fail "복원 후 백업 이후 생성된 테이블이 남아 있음"
ls "$BACKUP_DIR"/*-prerestore.dump > /dev/null 2>&1 || fail "복원 전 백업이 없음"
code=$(http_code -X POST "$BASE/api/v1/auth/login" -H 'Content-Type: application/json' \
  -d '{"email":"nobody@example.com","password":"wrong-password"}')
[[ "$code" == "401" ]] || fail "복원 후 API 기대 401, 실제 $code"
log "PASS: 백업·복원"

log "리허설: 손상된 백업 복원 거부"
psql_value "insert into users (email) values ('survivor@example.com')" > /dev/null
head -c 2048 "$dump" > "$BACKUP_DIR/truncated.dump"
printf 'not a pg dump' > "$BACKUP_DIR/garbage.dump"
for f in "$BACKUP_DIR/truncated.dump" "$BACKUP_DIR/garbage.dump"; do
  if bash "$SCRIPTS_DIR/restore.sh" "$f"; then fail "손상된 백업($(basename "$f")) 복원이 성공 처리됨"; fi
  [[ "$(psql_value "select count(*) from users where email = 'survivor@example.com'")" == "1" ]] || fail "손상된 백업 복원 후 기존 데이터가 사라짐"
  [[ "$(psql_value "select count(*) from users where email = 'kept@example.com'")" == "1" ]] || fail "손상된 백업 복원 후 기존 데이터가 사라짐"
  wait_healthy || fail "손상된 백업 복원 실패 후 서버가 healthy 상태가 되지 않음"
  code=$(http_code -X POST "$BASE/api/v1/auth/login" -H 'Content-Type: application/json' \
    -d '{"email":"nobody@example.com","password":"wrong-password"}')
  [[ "$code" == "401" ]] || fail "손상된 백업 복원 실패 후 API 기대 401, 실제 $code"
done
log "PASS: 손상된 백업 복원 거부"

log "리허설: 재배포 시 배포 직전 백업"
bash "$SCRIPTS_DIR/deploy.sh" || fail "재배포 실패"
ls "$BACKUP_DIR"/*-predeploy.dump > /dev/null 2>&1 || fail "배포 직전 백업이 없음"
log "PASS: 배포 직전 백업"

echo "ALL PASS"
