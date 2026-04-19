# Implementation Plan: Redis Database Memory Accounting

**Branch**: `[002-redis-memory-usage]` | **Date**: 2026-04-19 | **Spec**: `/home/agaro/development/teste/specs/002-redis-memory-usage/spec.md`
**Input**: Feature specification from `/specs/002-redis-memory-usage/spec.md`

**Note**: This template is filled in by the `/speckit.plan` command. See `.specify/templates/plan-template.md` for the execution workflow.

## Summary

Deliver a one-shot Bash CLI that accounts for memory usage per visible Redis logical database in a single Redis instance, defaulting to exact collection with `speed limited` throttling and switching to sampled estimation only when `--sample-size` is provided. The implementation remains fully auditable by keeping all production runtime logic in one executable script that wraps `redis-cli`, validates the strict runtime tool whitelist up front, supports optional database selection, and emits Markdown or JSON reports that preserve partial results when one visible database becomes unmeasurable.

## Technical Context

<!--
  ACTION REQUIRED: Replace the content in this section with the technical details
  for the project. The structure here is presented in advisory capacity to guide
  the iteration process.
-->

**Language/Version**: Bash 5.x on Linux  
**Primary Dependencies**: Production runtime limited to `bash`, `redis-cli >= 4.0.0`, `sed`, `mktemp`, `sort`, `timeout`, `cut`, and `tail`; local deterministic tests use Docker with pinned `redis:7.2.5-alpine`  
**Storage**: Live Redis instance under inspection; optional Markdown or JSON report file output  
**Testing**: Bash integration tests with deterministic Docker-backed Redis fixtures and snapshot comparisons  
**Target Platform**: Linux host with Bash 5.x and `redis-cli` available
**Project Type**: One-shot CLI utility  
**Performance Goals**: Produce a per-database report that represents 100% of selected visible databases as measured or unavailable; make highest and lowest consumers identifiable on first review; preserve partial output when one visible database becomes unmeasurable  
**Constraints**: Single executable production script; strict runtime dependency whitelist; default `speed limited` mode must process at most 100 items per batch and wait 10ms between batches; output text must use American English; command must exit after writing requested output  
**Scale/Scope**: One Redis instance per invocation; only visible logical databases are eligible; optional selector supports single indexes, ranges, and non-contiguous sets; sampled estimation is per-database and only enabled by `--sample-size`

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

- Constitution file at `/home/agaro/development/teste/.specify/memory/constitution.md` is still an unfilled template with placeholder sections rather than enforceable project rules.
- Gate result before Phase 0: PASS WITH RISK. No concrete constitutional constraints are defined, so there are no actionable violations to block planning; governance remains underspecified and should be corrected separately.
- Research/design alignment: Existing Phase 0 and Phase 1 artifacts are consistent with the feature spec's stricter runtime constraints, single-script production rule, deterministic fixture strategy, and one-shot CLI lifecycle.
- Re-check after Phase 1: PASS WITH RISK for the same reason. Design artifacts do not contradict any defined constitutional rule because none have been ratified in the repository.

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
├── checklists/
│   └── requirements.md
├── spec.md
└── tasks.md
```

### Source Code (repository root)
<!--
  ACTION REQUIRED: Replace the placeholder tree below with the concrete layout
  for this feature. Delete unused options and expand the chosen structure with
  real paths (e.g., apps/admin, packages/something). The delivered plan must
  not include Option labels.
-->

```text
scripts/
└── redis-memory-report.sh

dev/
├── redis-fixture-up.sh
├── redis-fixture-seed.sh
└── redis-fixture-down.sh

tests/
├── integration/
│   ├── markdown_report_test.sh
│   ├── sampled_report_test.sh
│   ├── invalid_db_selector_test.sh
│   ├── missing_tool_test.sh
│   ├── redis_cli_version_test.sh
│   ├── full_throttle_test.sh
│   ├── redis_connection_failure_test.sh
│   ├── low_usage_report_test.sh
│   ├── json_report_test.sh
│   ├── file_output_test.sh
│   └── one_shot_exit_test.sh
└── fixtures/
  ├── seed-data.sh
  ├── expected-report.md
  └── expected-report.json
```

**Structure Decision**: Use a small CLI-oriented layout instead of a generic `src/` tree. The single production entrypoint lives in `scripts/`, local Redis fixture lifecycle scripts live in `dev/`, and all validation assets live under `tests/`. This matches the feature requirement that all production runtime logic stay in one executable script while still isolating fixture setup and integration coverage from the runtime surface.

## Complexity Tracking

> **Fill ONLY if Constitution Check has violations that must be justified**

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| None | N/A | N/A |
