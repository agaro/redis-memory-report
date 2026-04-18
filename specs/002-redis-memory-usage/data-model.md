# Data Model: Redis Database Memory Accounting

## CollectionRequest

- Purpose: Describes one invocation of the report generator.
- Fields:
  - `instance_ref`: Human-readable target identifier used in the report header.
  - `host`: Redis hostname or IP.
  - `port`: Redis port number.
  - `user`: Optional ACL username.
  - `password_env`: Optional environment variable name containing the Redis password.
  - `collection_mode`: `exact` or `sampled`.
  - `safety_mode`: `safe` or `unsafe`.
  - `db_range_start`: Optional inclusive Redis database index.
  - `db_range_end`: Optional inclusive Redis database index.
  - `sample_size`: Optional positive integer used only in sampled mode.
  - `output_format`: `markdown` or `json`.
  - `output_path`: Optional file path; absent means stdout.
- Validation rules:
  - `collection_mode` defaults to `exact`.
  - `safety_mode` defaults to `safe`; `unsafe` must be explicitly requested.
  - If one range boundary is provided, both must be provided.
  - `db_range_start` must be less than or equal to `db_range_end`.
  - The validated range must include at least one visible database or the request fails.
  - `sample_size` is required only when `collection_mode=sampled`.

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
  - `measurement_status`: `measured`, `estimated`, or `unavailable`.
  - `collection_mode`: `exact` or `sampled`.
  - `safety_mode`: `safe` or `unsafe`.
  - `sample_size_used`: Number of sampled keys when `collection_mode=sampled`.
  - `error_reason`: Explanation when `measurement_status=unavailable`.
- Validation rules:
  - `memory_bytes` must be numeric when status is `measured` or `estimated`.
  - `memory_human` must be derived from `memory_bytes` with the requested unit suffix set.
  - `sample_size_used` must be empty in exact mode.

## InstanceMemoryReport

- Purpose: Groups all snapshots produced by one execution.
- Fields:
  - `instance_ref`: Same value supplied in the request.
  - `generated_at`: Timestamp in ISO 8601.
  - `collection_mode`: `exact` or `sampled`.
  - `safety_mode`: `safe` or `unsafe`.
  - `db_range`: Optional rendered range such as `0:3`.
  - `output_format`: `markdown` or `json`.
  - `snapshots`: Ordered list of `DatabaseMemorySnapshot` entries.
  - `highest_db_index`: Database with the highest reported memory among included snapshots.
  - `lowest_db_index`: Database with the lowest reported memory among included snapshots.
  - `incomplete`: Boolean flag set when any included database is unavailable.
- Validation rules:
  - `snapshots` must include every visible database selected by the final request scope.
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