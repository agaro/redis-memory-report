#!/usr/bin/env bash

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_lib.sh"

trap teardown_fixture EXIT
setup_fixture

work_dir="$(mktemp -d)"
mkdir -p "$work_dir/destination"

set +e
output="$({ FIXTURE_PASSWORD_ENV="$FIXTURE_PASSWORD" "$SCRIPT_PATH" --host "$FIXTURE_HOST" --port "$FIXTURE_PORT" --password-env FIXTURE_PASSWORD_ENV --json --output "$work_dir/destination"; } 2>&1)"
status=$?
set -e

assert_eq "$status" '5'
assert_contains "$output" 'Output-write failure'
