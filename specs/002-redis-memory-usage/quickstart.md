# Quickstart: Redis Database Memory Accounting

## Prerequisites

- Linux with Bash 5.x.
- `redis-cli` available in `PATH`.
- Docker available for local development validation.

## 1. Verify local tooling

```bash
command -v redis-cli
redis-cli --version
docker --version
```

Expected outcome:

- `redis-cli` is installed and reports version `4.0.0` or newer.
- Docker is available to run the deterministic Redis fixture.

## 2. Start the local Redis fixture

```bash
./dev/redis-fixture-up.sh
./dev/redis-fixture-seed.sh
```

Expected outcome:

- A pinned Redis container is running locally.
- Fixture data populates known logical database indexes with deterministic values.

## 3. Generate a Markdown report to stdout

```bash
./scripts/redis-memory-report.sh \
  --host 127.0.0.1 \
  --port 6380 \
  --format markdown
```

Expected outcome:

- The script validates `redis-cli` before collection.
- The report is printed as a Markdown table in American English with `DB Index`, `Keys`, `bytes`, and `Memory (HU)`.
- The metadata header shows `Sample: no`, `Sample Size: -`, the actually inspected databases, and that throttle mode is `speed limited` by default.

## 4. Generate a JSON report into a file

```bash
./scripts/redis-memory-report.sh \
  --instance-label redis-dev \
  --host 127.0.0.1 \
  --port 6380 \
  --format json \
  --output /tmp/redis-report.json
```

Expected outcome:

- The JSON file is written to `/tmp/redis-report.json`.
- The payload contains the same per-database information shown in Markdown mode.

## 5. Generate a sampled report for selected databases

```bash
./scripts/redis-memory-report.sh \
  --instance-label redis-dev \
  --host 127.0.0.1 \
  --port 6380 \
  --db 0,2 \
  --sample-size 50 \
  --format markdown
```

Expected outcome:

- The report switches implicitly to sampled analysis.
- The metadata lists the databases actually inspected, such as `0, 2`.
- The metadata shows `Sample: yes` and `Sample Size: 50`.

## 6. Validate explicit full-throttle mode

```bash
./scripts/redis-memory-report.sh \
  --host 127.0.0.1 \
  --port 6380 \
  --full-throttle \
  --format markdown
```

Expected outcome:

- The report metadata states `Throttle Mode: full throttled`.
- Collection runs without the speed-limited pacing and reduced batch-size limits.

## 7. Run the deterministic integration checks

```bash
./tests/integration/markdown_report_test.sh
./tests/integration/json_report_test.sh
./tests/integration/sampled_report_test.sh
./tests/integration/full_throttle_test.sh
./tests/integration/invalid_db_selector_test.sh
```

Expected outcome:

- Tests start from the pinned fixture instance and compare generated output against expected snapshot files.
- Markdown and JSON outputs match the known expected results for the seeded databases.
- `Speed limited` mode is the default unless `--full-throttle` is supplied.
- Invalid database selectors fail with the expected validation error.

## 8. Tear down the local fixture

```bash
./dev/redis-fixture-down.sh
```

Expected outcome:

- The local Redis test container is removed cleanly.