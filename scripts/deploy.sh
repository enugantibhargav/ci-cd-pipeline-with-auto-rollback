#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

if [ -z "${IMAGE:-}" ]; then
  echo "IMAGE is required, for example ghcr.io/owner/repo:sha" >&2
  exit 2
fi

VERSION="${VERSION:-${IMAGE##*:}}"

rollback_to_previous() {
  local previous_color="${1:-}"
  local candidate_color="${2:-}"

  if [ -n "$previous_color" ]; then
    log "Rolling traffic back to $previous_color"
    render_nginx_config "$previous_color"
    ensure_proxy
    printf '%s\n' "$previous_color" >"$ACTIVE_FILE"
  fi

  if [ -n "$candidate_color" ]; then
    docker rm -f "$(container_name "$candidate_color")" >/dev/null 2>&1 || true
  fi
}

ensure_directories
ensure_network
docker_login_if_configured

active_color="$(current_active_color || true)"
if [ "$active_color" != "blue" ] && [ "$active_color" != "green" ]; then
  active_color=""
fi

candidate_color="$(other_color "$active_color")"
candidate_container="$(container_name "$candidate_color")"

log "Deploying image $IMAGE as $candidate_color"
docker pull "$IMAGE"

if docker ps -a --format '{{.Names}}' | grep -qx "$candidate_container"; then
  log "Removing old inactive container $candidate_container"
  docker rm -f "$candidate_container" >/dev/null
fi

docker run -d \
  --name "$candidate_container" \
  --network "$NETWORK" \
  --restart unless-stopped \
  -e APP_PORT="$APP_PORT" \
  -e APP_VERSION="$VERSION" \
  -e DEPLOY_COLOR="$candidate_color" \
  -e FORCE_HEALTH_FAIL="${FORCE_HEALTH_FAIL:-0}" \
  "$IMAGE" >/dev/null

if ! wait_for_container_health "$candidate_container"; then
  log "Candidate $candidate_container failed Docker health checks"
  rollback_to_previous "$active_color" "$candidate_color"
  exit 1
fi

log "Switching traffic to $candidate_color"
render_nginx_config "$candidate_color"
if ! ensure_proxy; then
  log "Proxy switch failed"
  rollback_to_previous "$active_color" "$candidate_color"
  exit 1
fi

if ! check_public_health "http://127.0.0.1:${PUBLIC_PORT}/health"; then
  log "Public health check failed after switching traffic"
  rollback_to_previous "$active_color" "$candidate_color"
  exit 1
fi

printf '%s\n' "$candidate_color" >"$ACTIVE_FILE"
log "Deployment succeeded. Active color is now $candidate_color"
