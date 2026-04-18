# Research: Redis Database Memory Accounting

## Decision 1: Implement as a modular Bash CLI around `redis-cli`

- Decision: Build the feature as a Bash entrypoint with small helper libraries for argument parsing, Redis command execution, collection logic, sampling, and output formatting.
- Rationale: The requested stack is Bash plus `redis-cli`; splitting responsibilities across sourced shell files keeps the script maintainable without introducing another runtime.
- Alternatives considered: A single monolithic shell script was rejected because speed-limited pacing, sampled estimation, formatting, and validation would become hard to test. Rewriting in another language was rejected because it violates the chosen implementation stack.

## Decision 2: Validate `redis-cli` availability and require version 4.0.0 or newer

- Decision: Fail fast if `redis-cli` is not in `PATH` or if `redis-cli --version` reports a version older than 4.0.0.
- Rationale: `MEMORY USAGE` is required for per-key memory accounting and is available from Redis 4.x onward, making 4.0.0 the minimum practical baseline.
- Alternatives considered: Skipping version validation was rejected because the feature explicitly requires a version check. Requiring Redis 7.x everywhere was rejected because the needed commands do not require such a high minimum version.

## Decision 3: Enumerate visible databases with `INFO keyspace`, then measure with `SCAN` plus `MEMORY USAGE`

- Decision: Discover report scope from visible databases reported in `INFO keyspace`, optionally filter them through `--db-range` or `--db`, then `SELECT` each included database, use `DBSIZE` for key count, iterate keys with `SCAN`, and sum `MEMORY USAGE` results per key.
- Rationale: This matches the clarified rule that only databases with visible data are included, while still producing exact per-database memory totals in full mode.
- Alternatives considered: Reporting all configured databases was rejected because it conflicts with the clarified scope. Relying only on aggregate `INFO memory` data was rejected because it does not provide per-database accounting.

## Decision 4: Speed-limited mode defaults to smaller scan batches and pacing; `--full-throttle` removes those limits

- Decision: In speed-limited mode, use a smaller `SCAN COUNT` value and short pauses between batches; when `--full-throttle` is supplied, remove pacing and use larger transfer batches.
- Rationale: The specification requires a default low-impact mode and an explicit mode that is not limited by speed or transfer block size.
- Alternatives considered: Auto-detecting when to be speed limited was rejected because the spec requires an explicit operator-facing mode choice. Exposing many tuning knobs in the first iteration was rejected to keep the CLI contract small and predictable.

## Decision 5: Sampled analysis is activated implicitly by `--sample-size`

- Decision: Full analysis is the default. When `--sample-size` is provided, stop scanning after the requested number of sampled keys per database, calculate the average `MEMORY USAGE` of sampled keys, and multiply by `DBSIZE` to estimate total memory.
- Rationale: This reduces Redis load for large or sensitive instances while still giving a per-database estimate that can be clearly marked as sampled.
- Alternatives considered: Using a separate `--collection sampled` switch was rejected because the user requested implicit mode selection via `--sample-size`. Using random-key loops was rejected because duplicate samples and uneven distributions make behavior harder to reason about.

## Decision 6: Support Markdown or JSON output to stdout or file in American English

- Decision: Default to a Markdown report for human review, add JSON output for automation, and make file output optional through a single output-path argument. Markdown headers use `DB Index`, `Keys`, `bytes`, and `Memory (HU)`, while sample status and sample size appear once in the report header rather than as per-database columns.
- Rationale: The user requested both table and JSON formats, either in the shell or written to a file, plus English-language output, specific column naming, and report-level sampling metadata for the whole execution.
- Alternatives considered: Markdown-only output was rejected because it would limit automation. JSON-only output was rejected because it would degrade direct operator readability. Keeping sampling as a table column was rejected because it is common to all rows in a single execution.

## Decision 7: Use flexible database selectors with alias support

- Decision: Support `--db-range` as an alias of `--db`, accepting a single database index, a continuous range like `1:4`, or a comma-separated non-contiguous list like `1,4,7`.
- Rationale: The user explicitly requested that omitting the option triggers automatic discovery and that provided selectors can describe one database, a range, or a non-contiguous set.
- Alternatives considered: Restricting selection to only ranges was rejected because it would not support explicit non-contiguous picks. Restricting selection to only one `--db` option per database was rejected because it would be needlessly verbose.

## Decision 8: Use a pinned Docker Redis fixture with fixed seed data and expected snapshots

- Decision: Stand up a local development Redis instance from a pinned image tag, seed deterministic data into known database indexes, and compare generated Markdown/JSON reports against expected snapshot files.
- Rationale: Exact memory values can vary by Redis build, so using a fixed image tag and a controlled seed dataset is the most reliable way to keep expected outputs stable.
- Alternatives considered: Reusing a developer's existing Redis instance was rejected because results would not be reproducible. Mocking `redis-cli` output was rejected because it would not validate the real end-to-end behavior.