#!/usr/bin/env bash
# DuckDNS 공인 IP 갱신 (고정 IP를 못 받았을 때 cron으로 5분마다). ip= 를 비우면 요청을 보낸 IP로 갱신된다.
set -euo pipefail
SCRIPTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$SCRIPTS_DIR/lib.sh"

domain="$(env_value DOMAIN)"
token="$(env_value DUCKDNS_TOKEN)"
subdomain="${domain%.duckdns.org}"
api="${DUCKDNS_API:-https://www.duckdns.org/update}"

if [[ -z "$subdomain" || -z "$token" || "$subdomain" == "$domain" ]]; then
  log "DuckDNS 설정 오류: DOMAIN은 <이름>.duckdns.org 형식, DUCKDNS_TOKEN 필요"
  exit 1
fi

if ! result="$(curl -fsS --max-time 20 "$api?domains=$subdomain&token=$token&ip=")"; then
  log "DuckDNS 요청 실패 ($subdomain)"
  exit 1
fi
if [[ "$result" == "OK" ]]; then
  log "DuckDNS 갱신 OK ($subdomain)"
else
  log "DuckDNS 응답 이상: $result ($subdomain)"
  exit 1
fi
