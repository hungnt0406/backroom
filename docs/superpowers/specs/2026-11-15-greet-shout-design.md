# Greet and shout scripts: design

**Date:** 2026-11-15
**Status:** Draft, awaiting review

## Summary

Add two small, independent scripts: `bin/greet.sh NAME` prints `hello NAME`,
and `bin/shout.sh TEXT` prints TEXT in upper case. Each comes with its own
test in the repo's test suite. The feature also serves as Backroom's
split-mode trial (plan 2026-11-14-backroom-v1, Task 9 Step 1): two tasks,
each built and reviewed on its own.

## User stories

### 1. Greet someone by name (P1)

The owner runs `bin/greet.sh Alice` and sees a greeting.

**Independent test:** `bash bin/greet.sh Alice` prints `hello Alice`.

**Acceptance scenarios**

1. **Given** a checkout, **when** `bin/greet.sh Alice` runs, **then** it
   prints exactly `hello Alice` and one newline, and exits 0.
2. **Given** a checkout, **when** `bin/greet.sh "Mary Ann"` runs, **then**
   it prints `hello Mary Ann`.
3. **Given** a checkout, **when** `bin/greet.sh` runs with no argument,
   **then** it prints a usage line to standard error, nothing to standard
   output, and exits 2.

### 2. Shout a text (P1)

The owner runs `bin/shout.sh hello` and sees `HELLO`.

**Independent test:** `bash bin/shout.sh hello` prints `HELLO`.

**Acceptance scenarios**

1. **Given** a checkout, **when** `bin/shout.sh "Hello, World 42"` runs,
   **then** it prints exactly `HELLO, WORLD 42` and one newline, and exits 0.
2. **Given** a checkout, **when** `bin/shout.sh` runs with no argument,
   **then** it prints a usage line to standard error, nothing to standard
   output, and exits 2.

## Requirements

- **FR-001** `bin/greet.sh NAME` must print `hello ` followed by NAME exactly
  as given (spaces and case kept), then one newline, and exit 0.
- **FR-002** `bin/greet.sh` must use only its first argument; any further
  arguments are ignored.
- **FR-003** `bin/shout.sh TEXT` must print TEXT with ASCII letters a-z
  changed to A-Z and every other character unchanged, then one newline, and
  exit 0.
- **FR-004** `bin/shout.sh` must use only its first argument; any further
  arguments are ignored.
- **FR-005** Either script, when its argument is missing or empty, must print
  `usage: <script name> <argument>` to standard error, nothing to standard
  output, and exit 2.
- **FR-006** Both scripts must be executable (mode 755), follow the repo's
  shell conventions (bash, `set -u` and `pipefail`, macOS bash 3.2), and work
  from any working directory.
- **FR-007** Each script must have its own test file, `tests/test_greet.sh`
  and `tests/test_shout.sh`, in the style of `tests/test_version.sh`
  (`ok`/`FAIL` lines, non-zero exit on failure), covering FR-001 to FR-006.

## Failure handling

| Failure | Result |
|---|---|
| Missing or empty argument | Usage line on stderr, exit 2 |
| Wrong output from either script | Its test prints `FAIL`; `tests/run.sh` prints `FAILED` |

## Success criteria

- **SC-001** Both scripts give the outputs in the acceptance scenarios, from
  any working directory.
- **SC-002** The full test suite passes with both new tests.
- **SC-003** The two scripts are built and reviewed as two separate board
  tasks, and the owner receives no messages between the model question and
  the final summary.

## Assumptions

- Output text is lowercase `hello`, with no punctuation.
- Upper-casing is ASCII only (`tr a-z A-Z`); accented and non-Latin letters
  pass through unchanged.
- No `--help` flag; `--help` given as the argument is treated as text.
- The two scripts share no code and neither depends on the other, so their
  tasks can run in parallel.
- `install.sh` is not changed.

## Out of scope

- Reading input from standard input.
- Locale-aware case conversion.
- Greeting more than one name at a time.
