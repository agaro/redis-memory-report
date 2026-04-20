# CLI Contract: Redis Memory Report

## Command

```bash
./scripts/redis-memory-report.sh [options]
```

## Purpose

Generate a point-in-time per-database Redis memory report for visible logical databases in one Redis instance.

## Runtime Constraint

All production runtime logic lives in the single executable script `./scripts/redis-memory-report.sh`. Any other scripts in the repository are limited to tests, fixture setup, or development support.

## Inputs

### Connection Options

- `--instance-label <text>`: Optional human-readable identifier included in the report.
- `--host <hostname>`: Required Redis hostname or IP.
- `--port <number>`: Optional, defaults to `6379`.
- `--user <name>`: Optional Redis ACL user.
- `--password-env <ENV_VAR>`: Optional environment variable name containing the Redis password.
- `--timeout <seconds>`: Optional integer connection timeout in seconds. Defaults to `30`.

### Collection Options

- `--sample-size <number>`: Optional positive integer. When provided, sampled analysis is enabled implicitly.
- `--db <selector>`: Optional database selector. Accepts a single index such as `4`, a continuous range such as `1:4`, or a comma-separated non-contiguous set such as `1,4,7`.
- `--db-range <selector>`: Alias for `--db`.
- `--full-throttle`: Optional explicit override that disables speed-limited throttling.

### Output Options

- `--markdown`: Optional explicit Markdown output selection.
- `--json`: Optional explicit JSON output selection.
- `--output <path>`: Optional destination file path. If omitted, the report is written to stdout.
- `--help`: Prints usage and exits.

## Behavioral Rules

- The script must verify before collection that `redis-cli`, `sed`, `mktemp`, `sort`, `timeout`, `cut`, and `tail` all exist in `PATH`.
- The script must verify that `redis-cli` is at least version `4.0.0` before running any Redis command.
- If a required tool is missing, the script must fail before collection starts and name the missing tool in the emitted message.
- If `redis-cli` is older than `4.0.0`, the script must fail before collection starts and tell the operator to upgrade `redis-cli`.
- The script must not require non-whitelisted external runtime tools.
- The script must treat Linux with Bash `5.x` and `redis-cli >= 4.0.0` as the supported operational environment baseline.
- The script defaults to `speed limited` mode when `--full-throttle` is not provided.
- `Speed limited` mode must process at most 100 items per batch and must wait 10ms between batches.
- `Full throttled` mode removes the default 100-item batch-size cap and the 10ms wait between batches.
- The script defaults to full analysis.
- If `--sample-size` is provided, the script switches implicitly to sampled analysis and must use the supplied value as the sampling threshold per database.
- The script discovers visible databases automatically and includes only those databases in the report scope.
- If `--db` or `--db-range` is provided, only visible databases matching the selector are eligible.
- If the database selector is invalid or matches no visible database, the command fails with a validation error.
- If a visible database becomes unmeasurable during collection, the script must still emit the partial report, mark the affected database as unavailable, and include the reason.
- Sampled execution must be marked clearly in both Markdown and JSON, including the report-level sample size.
- Output text must use American English.
- Markdown output is the default when neither `--markdown` nor `--json` is provided.
- `--markdown` and `--json` are mutually exclusive; if both are provided, the command must fail with an invalid-argument result.
- After writing the requested output to stdout or to the selected file path, the script exits.
- If the script cannot connect to Redis or the provided authentication is invalid, the command must fail before report generation, clearly state whether the error is a connection failure or an authentication failure, and then exit.
- If the script cannot write the prepared report to the requested output destination, the command must fail with a clear output-write failure and then exit.

## Exit Codes

- `0`: Report generated successfully.
- `2`: Invalid arguments or invalid database selector.
- `3`: Any required runtime dependency is missing or `redis-cli` is below the minimum supported version.
- `4`: Redis connection failure or authentication failure or command execution failure prevented report generation.
- `5`: Report delivery failed because the requested output destination could not be written.

## Markdown Output Contract

The Markdown report begins with a small metadata header followed by a table.

```markdown
# Redis Memory Report

- Instance Label: redis-dev
- Generated at: 2026-04-18T12:00:00Z
- Analysis Mode: full
- Sample: no
- Sample Size: -
- Throttle Mode: speed limited
- Batch Size: 100
- Batch Sleep MS: 10
- Databases Inspected: 0, 1

| DB Index | Keys | bytes | Memory (HU) |
|----------|------|-------|-------------|
| 0        | 10   | 2048  | 2 KB        |
| 1        | 2    | -     | unavailable: key disappeared before memory usage check |
```

Rules:

- `DB Index` is the Redis logical database index.
- `Keys` is the total key count for the database.
- `bytes` is the exact or estimated byte count.
- `Memory (HU)` uses `B`, `KB`, `MB`, or `GB`.
- `Sample` appears in the report header as `yes` or `no`.
- `Sample Size` appears in the report header and is `-` in full analysis.
- `Throttle Mode` appears in the report header as `speed limited` or `full throttled`.
- `Batch Size` appears in the report header as `100` in `speed limited` mode and `-` in `full throttled` mode.
- `Batch Sleep MS` appears in the report header as `10` in `speed limited` mode and `0` in `full throttled` mode.
- When a database is unavailable, `bytes` is `-` and `Memory (HU)` contains `unavailable: <reason>`.
- The table does not include a `Status`, `Sample`, or `Sample Size` column.
- The report must still terminate unsuccessfully if the selected output destination cannot be written after rendering.

## JSON Output Contract

```json
{
  "instanceLabel": "redis-dev",
  "generatedAt": "2026-04-18T12:00:00Z",
  "analysisMode": "full",
  "sample": false,
  "sampleSize": null,
  "throttleMode": "speed limited",
  "batchSize": 100,
  "batchSleepMs": 10,
  "runtimeScript": "scripts/redis-memory-report.sh",
  "databasesInspected": [0, 1],
  "databases": [
    {
      "db": 0,
      "keyCount": 10,
      "available": true,
      "memoryBytes": 2048,
      "memoryHuman": "2 KB"
    },
    {
      "db": 1,
      "keyCount": 2,
      "available": false,
      "memoryBytes": null,
      "memoryHuman": null,
      "errorReason": "key disappeared before memory usage check"
    }
  ]
}
```

Rules:

- `generatedAt` must use ISO 8601.
- `sample` and `sampleSize` apply to the whole execution.
- `batchSize` and `batchSleepMs` describe the actual throttle policy used for the execution.
- `runtimeScript` identifies the single production script that generated the report.
- `databasesInspected` lists the databases that were actually analyzed.
- Each entry in `databases` corresponds to one visible database included in the final scope.
- Unavailable databases must still appear in `databases` with `available: false` and an `errorReason`.
- Estimated results must use `sample: true` and include the configured `sampleSize`.
- Output delivery failure must surface as exit code `5` rather than a successful JSON emission.