#!/usr/bin/env bash

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_lib.sh"

trap teardown_fixture EXIT
setup_fixture

output="$({ FIXTURE_PASSWORD_ENV="$FIXTURE_PASSWORD" "$SCRIPT_PATH" --instance-label "$INSTANCE_LABEL" --host "$FIXTURE_HOST" --port "$FIXTURE_PORT" --password-env FIXTURE_PASSWORD_ENV --db 0,2 --sample-size 25 --markdown; } 2>&1)"
assert_contains "$output" 'Analysis Mode: sampled'
assert_contains "$output" 'Sample: yes'
assert_contains "$output" 'Sample Size: 25'
assert_contains "$output" 'Databases Inspected: 0, 2'
