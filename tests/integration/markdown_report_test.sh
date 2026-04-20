#!/usr/bin/env bash

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_lib.sh"

trap teardown_fixture EXIT
setup_fixture

work_dir="$(mktemp -d)"
actual_file="$work_dir/actual.md"
normalized_file="$work_dir/normalized.md"

FIXTURE_PASSWORD_ENV="$FIXTURE_PASSWORD" \
"$SCRIPT_PATH" \
  --instance-label "$INSTANCE_LABEL" \
  --host "$FIXTURE_HOST" \
  --port "$FIXTURE_PORT" \
  --password-env FIXTURE_PASSWORD_ENV \
  --db 0:3 \
  --markdown >"$actual_file"

normalize_output_file "$actual_file" "$normalized_file"
assert_file_equals "$ROOT_DIR/tests/fixtures/expected-report.md" "$normalized_file"

output_content="$(<"$actual_file")"
assert_contains "$output_content" 'Throttle Mode: speed limited'
assert_contains "$output_content" 'Batch Size: 100'
assert_contains "$output_content" 'Batch Sleep MS: 10'
assert_contains "$output_content" 'Instance Label: redis-dev'

(
  sleep 0.1
  REDISCLI_AUTH="$FIXTURE_PASSWORD" redis-cli -h "$FIXTURE_HOST" -p "$FIXTURE_PORT" -n 3 FLUSHDB >/dev/null
) &
partial_output="$({ FIXTURE_PASSWORD_ENV="$FIXTURE_PASSWORD" "$SCRIPT_PATH" --instance-label "$INSTANCE_LABEL" --host "$FIXTURE_HOST" --port "$FIXTURE_PORT" --password-env FIXTURE_PASSWORD_ENV --markdown; } 2>&1)"
assert_contains "$partial_output" 'unavailable: database became unavailable during collection'
