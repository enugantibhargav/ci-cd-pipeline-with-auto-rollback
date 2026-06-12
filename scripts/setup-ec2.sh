#!/usr/bin/env bash
set -euo pipefail

APP_NAME="${APP_NAME:-cicd-demo}"
BASE_DIR="${BASE_DIR:-/opt/${APP_NAME}}"

install_docker_ubuntu() {
  apt-get update
  apt-get install -y ca-certificates curl docker.io
  systemctl enable --now docker
}

install_docker_amazon_linux() {
  yum install -y curl docker
  systemctl enable --now docker
}

if ! command -v docker >/dev/null 2>&1; then
  if [ -f /etc/debian_version ]; then
    install_docker_ubuntu
  elif [ -f /etc/amazon-linux-release ]; then
    install_docker_amazon_linux
  else
    echo "Unsupported Linux distribution. Install Docker manually, then rerun this script." >&2
    exit 1
  fi
else
  systemctl enable --now docker || true
fi

mkdir -p "$BASE_DIR/scripts" "$BASE_DIR/nginx"
chmod 755 "$BASE_DIR"

if command -v usermod >/dev/null 2>&1 && [ -n "${SUDO_USER:-}" ]; then
  usermod -aG docker "$SUDO_USER" || true
  chown -R "$SUDO_USER:$SUDO_USER" "$BASE_DIR" || true
fi

cat <<EOF
EC2 setup complete.

Created:
  $BASE_DIR
  $BASE_DIR/scripts
  $BASE_DIR/nginx

If your user was added to the docker group, log out and back in before running Docker without sudo.
EOF
