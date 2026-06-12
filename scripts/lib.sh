#!/usr/bin/env bash
set -euo pipefail

APP_NAME="${APP_NAME:-cicd-demo}"
APP_PORT="${APP_PORT:-8080}"
PUBLIC_PORT="${PUBLIC_PORT:-80}"
BASE_DIR="${BASE_DIR:-/opt/${APP_NAME}}"
NETWORK="${NETWORK:-${APP_NAME}-net}"
PROXY_CONTAINER="${PROXY_CONTAINER:-${APP_NAME}-proxy}"
ACTIVE_FILE="${ACTIVE_FILE:-${BASE_DIR}/active_color}"
NGINX_DIR="${NGINX_DIR:-${BASE_DIR}/nginx}"
NGINX_CONF="${NGINX_CONF:-${NGINX_DIR}/default.conf}"
HEALTH_RETRIES="${HEALTH_RETRIES:-18}"
HEALTH_DELAY_SECONDS="${HEALTH_DELAY_SECONDS:-5}"

log() {
  printf '[%s] %s\n' "$(date -u '+%Y-%m-%dT%H:%M:%SZ')" "$*"
}

container_name() {
  printf '%s-%s' "$APP_NAME" "$1"
}

other_color() {
  if [ "${1:-}" = "blue" ]; then
    printf 'green'
  else
    printf 'blue'
  fi
}

current_active_color() {
  if [ -f "$ACTIVE_FILE" ]; then
    cat "$ACTIVE_FILE"
  fi
}

ensure_directories() {
  mkdir -p "$BASE_DIR/scripts" "$NGINX_DIR"
}

ensure_network() {
  if ! docker network inspect "$NETWORK" >/dev/null 2>&1; then
    log "Creating Docker network $NETWORK"
    docker network create "$NETWORK" >/dev/null
  fi
}

render_nginx_config() {
  local color="$1"
  local upstream
  upstream="$(container_name "$color")"

  cat >"$NGINX_CONF" <<EOF
server {
    listen 80;
    server_name _;

    location / {
        proxy_pass http://${upstream}:${APP_PORT};
        proxy_http_version 1.1;
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
    }
}
EOF
}

ensure_proxy() {
  if docker ps --format '{{.Names}}' | grep -qx "$PROXY_CONTAINER"; then
    log "Reloading Nginx proxy"
    if ! docker exec "$PROXY_CONTAINER" nginx -s reload >/dev/null; then
      log "Nginx proxy reload failed"
      return 1
    fi
    return
  fi

  if docker ps -a --format '{{.Names}}' | grep -qx "$PROXY_CONTAINER"; then
    docker rm -f "$PROXY_CONTAINER" >/dev/null
  fi

  log "Starting Nginx proxy on host port $PUBLIC_PORT"
  if ! docker run -d \
    --name "$PROXY_CONTAINER" \
    --network "$NETWORK" \
    --restart unless-stopped \
    -p "${PUBLIC_PORT}:80" \
    -v "${NGINX_CONF}:/etc/nginx/conf.d/default.conf:ro" \
    nginx:1.27-alpine >/dev/null; then
    log "Nginx proxy start failed"
    return 1
  fi
}

wait_for_container_health() {
  local container="$1"
  local status

  for attempt in $(seq 1 "$HEALTH_RETRIES"); do
    status="$(docker inspect --format '{{if .State.Health}}{{.State.Health.Status}}{{else}}missing{{end}}' "$container" 2>/dev/null || true)"
    log "Health check ${attempt}/${HEALTH_RETRIES} for $container: ${status:-missing}"

    if [ "$status" = "healthy" ]; then
      return 0
    fi

    if [ "$status" = "unhealthy" ]; then
      return 1
    fi

    sleep "$HEALTH_DELAY_SECONDS"
  done

  return 1
}

check_public_health() {
  local url="${1:-http://127.0.0.1:${PUBLIC_PORT}/health}"

  for attempt in $(seq 1 "$HEALTH_RETRIES"); do
    if curl -fsS "$url" >/dev/null; then
      log "Public health check passed: $url"
      return 0
    fi

    log "Public health check ${attempt}/${HEALTH_RETRIES} failed: $url"
    sleep "$HEALTH_DELAY_SECONDS"
  done

  return 1
}

docker_login_if_configured() {
  if [ -n "${REGISTRY_USERNAME:-}" ] && [ -n "${REGISTRY_TOKEN:-}" ]; then
    local registry="${REGISTRY:-ghcr.io}"
    log "Logging in to $registry as $REGISTRY_USERNAME"
    printf '%s' "$REGISTRY_TOKEN" | docker login "$registry" -u "$REGISTRY_USERNAME" --password-stdin >/dev/null
  fi
}
