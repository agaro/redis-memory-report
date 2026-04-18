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
  --instance-ref redis-dev \
  --host 127.0.0.1 \
  --port 6380 \
  --format markdown
```

Expected outcome:

- The script validates `redis-cli` before collection.
- The report is printed as a Markdown table with `Base`, `Chaves`, `Memoria (bytes)`, `Memoria humana`, and `Status`.
- The metadata header shows the collection mode and that safety mode is `safe` by default.

## 4. Generate a JSON report into a file

```bash
./scripts/redis-memory-report.sh \
  --instance-ref redis-dev \
  --host 127.0.0.1 \
  --port 6380 \
  --format json \
  --output /tmp/redis-report.json
```

Expected outcome:

- The JSON file is written to `/tmp/redis-report.json`.
- The payload contains the same per-database information shown in Markdown mode.

## 5. Validate the explicit unsafe mode

```bash
./scripts/redis-memory-report.sh \
  --instance-ref redis-dev \
  --host 127.0.0.1 \
  --port 6380 \
  --unsafe \
  --format markdown
```

Expected outcome:

- The report metadata states `unsafe` mode.
- Collection runs without the safe-mode pacing and reduced batch-size limits.

## 6. Run the deterministic integration checks

```bash
./tests/integration/markdown_report_test.sh
./tests/integration/json_report_test.sh
./tests/integration/safe_mode_test.sh
./tests/integration/invalid_range_test.sh
```

Expected outcome:

- Tests start from the pinned fixture instance and compare generated output against expected snapshot files.
- Markdown and JSON outputs match the known expected results for the seeded databases.
- Safe mode is the default unless `--unsafe` is supplied.
- Invalid database ranges fail with the expected validation error.

## 7. Tear down the local fixture

```bash
./dev/redis-fixture-down.sh
```

Expected outcome:

- The local Redis test container is removed cleanly.