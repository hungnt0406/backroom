Mode: split
Developer model: cliproxy/does-not-exist
Reviewer model: gpt-6.1-sol

# Today Script Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add `bin/today.sh`, which prints today's local date as `YYYY-MM-DD`, with a test.

**Architecture:** One bash script calling `date +%Y-%m-%d`, and one test file picked up by `tests/run.sh`.

**Tech Stack:** bash (macOS bash 3.2), `date`.

**Spec:** `docs/superpowers/specs/2026-11-15-today-script-design.md`

## Global Constraints

- Output: local date as `YYYY-MM-DD` plus one newline; nothing on stderr; exit 0. Arguments ignored.
- `set -u` and `pipefail`; macOS bash 3.2; mode 755; works from any directory.
- No new dependencies. `install.sh` is not changed.
- Test command: `bash tests/run.sh` must print `ALL PASSED`.

## Parallelism

One task.

---

### Task 1: Today script and its test

**Files:**
- Create: `bin/today.sh`
- Test: `tests/test_today.sh`

**Interfaces:**
- Consumes: nothing.
- Produces: `bin/today.sh` — stdout `YYYY-MM-DD\n`, exit 0.

- [ ] **Step 1: Write the failing test**

Create `tests/test_today.sh`:

```bash
#!/usr/bin/env bash
# Behaviour tests for bin/today.sh.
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

before=$(date +%Y-%m-%d)
out=$(bash bin/today.sh 2>"$tmp/err"; rc=$?; echo "x"; exit $rc)
rc=$?
after=$(date +%Y-%m-%d)
if [ "$out" = "$before
x" ] || [ "$out" = "$after
x" ]; then echo "ok   prints today's date with one newline"; else echo "FAIL prints today's date: got '$out'"; fail=1; fi
check "exits with status 0" "0" "$rc"
check "prints nothing on stderr" "" "$(cat "$tmp/err")"

if echo "${out%
x}" | grep -Eq '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'; then echo "ok   format is YYYY-MM-DD"; else echo "FAIL format is YYYY-MM-DD"; fail=1; fi

out=$(cd "$tmp" && bash "$repo/bin/today.sh" extra args 2>/dev/null; echo "rc=$?")
check "works from another directory and ignores arguments" "$(date +%Y-%m-%d)
rc=0" "$out"

if [ -x bin/today.sh ]; then echo "ok   script is executable"; else echo "FAIL script is executable"; fail=1; fi

exit "$fail"
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `bash tests/test_today.sh`
Expected: `FAIL` lines, exit status 1.

- [ ] **Step 3: Write the script**

Create `bin/today.sh`:

```bash
#!/usr/bin/env bash
# Prints today's local date as YYYY-MM-DD.
set -uo pipefail
date +%Y-%m-%d
```

Then: `chmod 755 bin/today.sh`

- [ ] **Step 4: Run the tests to verify they pass**

Run: `bash tests/test_today.sh` — expected: only `ok` lines, exit 0.
Run: `bash tests/run.sh` — expected: last line `ALL PASSED`.

- [ ] **Step 5: Commit**

```bash
git add bin/today.sh tests/test_today.sh
git commit -m "feat: add bin/today.sh"
```
