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

echo "ALL PASS"
