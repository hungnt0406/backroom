Mode: single
Developer model: cliproxy/claude-sonnet-5-5
Reviewer model: gpt-6.1-sol

# Version Script Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add `bin/version.sh`, which prints `backroom 1.0`, with a test that runs in the repo's test suite.

**Architecture:** One bash script that prints a fixed string, and one test file `tests/test_version.sh` that `tests/run.sh` picks up automatically through its `tests/test_*.sh` glob.

**Tech Stack:** bash (macOS bash 3.2).

**Spec:** `docs/superpowers/specs/2026-11-15-version-script-design.md`

## Global Constraints

- Output, exact: `backroom 1.0` followed by one newline; nothing on stderr; exit status 0.
- Arguments are ignored.
- Shell scripts use `set -u` and `pipefail`, and run on macOS bash 3.2.
- `bin/version.sh` has mode 755.
- No new dependencies. `install.sh` is not changed.
- Test command: `bash tests/run.sh` must print `ALL PASSED`.

## File Structure

```
bin/version.sh          prints the version string
tests/test_version.sh   behaviour tests for bin/version.sh
```

## Parallelism

There is one task, so nothing runs in parallel.

---

### Task 1: Version script and its test

**Files:**
- Create: `bin/version.sh`
- Test: `tests/test_version.sh`

**Interfaces:**
- Consumes: nothing.
- Produces: `bin/version.sh` — no arguments used; stdout `backroom 1.0\n`; exit 0.

- [ ] **Step 1: Write the failing test**

Create `tests/test_version.sh`:

```bash
#!/usr/bin/env bash
# Behaviour tests for bin/version.sh.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
repo=$(pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT

check() { # check <name> <expected> <actual>
  if [ "$3" = "$2" ]; then
    echo "ok   $1"
  else
    echo "FAIL $1: expected '$2', got '$3'"; fail=1
  fi
}

# Exact bytes: "backroom 1.0" plus one newline (the trailing x keeps newlines).
out=$(bash bin/version.sh 2>"$tmp/err"; rc=$?; echo "x"; exit $rc)
rc=$?
check "prints the version with one newline" "backroom 1.0
x" "$out"
check "exits with status 0" "0" "$rc"
check "prints nothing on stderr" "" "$(cat "$tmp/err")"

out=$(cd "$tmp" && bash "$repo/bin/version.sh" 2>/dev/null; echo "rc=$?")
check "works from another directory" "backroom 1.0
rc=0" "$out"

out=$(bash bin/version.sh --help extra args 2>/dev/null; echo "rc=$?")
check "ignores arguments" "backroom 1.0
rc=0" "$out"

if [ -x bin/version.sh ]; then echo "ok   script is executable"; else echo "FAIL script is executable"; fail=1; fi

exit "$fail"
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `bash tests/test_version.sh`
Expected: `FAIL` lines (the script does not exist yet), exit status 1.

- [ ] **Step 3: Write the script**

Create `bin/version.sh`:

```bash
#!/usr/bin/env bash
# Prints the Backroom version.
set -uo pipefail
echo "backroom 1.0"
```

Then: `chmod 755 bin/version.sh`

- [ ] **Step 4: Run the tests to verify they pass**

Run: `bash tests/test_version.sh` — expected: only `ok` lines, exit 0.
Run: `bash tests/run.sh` — expected: last line `ALL PASSED`.

- [ ] **Step 5: Commit**

```bash
git add bin/version.sh tests/test_version.sh
git commit -m "feat: add bin/version.sh"
```
