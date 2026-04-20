#!/usr/bin/env bash

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_lib.sh"

trap teardown_fixture EXIT
setup_fixture

work_dir="$(mktemp -d)"
fake_bin="$work_dir/bin"
log_file="$work_dir/timeout.log"
real_timeout="$(command -v timeout)"
mkdir -p "$fake_bin"

cat >"$fake_bin/timeout" <<EOF
#!/usr/bin/env bash
first_arg="\$1"
shift
printf '%s\n' "\$first_arg" >>"$log_file"
exec "$real_timeout" "\$first_arg" "\$@"
EOF
chmod +x "$fake_bin/timeout"

REDISCLI_AUTH="$FIXTURE_PASSWORD" PATH="$fake_bin:$PATH" "$SCRIPT_PATH" --host "$FIXTURE_HOST" --port "$FIXTURE_PORT" --markdown >/dev/null
REDISCLI_AUTH="$FIXTURE_PASSWORD" PATH="$fake_bin:$PATH" "$SCRIPT_PATH" --host "$FIXTURE_HOST" --port "$FIXTURE_PORT" --timeout 45 --markdown >/dev/null

log_content="$(<"$log_file")"
assert_contains "$log_content" '30s'
assert_contains "$log_content" '45s'
