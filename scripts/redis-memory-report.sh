#!/usr/bin/env bash

set -euo pipefail

readonly MIN_REDIS_CLI_VERSION="4.0.0"
readonly DEFAULT_PORT="6379"
readonly DEFAULT_TIMEOUT_SECONDS="30"
readonly DEFAULT_THROTTLE_MODE="speed limited"
readonly DEFAULT_BATCH_SIZE="100"
readonly DEFAULT_BATCH_SLEEP_MS="10"
readonly RUNTIME_SCRIPT_PATH="scripts/redis-memory-report.sh"
readonly REDIS_SCAN_COUNT_FULL="10000"
readonly REQUIRED_TOOLS=(redis-cli sed mktemp sort timeout cut tail)

REDIS_LAST_ERROR=""

HOST=""
PORT="$DEFAULT_PORT"
USER_NAME=""
PASSWORD_ENV_NAME=""
TIMEOUT_SECONDS="$DEFAULT_TIMEOUT_SECONDS"
INSTANCE_LABEL=""
DB_SELECTOR=""
SAMPLE_SIZE=""
THROTTLE_MODE="$DEFAULT_THROTTLE_MODE"
OUTPUT_FORMAT=""
OUTPUT_PATH=""
USE_MARKDOWN=0
USE_JSON=0
RESOLVED_PASSWORD=""

usage() {
  printf '%s\n' \
    'Usage: ./scripts/redis-memory-report.sh --host <hostname> [options]' \
    '' \
    'Connection Options:' \
    '  --instance-label <text>  Optional human-readable identifier' \
    '  --host <hostname>        Required Redis hostname or IP' \
    '  --port <number>          Optional Redis port, defaults to 6379' \
    '  --user <name>            Optional Redis ACL user' \
    '  --password-env <ENV>     Optional environment variable containing the password' \
    '  --timeout <seconds>      Optional integer timeout, defaults to 30' \
    '' \
    'Collection Options:' \
    '  --sample-size <number>   Optional positive integer enabling sampled analysis' \
    '  --db <selector>          Optional selector: <n>, <start>:<end>, or <a>,<b>' \
    '  --db-range <selector>    Alias for --db' \
    '  --full-throttle          Disable speed-limited batching rules' \
    '' \
    'Output Options:' \
    '  --markdown               Explicit Markdown output selection' \
    '  --json                   Explicit JSON output selection' \
    '  --output <path>          Optional destination file path' \
    '  --help                   Print this help and exit'
}

error_exit() {
  local code="$1"
  shift
  printf '%s\n' "$*" >&2
  exit "$code"
}

append_line() {
  REPORT_CONTENT+="$1"$'\n'
}

is_positive_integer() {
  [[ "$1" =~ ^[0-9]+$ ]] && (( $1 > 0 ))
}

version_is_supported() {
  local current_version="$1"
  local highest

  highest=$(printf '%s\n%s\n' "$current_version" "$MIN_REDIS_CLI_VERSION" | sort -V | tail -n 1)
  [[ "$highest" == "$current_version" ]]
}

validate_runtime_tools() {
  local tool

  for tool in "${REQUIRED_TOOLS[@]}"; do
    if ! command -v "$tool" >/dev/null 2>&1; then
      error_exit 3 "Missing required runtime tool: $tool"
    fi
  done
}

validate_redis_cli_version() {
  local version_output current_version

  version_output=$(redis-cli --version 2>&1)
  current_version="${version_output##* }"
  if ! version_is_supported "$current_version"; then
    error_exit 3 "redis-cli must be upgraded to version $MIN_REDIS_CLI_VERSION or newer"
  fi
}

resolve_password() {
  if [[ -n "$PASSWORD_ENV_NAME" ]]; then
    RESOLVED_PASSWORD="${!PASSWORD_ENV_NAME:-}"
  fi

  if [[ -z "$RESOLVED_PASSWORD" ]]; then
    RESOLVED_PASSWORD="${REDISCLI_AUTH:-}"
  fi
}

sleep_for_batch_pause() {
  timeout 0.01 tail -f /dev/null >/dev/null 2>&1 || true
}

run_redis_cli() {
  local output rc
  local -a command_args

  command_args=(-h "$HOST" -p "$PORT" --raw)
  if [[ -n "$USER_NAME" ]]; then
    command_args+=(--user "$USER_NAME")
  fi

  if [[ -n "$RESOLVED_PASSWORD" ]]; then
    if ! output=$(REDISCLI_AUTH="$RESOLVED_PASSWORD" timeout "${TIMEOUT_SECONDS}s" redis-cli "${command_args[@]}" "$@" 2>&1); then
      rc=$?
      REDIS_LAST_ERROR="$output"
      return "$rc"
    fi
  else
    if ! output=$(timeout "${TIMEOUT_SECONDS}s" redis-cli "${command_args[@]}" "$@" 2>&1); then
      rc=$?
      REDIS_LAST_ERROR="$output"
      return "$rc"
    fi
  fi

  printf '%s' "$output"
}

redis_failure_message() {
  if [[ "$REDIS_LAST_ERROR" == *WRONGPASS* || "$REDIS_LAST_ERROR" == *NOAUTH* || "$REDIS_LAST_ERROR" == *AUTH* ]]; then
    printf '%s' "Redis authentication failure: $REDIS_LAST_ERROR"
  elif [[ "$REDIS_LAST_ERROR" == *Connection* || "$REDIS_LAST_ERROR" == *connect* || "$REDIS_LAST_ERROR" == *refused* || "$REDIS_LAST_ERROR" == *timed* ]]; then
    printf '%s' "Redis connection failure: $REDIS_LAST_ERROR"
  else
    printf '%s' "Redis command execution failure: $REDIS_LAST_ERROR"
  fi
}

validate_redis_access() {
  local output

  if ! output=$(run_redis_cli PING); then
    error_exit 4 "$(redis_failure_message)"
  fi

  if [[ "$output" != "PONG" ]]; then
    error_exit 4 "Redis command execution failure: unexpected PING response '$output'"
  fi
}

parse_selector() {
  local selector="$1"
  local expanded=""
  local part start end index
  local -a parts

  IFS=',' read -r -a parts <<< "$selector"
  for part in "${parts[@]}"; do
    if [[ -z "$part" ]]; then
      return 1
    fi

    if [[ "$part" == *:* ]]; then
      start="${part%%:*}"
      end="${part#*:}"
      if ! [[ "$start" =~ ^[0-9]+$ && "$end" =~ ^[0-9]+$ ]]; then
        return 1
      fi
      if (( start > end )); then
        return 1
      fi
      for (( index = start; index <= end; index++ )); do
        expanded+="$index"$'\n'
      done
    else
      if ! [[ "$part" =~ ^[0-9]+$ ]]; then
        return 1
      fi
      expanded+="$part"$'\n'
    fi
  done

  printf '%s' "$expanded" | sort -n -u
}

discover_visible_databases() {
  local info_output line db_name
  local visible=""

  if ! info_output=$(run_redis_cli INFO keyspace); then
    error_exit 4 "$(redis_failure_message)"
  fi

  while IFS= read -r line; do
    if [[ "$line" == db*:* ]]; then
      db_name="${line%%:*}"
      visible+="${db_name#db}"$'\n'
    fi
  done <<< "$info_output"

  if [[ -z "$visible" ]]; then
    printf ''
    return 0
  fi

  printf '%s' "$visible" | sort -n -u
}

select_databases() {
  local visible_dbs="$1"
  local selected=""
  local selector_values db_index
  local -A visible_map=()

  while IFS= read -r db_index; do
    [[ -z "$db_index" ]] && continue
    visible_map["$db_index"]=1
  done <<< "$visible_dbs"

  if [[ -z "$DB_SELECTOR" ]]; then
    printf '%s' "$visible_dbs"
    return 0
  fi

  if ! selector_values=$(parse_selector "$DB_SELECTOR"); then
    error_exit 2 "Invalid database selector: $DB_SELECTOR"
  fi

  while IFS= read -r db_index; do
    [[ -z "$db_index" ]] && continue
    if [[ -n "${visible_map[$db_index]:-}" ]]; then
      selected+="$db_index"$'\n'
    fi
  done <<< "$selector_values"

  if [[ -z "$selected" ]]; then
    error_exit 2 "Database selector does not include any visible database: $DB_SELECTOR"
  fi

  printf '%s' "$selected" | sort -n -u
}

humanize_bytes() {
  local bytes="$1"

  if (( bytes >= 1073741824 )); then
    printf '%s GB' $(( bytes / 1073741824 ))
  elif (( bytes >= 1048576 )); then
    printf '%s MB' $(( bytes / 1048576 ))
  elif (( bytes >= 1024 )); then
    printf '%s KB' $(( bytes / 1024 ))
  else
    printf '%s B' "$bytes"
  fi
}

collect_database_snapshot() {
  local db_index="$1"
  local dbsize_output cursor new_cursor scan_output line memory_usage_output
  local processed=0 total_bytes=0 available=1 stop_sampling=0
  local error_reason="" key_count memory_bytes memory_human
  local -a keys

  if ! dbsize_output=$(run_redis_cli -n "$db_index" DBSIZE); then
    error_exit 4 "$(redis_failure_message)"
  fi

  if ! [[ "$dbsize_output" =~ ^[0-9]+$ ]]; then
    error_exit 4 "Redis command execution failure: invalid DBSIZE response for database $db_index"
  fi

  key_count="$dbsize_output"
  if (( key_count == 0 )); then
    available=0
    error_reason="database became unavailable during collection"
  else
    cursor="0"
    while :; do
      if ! scan_output=$(run_redis_cli -n "$db_index" SCAN "$cursor" COUNT "${SCAN_COUNT}"); then
        error_exit 4 "$(redis_failure_message)"
      fi

      new_cursor=""
      keys=()
      while IFS= read -r line; do
        if [[ -z "$new_cursor" ]]; then
          new_cursor="$line"
        elif [[ -n "$line" ]]; then
          keys+=("$line")
        fi
      done <<< "$scan_output"

      for line in "${keys[@]}"; do
        if [[ -n "$SAMPLE_SIZE" ]] && (( processed >= SAMPLE_SIZE )); then
          stop_sampling=1
          break
        fi

        if ! memory_usage_output=$(run_redis_cli -n "$db_index" MEMORY USAGE "$line"); then
          available=0
          error_reason="key disappeared before memory usage check"
          break
        fi

        if ! [[ "$memory_usage_output" =~ ^[0-9]+$ ]]; then
          available=0
          error_reason="invalid memory usage response"
          break
        fi

        total_bytes=$(( total_bytes + memory_usage_output ))
        processed=$(( processed + 1 ))

        if [[ "$THROTTLE_MODE" == "$DEFAULT_THROTTLE_MODE" ]] && (( processed % DEFAULT_BATCH_SIZE == 0 )); then
          sleep_for_batch_pause
        fi
      done

      if (( available == 0 || stop_sampling == 1 )); then
        break
      fi

      cursor="$new_cursor"
      if [[ "$cursor" == "0" ]]; then
        break
      fi
    done

    if (( available == 1 && processed == 0 )); then
      available=0
      error_reason="database became unavailable during collection"
    fi
  fi

  if (( available == 1 )); then
    if [[ -n "$SAMPLE_SIZE" ]]; then
      memory_bytes=$(( total_bytes * key_count / processed ))
    else
      memory_bytes="$total_bytes"
    fi
    memory_human=$(humanize_bytes "$memory_bytes")
    SNAPSHOT_LINES+=("1|${memory_bytes}|${db_index}|${key_count}|${memory_bytes}|${memory_human}|")
  else
    SNAPSHOT_LINES+=("0|-1|${db_index}|${key_count}|-||${error_reason}")
    REPORT_INCOMPLETE=1
  fi
}

sort_snapshot_lines() {
  if [[ ${#SNAPSHOT_LINES[@]} -eq 0 ]]; then
    printf ''
    return 0
  fi

  printf '%s\n' "${SNAPSHOT_LINES[@]}" | sort -t '|' -k1,1nr -k2,2nr -k3,3n
}

compute_rankings() {
  local sorted_line available db_index memory_bytes
  local first_available=1

  HIGHEST_DB_INDEX="null"
  LOWEST_DB_INDEX="null"

  while IFS= read -r sorted_line; do
    [[ -z "$sorted_line" ]] && continue
    IFS='|' read -r available _ db_index _ memory_bytes _ _ <<< "$sorted_line"
    if [[ "$available" == "1" ]]; then
      if (( first_available == 1 )); then
        HIGHEST_DB_INDEX="$db_index"
        LOWEST_DB_INDEX="$db_index"
        first_available=0
      else
        LOWEST_DB_INDEX="$db_index"
      fi
    fi
  done <<< "$SORTED_SNAPSHOT_LINES"
}

join_databases_inspected() {
  local joined=""
  local db_index

  while IFS= read -r db_index; do
    [[ -z "$db_index" ]] && continue
    if [[ -n "$joined" ]]; then
      joined+=", "
    fi
    joined+="$db_index"
  done <<< "$FINAL_DATABASES"

  printf '%s' "$joined"
}

json_escape() {
  local value="$1"
  value=${value//\\/\\\\}
  value=${value//\"/\\\"}
  value=${value//$'\n'/\\n}
  value=${value//$'\r'/}
  printf '%s' "$value"
}

build_markdown_report() {
  local sorted_line available db_index key_count memory_bytes memory_human error_reason
  local sample_value sample_size_value batch_size_value batch_sleep_value inspected

  REPORT_CONTENT=""
  inspected=$(join_databases_inspected)
  sample_value="no"
  sample_size_value="-"
  batch_size_value="$DEFAULT_BATCH_SIZE"
  batch_sleep_value="$DEFAULT_BATCH_SLEEP_MS"

  if [[ -n "$SAMPLE_SIZE" ]]; then
    sample_value="yes"
    sample_size_value="$SAMPLE_SIZE"
  fi
  if [[ "$THROTTLE_MODE" != "$DEFAULT_THROTTLE_MODE" ]]; then
    batch_size_value="-"
    batch_sleep_value="0"
  fi

  append_line '# Redis Memory Report'
  append_line ''
  append_line "- Instance Label: ${INSTANCE_LABEL:--}"
  append_line "- Generated at: $GENERATED_AT"
  append_line "- Analysis Mode: $ANALYSIS_MODE"
  append_line "- Sample: $sample_value"
  append_line "- Sample Size: $sample_size_value"
  append_line "- Throttle Mode: $THROTTLE_MODE"
  append_line "- Batch Size: $batch_size_value"
  append_line "- Batch Sleep MS: $batch_sleep_value"
  append_line "- Databases Inspected: $inspected"
  append_line "- Highest DB: ${HIGHEST_DB_INDEX/null/-}"
  append_line "- Lowest DB: ${LOWEST_DB_INDEX/null/-}"
  append_line ''
  append_line '| DB Index | Keys | bytes | Memory (HU) |'
  append_line '|----------|------|-------|-------------|'

  while IFS= read -r sorted_line; do
    [[ -z "$sorted_line" ]] && continue
    IFS='|' read -r available _ db_index key_count memory_bytes memory_human error_reason <<< "$sorted_line"
    if [[ "$available" == "1" ]]; then
      append_line "| $db_index | $key_count | $memory_bytes | $memory_human |"
    else
      append_line "| $db_index | $key_count | - | unavailable: $error_reason |"
    fi
  done <<< "$SORTED_SNAPSHOT_LINES"
}

build_json_report() {
  local sorted_line available db_index key_count memory_bytes memory_human error_reason
  local sample_value sample_size_value batch_size_value batch_sleep_value first_entry inspected_json

  REPORT_CONTENT=""
  sample_value='false'
  sample_size_value='null'
  batch_size_value="$DEFAULT_BATCH_SIZE"
  batch_sleep_value="$DEFAULT_BATCH_SLEEP_MS"

  if [[ -n "$SAMPLE_SIZE" ]]; then
    sample_value='true'
    sample_size_value="$SAMPLE_SIZE"
  fi
  if [[ "$THROTTLE_MODE" != "$DEFAULT_THROTTLE_MODE" ]]; then
    batch_size_value='null'
    batch_sleep_value='0'
  fi

  inspected_json=''
  while IFS= read -r db_index; do
    [[ -z "$db_index" ]] && continue
    if [[ -n "$inspected_json" ]]; then
      inspected_json+=', '
    fi
    inspected_json+="$db_index"
  done <<< "$FINAL_DATABASES"

  append_line '{'
  if [[ -n "$INSTANCE_LABEL" ]]; then
    append_line "  \"instanceLabel\": \"$(json_escape "$INSTANCE_LABEL")\","
  else
    append_line '  "instanceLabel": null,'
  fi
  append_line "  \"generatedAt\": \"$GENERATED_AT\","
  append_line "  \"analysisMode\": \"$ANALYSIS_MODE\","
  append_line "  \"sample\": $sample_value,"
  append_line "  \"sampleSize\": $sample_size_value,"
  append_line "  \"throttleMode\": \"$THROTTLE_MODE\","
  append_line "  \"batchSize\": $batch_size_value,"
  append_line "  \"batchSleepMs\": $batch_sleep_value,"
  append_line "  \"runtimeScript\": \"$RUNTIME_SCRIPT_PATH\","
  append_line "  \"highestDbIndex\": ${HIGHEST_DB_INDEX},"
  append_line "  \"lowestDbIndex\": ${LOWEST_DB_INDEX},"
  append_line "  \"databasesInspected\": [${inspected_json}],"
  append_line '  "databases": ['

  first_entry=1
  while IFS= read -r sorted_line; do
    [[ -z "$sorted_line" ]] && continue
    IFS='|' read -r available _ db_index key_count memory_bytes memory_human error_reason <<< "$sorted_line"
    if (( first_entry == 0 )); then
      append_line '    },'
    fi
    append_line '    {'
    append_line "      \"db\": $db_index,"
    append_line "      \"keyCount\": $key_count,"
    if [[ "$available" == "1" ]]; then
      append_line '      "available": true,'
      append_line "      \"memoryBytes\": $memory_bytes,"
      append_line "      \"memoryHuman\": \"$(json_escape "$memory_human")\""
    else
      append_line '      "available": false,'
      append_line '      "memoryBytes": null,'
      append_line '      "memoryHuman": null,'
      append_line "      \"errorReason\": \"$(json_escape "$error_reason")\""
    fi
    first_entry=0
  done <<< "$SORTED_SNAPSHOT_LINES"

  if (( first_entry == 0 )); then
    append_line '    }'
  fi

  append_line '  ]'
  append_line '}'
}

write_report() {
  if [[ -n "$OUTPUT_PATH" ]]; then
    if ! printf '%s' "$REPORT_CONTENT" >"$OUTPUT_PATH"; then
      error_exit 5 "Output-write failure: unable to write report to $OUTPUT_PATH"
    fi
  else
    if ! printf '%s' "$REPORT_CONTENT"; then
      error_exit 5 'Output-write failure: unable to write report to stdout'
    fi
  fi
}

parse_arguments() {
  while (( $# > 0 )); do
    case "$1" in
      --help)
        usage
        exit 0
        ;;
      --host)
        [[ $# -ge 2 ]] || error_exit 2 'Missing value for --host'
        HOST="$2"
        shift 2
        ;;
      --port)
        [[ $# -ge 2 ]] || error_exit 2 'Missing value for --port'
        PORT="$2"
        shift 2
        ;;
      --user)
        [[ $# -ge 2 ]] || error_exit 2 'Missing value for --user'
        USER_NAME="$2"
        shift 2
        ;;
      --password-env)
        [[ $# -ge 2 ]] || error_exit 2 'Missing value for --password-env'
        PASSWORD_ENV_NAME="$2"
        shift 2
        ;;
      --timeout)
        [[ $# -ge 2 ]] || error_exit 2 'Missing value for --timeout'
        TIMEOUT_SECONDS="$2"
        shift 2
        ;;
      --instance-label)
        [[ $# -ge 2 ]] || error_exit 2 'Missing value for --instance-label'
        INSTANCE_LABEL="$2"
        shift 2
        ;;
      --sample-size)
        [[ $# -ge 2 ]] || error_exit 2 'Missing value for --sample-size'
        SAMPLE_SIZE="$2"
        shift 2
        ;;
      --db|--db-range)
        [[ $# -ge 2 ]] || error_exit 2 "Missing value for $1"
        DB_SELECTOR="$2"
        shift 2
        ;;
      --full-throttle)
        THROTTLE_MODE='full throttled'
        shift
        ;;
      --markdown)
        USE_MARKDOWN=1
        shift
        ;;
      --json)
        USE_JSON=1
        shift
        ;;
      --output)
        [[ $# -ge 2 ]] || error_exit 2 'Missing value for --output'
        OUTPUT_PATH="$2"
        shift 2
        ;;
      *)
        error_exit 2 "Invalid argument: $1"
        ;;
    esac
  done

  [[ -n "$HOST" ]] || error_exit 2 'The --host option is required'
  [[ "$PORT" =~ ^[0-9]+$ ]] || error_exit 2 'The --port option must be numeric'
  is_positive_integer "$TIMEOUT_SECONDS" || error_exit 2 'The --timeout option must be a positive integer'
  if [[ -n "$SAMPLE_SIZE" ]]; then
    is_positive_integer "$SAMPLE_SIZE" || error_exit 2 'The --sample-size option must be a positive integer'
  fi
  if (( USE_MARKDOWN == 1 && USE_JSON == 1 )); then
    error_exit 2 'The --markdown and --json options are mutually exclusive'
  fi

  if (( USE_JSON == 1 )); then
    OUTPUT_FORMAT='json'
  else
    OUTPUT_FORMAT='markdown'
  fi
}

main() {
  local visible_databases

  parse_arguments "$@"
  validate_runtime_tools
  validate_redis_cli_version
  resolve_password
  validate_redis_access

  ANALYSIS_MODE='full'
  if [[ -n "$SAMPLE_SIZE" ]]; then
    ANALYSIS_MODE='sampled'
  fi
  if [[ "$THROTTLE_MODE" == "$DEFAULT_THROTTLE_MODE" ]]; then
    SCAN_COUNT="$DEFAULT_BATCH_SIZE"
  else
    SCAN_COUNT="$REDIS_SCAN_COUNT_FULL"
  fi

  printf -v GENERATED_AT '%(%Y-%m-%dT%H:%M:%SZ)T' -1
  REPORT_INCOMPLETE=0
  SNAPSHOT_LINES=()

  visible_databases=$(discover_visible_databases)
  FINAL_DATABASES=$(select_databases "$visible_databases")

  if [[ -z "$FINAL_DATABASES" ]]; then
    error_exit 2 'No visible databases were found for the request'
  fi

  while IFS= read -r db_index; do
    [[ -z "$db_index" ]] && continue
    collect_database_snapshot "$db_index"
  done <<< "$FINAL_DATABASES"

  SORTED_SNAPSHOT_LINES=$(sort_snapshot_lines)
  compute_rankings

  if [[ "$OUTPUT_FORMAT" == 'json' ]]; then
    build_json_report
  else
    build_markdown_report
  fi

  write_report
}

main "$@"
