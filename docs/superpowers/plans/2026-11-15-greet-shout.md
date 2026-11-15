Mode: split
Developer model: cliproxy/claude-sonnet-5-5
Reviewer model: gpt-6.1-sol

# Greet and Shout Scripts Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add `bin/greet.sh NAME` (prints `hello NAME`) and `bin/shout.sh TEXT` (prints TEXT upper-cased), each with its own test in the repo's test suite.

**Architecture:** Two independent bash scripts, each with one test file that `tests/run.sh` picks up through its `tests/test_*.sh` glob. The scripts share no code, so the two tasks touch disjoint files and can run in parallel.

**Tech Stack:** bash (macOS bash 3.2), `tr`.

**Spec:** `docs/superpowers/specs/2026-11-15-greet-shout-design.md`

## Global Constraints

- `bin/greet.sh NAME` prints `hello NAME` plus one newline; NAME exactly as given (spaces and case kept); exit 0.
- `bin/shout.sh TEXT` prints TEXT with ASCII a-z changed to A-Z, every other character unchanged, plus one newline; exit 0.
- Each script uses only its first argument; further arguments are ignored. `--help` is ordinary input.
- Missing or empty argument: `usage: <script name> <argument>` on stderr (exactly `usage: greet.sh <name>` and `usage: shout.sh <text>`), nothing on stdout, exit 2.
- Shell scripts use `set -u` and `pipefail`, run on macOS bash 3.2, and work from any working directory.
- Both scripts have mode 755.
- Tests follow the style of `tests/test_version.sh`: `ok`/`FAIL` lines, non-zero exit on failure.
- No new dependencies. `install.sh` is not changed.
- Test command: `bash tests/run.sh` must print `ALL PASSED`.

## File Structure

```
bin/greet.sh          prints "hello NAME"
bin/shout.sh          prints its argument upper-cased (ASCII only)
tests/test_greet.sh   behaviour tests for bin/greet.sh
tests/test_shout.sh   behaviour tests for bin/shout.sh
```

## Parallelism

Tasks 1 and 2 touch disjoint files and do not depend on each other. They can run in parallel.

---

### Task 1: Greet script and its test

**Files:**
- Create: `bin/greet.sh`
- Test: `tests/test_greet.sh`

**Interfaces:**
- Consumes: nothing.
- Produces: `bin/greet.sh NAME` — stdout `hello NAME\n`, exit 0; missing/empty NAME: stderr `usage: greet.sh <name>`, exit 2.

Covers spec user story 1 and FR-001, FR-002, FR-005, FR-006, FR-007.

- [ ] **Step 1: Write the failing test**

Create `tests/test_greet.sh`:

```bash
#!/usr/bin/env bash
# Behaviour tests for bin/greet.sh.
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

# Exact bytes: "hello Alice" plus one newline (the trailing x keeps newlines).
out=$(bash bin/greet.sh Alice 2>"$tmp/err"; rc=$?; echo "x"; exit $rc)
rc=$?
check "greets with one newline" "hello Alice
x" "$out"
check "exits with status 0" "0" "$rc"
check "prints nothing on stderr" "" "$(cat "$tmp/err")"

check "keeps spaces and case" "hello Mary Ann" "$(bash bin/greet.sh "Mary Ann")"
check "uses only the first argument" "hello Bob" "$(bash bin/greet.sh Bob extra args)"
check "treats --help as a name" "hello --help" "$(bash bin/greet.sh --help)"

out=$(cd "$tmp" && bash "$repo/bin/greet.sh" Alice 2>/dev/null; echo "rc=$?")
check "works from another directory" "hello Alice
rc=0" "$out"

for args in none empty; do
  if [ "$args" = none ]; then
    out=$(bash bin/greet.sh 2>"$tmp/err"; echo "rc=$?")
  else
    out=$(bash bin/greet.sh "" 2>"$tmp/err"; echo "rc=$?")
  fi
  check "$args argument: no stdout, exit 2" "rc=2" "$out"
  check "$args argument: usage on stderr" "usage: greet.sh <name>" "$(cat "$tmp/err")"
done

if [ -x bin/greet.sh ]; then echo "ok   script is executable"; else echo "FAIL script is executable"; fail=1; fi

exit "$fail"
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `bash tests/test_greet.sh`
Expected: `FAIL` lines (the script does not exist yet), exit status 1.

- [ ] **Step 3: Write the script**

Create `bin/greet.sh`:

```bash
#!/usr/bin/env bash
# Prints "hello NAME" for the first argument.
set -uo pipefail
if [ -z "${1:-}" ]; then
  echo "usage: greet.sh <name>" >&2
  exit 2
fi
printf 'hello %s\n' "$1"
```

Then: `chmod 755 bin/greet.sh`

- [ ] **Step 4: Run the tests to verify they pass**

Run: `bash tests/test_greet.sh` — expected: only `ok` lines, exit 0.
Run: `bash tests/run.sh` — expected: last line `ALL PASSED`.

- [ ] **Step 5: Commit**

```bash
git add bin/greet.sh tests/test_greet.sh
git commit -m "feat: add bin/greet.sh"
```

---

### Task 2: Shout script and its test

**Files:**
- Create: `bin/shout.sh`
- Test: `tests/test_shout.sh`

**Interfaces:**
- Consumes: nothing.
- Produces: `bin/shout.sh TEXT` — stdout TEXT with a-z upper-cased plus `\n`, exit 0; missing/empty TEXT: stderr `usage: shout.sh <text>`, exit 2.

Covers spec user story 2 and FR-003, FR-004, FR-005, FR-006, FR-007. `LC_ALL=C` makes `tr` change only ASCII letters, so `café` becomes `CAFé`.

- [ ] **Step 1: Write the failing test**

Create `tests/test_shout.sh`:

```bash
#!/usr/bin/env bash
# Behaviour tests for bin/shout.sh.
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

# Exact bytes: upper-cased text plus one newline (the trailing x keeps newlines).
out=$(bash bin/shout.sh "Hello, World 42" 2>"$tmp/err"; rc=$?; echo "x"; exit $rc)
rc=$?
check "upper-cases with one newline" "HELLO, WORLD 42
x" "$out"
check "exits with status 0" "0" "$rc"
check "prints nothing on stderr" "" "$(cat "$tmp/err")"

check "leaves upper case and symbols alone" "ABC-_!?" "$(bash bin/shout.sh "aBc-_!?")"
check "uses only the first argument" "HI" "$(bash bin/shout.sh hi extra args)"
check "treats --help as text" "--HELP" "$(bash bin/shout.sh --help)"
check "leaves non-ASCII letters alone" "CAFé" "$(bash bin/shout.sh "café")"

out=$(cd "$tmp" && bash "$repo/bin/shout.sh" hello 2>/dev/null; echo "rc=$?")
check "works from another directory" "HELLO
rc=0" "$out"

for args in none empty; do
  if [ "$args" = none ]; then
    out=$(bash bin/shout.sh 2>"$tmp/err"; echo "rc=$?")
  else
    out=$(bash bin/shout.sh "" 2>"$tmp/err"; echo "rc=$?")
  fi
  check "$args argument: no stdout, exit 2" "rc=2" "$out"
  check "$args argument: usage on stderr" "usage: shout.sh <text>" "$(cat "$tmp/err")"
done

if [ -x bin/shout.sh ]; then echo "ok   script is executable"; else echo "FAIL script is executable"; fail=1; fi

exit "$fail"
```

- [ ] **Step 2: Run the test to verify it fails**

Run: `bash tests/test_shout.sh`
Expected: `FAIL` lines (the script does not exist yet), exit status 1.

- [ ] **Step 3: Write the script**

Create `bin/shout.sh`:

```bash
#!/usr/bin/env bash
# Prints the first argument with ASCII letters in upper case.
set -uo pipefail
if [ -z "${1:-}" ]; then
  echo "usage: shout.sh <text>" >&2
  exit 2
fi
printf '%s\n' "$1" | LC_ALL=C tr 'a-z' 'A-Z'
```

Then: `chmod 755 bin/shout.sh`

- [ ] **Step 4: Run the tests to verify they pass**

Run: `bash tests/test_shout.sh` — expected: only `ok` lines, exit 0.
Run: `bash tests/run.sh` — expected: last line `ALL PASSED`.

- [ ] **Step 5: Commit**

```bash
git add bin/shout.sh tests/test_shout.sh
git commit -m "feat: add bin/shout.sh"
```
