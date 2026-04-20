#!/usr/bin/env bash

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_lib.sh"

trap teardown_fixture EXIT
setup_fixture

work_dir="$(mktemp -d)"
actual_file="$work_dir/actual.json"
normalized_file="$work_dir/normalized.json"

{ FIXTURE_PASSWORD_ENV="$FIXTURE_PASSWORD" "$SCRIPT_PATH" --instance-label "$INSTANCE_LABEL" --host "$FIXTURE_HOST" --port "$FIXTURE_PORT" --password-env FIXTURE_PASSWORD_ENV --db 0:3 --json; } >"$actual_file"

normalize_output_file "$actual_file" "$normalized_file"
assert_file_equals "$ROOT_DIR/tests/fixtures/expected-report.json" "$normalized_file"
