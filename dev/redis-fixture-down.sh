#!/usr/bin/env bash

set -euo pipefail

docker rm -f redis-memory-report-fixture >/dev/null 2>&1 || true
