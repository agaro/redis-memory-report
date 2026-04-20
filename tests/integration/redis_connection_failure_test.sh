#!/usr/bin/env bash

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_lib.sh"

trap teardown_fixture EXIT
setup_fixture

set +e
wrong_password_output="$({ REDISCLI_AUTH='wrong-secret' "$SCRIPT_PATH" --host "$FIXTURE_HOST" --port "$FIXTURE_PORT" --markdown; } 2>&1)"
wrong_password_status=$?

connection_output="$({ "$SCRIPT_PATH" --host "$FIXTURE_HOST" --port 6399 --markdown; } 2>&1)"
connection_status=$?
set -e

assert_eq "$wrong_password_status" '4'
assert_contains "$wrong_password_output" 'Redis authentication failure'
assert_eq "$connection_status" '4'
assert_contains "$connection_output" 'Redis connection failure'
