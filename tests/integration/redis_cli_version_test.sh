#!/usr/bin/env bash

set -euo pipefail

source "$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/test_lib.sh"

work_dir="$(mktemp -d)"
fake_bin="$work_dir/bin"
mkdir -p "$fake_bin"

cat >"$fake_bin/redis-cli" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' 'redis-cli 3.2.0'
EOF
chmod +x "$fake_bin/redis-cli"

ln -s "$(command -v sed)" "$fake_bin/sed"
ln -s "$(command -v mktemp)" "$fake_bin/mktemp"
ln -s "$(command -v sort)" "$fake_bin/sort"
ln -s "$(command -v timeout)" "$fake_bin/timeout"
ln -s "$(command -v cut)" "$fake_bin/cut"
ln -s "$(command -v tail)" "$fake_bin/tail"

set +e
output="$(PATH="$fake_bin:$PATH" bash "$SCRIPT_PATH" --host 127.0.0.1 2>&1)"
status=$?
set -e

assert_eq "$status" '3'
assert_contains "$output" 'redis-cli must be upgraded'
