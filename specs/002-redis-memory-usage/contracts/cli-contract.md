# CLI Contract: Redis Memory Report

## Command

```bash
./scripts/redis-memory-report.sh [options]
```

## Purpose

Generate a point-in-time per-database Redis memory report for visible logical databases in one Redis instance.

## Inputs

### Connection Options

- `--instance-label <text>`: Optional human-readable identifier included in the report.
- `--host <hostname>`: Optional, defaults to `127.0.0.1`.
- `--port <number>`: Optional, defaults to `6379`.
- `--user <name>`: Optional Redis ACL user.
- `--password-env <ENV_VAR>`: Optional environment variable name containing the Redis password.

### Collection Options

- `--sample-size <number>`: Optional positive integer. When provided, sampled analysis is enabled implicitly.
- `--db <selector>`: Optional database selector. Accepts a single index such as `4`, a continuous range such as `1:4`, or a comma-separated non-contiguous set such as `1,4,7`.
- `--db-range <selector>`: Alias for `--db`.
- `--full-throttle`: Optional explicit override that disables speed-limited throttling.

### Output Options

- `--format markdown|json`: Optional, defaults to `markdown`.
- `--output <path>`: Optional destination file path. If omitted, the report is written to stdout.
- `--help`: Prints usage and exits.

## Behavioral Rules

- The script must verify that `redis-cli` exists in `PATH` and is at least version `4.0.0` before running any Redis command.
- The script defaults to `speed limited` mode when `--full-throttle` is not provided.
- `Speed limited` mode reduces Redis impact by using smaller scan batches or pacing between batches.
- `Full throttled` mode removes the default limits on collection speed and transfer block size.
- The script defaults to full analysis.
- If `--sample-size` is provided, the script switches implicitly to sampled analysis using that value per database.
- The script discovers visible databases automatically and includes only those databases in the report scope.
- If `--db` or `--db-range` is provided, only visible databases matching the selector are eligible.
- If the database selector is invalid or matches no visible database, the command fails with a validation error.
- Sampled execution must be marked clearly in both Markdown and JSON, including the report-level sample size.
- Output text must use American English.

## Exit Codes

- `0`: Report generated successfully.
- `2`: Invalid arguments or invalid database selector.
- `3`: `redis-cli` is missing or below the minimum supported version.
- `4`: Redis connection failure or command execution failure prevented report generation.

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
- Databases Inspected: 0, 1

| DB Index | Keys | bytes | Memory (HU) |
|----------|------|-------|-------------|
| 0        | 10   | 2048  | 2 KB        |
| 1        | 2    | 256   | 256 B       |
```

Rules:

- `DB Index` is the Redis logical database index.
- `Keys` is the total key count for the database.
- `bytes` is the exact or estimated byte count.
- `Memory (HU)` uses `B`, `KB`, `MB`, or `GB`.
- `Sample` appears in the report header as `yes` or `no`.
- `Sample Size` appears in the report header and is `-` in full analysis.
- `Throttle Mode` appears in the report header as `speed limited` or `full throttled`.
- The table does not include a `Status`, `Sample`, or `Sample Size` column.

## JSON Output Contract

```json
{
  "instanceLabel": "redis-dev",
  "generatedAt": "2026-04-18T12:00:00Z",
  "analysisMode": "full",
  "sample": false,
  "sampleSize": null,
  "throttleMode": "speed limited",
  "databasesInspected": [0, 1],
  "databases": [
    {
      "db": 0,
      "keyCount": 10,
      "memoryBytes": 2048,
      "memoryHuman": "2 KB"
    }
  ]
}
```

Rules:

- `generatedAt` must use ISO 8601.
- `sample` and `sampleSize` apply to the whole execution.
- `databasesInspected` lists the databases that were actually analyzed.
- Each entry in `databases` corresponds to one visible database included in the final scope.
- Estimated results must use `sample: true` and include the configured `sampleSize`.