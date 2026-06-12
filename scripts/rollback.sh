#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
source "$SCRIPT_DIR/lib.sh"

ensure_directories
ensure_network

active_color="$(current_active_color || true)"
if [ "$active_color" != "blue" ] && [ "$active_color" != "green" ]; then
  echo "No active color recorded in $ACTIVE_FILE" >&2
  exit 1
fi

target_color="$(other_color "$active_color")"
target_container="$(container_name "$target_color")"

if ! docker ps --format '{{.Names}}' | grep -qx "$target_container"; then
  echo "Rollback target $target_container is not running" >&2
  exit 1
fi

if ! wait_for_container_health "$target_container"; then
  echo "Rollback target $target_container is not healthy" >&2
  exit 1
fi

log "Rolling back from $active_color to $target_color"
render_nginx_config "$target_color"
if ! ensure_proxy; then
  echo "Failed to switch proxy to rollback target" >&2
  exit 1
fi

if ! check_public_health "http://127.0.0.1:${PUBLIC_PORT}/health"; then
  log "Rollback public health check failed; restoring $active_color"
  render_nginx_config "$active_color"
  ensure_proxy || true
  exit 1
fi

printf '%s\n' "$target_color" >"$ACTIVE_FILE"
log "Rollback succeeded. Active color is now $target_color"
