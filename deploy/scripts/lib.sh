# 배포 스크립트 공용 정의. 실행하지 않고 각 스크립트가 source 한다.
DEPLOY_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_DIR="$(cd "$DEPLOY_DIR/.." && pwd)"

COMPOSE=(docker compose -f "$DEPLOY_DIR/docker-compose.yml")
if [[ -n "${COMPOSE_ENV_FILE:-}" ]]; then COMPOSE+=(--env-file "$COMPOSE_ENV_FILE"); fi
if [[ -n "${COMPOSE_PROJECT:-}" ]]; then COMPOSE+=(-p "$COMPOSE_PROJECT"); fi

log() { printf '%s %s\n' "$(date '+%F %T')" "$*"; }

env_value() {
  local file="${COMPOSE_ENV_FILE:-$DEPLOY_DIR/.env}"
  { grep -E "^$1=" "$file" || true; } | tail -n 1 | cut -d= -f2-
}

postgres_running() {
  [[ -n "$("${COMPOSE[@]}" ps --status running -q postgres 2> /dev/null)" ]]
}

wait_healthy() {
  local timeout="${1:-240}" waited=0 id status
  id="$("${COMPOSE[@]}" ps -q server)"
  [[ -n "$id" ]] || return 1
  while (( waited < timeout )); do
    status="$(docker inspect -f '{{.State.Health.Status}}' "$id" 2> /dev/null || echo none)"
    [[ "$status" == "healthy" ]] && return 0
    [[ "$status" == "unhealthy" ]] && return 1
    sleep 5
    waited=$(( waited + 5 ))
  done
  return 1
}
