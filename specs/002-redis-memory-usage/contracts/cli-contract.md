# CLI Contract: Redis Memory Report

## Command

```bash
./scripts/redis-memory-report.sh [options]
```

## Purpose

Generate a point-in-time per-database Redis memory report for visible logical databases in one Redis instance.

## Inputs

### Connection Options

- `--instance-ref <text>`: Required human-readable identifier included in the report.
- `--host <hostname>`: Optional, defaults to `127.0.0.1`.
- `--port <number>`: Optional, defaults to `6379`.
- `--user <name>`: Optional Redis ACL user.
- `--password-env <ENV_VAR>`: Optional environment variable name containing the Redis password.

### Collection Options

- `--collection exact|sampled`: Optional, defaults to `exact`.
- `--sample-size <number>`: Required when `--collection sampled` is used.
- `--db-range <start:end>`: Optional inclusive Redis database index range.
- `--unsafe`: Optional explicit override that disables safe-mode throttling.

### Output Options

- `--format markdown|json`: Optional, defaults to `markdown`.
- `--output <path>`: Optional destination file path. If omitted, the report is written to stdout.
- `--help`: Prints usage and exits.

## Behavioral Rules

- The script must verify that `redis-cli` exists in `PATH` and is at least version `4.0.0` before running any Redis command.
- The script defaults to safe mode when `--unsafe` is not provided.
- Safe mode limits Redis impact by using smaller scan batches or pacing between batches.
- Unsafe mode removes the default limits on collection speed and transfer block size.
- The script discovers visible databases automatically and includes only those databases in the report scope.
- If `--db-range` is provided, only visible databases whose Redis indexes fall inside the range are eligible.
- If `--db-range` is invalid or matches no visible database, the command fails with a validation error.
- Sampled results must be marked clearly as estimated in both Markdown and JSON.

## Exit Codes

- `0`: Report generated successfully.
- `2`: Invalid arguments or invalid database range.
- `3`: `redis-cli` is missing or below the minimum supported version.
- `4`: Redis connection failure or command execution failure prevented report generation.

## Markdown Output Contract

The Markdown report begins with a small metadata header followed by a table.

```markdown
# Redis Memory Report

- Instance: redis-dev
- Generated at: 2026-04-18T12:00:00Z
- Collection mode: exact
- Safety mode: safe
- Database range: all visible

| Base | Chaves | Memoria (bytes) | Memoria humana | Status |
|------|--------|-----------------|----------------|--------|
| 0    | 10     | 2048            | 2 KB           | measured |
| 1    | 2      | 256             | 256 B          | measured |
```

Rules:

- `Base` is the Redis logical database index.
- `Chaves` is the total key count for the database.
- `Memoria (bytes)` is the exact or estimated byte count.
- `Memoria humana` uses `B`, `KB`, `MB`, or `GB`.
- `Status` is `measured`, `estimated`, or `unavailable`.

## JSON Output Contract

```json
{
  "instanceRef": "redis-dev",
  "generatedAt": "2026-04-18T12:00:00Z",
  "collectionMode": "exact",
  "safetyMode": "safe",
  "dbRange": null,
  "databases": [
    {
      "db": 0,
      "keyCount": 10,
      "memoryBytes": 2048,
      "memoryHuman": "2 KB",
      "status": "measured"
    }
  ]
}
```

Rules:

- `generatedAt` must use ISO 8601.
- `dbRange` is `null` when no range filter is applied.
- Each entry in `databases` corresponds to one visible database included in the final scope.
- Estimated results must use `status: "estimated"`.