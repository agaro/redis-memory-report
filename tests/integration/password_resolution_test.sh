#!/usr/bin/env bash

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_lib.sh"

trap teardown_fixture EXIT
setup_fixture

REDISCLI_AUTH='wrong-secret'
FIXTURE_PASSWORD_ENV="$FIXTURE_PASSWORD"
output="$({ REDISCLI_AUTH="$REDISCLI_AUTH" FIXTURE_PASSWORD_ENV="$FIXTURE_PASSWORD_ENV" "$SCRIPT_PATH" --host "$FIXTURE_HOST" --port "$FIXTURE_PORT" --password-env FIXTURE_PASSWORD_ENV --markdown; } 2>&1)"
assert_contains "$output" '# Redis Memory Report'

unset FIXTURE_PASSWORD_ENV
fallback_output="$({ REDISCLI_AUTH="$FIXTURE_PASSWORD" "$SCRIPT_PATH" --host "$FIXTURE_HOST" --port "$FIXTURE_PORT" --markdown; } 2>&1)"
assert_contains "$fallback_output" '# Redis Memory Report'
