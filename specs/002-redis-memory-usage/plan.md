# Implementation Plan: Redis Database Memory Accounting

**Branch**: `[002-redis-memory-usage]` | **Date**: 2026-04-18 | **Spec**: `/home/agaro/development/teste/specs/002-redis-memory-usage/spec.md`
**Input**: Feature specification from `/home/agaro/development/teste/specs/002-redis-memory-usage/spec.md`

## Summary

Deliver a single auditable Bash CLI that inspects one Redis instance, auto-discovers visible logical databases, and produces exact or sampled per-database memory reports in Markdown or JSON. The implementation must fail fast when any whitelisted runtime tool is missing or when `redis-cli` is older than `4.0.0`, default to `speed limited` collection with batches of 100 items and 10ms pauses, and treat the operator-provided `--sample-size` as the authoritative sampling threshold.

## Technical Context

**Language/Version**: Bash 5.x on Linux  
**Primary Dependencies**: `bash`, `redis-cli >= 4.0.0`, `sed`, `mktemp`, `sort`, `timeout`, `cut`, `tail`  
**Storage**: N/A; reads from a live Redis instance and optionally writes report files  
**Testing**: Bash integration scripts against a pinned Docker `redis:7.2.5-alpine` fixture with deterministic snapshots  
**Target Platform**: Linux hosts where operators can execute shell scripts and reach Redis  
**Project Type**: CLI utility with one production executable script  
**Performance Goals**: Routine exact collection completes within 1 minute; speed-limited traces always honor 100-item batches and 10ms pauses; sampled reports reduce collection cost by stopping per database at the operator-defined threshold  
**Constraints**: Single production script; no non-whitelisted runtime tools; fail before collection on missing tools or old `redis-cli`; only visible databases are eligible; output text in American English  
**Scale/Scope**: One Redis instance per invocation, all visible selected logical databases, Markdown or JSON output, deterministic local validation through fixture scripts

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- Constitution file remains a placeholder template with no ratified principles or enforceable gates.
- Pre-research gate status: PASS with caveat because no concrete constitutional rules exist yet.
- Post-design gate status: PASS with the same caveat; no plan element conflicts with any defined governance because none is defined.

## Project Structure

### Documentation (this feature)

```text
specs/002-redis-memory-usage/
├── plan.md
├── research.md
├── data-model.md
├── quickstart.md
├── contracts/
│   └── cli-contract.md
└── tasks.md
```

### Source Code (repository root)

```text
scripts/
└── redis-memory-report.sh

dev/
├── redis-fixture-up.sh
├── redis-fixture-seed.sh
└── redis-fixture-down.sh

tests/
└── integration/
    ├── markdown_report_test.sh
    ├── json_report_test.sh
    ├── sampled_report_test.sh
    ├── full_throttle_test.sh
    ├── missing_tool_test.sh
    ├── redis_cli_version_test.sh
    └── invalid_db_selector_test.sh
```

**Structure Decision**: Use a single production entrypoint at `scripts/redis-memory-report.sh` to satisfy the auditability constraint. Keep every non-production helper under `dev/` or `tests/` so fixture setup, snapshots, and validation do not leak into the production runtime.

## Phase 0: Research Outcome

- Runtime strategy: one Bash executable around `redis-cli`, with tool whitelist enforcement and early version validation.
- Collection strategy: discover visible databases from `INFO keyspace`, resolve selectors against visible indexes, then use `DBSIZE`, `SCAN`, and `MEMORY USAGE` for exact or sampled totals.
- Throttle strategy: `speed limited` is the default and must process at most 100 items per batch with 10ms pauses; `--full-throttle` disables those limits.
- Sampling strategy: `--sample-size` alone activates sampled mode, and the provided value is used as the exact threshold for each database.
- Output strategy: Markdown by default, JSON optional, both carrying report-level sampling and throttle metadata in American English.

## Phase 1: Design Outcome

- Data model covers request validation, dependency capability checks, throttle policy, per-database snapshots, and report-level metadata.
- CLI contract defines arguments, exit codes, validation order, and exact report shapes for Markdown and JSON.
- Quickstart covers fixture lifecycle, exact and sampled execution, full-throttle behavior, and explicit failure-path validation.
- Agent context must be refreshed after artifact generation so repository guidance reflects the new whitelist and fixed speed-limited semantics.

## Complexity Tracking

No constitution violations or justified complexity exceptions were identified.
