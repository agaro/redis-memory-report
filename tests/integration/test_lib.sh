#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
SCRIPT_PATH="$ROOT_DIR/scripts/redis-memory-report.sh"
FIXTURE_HOST="127.0.0.1"
FIXTURE_PORT="6380"
FIXTURE_PASSWORD="fixture-secret"
INSTANCE_LABEL="redis-dev"

fail() {
  printf '%s\n' "FAIL: $*" >&2
  exit 1
}

assert_contains() {
  local haystack="$1"
  local needle="$2"
  if [[ "$haystack" != *"$needle"* ]]; then
    fail "Expected output to contain: $needle"
  fi
}

assert_not_contains() {
  local haystack="$1"
  local needle="$2"
  if [[ "$haystack" == *"$needle"* ]]; then
    fail "Expected output not to contain: $needle"
  fi
}

assert_eq() {
  local actual="$1"
  local expected="$2"
  if [[ "$actual" != "$expected" ]]; then
    fail "Expected '$expected' but found '$actual'"
  fi
}

setup_fixture() {
  "$ROOT_DIR/dev/redis-fixture-up.sh"
  "$ROOT_DIR/dev/redis-fixture-seed.sh"
}

teardown_fixture() {
  "$ROOT_DIR/dev/redis-fixture-down.sh" >/dev/null 2>&1 || true
}

normalize_output_file() {
  local source_file="$1"
  local target_file="$2"

  sed -E \
    -e 's/[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z/<TIMESTAMP>/g' \
    -e 's/\| ([0-9]+) \| ([0-9]+) \| [0-9]+ \| [0-9]+ (B|KB|MB|GB) \|/| \1 | \2 | <BYTES> | <MEMORY_HU> |/g' \
    -e 's/"memoryBytes": [0-9]+/"memoryBytes": <BYTES>/g' \
    -e 's/"memoryHuman": "[^"]+"/"memoryHuman": "<MEMORY_HU>"/g' \
    "$source_file" >"$target_file"
}

assert_file_equals() {
  local expected_file="$1"
  local actual_file="$2"

  if ! diff -u "$expected_file" "$actual_file"; then
    fail "File comparison failed for $actual_file"
  fi
}
