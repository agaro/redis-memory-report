# Data Model: Redis Database Memory Accounting

## CollectionRequest

- Purpose: Describes one invocation of the report generator.
- Fields:
  - `instance_label`: Optional human-readable target identifier used in the report header.
  - `host`: Redis hostname or IP.
  - `port`: Redis port number.
  - `user`: Optional ACL username.
  - `password_env`: Optional environment variable name containing the Redis password.
  - `resolved_password_source`: Derived value: named environment variable from `--password-env`, `REDISCLI_AUTH`, or empty when neither is available.
  - `timeout_seconds`: Optional integer connection timeout accepted through `--timeout`; defaults to `30`.
  - `analysis_mode`: Derived value: `full` by default or `sampled` when `sample_size` is provided.
  - `throttle_mode`: `speed limited` or `full throttled`.
  - `batch_size`: Derived value: `100` in `speed limited` mode; unrestricted in `full throttled` mode.
  - `batch_sleep_ms`: Derived value: `10` in `speed limited` mode; `0` in `full throttled` mode.
  - `db_selector`: Optional selector string accepted through `--db` or `--db-range`.
  - `selected_db_indexes`: Resolved ordered list of Redis database indexes after validation.
  - `sample_size`: Optional positive integer that activates sampled mode when provided.
  - `output_format`: `markdown` or `json`.
  - `output_path`: Optional file path; absent means stdout.
  - `runtime_script_path`: Fixed production runtime path: `scripts/redis-memory-report.sh`.
- Validation rules:
  - `instance_label` is optional.
  - `resolved_password_source` prefers the environment variable named by `password_env` over `REDISCLI_AUTH`.
  - `analysis_mode` is `sampled` only when `sample_size` is explicitly provided.
  - `throttle_mode` defaults to `speed limited`; `full throttled` is used only when `--full-throttle` is explicitly requested.
  - `batch_size=100` and `batch_sleep_ms=10` only when `throttle_mode=speed limited`.
  - `db_selector` may describe one database, a continuous range, or a comma-separated non-contiguous set.
  - `selected_db_indexes` must contain at least one visible database or the request fails.
  - `sample_size` must be a positive integer when provided.
  - `timeout_seconds` must be a positive integer when provided.
  - `output_format` defaults to `markdown` when neither explicit format flag is present.
  - Requests that attempt to select both `markdown` and `json` are invalid.
  - `sample_size` is authoritative for sampled mode and is not replaced by a derived threshold.
  - `runtime_script_path` is the only production runtime entrypoint.

## RedisCliCapability

- Purpose: Records whether the execution environment can safely run the collection.
- Fields:
  - `shell_path`: Resolved path to `bash`.
  - `binary_path`: Resolved path to `redis-cli`.
  - `version_string`: Raw version text from `redis-cli --version`.
  - `minimum_supported_version`: `4.0.0`.
  - `required_utilities`: Ordered list `sed`, `mktemp`, `sort`, `timeout`, `cut`, `tail`.
  - `missing_tools`: Ordered list of required tools not found in `PATH`.
  - `supported`: Boolean flag.
  - `error_message`: Populated when the binary is missing or too old.
  - `supported_environment_baseline`: Fixed requirement `Linux + Bash 5.x + redis-cli >= 4.0.0`.
- Validation rules:
  - `missing_tools` must be empty before any Redis collection starts.
  - `supported` must be true before any Redis collection starts.

## OutputDeliveryResult

- Purpose: Describes whether the generated report was delivered successfully.
- Fields:
  - `output_format`: `markdown` or `json`.
  - `output_path`: Optional destination path; absent means stdout.
  - `delivery_succeeded`: Boolean flag.
  - `failure_category`: Empty on success; `output-write failure` when delivery fails.
  - `exit_code`: `0` on success or `5` when the report cannot be written to the requested destination.
  - `error_message`: Operator-facing explanation when delivery fails.
- Validation rules:
  - `exit_code=5` if and only if `delivery_succeeded=false` because the output destination could not be written.
  - `failure_category` must be `output-write failure` when `delivery_succeeded=false`.
  - `error_message` must be populated when `delivery_succeeded=false`.

## RuntimeDependencyProfile

- Purpose: Describes the allowed production dependency surface.
- Fields:
  - `shell`: Fixed to `bash`.
  - `redis_cli_required`: Boolean flag for `redis-cli`.
  - `linux_utilities`: Ordered set `sed`, `mktemp`, `sort`, `timeout`, `cut`, `tail`.
  - `nonessential_external_tools`: Must remain empty for production.
- Validation rules:
  - `nonessential_external_tools` must be empty in production.

## DatabaseMemorySnapshot

- Purpose: Holds the result for one visible Redis logical database included in the request.
- Fields:
  - `db_index`: Redis logical database index.
  - `key_count`: Key count from `DBSIZE`.
  - `memory_bytes`: Exact or estimated total bytes for that database.
  - `memory_human`: Human-readable value in `B`, `KB`, `MB`, or `GB`.
  - `analysis_mode`: `full` or `sampled`.
  - `throttle_mode`: `speed limited` or `full throttled`.
  - `sample_size`: Authoritative sample threshold used for sampled estimation; empty in full mode.
  - `available`: Boolean flag indicating whether a usable memory result was produced.
  - `error_reason`: Explanation when the database could not be measured successfully.
- Validation rules:
  - `available=true` when the database was successfully measured or estimated.
  - `available=false` when the database became unmeasurable after being selected for collection.
  - `memory_bytes` must be numeric only when `available=true`.
  - `memory_human` must be derived from `memory_bytes` only when `available=true`.
  - `error_reason` must be populated when `available=false`.

## InstanceMemoryReport

- Purpose: Groups all snapshots produced by one execution.
- Fields:
  - `instance_label`: Same optional value supplied in the request.
  - `generated_at`: Timestamp in ISO 8601.
  - `analysis_mode`: `full` or `sampled`.
  - `sampled`: Boolean flag for the whole report.
  - `sample_size`: Report-level sample size when `analysis_mode=sampled`; otherwise empty.
  - `throttle_mode`: `speed limited` or `full throttled`.
  - `batch_size`: Report-level batch size policy for the execution.
  - `batch_sleep_ms`: Report-level sleep policy for the execution.
  - `runtime_script_path`: Path of the single production script that generated the report.
  - `databases_inspected`: Ordered list of Redis database indexes that were actually analyzed.
  - `output_format`: `markdown` or `json`.
  - `delivery_result`: `OutputDeliveryResult` for the execution.
  - `snapshots`: Ordered list of `DatabaseMemorySnapshot` entries.
  - `highest_db_index`: Database with the highest reported memory among included snapshots.
  - `lowest_db_index`: Database with the lowest reported memory among included snapshots.
  - `incomplete`: Boolean flag set when any included database is unavailable.
  - `exit_behavior`: Fixed lifecycle value `one-shot`.
- Validation rules:
  - `snapshots` must include every visible database selected by the final request scope.
  - `sampled=true` if and only if `analysis_mode=sampled`.
  - `batch_size=100` and `batch_sleep_ms=10` if and only if `throttle_mode=speed limited`.
  - `runtime_script_path` must be `scripts/redis-memory-report.sh`.
  - `databases_inspected` must reflect the actual analyzed databases, not the raw selector string.
  - `delivery_result.exit_code=0` only when report delivery succeeds.
  - `highest_db_index` and `lowest_db_index` are derived only from available numeric results.
  - `exit_behavior` must be `one-shot`.

## DevFixtureProfile

- Purpose: Defines the deterministic local Redis environment used in development tests.
- Fields:
  - `image`: Pinned Docker image tag.
  - `container_name`: Dedicated container identifier for the isolated test instance.
  - `port`: Local forwarded port for the fixture instance.
  - `seeded_databases`: List of database indexes populated by fixture scripts.
  - `volatile_database`: Database index populated during discovery and cleared before measurement to validate partial-report behavior.
  - `expected_markdown_path`: Snapshot file for Markdown output.
  - `expected_json_path`: Snapshot file for JSON output.
- Validation rules:
  - The fixture instance must be isolated from any host or shared Redis service used outside the test run.
  - Seed data must be deterministic and produce a known ranking between at least two visible databases.
  - `volatile_database` must stay visible during scope discovery and become unmeasurable during the dedicated partial-report validation flow.
  - Expected snapshot files must correspond to the pinned image and fixture seed.