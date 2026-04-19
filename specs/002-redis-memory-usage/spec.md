# Feature Specification: Redis Database Memory Accounting

**Feature Branch**: `[002-redis-memory-usage]`  
**Created**: 2026-04-17  
**Status**: Draft  
**Input**: User description: "contabilizar a memória usada pelas bases em uma instância Redis"

## Clarifications

### Session 2026-04-18

- Q: How should the system behave when a Redis instance is too large for timely full collection or is under intense or critical use? → A: The system must offer a per-database sampling mode that estimates total memory usage and clearly marks the result as estimated.
- Q: How should the system determine which logical databases are included before generating the report? → A: The system considers only logical databases with data visible at collection time.
- Q: Should the operator be able to limit collection to a database selector? → A: The system allows an optional database selector to limit collection scope.
- Q: How should the optional database selector be interpreted? → A: The selector uses actual Redis logical database indexes.
- Q: How should the system behave when the requested database selector is invalid or does not include visible databases? → A: The system rejects the request with an error.
- Q: How should collection throttle modes be exposed to the operator? → A: The system exposes only two modes: `speed limited` by default and an explicit `--full-throttle` mode that reports as `full throttled`.
- Q: How is sampled analysis activated? → A: Sampled analysis is activated implicitly when the operator provides `--sample-size`.
- Q: How should database selection be exposed? → A: `--db-range` is an alias for `--db` and accepts a single database, a continuous range, or a comma-separated non-contiguous set.
- Q: How should the report present its human-facing output? → A: The report uses American English and, in Markdown, the table headers are `DB Index`, `Keys`, `bytes`, and `Memory (HU)` without a `Status` column, while `Sample` and `Sample Size` appear in the report header.
- Q: Which external runtime dependencies are acceptable for the production program? → A: In production, the program may depend only on `bash`, `redis-cli`, `sed`, `mktemp`, `sort`, `timeout`, `cut`, and `tail`.
- Q: How should the production code be organized across scripts? → A: All production logic must live in a single executable script file; auxiliary scripts are restricted to tests, fixture setup, and development support.
- Q: Which external command-line tools are allowed at production runtime? → A: Beyond `bash`, the production runtime may invoke only `redis-cli`, `sed`, `mktemp`, `sort`, `timeout`, `cut`, and `tail`.
- Q: How should runtime dependency validation behave before collection starts? → A: The program must fail fast with a clear operator-facing message when any required whitelisted tool is missing or when `redis-cli` is older than the supported minimum version.
- Q: What are the concrete operating parameters of `speed limited` mode? → A: `Speed limited` mode processes at most 100 items per batch and sleeps for 10ms between batches.
- Q: How should `--sample-size` be interpreted? → A: The operator defines `--sample-size` arbitrarily, and the provided value is treated as the sufficient sampling threshold for that request.

### Session 2026-04-19

- Q: In throttle-related wording, how should batch-size and block-size language be interpreted? → A: `Batch` and `block` are synonymous, and the default speed-limited batch size is 100 items with a 10ms pause between batches.
- Q: Is the program a continuous process or a one-shot command? → A: The program is a one-shot command that emits output according to the selected options and then exits.
- Q: How should success criteria handle the prior under-1-minute target? → A: The time-based success criterion is removed and replaced by explicitly testable behavioral criteria only.
- Q: How should the system behave when a visible database becomes unmeasurable during collection? → A: The system must still emit a partial report, mark the affected visible database as unavailable, and include the reason for the incomplete measurement.
- Q: How should the system behave when the target Redis instance is unreachable or the provided authentication is invalid? → A: The system must stop without generating a report, show a clear operator-facing connection or authentication failure, and return the CLI failure result defined for Redis command execution failure.

## User Scenarios & Testing *(mandatory)*

### User Story 1 - View Memory Usage by Database (Priority: P1)

As an operator, I want to see how much memory each logical database is using in a Redis instance so that I can identify which database is consuming the most capacity.

**Why this priority**: This is the core outcome of the feature. Without a per-database memory breakdown, there is no usable insight for capacity analysis or incident investigation.

**Independent Test**: Can be fully tested by selecting a Redis instance with more than one populated logical database and confirming that the feature returns a memory value for each database plus a clear ranking or comparison.

**Acceptance Scenarios**:

1. **Given** a Redis instance with multiple logical databases containing data, **When** an operator requests memory accounting, **Then** the system shows the current memory used by each logical database with data visible at collection time.
2. **Given** memory usage values are available for multiple databases, **When** the operator reviews the result, **Then** the system presents the values in a way that makes the highest-consuming databases easy to identify.
3. **Given** a Redis instance is too large for timely full collection or is under intense or critical use, **When** the operator provides `--sample-size`, **Then** the system returns a per-database estimated memory result and clearly marks it as an estimate.
4. **Given** an operator provides a database selector, **When** memory accounting is generated, **Then** the system limits the result to the visible databases whose Redis indexes match the requested selector.
5. **Given** an operator provides a database selector that is invalid or does not include any visible database, **When** memory accounting is requested, **Then** the system rejects the request and returns a clear validation error instead of generating a report.
6. **Given** an operator runs memory accounting without overriding the throttle mode, **When** the system collects Redis data, **Then** it uses `speed limited` mode by default to reduce Redis resource consumption by slowing collection or transferring smaller data blocks.
7. **Given** an operator explicitly selects `--full-throttle`, **When** memory accounting is requested, **Then** the system runs without the speed-limited restrictions on collection speed and transferred block size.
8. **Given** an operator explicitly selects `--full-throttle`, **When** memory accounting is requested, **Then** the system reports the throttle mode as `full throttled`.
9. **Given** an operator generates a Markdown report, **When** the result is displayed, **Then** the table headers use American English column names and omit a `Status` column.
10. **Given** an operator generates any report in one execution, **When** the result is displayed, **Then** `Sample` and `Sample Size` appear in the report header rather than as table columns.
11. **Given** the production program is executed in a supported Linux environment, **When** runtime dependencies are resolved, **Then** the program relies only on `bash`, `redis-cli`, `sed`, `mktemp`, `sort`, `timeout`, `cut`, and `tail`.
12. **Given** the production implementation is reviewed, **When** an operator or maintainer inspects the source, **Then** all production logic is contained in a single executable script file and auxiliary scripts are limited to tests or development support.
13. **Given** a required runtime tool is unavailable on the host, **When** the operator starts the program, **Then** the program fails before collection begins and reports which required tool is missing.
14. **Given** the available `redis-cli` version is older than the supported minimum, **When** the operator starts the program, **Then** the program fails before collection begins and reports that `redis-cli` must be upgraded.
15. **Given** the target Redis instance cannot be reached or the provided authentication is invalid, **When** the operator starts the program, **Then** the program stops without generating a report, explains the connection or authentication failure, and returns the expected Redis command execution failure result.
16. **Given** the operator runs memory accounting in `speed limited` mode, **When** the system scans database keys, **Then** it processes at most 100 items per batch and waits 10ms between batches.
17. **Given** the operator provides `--sample-size`, **When** sampled analysis starts, **Then** the system treats the provided value as the sampling threshold for that request instead of replacing it with an automatically derived threshold.
18. **Given** a logical database is visible when scope discovery starts but its data disappears before memory measurement completes, **When** the report is generated, **Then** the system still emits the partial report, marks that database as unavailable, and explains the reason.
19. **Given** the program finishes a requested collection, **When** the requested output has been written to stdout or to the selected file path, **Then** the program exits instead of remaining in a continuous execution mode.

---

### User Story 2 - Detect Unused or Nearly Empty Databases (Priority: P2)

As an operator, I want to identify databases with low memory usage among the databases currently containing visible data so that I can review whether they are still needed.

**Why this priority**: After the primary visibility is in place, the next most valuable use is finding databases that can be cleaned up or deprioritized.

**Independent Test**: Can be fully tested by using an instance where at least one visible database has minimal memory usage and verifying that the result clearly distinguishes it from the rest.

**Acceptance Scenarios**:

1. **Given** a Redis instance where one or more visible databases have minimal memory usage, **When** memory accounting is generated, **Then** those databases appear with low usage and are distinguishable from higher-consumption databases.

---

### User Story 3 - Capture a Shareable Snapshot (Priority: P3)

As an operator, I want a point-in-time memory snapshot for the databases included in a Redis memory accounting request so that I can compare operational states across checks and communicate findings with the team.

**Why this priority**: A snapshot supports troubleshooting and collaboration, but it depends on the base accounting result already being available.

**Independent Test**: Can be fully tested by generating a memory accounting result and confirming that it includes the measurement timestamp and, when provided, the instance label.

**Acceptance Scenarios**:

1. **Given** an operator generates a memory accounting report, **When** the report is displayed or exported for review, **Then** it includes the measurement timestamp and, when provided, the instance label.

### Edge Cases

- What happens when the Redis instance has only one logical database with data? The system still reports that database's memory usage and does not depend on multiple populated databases to produce a result.
- How does the system handle logical databases with no visible keys at collection time? The system omits them from the report because only databases with visible data are included.
- What happens when the Redis instance is reachable but memory usage cannot be determined for one or more databases? The system flags the affected database entries as unavailable and explains that the accounting is incomplete.
- What happens when a database is visible during discovery but its keys disappear before measurement completes? The system still emits the partial report, marks that database as unavailable, and explains the incomplete measurement reason.
- What happens when the Redis instance contains a large number of logical databases? The system still returns a complete per-database accounting result without truncating any database from the report.
- What happens when full collection would take too long or impose unacceptable load on a busy or critical Redis instance? The system allows sampled collection per database when `--sample-size` is provided, returns estimated memory usage, and identifies the result as sampled rather than exact.
- What happens when the operator provides a database selector? The system restricts collection to the requested Redis database indexes and omits visible databases outside that selection.
- What happens when the operator provides an invalid selector or one that matches no visible database? The system rejects the request and informs the operator that the requested selector cannot produce a valid report.
- What happens when the operator does not choose a collection throttle mode? The system defaults to `speed limited` mode.
- What happens when the operator explicitly chooses `--full-throttle`? The system removes the default speed-limited batch-size limit and the 10ms pause between batches for that request and reports the throttle mode as `full throttled`.
- What happens if a required production runtime tool is missing? The program fails before collection starts and identifies the missing tool in a clear operator-facing message.
- What happens if `redis-cli` is present but older than the supported minimum version? The program fails before collection starts and tells the operator that `redis-cli` must be upgraded.
- What happens when the target Redis instance is unreachable or the provided authentication is invalid? The program stops without generating a report, explains the connection or authentication failure, and returns the Redis command execution failure result for the request.
- What happens when the operator runs in `speed limited` mode? The system limits collection to batches of 100 items and waits 10ms between batches.
- What happens if the operator chooses an arbitrarily small or large `--sample-size`? The system treats the provided value as the sampling threshold for that request rather than recalculating a different threshold.
- What happens when the report output has been generated? The program exits after writing the requested output instead of continuing to run.
- What happens if maintainers want to move production logic into helper scripts? That is out of bounds for the production runtime; helper scripts are limited to testing, fixture setup, and development support.

## Requirements *(mandatory)*

### Functional Requirements

- **FR-001**: System MUST allow an operator to request memory accounting for a specific Redis instance.
- **FR-002**: System MUST produce a point-in-time memory usage value for each logical database with visible data in the selected Redis instance, using full measurement by default or sampled estimation when `--sample-size` is explicitly provided.
- **FR-003**: System MUST present per-database memory usage in a format that allows operators to compare databases within the same instance.
- **FR-004**: System MUST identify which logical databases have the highest and lowest memory usage within the reported instance.
- **FR-005**: System MUST include the measurement timestamp and, when provided, the instance label with each generated accounting result.
- **FR-006**: System MUST determine the report scope automatically from the logical databases with visible data at collection time before generating the result.
- **FR-006a**: System MUST allow the operator to optionally provide a database selector to limit the collection scope before generating the report.
- **FR-006b**: System MUST accept the selector through `--db` and through the alias `--db-range`.
- **FR-006c**: System MUST support a selector syntax that accepts a single database index, a continuous range, or a comma-separated non-contiguous set of database indexes.
- **FR-006d**: System MUST reject the request with a clear validation error when an optional selector is invalid or does not include any logical database with visible data.
- **FR-007**: System MUST indicate when memory accounting is incomplete or unavailable for any database and provide a clear reason to the operator.
- **FR-007a**: System MUST still emit the partial report when a visible database becomes unmeasurable during collection and MUST mark the affected database as unavailable with the reason.
- **FR-008**: Users MUST be able to review a complete accounting result without needing access to raw Redis internals.
- **FR-009**: System MUST preserve each accounting result at stdout/file long enough for the operator to review or share it during the same operational workflow.
- **FR-010**: System MUST activate sampled collection when `--sample-size` is provided for Redis instances where full collection is too slow or unsuitable due to intense or critical usage.
- **FR-010a**: System MUST treat the operator-provided `--sample-size` value as the sampling threshold for that request rather than deriving a different threshold automatically.
- **FR-011**: System MUST clearly distinguish estimated sampled results from exact full-collection results for each generated accounting report.
- **FR-012**: System MUST run in `speed limited` mode by default, reducing Redis resource consumption by slowing collection activity or transferring smaller data blocks.
- **FR-012a**: System MUST limit `speed limited` collection to batches of at most 100 items and MUST wait 10ms between batches.
- **FR-013**: System MUST provide an explicit `--full-throttle` mode that disables the default `speed limited` batch-size limit and the 10ms wait between batches for the request.
- **FR-014**: System MUST make the chosen throttle mode visible to the operator for each request.
- **FR-015**: System MUST produce human-facing report text in American English.
- **FR-016**: System MUST use the Markdown table headers `DB Index`, `Keys`, `bytes`, and `Memory (HU)` and MUST NOT include a `Status` column.
- **FR-017**: System MUST include `Sample` and `Sample Size` in the report header for each execution.
- **FR-018**: System MUST present the databases inspected in the report as the actual database indexes analyzed, not merely the raw selector supplied by the operator.
- **FR-019**: System MUST expose the optional instance label through `--instance-label`.
- **FR-020**: System MUST require only `bash`, `redis-cli`, `sed`, `mktemp`, `sort`, `timeout`, `cut`, and `tail` as external runtime dependencies in production.
- **FR-020a**: System MUST validate before collection that every required runtime dependency is available and MUST fail with a clear operator-facing message if any required tool is missing.
- **FR-020b**: System MUST validate before collection that `redis-cli` meets the supported minimum version and MUST fail with a clear operator-facing message when it does not.
- **FR-020c**: System MUST stop without generating a report when the target Redis instance is unreachable or the provided authentication is invalid, and MUST surface a clear operator-facing connection or authentication failure result for the request.
- **FR-021**: System MUST implement all production runtime logic in a single executable script file.
- **FR-022**: System MUST keep auxiliary scripts outside the production runtime and limit them to tests, fixture setup, or development support.
- **FR-023**: System MUST behave as a one-shot command that writes the requested output and then exits.

### Key Entities *(include if feature involves data)*

- **Redis Instance**: The target environment being analyzed, optionally labeled by the operator, and containing one or more logical databases.
- **Database Memory Snapshot**: A point-in-time record of memory usage for a single logical database with visible data, including the database identifier, measured or estimated memory value, and the timestamp.
- **Instance Memory Report**: A grouped result for one Redis instance that aggregates all database snapshots included in the same measurement event and identifies whether the report used full or sampled analysis, the report-level sample size, which database indexes were actually inspected, and the selected throttle mode.

## Success Criteria *(mandatory)*

### Measurable Outcomes

- **SC-002**: 100% of logical databases with visible data at collection time are represented in the accounting result as measured or unavailable.
- **SC-003**: In validation scenarios with known high-usage and low-usage databases, operators correctly identify the most and least memory-consuming databases on the first review in at least 95% of cases.
- **SC-004**: During operational review sessions, teams can use the generated result to answer memory distribution questions for a Redis instance without consulting raw backend diagnostics in at least 90% of cases.
- **SC-005**: In scenarios where sampled collection is used, 100% of generated reports clearly indicate that the reported values are estimates rather than exact full-collection measurements.
- **SC-006**: 100% of memory accounting requests run in `speed limited` mode unless the operator explicitly selects `--full-throttle`.
- **SC-007**: 100% of generated reports identify whether the request used `speed limited` mode or `full throttled` mode.
- **SC-008**: 100% of Markdown reports use the headers `DB Index`, `Keys`, `bytes`, and `Memory (HU)` and omit a `Status` column.
- **SC-009**: 100% of reports present `Sample` and `Sample Size` in the report header instead of as table columns.
- **SC-010**: 100% of executions fail before collection starts when any required runtime dependency is missing, and the emitted message names the missing tool.
- **SC-011**: 100% of executions fail before collection starts when `redis-cli` is older than the supported minimum version, and the emitted message tells the operator that an upgrade is required.
- **SC-012**: In validation traces for `speed limited` mode, 100% of collection batches process no more than 100 items and pause for 10ms between batches.
- **SC-013**: 100% of collection runs where a visible database becomes unmeasurable still emit a partial report and include an unavailable marker plus a reason for the affected database.
- **SC-014**: 100% of executions fail when `redis-cli` fail to connect and the emmited message tells the operator a connection error ocurrend.
- **SC-015**: 100% of executions fail when `redis-cli` fail to authenticate and the emmited message tells the operator a authentication error ocurrend.

## Assumptions

- The feature is intended for operators or developers who already know which Redis instance they want to inspect.
- The initial scope is accounting memory usage within a single Redis instance per request, not across multiple instances in one combined report.
- The Redis environment exposes enough information to derive a reliable point-in-time per-database memory view.
- The feature is read-only and does not modify keys, databases, or instance configuration.
- Only logical databases with visible data at collection time are included in the result.
- An operator may optionally narrow collection by informing a database selector based on Redis database indexes.
- For very large or operationally sensitive Redis instances, an estimated sampled result is acceptable when the operator intentionally provides `--sample-size` instead of using full analysis.
- The operator-defined `--sample-size` value is authoritative for the request and is not replaced by an automatically derived sampling threshold.
- `Speed limited` mode may reduce Redis load either by slowing collection activity, by transferring smaller data blocks, or by both mechanisms.
- In this specification, `batch` and `block` refer to the same collection unit.
- Production environments already provide `bash`, `redis-cli`, `sed`, `mktemp`, `sort`, `timeout`, `cut`, and `tail`.
- Human auditability is improved by keeping the production runtime in a single executable script file.
- The program runs once per request, emits the selected output, and then exits.