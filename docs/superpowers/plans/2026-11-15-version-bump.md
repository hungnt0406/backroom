Mode: split
Developer model: cliproxy/claude-sonnet-5-5
Reviewer model: gpt-6.1-sol

# Version Bump to 1.1 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** `bin/version.sh` prints `backroom 1.1`, and its test expects that.

**Architecture:** Change one literal in the script and the matching literals in its test.

**Tech Stack:** bash (macOS bash 3.2).

**Spec:** `docs/superpowers/specs/2026-11-15-version-bump-design.md`

## Global Constraints

- Output, exact: `backroom 1.1` plus one newline; nothing on stderr; exit 0; arguments ignored; mode 755 kept.
- If `dev` has changed the version line (e.g. to `backroom 1.0.1`), resolve to `backroom 1.1` when rebasing.
- No new dependencies. Test command: `bash tests/run.sh` must print `ALL PASSED`.

## Parallelism

One task.

---

### Task 1: Bump the version to 1.1

**Files:**
- Modify: `bin/version.sh` (the `echo` line)
- Test: `tests/test_version.sh` (every expected `backroom 1.0`)

**Interfaces:**
- Consumes: nothing.
- Produces: `bin/version.sh` — stdout `backroom 1.1\n`, exit 0.

- [ ] **Step 1: Update the test to expect 1.1**

Run: `sed -i '' 's/backroom 1\.0/backroom 1.1/g' tests/test_version.sh`
Check: `grep -n 'backroom 1' tests/test_version.sh` shows only `backroom 1.1`.

- [ ] **Step 2: Run the test to verify it fails**

Run: `bash tests/test_version.sh`
Expected: `FAIL` lines (script still prints 1.0), exit 1.

- [ ] **Step 3: Change the script**

In `bin/version.sh`, the last line becomes:

```bash
echo "backroom 1.1"
```

- [ ] **Step 4: Run the tests to verify they pass**

Run: `bash tests/test_version.sh` — only `ok` lines, exit 0.
Run: `bash tests/run.sh` — last line `ALL PASSED`.

- [ ] **Step 5: Commit**

```bash
git add bin/version.sh tests/test_version.sh
git commit -m "feat: bump version to 1.1"
```
