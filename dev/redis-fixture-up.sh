#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONTAINER_NAME="redis-memory-report-fixture"
IMAGE="redis:7.2.5-alpine"
HOST_PORT="6380"
PASSWORD="fixture-secret"

if ! command -v docker >/dev/null 2>&1; then
  printf '%s\n' 'Docker is required to start the local Redis fixture' >&2
  exit 127
fi

docker rm -f "$CONTAINER_NAME" >/dev/null 2>&1 || true
docker run -d \
  --name "$CONTAINER_NAME" \
  -p "$HOST_PORT":6379 \
  "$IMAGE" \
  redis-server --save '' --appendonly no --requirepass "$PASSWORD" >/dev/null

for _ in $(seq 1 30); do
  if REDISCLI_AUTH="$PASSWORD" redis-cli -h 127.0.0.1 -p "$HOST_PORT" --raw PING >/dev/null 2>&1; then
    exit 0
  fi
  sleep 1
done

printf '%s\n' 'Fixture Redis did not become ready in time' >&2
exit 1
