# Today script: design

**Date:** 2026-11-15
**Status:** Approved (written directly for the failure trial, plan 2026-11-14-backroom-v1 Task 9 Step 3)

## Summary

Add `bin/today.sh`, which prints today's local date as `YYYY-MM-DD`, with a
test. The task is the vehicle for Backroom's "task that must fail" trial: it
is run with a developer model that does not exist, so it is expected to
block with `failed twice: ` and never merge.

## User stories

### 1. Print today's date (P1)

**Independent test:** `bash bin/today.sh` prints the same as
`date +%Y-%m-%d`.

**Acceptance scenarios**

1. **Given** a checkout, **when** `bin/today.sh` runs, **then** it prints
   today's local date as `YYYY-MM-DD` and one newline, and exits 0.

## Requirements

- **FR-001** `bin/today.sh` must print the local date in the form
  `YYYY-MM-DD` (four-digit year, two-digit month and day) and one newline,
  print nothing on stderr, and exit 0.
- **FR-002** Arguments are ignored.
- **FR-003** The script is executable (mode 755), uses bash with `set -u`
  and `pipefail`, runs on macOS bash 3.2, and works from any directory.
- **FR-004** `tests/test_today.sh`, in the style of `tests/test_version.sh`,
  covers FR-001 to FR-003.

## Failure handling

| Failure | Result |
|---|---|
| Wrong output | `tests/test_today.sh` prints `FAIL`; `tests/run.sh` prints `FAILED` |

## Success criteria

- **SC-001** The script's output always equals `date +%Y-%m-%d` run at the
  same moment.

## Assumptions

- Local time zone, not UTC.
- The test compares against `date +%Y-%m-%d` taken just before and just
  after the run, so a run across midnight still passes.

## Out of scope

- Other date formats or a date argument.
