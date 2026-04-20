#!/usr/bin/env bash

set -euo pipefail

fixture_redis() {
  local host="$1"
  local port="$2"
  local password="$3"
  shift 3
  REDISCLI_AUTH="$password" redis-cli -h "$host" -p "$port" --raw "$@"
}

seed_fixture_data() {
  local host="$1"
  local port="$2"
  local password="$3"
  local index payload key_id

  fixture_redis "$host" "$port" "$password" FLUSHALL >/dev/null

  payload=$(printf 'A%.0s' $(seq 1 128))
  for key_id in $(seq 1 600); do
    fixture_redis "$host" "$port" "$password" -n 0 SET "db0:key:${key_id}" "$payload" >/dev/null
  done

  payload=$(printf 'B%.0s' $(seq 1 96))
  for key_id in $(seq 1 120); do
    fixture_redis "$host" "$port" "$password" -n 1 SET "db1:key:${key_id}" "$payload" >/dev/null
  done

  payload=$(printf 'C%.0s' $(seq 1 16))
  for key_id in $(seq 1 5); do
    fixture_redis "$host" "$port" "$password" -n 2 SET "db2:key:${key_id}" "$payload" >/dev/null
  done

  fixture_redis "$host" "$port" "$password" -n 3 SET "db3:volatile" "volatile-data" >/dev/null
}
