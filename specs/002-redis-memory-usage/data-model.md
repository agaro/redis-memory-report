# Data Model: Redis Database Memory Accounting

## CollectionRequest

- Purpose: Describes one invocation of the report generator.
- Fields:
  - `instance_label`: Optional human-readable target identifier used in the report header.
  - `host`: Redis hostname or IP.
  - `port`: Redis port number.
  - `user`: Optional ACL username.
  - `password_env`: Optional environment variable name containing the Redis password.
  - `analysis_mode`: Derived value: `full` by default or `sampled` when `sample_size` is provided.
  - `throttle_mode`: `speed limited` or `full throttled`.
  - `db_selector`: Optional selector string accepted through `--db` or `--db-range`.
  - `selected_db_indexes`: Resolved ordered list of Redis database indexes after validation.
  - `sample_size`: Optional positive integer that activates sampled mode when provided.
  - `output_format`: `markdown` or `json`.
  - `output_path`: Optional file path; absent means stdout.
- Validation rules:
  - `instance_label` is optional.
  - `analysis_mode` is `sampled` only when `sample_size` is explicitly provided.
  - `throttle_mode` defaults to `speed limited`; `full throttled` is used only when `--full-throttle` is explicitly requested.
  - `db_selector` may describe one database, a continuous range, or a comma-separated non-contiguous set.
  - `selected_db_indexes` must contain at least one visible database or the request fails.
  - `sample_size` must be a positive integer when provided.

## RedisCliCapability

- Purpose: Records whether the execution environment can safely run the collection.
- Fields:
  - `binary_path`: Resolved path to `redis-cli`.
  - `version_string`: Raw version text from `redis-cli --version`.
  - `minimum_supported_version`: `4.0.0`.
  - `supported`: Boolean flag.
  - `error_message`: Populated when the binary is missing or too old.
- Validation rules:
  - `supported` must be true before any Redis collection starts.

## DatabaseMemorySnapshot

- Purpose: Holds the result for one visible Redis logical database included in the request.
- Fields:
  - `db_index`: Redis logical database index.
  - `key_count`: Key count from `DBSIZE`.
  - `memory_bytes`: Exact or estimated total bytes for that database.
  - `memory_human`: Human-readable value in `B`, `KB`, `MB`, or `GB`.
  - `analysis_mode`: `full` or `sampled`.
  - `throttle_mode`: `speed limited` or `full throttled`.
  - `error_reason`: Explanation when the database could not be measured successfully.
- Validation rules:
  - `memory_bytes` must be numeric when a database was successfully measured or estimated.
  - `memory_human` must be derived from `memory_bytes` with the requested unit suffix set.

## InstanceMemoryReport

- Purpose: Groups all snapshots produced by one execution.
- Fields:
  - `instance_label`: Same optional value supplied in the request.
  - `generated_at`: Timestamp in ISO 8601.
  - `analysis_mode`: `full` or `sampled`.
  - `sampled`: Boolean flag for the whole report.
  - `sample_size`: Report-level sample size when `analysis_mode=sampled`; otherwise empty.
  - `throttle_mode`: `speed limited` or `full throttled`.
  - `databases_inspected`: Ordered list of Redis database indexes that were actually analyzed.
  - `output_format`: `markdown` or `json`.
  - `snapshots`: Ordered list of `DatabaseMemorySnapshot` entries.
  - `highest_db_index`: Database with the highest reported memory among included snapshots.
  - `lowest_db_index`: Database with the lowest reported memory among included snapshots.
  - `incomplete`: Boolean flag set when any included database is unavailable.
- Validation rules:
  - `snapshots` must include every visible database selected by the final request scope.
  - `sampled=true` if and only if `analysis_mode=sampled`.
  - `databases_inspected` must reflect the actual analyzed databases, not the raw selector string.
  - `highest_db_index` and `lowest_db_index` are derived only from available numeric results.

## DevFixtureProfile

- Purpose: Defines the deterministic local Redis environment used in development tests.
- Fields:
  - `image`: Pinned Docker image tag.
  - `port`: Local forwarded port for the fixture instance.
  - `seeded_databases`: List of database indexes populated by fixture scripts.
  - `expected_markdown_path`: Snapshot file for Markdown output.
  - `expected_json_path`: Snapshot file for JSON output.
- Validation rules:
  - Seed data must be deterministic and produce a known ranking between at least two visible databases.
  - Expected snapshot files must correspond to the pinned image and fixture seed.