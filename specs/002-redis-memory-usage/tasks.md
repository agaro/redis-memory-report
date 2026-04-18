# Tasks: Redis Database Memory Accounting

**Input**: Design documents from `/specs/002-redis-memory-usage/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, quickstart.md, contracts/cli-contract.md

**Tests**: Integration tests are included because the specification explicitly requires deterministic fixture-based validation and user-story-level independent verification.

**Organization**: Tasks are grouped by user story so each story can be implemented and tested independently while preserving the single production script architecture.

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Create the single-script CLI layout and deterministic fixture artifacts.

- [ ] T001 Create the repository layout for scripts/, dev/, tests/integration/, and tests/fixtures/
- [ ] T002 Create the executable production script scaffold in scripts/redis-memory-report.sh
- [ ] T003 [P] Create deterministic fixture seed definitions in tests/fixtures/seed-data.sh
- [ ] T004 [P] Create the Markdown snapshot placeholder in tests/fixtures/expected-report.md
- [ ] T005 [P] Create the JSON snapshot placeholder in tests/fixtures/expected-report.json

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Build the shared fixture lifecycle and CLI scaffolding that every user story depends on.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

- [ ] T006 [P] Implement the Docker fixture startup flow in dev/redis-fixture-up.sh
- [ ] T007 [P] Implement the Docker fixture teardown flow in dev/redis-fixture-down.sh
- [ ] T008 Implement deterministic fixture seeding from tests/fixtures/seed-data.sh in dev/redis-fixture-seed.sh
- [ ] T009 Implement usage text, argument normalization, and exit-code scaffolding in scripts/redis-memory-report.sh

**Checkpoint**: Foundation ready. User story implementation can now proceed.

---

## Phase 3: User Story 1 - View Memory Usage by Database (Priority: P1) 🎯 MVP

**Goal**: Deliver the core per-database memory report with visible-database discovery, selector validation, exact and sampled collection, throttle-mode behavior, and fail-fast runtime validation.

**Independent Test**: Start the deterministic Redis fixture, run the script against multiple populated databases, and confirm the Markdown report shows one row per visible database, correct report metadata, correct failure behavior, and correct sampled/full-throttle behavior.

### Tests for User Story 1

- [ ] T010 [P] [US1] Create integration test for default Markdown output and speed-limited batch trace validation in tests/integration/markdown_report_test.sh
- [ ] T011 [P] [US1] Create integration test for sampled execution with authoritative --sample-size in tests/integration/sampled_report_test.sh
- [ ] T012 [P] [US1] Create integration test for invalid selector rejection in tests/integration/invalid_db_selector_test.sh
- [ ] T013 [P] [US1] Create integration test for missing-tool preflight failure in tests/integration/missing_tool_test.sh
- [ ] T014 [P] [US1] Create integration test for old redis-cli preflight failure in tests/integration/redis_cli_version_test.sh
- [ ] T015 [P] [US1] Create integration test for full-throttle metadata in tests/integration/full_throttle_test.sh

### Implementation for User Story 1

- [ ] T016 [US1] Implement runtime whitelist checks and redis-cli minimum-version validation in scripts/redis-memory-report.sh
- [ ] T017 [US1] Implement visible database discovery and --db/--db-range selector validation in scripts/redis-memory-report.sh
- [ ] T018 [US1] Implement exact and sampled per-database collection with 100-item batches and 10ms pauses in scripts/redis-memory-report.sh
- [ ] T019 [US1] Implement Markdown rendering with sample, throttle, batch, and inspected-database metadata in scripts/redis-memory-report.sh
- [ ] T020 [US1] Implement incomplete-measurement messaging and clear validation failures in scripts/redis-memory-report.sh
- [ ] T021 [US1] Refresh the deterministic MVP Markdown snapshot in tests/fixtures/expected-report.md

**Checkpoint**: User Story 1 should now be independently functional and testable as the MVP.

---

## Phase 4: User Story 2 - Detect Unused or Nearly Empty Databases (Priority: P2)

**Goal**: Make low-usage databases clearly distinguishable by stable ranking and explicit highest/lowest identification.

**Independent Test**: Run the script against the deterministic fixture and confirm a reliably low-usage database is easy to identify without consulting raw Redis diagnostics.

### Tests for User Story 2

- [ ] T022 [P] [US2] Create integration test for low-usage database distinction in tests/integration/low_usage_report_test.sh

### Implementation for User Story 2

- [ ] T023 [P] [US2] Adjust deterministic low-usage fixture data in tests/fixtures/seed-data.sh
- [ ] T024 [US2] Implement stable ranking plus highest/lowest database identification in scripts/redis-memory-report.sh
- [ ] T025 [US2] Refresh the Markdown snapshot with low-usage ordering cues in tests/fixtures/expected-report.md

**Checkpoint**: User Stories 1 and 2 should both work independently, with low-usage databases clearly distinguishable.

---

## Phase 5: User Story 3 - Capture a Shareable Snapshot (Priority: P3)

**Goal**: Produce shareable point-in-time snapshots with timestamp, optional instance label, JSON output, and file output support.

**Independent Test**: Generate JSON output to stdout and to a file, and confirm the snapshot includes the timestamp, optional instance label, and execution metadata needed for sharing.

### Tests for User Story 3

- [ ] T026 [P] [US3] Create integration test for JSON snapshot output with timestamp and instance label in tests/integration/json_report_test.sh
- [ ] T027 [P] [US3] Create integration test for file output routing in tests/integration/file_output_test.sh

### Implementation for User Story 3

- [ ] T028 [US3] Implement ISO 8601 timestamp and optional instance-label metadata in scripts/redis-memory-report.sh
- [ ] T029 [US3] Implement JSON rendering and stdout/file output routing in scripts/redis-memory-report.sh
- [ ] T030 [US3] Refresh the deterministic JSON snapshot in tests/fixtures/expected-report.json

**Checkpoint**: All user stories should now be independently functional, including shareable snapshots.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Finalize documentation and run the full validation workflow across all stories.

- [ ] T031 [P] Update the validation workflow and report examples in specs/002-redis-memory-usage/quickstart.md
- [ ] T032 Run the deterministic validation workflow across tests/integration/markdown_report_test.sh, tests/integration/sampled_report_test.sh, tests/integration/invalid_db_selector_test.sh, tests/integration/missing_tool_test.sh, tests/integration/redis_cli_version_test.sh, tests/integration/full_throttle_test.sh, tests/integration/low_usage_report_test.sh, tests/integration/json_report_test.sh, and tests/integration/file_output_test.sh

---

## Dependencies & Execution Order

### Phase Dependencies

- **Setup (Phase 1)**: No dependencies and can start immediately.
- **Foundational (Phase 2)**: Depends on Setup completion and blocks all user stories.
- **User Story 1 (Phase 3)**: Depends on Foundational completion and delivers the MVP.
- **User Story 2 (Phase 4)**: Depends on User Story 1 because low-usage distinction builds on the core report.
- **User Story 3 (Phase 5)**: Depends on User Story 1 because shareable snapshot output builds on the core report.
- **Polish (Phase 6)**: Depends on completion of the desired user stories.

### User Story Dependencies

- **User Story 1 (P1)**: Starts after Phase 2 and has no dependency on other stories.
- **User Story 2 (P2)**: Starts after User Story 1 is working.
- **User Story 3 (P3)**: Starts after User Story 1 is working and can proceed in parallel with User Story 2.

### Within Each User Story

- Tests must be written before implementation and should fail before code changes begin.
- Fixture and snapshot updates should be completed before final story validation.
- The single production script in scripts/redis-memory-report.sh remains the only runtime implementation target.

### Parallel Opportunities

- `T003`, `T004`, `T005`, `T006`, and `T007` can run in parallel during setup and foundation.
- All User Story 1 test tasks (`T010` to `T015`) can run in parallel.
- User Story 2 fixture work (`T023`) can run in parallel with its test task (`T022`).
- User Story 3 test tasks (`T026`, `T027`) can run in parallel.
- `T031` can run while final validation planning for `T032` is prepared.

---

## Parallel Example: User Story 1

```bash
# Launch the core User Story 1 test work together:
Task: "Create integration test for default Markdown output and speed-limited batch trace validation in tests/integration/markdown_report_test.sh"
Task: "Create integration test for sampled execution with authoritative --sample-size in tests/integration/sampled_report_test.sh"
Task: "Create integration test for invalid selector rejection in tests/integration/invalid_db_selector_test.sh"
Task: "Create integration test for missing-tool preflight failure in tests/integration/missing_tool_test.sh"
Task: "Create integration test for old redis-cli preflight failure in tests/integration/redis_cli_version_test.sh"
Task: "Create integration test for full-throttle metadata in tests/integration/full_throttle_test.sh"
```

---

## Parallel Example: User Story 2

```bash
# Launch the User Story 2 preparation work together:
Task: "Create integration test for low-usage database distinction in tests/integration/low_usage_report_test.sh"
Task: "Adjust deterministic low-usage fixture data in tests/fixtures/seed-data.sh"
```

---

## Parallel Example: User Story 3

```bash
# Launch the User Story 3 test work together:
Task: "Create integration test for JSON snapshot output with timestamp and instance label in tests/integration/json_report_test.sh"
Task: "Create integration test for file output routing in tests/integration/file_output_test.sh"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup.
2. Complete Phase 2: Foundational.
3. Complete Phase 3: User Story 1.
4. Validate the Markdown report, sampled mode, selector failures, missing-tool failures, old-version failures, and full-throttle behavior.
5. Stop there if only the MVP is needed.

### Incremental Delivery

1. Deliver User Story 1 for core per-database visibility and runtime safety checks.
2. Add User Story 2 for low-usage distinction.
3. Add User Story 3 for shareable JSON snapshots and file output.
4. Finish with documentation refresh and full deterministic validation.

### Parallel Team Strategy

1. One developer completes Setup and Foundational tasks.
2. After User Story 1 is stable, one developer can implement User Story 2 while another handles User Story 3.
3. Rejoin for snapshot refresh, quickstart updates, and final validation.

---

## Notes

- `[P]` marks tasks that can run in parallel because they touch different files or have no incomplete dependency.
- `[US1]`, `[US2]`, and `[US3]` map tasks directly to the specification's user stories.
- The task list intentionally keeps all production logic in scripts/redis-memory-report.sh.
- Avoid introducing any runtime dependency outside `bash`, `redis-cli`, `sed`, `mktemp`, `sort`, `timeout`, `cut`, and `tail`.