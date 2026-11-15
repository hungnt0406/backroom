# Version script: design

**Date:** 2026-11-15
**Status:** Draft, awaiting review

## Summary

Add `bin/version.sh`, a script that prints the Backroom version string
`backroom 1.0`, together with a test in the repo's test suite. This lets the
owner and the agents check which Backroom version a checkout contains.

## User stories

### 1. Print the version (P1)

The owner runs `bin/version.sh` from a Backroom checkout and sees the version.

**Independent test:** run `bash bin/version.sh` and compare its output with
`backroom 1.0`.

**Acceptance scenarios**

1. **Given** a Backroom checkout, **when** the owner runs `bin/version.sh`
   from the repo root, **then** it prints exactly `backroom 1.0` followed by
   one newline and exits with status 0.
2. **Given** a Backroom checkout, **when** the owner runs the script from
   another directory by its path, **then** the output and exit status are the
   same.
3. **Given** a Backroom checkout, **when** the owner runs
   `bash tests/run.sh`, **then** the new version test runs and the suite
   prints `ALL PASSED`.

## Requirements

- **FR-001** `bin/version.sh` must print exactly `backroom 1.0` and a single
  trailing newline to standard output.
- **FR-002** The script must print nothing to standard error and exit with
  status 0.
- **FR-003** The script must ignore any arguments: output and exit status do
  not change.
- **FR-004** The script must be executable (mode 755) and follow the repo's
  shell conventions: bash, `set -u` and `pipefail`, runs on macOS bash 3.2.
- **FR-005** A new test file `tests/test_version.sh` must check FR-001 to
  FR-003, print `ok`/`FAIL` lines like the existing tests, and exit non-zero
  on any failure, so that `tests/run.sh` picks it up automatically.

## Failure handling

| Failure | Result |
|---|---|
| Output differs from `backroom 1.0` | `tests/test_version.sh` prints a `FAIL` line and `tests/run.sh` prints `FAILED` |
| Script exits non-zero or writes to stderr | Same as above |

## Success criteria

- **SC-001** Running the script prints `backroom 1.0` every time, from any
  working directory.
- **SC-002** The full test suite passes with the new test included.

## Assumptions

- The version string is a fixed literal in the script; there is no separate
  VERSION file and nothing reads it from git tags.
- No `--version`/`--help` flags; arguments are ignored.
- `install.sh` is not changed; the script is not installed anywhere.

## Out of scope

- Version bumping, release tagging, or a changelog.
- Showing the version in other Backroom scripts or the Telegram bot.
