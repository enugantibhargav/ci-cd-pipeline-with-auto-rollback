#!/usr/bin/env bash
set -euo pipefail

URL="${1:-http://127.0.0.1/health}"
RETRIES="${RETRIES:-12}"
DELAY_SECONDS="${DELAY_SECONDS:-5}"

for attempt in $(seq 1 "$RETRIES"); do
  if curl -fsS "$URL" >/dev/null; then
    echo "Health check passed: $URL"
    exit 0
  fi

  echo "Health check ${attempt}/${RETRIES} failed: $URL"
  sleep "$DELAY_SECONDS"
done

echo "Health check failed after $RETRIES attempts: $URL" >&2
exit 1
