# teste Development Guidelines

Auto-generated from all feature plans. Last updated: 2026-04-20

## Active Technologies
- Target Redis instance under inspection; repository fixture files for deterministic seeds and expected outputs (002-redis-memory-usage)
- Bash 5.x on Linux + `redis-cli` >= 4.0.0 and only basic Linux system utilities expected on the host for production; Docker with pinned `redis:7.2.5-alpine` for local fixture tests (003-single-auditable-script)
- Bash 5.x on Linux + `bash`, `redis-cli >= 4.0.0`, `sed`, `mktemp`, `sort`, `timeout`, `cut`, `tail` (003-single-auditable-script)
- N/A; reads from a live Redis instance and optionally writes report files (003-single-auditable-script)
- Bash 5.x on Linux + Production runtime limited to `bash`, `redis-cli >= 4.0.0`, `sed`, `mktemp`, `sort`, `timeout`, `cut`, and `tail`; local deterministic tests use Docker with pinned `redis:7.2.5-alpine` (002-redis-memory-usage)
- Live Redis instance under inspection; optional Markdown or JSON report file output (002-redis-memory-usage)

- Bash 5.x on Linux + `redis-cli` >= 4.0.0, GNU coreutils (`awk`, `sed`, `sort`, `date`, `mktemp`), Docker with pinned `redis:7.2.5-alpine` for local fixture tests (002-redis-memory-usage)

## Project Structure

```text
src/
tests/
```

## Commands

# Add commands for Bash 5.x on Linux

## Code Style

Bash 5.x on Linux: Follow standard conventions

## Recent Changes
- 002-redis-memory-usage: Added Bash 5.x on Linux + Production runtime limited to `bash`, `redis-cli >= 4.0.0`, `sed`, `mktemp`, `sort`, `timeout`, `cut`, and `tail`; local deterministic tests use Docker with pinned `redis:7.2.5-alpine`
- 002-redis-memory-usage: Added Bash 5.x on Linux + Production runtime limited to `bash`, `redis-cli >= 4.0.0`, `sed`, `mktemp`, `sort`, `timeout`, `cut`, and `tail`; local deterministic tests use Docker with pinned `redis:7.2.5-alpine`
- 002-redis-memory-usage: Added Bash 5.x on Linux + Production runtime limited to `bash`, `redis-cli >= 4.0.0`, `sed`, `mktemp`, `sort`, `timeout`, `cut`, and `tail`; local deterministic tests use Docker with pinned `redis:7.2.5-alpine`


<!-- MANUAL ADDITIONS START -->
<!-- MANUAL ADDITIONS END -->
