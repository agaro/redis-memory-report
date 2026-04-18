# Implementation Plan: Redis Database Memory Accounting

**Branch**: `[002-redis-memory-usage]` | **Date**: 2026-04-18 | **Spec**: [spec.md](./spec.md)
**Input**: Feature specification from `/specs/002-redis-memory-usage/spec.md`

## Summary

Build a Bash CLI that wraps `redis-cli` to generate per-database Redis memory reports for visible logical databases in a single instance. The tool validates `redis-cli` presence and minimum version before collection, defaults to full analysis, switches implicitly to sampled analysis when `--sample-size` is provided, defaults to a speed-limited low-impact mode, allows an explicit `--full-throttle` override, accepts optional database selectors through `--db-range` or `--db`, and emits either a Markdown table or JSON to stdout or a file in American English. Development validation uses a pinned local Redis container with fixed seed data and known expected reports.

## Technical Context

**Language/Version**: Bash 5.x on Linux  
**Primary Dependencies**: `redis-cli` >= 4.0.0, GNU coreutils (`awk`, `sed`, `sort`, `date`, `mktemp`), Docker with pinned `redis:7.2.5-alpine` for local fixture tests  
**Storage**: Target Redis instance under inspection; repository fixture files for deterministic seeds and expected outputs  
**Testing**: Bash integration tests driven by shell scripts, seeded Redis fixture data, and expected Markdown/JSON snapshots  
**Target Platform**: Linux shell environments where `bash` and `redis-cli` are available; Docker required for local development validation  
**Project Type**: CLI script  
**Performance Goals**: Full routine report completes in under 1 minute; speed-limited mode prioritizes lower Redis impact; fixture validation completes in seconds  
**Constraints**: Read-only Redis access only; speed-limited mode is the default; `--full-throttle` must be explicit; invalid database selectors fail fast; reports must support Markdown or JSON to stdout or file; visible databases only; `redis-cli` existence and version must be checked before execution; output text and table headers must use American English  
**Scale/Scope**: One Redis instance per invocation; optional database selection through a single index, continuous range, or comma-separated non-contiguous indexes; full analysis by default and sampled analysis when `--sample-size` is provided; deterministic fixture data across multiple databases with known ranking and expected output

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- Initial gate review: `.specify/memory/constitution.md` contains only template placeholders and no enforceable project-specific principles.
- Interim gate policy used for this plan: keep the solution Bash-first, limit dependencies, preserve read-only Redis access, define an explicit CLI contract, and require deterministic integration validation.
- Phase 0 gate status: PASS with caveat because no actionable constitution rules exist yet.
- Phase 1 re-check: PASS with same caveat; the design remains a small CLI script with deterministic test fixtures and no additional architectural complexity.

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
├── redis-memory-report.sh
└── lib/
    ├── cli.sh
    ├── redis_cli.sh
    ├── db_selector.sh
    ├── collect.sh
    ├── sample.sh
    ├── format_markdown.sh
    ├── format_json.sh
    └── humanize.sh

dev/
├── redis-fixture-up.sh
├── redis-fixture-seed.sh
└── redis-fixture-down.sh

tests/
├── integration/
│   ├── markdown_report_test.sh
│   ├── json_report_test.sh
│   ├── sampled_report_test.sh
│   ├── full_throttle_test.sh
│   └── invalid_db_selector_test.sh
├── fixtures/
│   ├── seed-data.sh
│   ├── expected-report.md
│   └── expected-report.json
└── helpers/
    └── assert.sh
```

**Structure Decision**: Use a single Bash CLI project rooted in `scripts/`, with reusable shell helpers in `scripts/lib/`, deterministic local Redis fixture scripts in `dev/`, and integration-focused tests under `tests/`. This keeps the implementation aligned with the Bash-only requirement while isolating collection, formatting, and validation concerns.

## Complexity Tracking

No constitution violations require justification at this stage.
