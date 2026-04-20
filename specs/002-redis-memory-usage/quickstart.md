# Quickstart: Redis Database Memory Accounting

## Prerequisites

- Linux with Bash 5.x.
- `redis-cli`, `sed`, `mktemp`, `sort`, `timeout`, `cut`, and `tail` available in `PATH`.
- Docker available for local development validation.
- No non-whitelisted production runtime tools.

## 1. Verify local tooling

```bash
command -v sed mktemp sort timeout cut tail
command -v redis-cli
redis-cli --version
docker --version
```

Expected outcome:

- `redis-cli` is installed and reports version `4.0.0` or newer.
- The whitelisted helper tools are installed and discoverable in `PATH`.
- Docker is available to run the deterministic Redis fixture.
- The production runtime remains the single script `./scripts/redis-memory-report.sh`.
- Any Redis-dependent test runs against an isolated Docker-backed Redis instance rather than a shared host Redis.

## 2. Start the local Redis fixture

```bash
./dev/redis-fixture-up.sh
./dev/redis-fixture-seed.sh
```

Expected outcome:

- A pinned Redis container is running locally in an isolated and reproducible test environment.
- Fixture data populates known logical database indexes with deterministic values.

## 3. Generate a Markdown report to stdout

```bash
./scripts/redis-memory-report.sh \
  --host 127.0.0.1 \
  --port 6380 \
  --timeout 30 \
  --markdown
```

Expected outcome:

- The script validates `redis-cli` before collection.
- The script validates the full runtime tool whitelist before collection.
- The report is printed as a Markdown table in American English with `DB Index`, `Keys`, `bytes`, and `Memory (HU)`.
- The metadata header shows `Sample: no`, `Sample Size: -`, `Batch Size: 100`, `Batch Sleep MS: 10`, the actually inspected databases, and that throttle mode is `speed limited` by default.
- The explicit timeout value is accepted as an integer number of seconds through `--timeout`.

## 4. Generate a JSON report into a file

```bash
./scripts/redis-memory-report.sh \
  --instance-label redis-dev \
  --host 127.0.0.1 \
  --port 6380 \
  --timeout 45 \
  --json \
  --output /tmp/redis-report.json
```

Expected outcome:

- The JSON file is written to `/tmp/redis-report.json`.
- The payload contains the same per-database information shown in Markdown mode, including analysis mode, sample metadata, throttle mode, and `databasesInspected`.

## 5. Generate a sampled report for selected databases

```bash
./scripts/redis-memory-report.sh \
  --instance-label redis-dev \
  --host 127.0.0.1 \
  --port 6380 \
  --db 0,2 \
  --sample-size 50 \
  --markdown
```

Expected outcome:

- The report switches implicitly to sampled analysis.
- The metadata lists the databases actually inspected, such as `0, 2`.
- The metadata shows `Sample: yes` and `Sample Size: 50`, where `50` is the authoritative sampling threshold used for each selected database.

## 6. Validate explicit full-throttle mode

```bash
./scripts/redis-memory-report.sh \
  --host 127.0.0.1 \
  --port 6380 \
  --full-throttle \
  --markdown
```

Expected outcome:

- The report metadata states `Throttle Mode: full throttled`.
- Collection runs without the 100-item speed-limited cap or the 10ms inter-batch sleep.

## 7. Validate partial output for an unmeasurable visible database

```bash
./tests/integration/markdown_report_test.sh
```

Expected outcome:

- The test covers the path where a database is visible during discovery but becomes unmeasurable before memory collection completes.
- The generated report remains partial rather than failing the whole command.
- The affected database is marked as unavailable with a reason.

## 8. Validate failure on missing tools, old `redis-cli`, or invalid Redis access

```bash
PATH=/tmp ./scripts/redis-memory-report.sh --host 127.0.0.1 --port 6380
./tests/integration/redis_cli_version_test.sh
./tests/integration/redis_connection_failure_test.sh
```

Expected outcome:

- The first command fails before collection and names the first missing required tool.
- The version test verifies that an old `redis-cli` produces the expected upgrade message and exit code.
- The connection-failure test verifies that an unreachable Redis instance or invalid authentication stops report generation, surfaces a clear operator-facing error, and returns exit code `4`.

## 9. Validate format defaults, selector acceptance, and password resolution

```bash
./tests/integration/format_options_test.sh
./tests/integration/valid_db_selector_test.sh
./tests/integration/password_resolution_test.sh
```

Expected outcome:

- The format-options test verifies that Markdown is the default when neither `--markdown` nor `--json` is provided, that each explicit format flag selects the correct output, and that providing both flags fails as an invalid argument.
- The valid-selector test verifies acceptance of a single index, an inclusive range, a non-contiguous set, and the `--db-range` alias.
- The password-resolution test verifies that the environment variable named by `--password-env` takes precedence over `REDISCLI_AUTH` and that fallback works when the named variable is absent.

## 10. Validate failure on unwritable output destination

```bash
./tests/integration/output_write_failure_test.sh
```

Expected outcome:

- The test verifies that an unwritable output destination fails the request after report preparation.
- The command surfaces a clear operator-facing output-write failure and returns exit code `5`.

## 11. Validate one-shot exit behavior

```bash
./tests/integration/one_shot_exit_test.sh
```

Expected outcome:

- The test verifies that the command writes the requested output and terminates immediately.
- The command does not remain in watch mode, polling mode, or any other long-running state.

## 12. Run the deterministic integration checks

```bash
./tests/integration/markdown_report_test.sh
./tests/integration/json_report_test.sh
./tests/integration/sampled_report_test.sh
./tests/integration/full_throttle_test.sh
./tests/integration/low_usage_report_test.sh
./tests/integration/format_options_test.sh
./tests/integration/valid_db_selector_test.sh
./tests/integration/password_resolution_test.sh
./tests/integration/missing_tool_test.sh
./tests/integration/redis_cli_version_test.sh
./tests/integration/redis_connection_failure_test.sh
./tests/integration/output_write_failure_test.sh
./tests/integration/invalid_db_selector_test.sh
./tests/integration/file_output_test.sh
./tests/integration/one_shot_exit_test.sh
```

Expected outcome:

- Tests start from the pinned isolated fixture instance and compare generated output against expected snapshot files.
- Markdown and JSON outputs match the known expected results for the seeded databases.
- Markdown is the default when no explicit format flag is provided, and conflicting format flags fail validation.
- `Speed limited` mode is the default unless `--full-throttle` is supplied.
- Valid selector forms and password-source precedence behave as specified.
- Missing-tool and old-version checks fail before collection with the expected messages.
- Redis connection and authentication failures stop report generation with the expected message and exit code `4`.
- Output-write failures stop successful completion with the expected message and exit code `5`.
- Invalid database selectors fail with the expected validation error.
- The command exits after producing the requested output for each invocation.

## 13. Tear down the local fixture

```bash
./dev/redis-fixture-down.sh
```

Expected outcome:

- The local Redis test container is removed cleanly.