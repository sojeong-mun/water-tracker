#!/usr/bin/env bash
# duckdns-update.sh 시험: python http.server를 가짜 DuckDNS로 띄워 OK/KO 응답 분기를 확인한다.
set -euo pipefail
SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="$(cd "$SCRIPTS_DIR/.." && pwd)/.rehearsal/duckdns"
PYTHON="${PYTHON:-python}"
PORT=18765

mkdir -p "$WORK_DIR/www"
printf 'DOMAIN=wt-test.duckdns.org\nDUCKDNS_TOKEN=secret-token-value\n' > "$WORK_DIR/test.env"
printf 'DOMAIN=wt-test.duckdns.org\n' > "$WORK_DIR/no-token.env"
"$PYTHON" -m http.server "$PORT" --bind 127.0.0.1 --directory "$WORK_DIR/www" > /dev/null 2>&1 &
server_pid=$!
trap 'kill "$server_pid" 2> /dev/null || true; rm -rf "$WORK_DIR"' EXIT
sleep 2

export COMPOSE_ENV_FILE="$WORK_DIR/test.env"
export DUCKDNS_API="http://127.0.0.1:$PORT/update"
fail() { echo "FAIL: $*" >&2; exit 1; }

printf 'OK' > "$WORK_DIR/www/update"
out=$(bash "$SCRIPTS_DIR/duckdns-update.sh") || fail "OK 응답인데 실패 처리됨"
[[ "$out" != *secret-token-value* ]] || fail "토큰이 로그에 노출됨"

printf 'KO' > "$WORK_DIR/www/update"
if bash "$SCRIPTS_DIR/duckdns-update.sh" > /dev/null; then fail "KO 응답인데 성공 처리됨"; fi

if out=$(COMPOSE_ENV_FILE="$WORK_DIR/no-token.env" bash "$SCRIPTS_DIR/duckdns-update.sh" 2>&1); then
  fail "토큰 없는데 성공 처리됨"
fi
[[ "$out" == *"DuckDNS 설정 오류"* ]] || fail "토큰 누락 시 설정 오류 메시지가 없음: $out"

echo "ALL PASS"
