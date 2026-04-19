# Research: Redis Database Memory Accounting

## Decision 1: Implement the production runtime as one Bash executable around `redis-cli`

- Decision: Build the entire production runtime in a single executable Bash script and reserve any additional scripts for fixtures, tests, and development support only.
- Rationale: The specification explicitly requires a single human-auditable production script and an extremely small runtime surface.
- Alternatives considered: Splitting production logic across helper files was rejected because it weakens auditability. Rewriting in another language was rejected because it violates the chosen implementation stack.

## Decision 2: Enforce an explicit runtime tool whitelist before any Redis call

- Decision: Validate at startup that `redis-cli`, `sed`, `mktemp`, `sort`, `timeout`, `cut`, and `tail` are all available in `PATH`, and fail before collection starts if any are missing.
- Rationale: The spec no longer allows a vague class of system tools; it defines a closed whitelist and requires fail-fast behavior when required tools are unavailable.
- Alternatives considered: Relying on implicit host availability was rejected because it delays failure and weakens operability. Allowing optional use of extra tools was rejected because it violates the explicit dependency boundary.

## Decision 3: Require `redis-cli` version 4.0.0 or newer and emit an upgrade message on failure

- Decision: Parse `redis-cli --version` during startup, compare it to the minimum supported version `4.0.0`, and exit with a clear operator-facing upgrade message when the installed version is older.
- Rationale: `MEMORY USAGE` is required for per-key accounting and is available from Redis 4.x onward, making `4.0.0` the practical minimum baseline.
- Alternatives considered: Skipping version validation was rejected because the feature now requires an explicit old-version failure path. Requiring Redis 7.x everywhere was rejected because the required command set does not justify that restriction.

## Decision 4: Enumerate visible databases with `INFO keyspace`, then measure with `SCAN` plus `MEMORY USAGE`

- Decision: Discover visible databases from `INFO keyspace`, optionally filter them through `--db` or `--db-range`, then `SELECT` each included database, use `DBSIZE` for key count, iterate keys with `SCAN`, and sum `MEMORY USAGE` results per key.
- Rationale: This matches the clarified rule that only databases with visible data are included, while still producing exact per-database totals in full mode.
- Alternatives considered: Reporting all configured databases was rejected because it conflicts with the clarified scope. Relying only on aggregate `INFO memory` data was rejected because it does not provide per-database accounting.

## Decision 5: Fix `speed limited` mode to 100-item batches with 10ms pauses

- Decision: In `speed limited` mode, process at most 100 items per batch and sleep for 10ms between batches; when `--full-throttle` is supplied, remove both the 100-item cap and the inter-batch sleep.
- Rationale: The specification now defines concrete throttle semantics that are measurable in integration traces and no longer leaves pacing as an implementation detail.
- Alternatives considered: Treating batch size and sleep as tunable or inferred values was rejected because it would reintroduce ambiguity. Keeping only a qualitative “reduced impact” rule was rejected because it is not sufficiently testable.

## Decision 6: Sampled analysis is activated implicitly by `--sample-size` and uses the provided threshold as-is

- Decision: Full analysis remains the default. When `--sample-size` is provided, stop scanning after the requested number of sampled keys per database, calculate the average `MEMORY USAGE` of sampled keys, and multiply by `DBSIZE` to estimate total memory.
- Rationale: The user required implicit mode selection through `--sample-size` and explicitly stated that the provided value itself is the sufficient sampling threshold for that run.
- Alternatives considered: Using a separate `--collection sampled` switch was rejected because sampled mode is already encoded by `--sample-size`. Replacing the user value with an auto-derived threshold was rejected because it violates the new clarification.

## Decision 7: Support Markdown or JSON output to stdout or file in American English

- Decision: Default to a Markdown report for human review, add JSON output for automation, and make file output optional through a single output-path argument. Markdown headers use `DB Index`, `Keys`, `bytes`, and `Memory (HU)`, while sample status and sample size appear once in the report header rather than as per-database columns.
- Rationale: The user requested both operator-friendly and automation-friendly outputs, plus English-language labeling and report-level sampling metadata.
- Alternatives considered: Markdown-only output was rejected because it limits automation. JSON-only output was rejected because it degrades direct operator readability. Keeping sampling as a table column was rejected because it is common to all rows in one execution.

## Decision 8: Use flexible database selectors with alias support

- Decision: Support `--db-range` as an alias of `--db`, accepting a single database index, a continuous range like `1:4`, or a comma-separated non-contiguous list like `1,4,7`.
- Rationale: The user explicitly requested that omitting the option triggers automatic discovery and that provided selectors can describe one database, a range, or a non-contiguous set.
- Alternatives considered: Restricting selection to only ranges was rejected because it would not support explicit non-contiguous picks. Restricting selection to repeated one-database flags was rejected because it would be needlessly verbose.

## Decision 9: Use a pinned Docker Redis fixture with fixed seed data and expected snapshots

- Decision: Stand up every Redis-dependent test against an isolated local Docker instance from a pinned image tag, seed deterministic data into known database indexes, and compare generated Markdown and JSON reports against expected snapshot files.
- Rationale: Exact memory values can vary by Redis build, and shared Redis environments introduce nondeterminism and cross-test interference. A fixed image tag plus isolated seed data keeps validation reproducible.
- Alternatives considered: Reusing a developer's existing Redis instance was rejected because results would not be reproducible or isolated. Running tests against a shared CI Redis service was rejected because state leakage would weaken determinism. Mocking `redis-cli` output was rejected because it would not validate the real end-to-end behavior.

## Decision 10: Emit partial reports when a visible database becomes unmeasurable

- Decision: If a database is visible during scope discovery but becomes unmeasurable before or during memory collection, keep the command running, include that database in the report as unavailable, and record the reason.
- Rationale: The specification now explicitly requires partial-report behavior instead of aborting the entire command when one visible database becomes unavailable.
- Alternatives considered: Failing the whole command was rejected because it would hide successful measurements from other databases. Omitting the affected database entirely was rejected because the spec requires visible databases to be represented as measured or unavailable.

## Decision 11: Treat the command as one-shot and exit after writing output

- Decision: After the report has been written to stdout or to the selected output file, terminate the process immediately without any watch mode, daemon mode, or long-running session behavior.
- Rationale: The specification now states that the program is not a continuous process and must behave as a one-shot command.
- Alternatives considered: Adding continuous execution or polling behavior was rejected because it conflicts with the clarified lifecycle. Leaving lifecycle behavior implicit was rejected because reviewers need an explicit operational model.