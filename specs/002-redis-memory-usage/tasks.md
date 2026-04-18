# Tasks: Redis Database Memory Accounting

**Input**: Design documents from `/specs/002-redis-memory-usage/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, quickstart.md, contracts/cli-contract.md

**Tests**: Integration tests are included because the feature explicitly requires deterministic development validation against a seeded Redis fixture.

**Organization**: Tasks are grouped by user story so each story can be implemented and tested independently.

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Create the Bash CLI project skeleton and base testing layout.

- [ ] T001 Create the Bash CLI directory skeleton in scripts/, scripts/lib/, dev/, tests/integration/, tests/fixtures/, and tests/helpers/
- [ ] T002 Create the executable entrypoint scaffold in scripts/redis-memory-report.sh
- [ ] T003 [P] Create reusable shell assertion helpers in tests/helpers/assert.sh

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Build the shared CLI, Redis, selector, fixture, and formatting primitives that all user stories depend on.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

- [ ] T004 [P] Implement redis-cli discovery, version validation, and command wrappers in scripts/lib/redis_cli.sh
- [ ] T005 [P] Implement argument parsing, usage text, and request normalization in scripts/lib/cli.sh
- [ ] T006 [P] Implement database selector parsing and validation for single, range, and CSV selectors in scripts/lib/db_selector.sh
- [ ] T007 [P] Implement deterministic Redis fixture lifecycle scripts in dev/redis-fixture-up.sh and dev/redis-fixture-down.sh
- [ ] T008 Implement deterministic fixture seeding for known database indexes in dev/redis-fixture-seed.sh
- [ ] T009 [P] Implement byte-to-human conversion helpers in scripts/lib/humanize.sh
- [ ] T010 Capture deterministic fixture seed definitions in tests/fixtures/seed-data.sh
- [ ] T011 Capture baseline expected Markdown and JSON outputs in tests/fixtures/expected-report.md and tests/fixtures/expected-report.json

**Checkpoint**: Foundation ready. User story implementation can now proceed.

---

## Phase 3: User Story 1 - View Memory Usage by Database (Priority: P1) 🎯 MVP

**Goal**: Generate the core per-database memory report for visible databases with full analysis by default, optional sampled analysis, optional database selection, and throttle-mode reporting.

**Independent Test**: Start the deterministic Redis fixture, run the script against a Redis instance with multiple populated databases, and confirm the Markdown report returns one row per visible database with comparable memory values and correct execution metadata.

### Tests for User Story 1

- [ ] T012 [P] [US1] Create integration test for the default Markdown report across visible databases in tests/integration/markdown_report_test.sh
- [ ] T013 [P] [US1] Create integration test for sampled execution metadata via --sample-size in tests/integration/sampled_report_test.sh
- [ ] T014 [P] [US1] Create integration test for invalid database selector failures in tests/integration/invalid_db_selector_test.sh
- [ ] T015 [P] [US1] Create integration test for full-throttle execution metadata in tests/integration/full_throttle_test.sh

### Implementation for User Story 1

- [ ] T016 [P] [US1] Implement full per-database collection with INFO keyspace, DBSIZE, SCAN, and MEMORY USAGE in scripts/lib/collect.sh
- [ ] T017 [P] [US1] Implement sampled collection driven by --sample-size in scripts/lib/sample.sh
- [ ] T018 [P] [US1] Implement Markdown report formatting with report header metadata and table columns in scripts/lib/format_markdown.sh
- [ ] T019 [US1] Wire execution flow, throttle handling, selector filtering, and Markdown stdout output in scripts/redis-memory-report.sh
- [ ] T020 [US1] Add validation failures and incomplete-measurement messaging in scripts/redis-memory-report.sh

**Checkpoint**: User Story 1 should now be independently functional and testable as the MVP.

---

## Phase 4: User Story 2 - Detect Unused or Nearly Empty Databases (Priority: P2)

**Goal**: Make low-usage visible databases easy to distinguish from higher-consumption databases in the same report.

**Independent Test**: Run the script against the deterministic fixture and confirm a visibly low-usage database is clearly distinguishable from the rest without inspecting raw Redis diagnostics.

### Tests for User Story 2

- [ ] T021 [P] [US2] Create integration test for low-usage database distinction in tests/integration/low_usage_report_test.sh

### Implementation for User Story 2

- [ ] T022 [P] [US2] Implement highest/lowest database derivation and stable report ordering in scripts/lib/collect.sh
- [ ] T023 [US2] Surface low-usage distinction in Markdown output ordering and summary metadata in scripts/lib/format_markdown.sh
- [ ] T024 [US2] Adjust deterministic fixture data to guarantee one reliably low-usage visible database in tests/fixtures/seed-data.sh

**Checkpoint**: User Stories 1 and 2 should both work independently, with low-usage databases clearly distinguishable.

---

## Phase 5: User Story 3 - Capture a Shareable Snapshot (Priority: P3)

**Goal**: Produce a shareable point-in-time snapshot with timestamp, optional instance label, JSON output, and file output support.

**Independent Test**: Generate both Markdown and JSON reports, including file output, and confirm the result includes the measurement timestamp and optional instance label for sharing.

### Tests for User Story 3

- [ ] T025 [P] [US3] Create integration test for JSON report output with timestamp and instance label in tests/integration/json_report_test.sh
- [ ] T026 [P] [US3] Create integration test for writing report output to a file path in tests/integration/file_output_test.sh

### Implementation for User Story 3

- [ ] T027 [P] [US3] Implement JSON report formatting with execution-level sample and throttle metadata in scripts/lib/format_json.sh
- [ ] T028 [US3] Add optional instance-label metadata and timestamp generation in scripts/redis-memory-report.sh
- [ ] T029 [US3] Implement stdout-versus-file output routing for Markdown and JSON reports in scripts/redis-memory-report.sh
- [ ] T030 [US3] Refresh the expected JSON snapshot for the deterministic fixture in tests/fixtures/expected-report.json

**Checkpoint**: All user stories should now be independently functional, including shareable snapshots.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Finalize documentation, snapshots, and end-to-end validation across all user stories.

- [ ] T031 [P] Update local usage and validation guidance in specs/002-redis-memory-usage/quickstart.md
- [ ] T032 [P] Refresh the final expected Markdown snapshot in tests/fixtures/expected-report.md
- [ ] T033 Run the end-to-end quickstart validation workflow from specs/002-redis-memory-usage/quickstart.md

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies.
- **Foundational (Phase 2)**: Depends on Setup completion and blocks all user stories.
- **User Story 1 (Phase 3)**: Depends on Foundational completion.
- **User Story 2 (Phase 4)**: Depends on User Story 1 because low-usage distinction builds on the core report.
- **User Story 3 (Phase 5)**: Depends on User Story 1 because shareable snapshot output builds on the core report.
- **Polish (Phase 6)**: Depends on completion of the desired user stories.

### User Story Dependencies

- **User Story 1 (P1)**: Starts after Phase 2 and delivers the MVP.
- **User Story 2 (P2)**: Starts after User Story 1 is working.
- **User Story 3 (P3)**: Starts after User Story 1 is working and can run in parallel with User Story 2.

### Within Each User Story

- Write tests first and confirm they fail before implementation.
- Implement collection and formatting helpers before wiring the main script behavior.
- Complete each story before treating it as releasable.

### Parallel Opportunities

- `T003`, `T004`, `T005`, `T006`, `T007`, and `T009` can run in parallel.
- All User Story 1 tests (`T012` to `T015`) can run in parallel.
- `T016`, `T017`, and `T018` can run in parallel after the foundational phase.
- User Story 3 tests (`T025`, `T026`) and formatter work (`T027`) can run in parallel once User Story 1 is complete.
- `T031` and `T032` can run in parallel during polish.

---

## Parallel Example: User Story 1

```bash
# Launch the core User Story 1 test work together:
Task: "Create integration test for the default Markdown report across visible databases in tests/integration/markdown_report_test.sh"
Task: "Create integration test for sampled execution metadata via --sample-size in tests/integration/sampled_report_test.sh"
Task: "Create integration test for invalid database selector failures in tests/integration/invalid_db_selector_test.sh"
Task: "Create integration test for full-throttle execution metadata in tests/integration/full_throttle_test.sh"

# Launch the core User Story 1 implementation helpers together:
Task: "Implement full per-database collection with INFO keyspace, DBSIZE, SCAN, and MEMORY USAGE in scripts/lib/collect.sh"
Task: "Implement sampled collection driven by --sample-size in scripts/lib/sample.sh"
Task: "Implement Markdown report formatting with report header metadata and table columns in scripts/lib/format_markdown.sh"
```

---

## Parallel Example: User Story 3

```bash
# Launch the shareable snapshot tests together:
Task: "Create integration test for JSON report output with timestamp and instance label in tests/integration/json_report_test.sh"
Task: "Create integration test for writing report output to a file path in tests/integration/file_output_test.sh"

# Launch the formatter and routing work together:
Task: "Implement JSON report formatting with execution-level sample and throttle metadata in scripts/lib/format_json.sh"
Task: "Refresh the expected JSON snapshot for the deterministic fixture in tests/fixtures/expected-report.json"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup.
2. Complete Phase 2: Foundational.
3. Complete Phase 3: User Story 1.
4. Validate the Markdown report against the deterministic fixture.
5. Stop there if only the MVP is needed.

### Incremental Delivery

1. Deliver User Story 1 for core per-database visibility.
2. Add User Story 2 for low-usage distinction.
3. Add User Story 3 for shareable snapshots and JSON/file outputs.
4. Finish with polish and end-to-end validation.

### Parallel Team Strategy

1. One developer completes Setup and Foundational tasks.
2. After User Story 1 is stable, one developer can handle low-usage distinction while another handles JSON/file snapshot support.
3. Rejoin for snapshot refresh and final quickstart validation.

---

## Notes

- `[P]` means the task is parallelizable because it touches different files or has no incomplete dependency.
- `[US1]`, `[US2]`, and `[US3]` map tasks directly to the three user stories in the specification.
- The task list assumes integration tests are part of the implementation because deterministic fixture-based validation was explicitly requested.
- Keep the CLI Bash-first and avoid adding nonessential runtime dependencies.