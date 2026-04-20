# Tasks: Redis Database Memory Accounting

**Input**: Design documents from `/specs/002-redis-memory-usage/`
**Prerequisites**: plan.md, spec.md, research.md, data-model.md, quickstart.md, contracts/cli-contract.md

**Tests**: Integration tests are included because the specification explicitly requires deterministic fixture-based validation, isolated Docker-backed Redis execution for Redis-dependent tests, and user-story-level independent verification.

**Organization**: Tasks are grouped by user story so each story can be implemented and tested independently while preserving the single production script architecture.

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: Create the single-script CLI layout and deterministic isolated-fixture assets.

- [x] T001 Create the repository layout for scripts/, dev/, tests/integration/, and tests/fixtures/ in scripts/, dev/, tests/integration/, and tests/fixtures/
- [x] T002 Create the executable production script scaffold in scripts/redis-memory-report.sh
- [x] T003 [P] Create deterministic isolated-fixture seed definitions in tests/fixtures/seed-data.sh, including a visible database scenario that can become unmeasurable during collection
- [x] T004 [P] Create the Markdown snapshot placeholder in tests/fixtures/expected-report.md
- [x] T005 [P] Create the JSON snapshot placeholder in tests/fixtures/expected-report.json

---

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: Build the shared isolated Docker fixture lifecycle and CLI scaffolding that every user story depends on.

**⚠️ CRITICAL**: No user story work can begin until this phase is complete.

- [x] T006 [P] Implement the isolated Docker fixture startup flow in dev/redis-fixture-up.sh
- [x] T007 [P] Implement the isolated Docker fixture teardown flow in dev/redis-fixture-down.sh
- [x] T008 Implement deterministic isolated-fixture seeding from tests/fixtures/seed-data.sh in dev/redis-fixture-seed.sh, including setup for a visible database whose data can be removed before measurement
- [x] T009 Implement usage text, argument normalization, and baseline exit-code scaffolding in scripts/redis-memory-report.sh

**Checkpoint**: Foundation ready. User story implementation can now proceed.

---

## Phase 3: User Story 1 - View Memory Usage by Database (Priority: P1) 🎯 MVP

**Goal**: Deliver the core per-database memory report with visible-database discovery, positive and negative selector validation, password-source precedence, exact and sampled collection, throttle-mode behavior, explicit connection options, and fail-fast runtime validation.

**Independent Test**: Start the isolated deterministic Docker Redis fixture, run the script against multiple populated databases, and confirm the Markdown report shows one row per visible database, accepts valid selectors through `--db` and `--db-range`, resolves passwords with `--password-env` precedence over `REDISCLI_AUTH`, and exhibits the required metadata, failure behavior, sampled/full-throttle behavior, timeout handling, and partial-output handling.

### Tests for User Story 1

- [x] T010 [P] [US1] Create integration test for default Markdown output, speed-limited batch trace validation, and partial-output handling with timestamp, instance label, and required execution metadata in tests/integration/markdown_report_test.sh
- [x] T011 [P] [US1] Create integration test for sampled execution with authoritative --sample-size in tests/integration/sampled_report_test.sh
- [x] T012 [P] [US1] Create integration test for valid selector acceptance across single index, range, set, and alias forms in tests/integration/valid_db_selector_test.sh
- [x] T013 [P] [US1] Create integration test for invalid selector rejection returning exit code 2 in tests/integration/invalid_db_selector_test.sh
- [x] T014 [P] [US1] Create integration test for `--password-env` precedence and `REDISCLI_AUTH` fallback in tests/integration/password_resolution_test.sh
- [x] T015 [P] [US1] Create integration test for missing-tool preflight failure returning exit code 3 in tests/integration/missing_tool_test.sh
- [x] T016 [P] [US1] Create integration test for old redis-cli preflight failure returning exit code 3 in tests/integration/redis_cli_version_test.sh
- [x] T017 [P] [US1] Create integration test for full-throttle metadata in tests/integration/full_throttle_test.sh
- [x] T018 [P] [US1] Create integration test for Redis connection or authentication failure returning exit code 4 in tests/integration/redis_connection_failure_test.sh
- [x] T019 [P] [US1] Create integration test for `--timeout` parsing and default timeout behavior in tests/integration/timeout_option_test.sh

### Implementation for User Story 1

- [x] T020 [US1] Implement runtime whitelist checks and redis-cli minimum-version validation with exit code 3 in scripts/redis-memory-report.sh
- [x] T021 [US1] Implement connection option handling for `--host`, `--port`, `--user`, `--password-env`, and `--timeout` plus Redis-side failure mapping to exit code 4 in scripts/redis-memory-report.sh
- [x] T022 [US1] Implement password-source resolution precedence from `--password-env` to `REDISCLI_AUTH` in scripts/redis-memory-report.sh
- [x] T023 [US1] Implement visible database discovery and `--db`/`--db-range` selector validation for valid and invalid forms with exit code 2 in scripts/redis-memory-report.sh
- [x] T024 [US1] Implement exact and sampled per-database collection with 100-item batches and 10ms pauses in scripts/redis-memory-report.sh
- [x] T025 [US1] Implement Markdown rendering with required execution metadata, unavailable handling, and inspected-database reporting in scripts/redis-memory-report.sh
- [x] T026 [US1] Implement partial-report behavior and operator-facing failure-category messages in scripts/redis-memory-report.sh
- [x] T027 [US1] Refresh the deterministic MVP Markdown snapshot in tests/fixtures/expected-report.md

**Checkpoint**: User Story 1 should now be independently functional and testable as the MVP.

---

## Phase 4: User Story 2 - Detect Unused or Nearly Empty Databases (Priority: P2)

**Goal**: Make low-usage databases clearly distinguishable by stable ranking and explicit highest/lowest identification.

**Independent Test**: Run the script against the isolated deterministic Docker fixture and confirm a reliably low-usage database is easy to identify without consulting raw Redis diagnostics.

### Tests for User Story 2

- [x] T028 [P] [US2] Create integration test for low-usage database distinction in tests/integration/low_usage_report_test.sh

### Implementation for User Story 2

- [x] T029 [US2] Adjust deterministic low-usage data in tests/fixtures/seed-data.sh after T028 defines the failing distinction case
- [x] T030 [US2] Implement stable ranking plus highest/lowest database identification in scripts/redis-memory-report.sh
- [x] T031 [US2] Refresh the Markdown snapshot with low-usage ordering cues in tests/fixtures/expected-report.md

**Checkpoint**: User Stories 1 and 2 should both work independently, with low-usage databases clearly distinguishable.

---

## Phase 5: User Story 3 - Capture a Shareable Snapshot (Priority: P3)

**Goal**: Produce shareable point-in-time snapshots with timestamp, optional instance label, explicit format flags, Markdown-as-default behavior, file output support, and explicit output-write failure handling.

**Independent Test**: Generate Markdown and JSON output to stdout and to a file against the isolated deterministic Docker fixture, and confirm the snapshot includes the timestamp, optional instance label, required execution metadata, correct `databases inspected`, default Markdown behavior, mutually exclusive format validation, output-write failure exit code `5`, and one-shot exit behavior.

### Tests for User Story 3

- [x] T032 [P] [US3] Create integration test for format flags, Markdown default, and conflicting format validation in tests/integration/format_options_test.sh
- [x] T033 [P] [US3] Create integration test for JSON snapshot output with timestamp, instance label, and required execution metadata in tests/integration/json_report_test.sh
- [x] T034 [P] [US3] Create integration test for file output routing in tests/integration/file_output_test.sh
- [x] T035 [P] [US3] Create integration test for output-write failure returning exit code 5 in tests/integration/output_write_failure_test.sh
- [x] T036 [P] [US3] Create integration test that the command writes the requested output and exits immediately in tests/integration/one_shot_exit_test.sh

### Implementation for User Story 3

- [x] T037 [US3] Implement explicit `--markdown` and `--json` flag handling, default Markdown selection, and mutual-exclusion validation in scripts/redis-memory-report.sh
- [x] T038 [US3] Implement ISO 8601 timestamp and optional instance-label metadata in scripts/redis-memory-report.sh
- [x] T039 [US3] Implement JSON rendering with required execution metadata, unavailable handling, and inspected-database reporting in scripts/redis-memory-report.sh
- [x] T040 [US3] Implement stdout/file output routing plus exit code 5 output-write failure handling in scripts/redis-memory-report.sh
- [x] T041 [US3] Implement one-shot exit after successful output delivery in scripts/redis-memory-report.sh
- [x] T042 [US3] Refresh the deterministic JSON snapshot in tests/fixtures/expected-report.json

**Checkpoint**: All user stories should now be independently functional, including shareable snapshots.

---

## Phase 6: Polish & Cross-Cutting Concerns

**Purpose**: Finalize documentation and run the full validation workflow across all stories.

- [x] T043 [P] Update the isolated Docker validation workflow and report examples in specs/002-redis-memory-usage/quickstart.md
- [x] T044 Run the isolated deterministic Docker validation workflow across tests/integration/markdown_report_test.sh, tests/integration/sampled_report_test.sh, tests/integration/valid_db_selector_test.sh, tests/integration/invalid_db_selector_test.sh, tests/integration/password_resolution_test.sh, tests/integration/missing_tool_test.sh, tests/integration/redis_cli_version_test.sh, tests/integration/full_throttle_test.sh, tests/integration/redis_connection_failure_test.sh, tests/integration/timeout_option_test.sh, tests/integration/low_usage_report_test.sh, tests/integration/format_options_test.sh, tests/integration/json_report_test.sh, tests/integration/file_output_test.sh, tests/integration/output_write_failure_test.sh, and tests/integration/one_shot_exit_test.sh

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
- Fixture, Docker-isolation, and snapshot updates should be completed before final story validation.
- The single production script in scripts/redis-memory-report.sh remains the only runtime implementation target.
- When a story needs fixture refinement, the failing test should establish the target behavior before the fixture is adjusted to support deterministic validation.

### Parallel Opportunities

- `T003`, `T004`, `T005`, `T006`, and `T007` can run in parallel during setup and foundation.
- All User Story 1 test tasks (`T010` to `T019`) can run in parallel.
- User Story 2 fixture refinement (`T029`) starts after the failing distinction test (`T028`) establishes the target behavior.
- User Story 3 test tasks (`T032` to `T036`) can run in parallel.
- `T043` can run while final validation planning for `T044` is prepared.

---

## Parallel Example: User Story 1

```bash
# Launch the core User Story 1 test work together:
Task: "Create integration test for default Markdown output, speed-limited batch trace validation, and partial-output handling in tests/integration/markdown_report_test.sh"
Task: "Create integration test for sampled execution with authoritative --sample-size in tests/integration/sampled_report_test.sh"
Task: "Create integration test for valid selector acceptance across single index, range, set, and alias forms in tests/integration/valid_db_selector_test.sh"
Task: "Create integration test for invalid selector rejection returning exit code 2 in tests/integration/invalid_db_selector_test.sh"
Task: "Create integration test for --password-env precedence and REDISCLI_AUTH fallback in tests/integration/password_resolution_test.sh"
Task: "Create integration test for missing-tool preflight failure returning exit code 3 in tests/integration/missing_tool_test.sh"
Task: "Create integration test for old redis-cli preflight failure returning exit code 3 in tests/integration/redis_cli_version_test.sh"
Task: "Create integration test for full-throttle metadata in tests/integration/full_throttle_test.sh"
Task: "Create integration test for Redis connection or authentication failure returning exit code 4 in tests/integration/redis_connection_failure_test.sh"
Task: "Create integration test for --timeout parsing and default timeout behavior in tests/integration/timeout_option_test.sh"
```

---

## Parallel Example: User Story 2

```bash
# Sequence the User Story 2 preparation work:
Task: "Create integration test for low-usage database distinction in tests/integration/low_usage_report_test.sh"
Task: "Adjust deterministic low-usage fixture data in tests/fixtures/seed-data.sh after the test defines the target distinction"
```

---

## Parallel Example: User Story 3

```bash
# Launch the User Story 3 test work together:
Task: "Create integration test for format flags, Markdown default, and conflicting format validation in tests/integration/format_options_test.sh"
Task: "Create integration test for JSON snapshot output with timestamp, instance label, and required execution metadata in tests/integration/json_report_test.sh"
Task: "Create integration test for file output routing in tests/integration/file_output_test.sh"
Task: "Create integration test for output-write failure returning exit code 5 in tests/integration/output_write_failure_test.sh"
Task: "Create integration test that the command writes the requested output and exits immediately in tests/integration/one_shot_exit_test.sh"
```

---

## Implementation Strategy

### MVP First (User Story 1 Only)

1. Complete Phase 1: Setup.
2. Complete Phase 2: Foundational.
3. Complete Phase 3: User Story 1.
4. Validate the Markdown report, sampled mode, valid and invalid selector handling, password-source precedence, missing-tool failures, old-version failures, timeout handling, Redis/authentication failure exit code 4, full-throttle behavior, and isolated Docker fixture execution.
5. Stop there if only the MVP is needed.

### Incremental Delivery

1. Deliver User Story 1 for core per-database visibility, explicit connection options, selector acceptance, password-source precedence, and runtime safety checks.
2. Add User Story 2 for low-usage distinction.
3. Add User Story 3 for shareable Markdown/JSON snapshots, explicit format flags, file output, and output-write failure handling.
4. Finish with documentation refresh and full deterministic validation in the isolated Docker fixture.

### Parallel Team Strategy

1. One developer completes Setup and Foundational tasks.
2. After User Story 1 is stable, one developer can implement User Story 2 while another handles User Story 3.
3. Rejoin for snapshot refresh, quickstart updates, and final validation.

---

## Notes

- `[P]` marks tasks that can run in parallel because they touch different files or have no incomplete dependency.
- `[US1]`, `[US2]`, and `[US3]` map tasks directly to the specification's user stories.
- The task list intentionally keeps all production logic in scripts/redis-memory-report.sh.
- Any test that depends on live Redis must execute only through the isolated Docker fixture workflow.
- Connection and authentication failures that prevent report generation must be validated as exit code `4` behavior.
- Output-write failures that prevent delivery must be validated as exit code `5` behavior.
- Explicit format selection must be validated through `--markdown`, `--json`, default Markdown behavior, and conflicting-flag rejection.
- Avoid introducing any runtime dependency outside `bash`, `redis-cli`, `sed`, `mktemp`, `sort`, `timeout`, `cut`, and `tail`.