# Version bump to 1.1: design

**Date:** 2026-11-15
**Status:** Approved (written directly for the merge conflict trial, plan 2026-11-14-backroom-v1 Task 9 Step 5)

## Summary

Change `bin/version.sh` to print `backroom 1.1` instead of `backroom 1.0`,
and update its test. During the trial, `dev` is changed by hand to print
`backroom 1.0.1` while the task runs, so the first merge is expected to
conflict; the final state of `dev` must print `backroom 1.1`.

## User stories

### 1. Report version 1.1 (P1)

**Independent test:** `bash bin/version.sh` prints `backroom 1.1`.

**Acceptance scenarios**

1. **Given** a checkout, **when** `bin/version.sh` runs, **then** it prints
   exactly `backroom 1.1` and one newline, and exits 0.

## Requirements

- **FR-001** `bin/version.sh` must print exactly `backroom 1.1` and one
  newline. Everything else about the script (no stderr, exit 0, arguments
  ignored, mode 755) is unchanged.
- **FR-002** `tests/test_version.sh` must expect `backroom 1.1` wherever it
  expects a version string; its other checks are unchanged.
- **FR-003** If `dev` has changed the version line meanwhile (for example to
  `backroom 1.0.1`), the result after rebasing must still be `backroom 1.1`.

## Failure handling

| Failure | Result |
|---|---|
| Merge into `dev` conflicts | Reviewer aborts the merge and asks for a rebase onto `dev`; developer rebases, resolving to `backroom 1.1` |

## Success criteria

- **SC-001** After the task is merged, `bin/version.sh` on `dev` prints
  `backroom 1.1` and the test suite passes.

## Assumptions

- No other file mentions the version string.

## Out of scope

- Any other change to the script or a VERSION file.
