#!/usr/bin/env bash

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_lib.sh"

trap teardown_fixture EXIT
setup_fixture

single_output="$({ FIXTURE_PASSWORD_ENV="$FIXTURE_PASSWORD" "$SCRIPT_PATH" --host "$FIXTURE_HOST" --port "$FIXTURE_PORT" --password-env FIXTURE_PASSWORD_ENV --db 3 --markdown; } 2>&1)"
assert_contains "$single_output" 'Databases Inspected: 3'

range_output="$({ FIXTURE_PASSWORD_ENV="$FIXTURE_PASSWORD" "$SCRIPT_PATH" --host "$FIXTURE_HOST" --port "$FIXTURE_PORT" --password-env FIXTURE_PASSWORD_ENV --db 1:2 --markdown; } 2>&1)"
assert_contains "$range_output" 'Databases Inspected: 1, 2'

set_output="$({ FIXTURE_PASSWORD_ENV="$FIXTURE_PASSWORD" "$SCRIPT_PATH" --host "$FIXTURE_HOST" --port "$FIXTURE_PORT" --password-env FIXTURE_PASSWORD_ENV --db 0,2 --markdown; } 2>&1)"
assert_contains "$set_output" 'Databases Inspected: 0, 2'

alias_output="$({ FIXTURE_PASSWORD_ENV="$FIXTURE_PASSWORD" "$SCRIPT_PATH" --host "$FIXTURE_HOST" --port "$FIXTURE_PORT" --password-env FIXTURE_PASSWORD_ENV --db-range 2:3 --markdown; } 2>&1)"
assert_contains "$alias_output" 'Databases Inspected: 2, 3'
