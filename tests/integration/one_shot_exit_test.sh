#!/usr/bin/env bash

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_lib.sh"

trap teardown_fixture EXIT
setup_fixture

if ! timeout 5 bash -c 'FIXTURE_PASSWORD_ENV="$0" "$1" --host "$2" --port "$3" --password-env FIXTURE_PASSWORD_ENV --markdown >/dev/null' "$FIXTURE_PASSWORD" "$SCRIPT_PATH" "$FIXTURE_HOST" "$FIXTURE_PORT"; then
  fail 'Expected one-shot command to exit before timeout'
fi
