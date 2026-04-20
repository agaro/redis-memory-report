#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source "$ROOT_DIR/tests/fixtures/seed-data.sh"

seed_fixture_data "127.0.0.1" "6380" "fixture-secret"
