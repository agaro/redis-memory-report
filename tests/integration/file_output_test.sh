#!/usr/bin/env bash

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_lib.sh"

trap teardown_fixture EXIT
setup_fixture

work_dir="$(mktemp -d)"
output_file="$work_dir/report.json"

stdout_output="$({ FIXTURE_PASSWORD_ENV="$FIXTURE_PASSWORD" "$SCRIPT_PATH" --instance-label "$INSTANCE_LABEL" --host "$FIXTURE_HOST" --port "$FIXTURE_PORT" --password-env FIXTURE_PASSWORD_ENV --json --output "$output_file"; } 2>&1)"

[[ -f "$output_file" ]] || fail 'Expected output file to be created'
file_content="$(<"$output_file")"
assert_contains "$file_content" '"instanceLabel": "redis-dev"'
assert_eq "$stdout_output" ''
