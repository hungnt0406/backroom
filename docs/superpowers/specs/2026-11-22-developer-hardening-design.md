# Developer hardening: design

**Date:** 2026-11-22
**Status:** Draft, awaiting review

## Summary

A review of the developer role found four ways a run could be reported
wrongly or collide with another run. This change closes them in the
developer's instructions and in `bin/run-opencode.sh`. Larger items that need
the owner (opencode 2, the superpowers pin) are in
`need-review/2026-11-22-developer-upgrades.md`.

## User stories

### 1. A returned task must add a commit before review (P1)

**Independent test:** read step 6 of `profiles/developer/SOUL.md`.

**Acceptance scenarios**

1. **Given** a task the reviewer returned, **when** opencode prints
   `OUTCOME: DONE` without committing, **then** the run counts as
   `FAILED work was not committed`, because the check is `<start>..HEAD`
   and `<start>` is taken just before this run.

### 2. An echoed prompt is never read as the result (P1)

**Independent test:** `bash tests/test_run_opencode.sh`.

**Acceptance scenarios**

1. **Given** output that holds the prompt's line
   `OUTCOME: DEVIATION <reason> or OUTCOME: FAILED <reason>.` and no real
   outcome, **when** the runner reads it, **then** it prints
   `OUTCOME: FAILED no outcome line`.
2. **Given** a real `OUTCOME: DONE` followed by an echoed template line,
   **then** the runner prints `OUTCOME: DONE`.

### 3. Long runs survive the terminal limit (P2)

**Acceptance scenarios**

1. **Given** a run longer than the terminal's foreground limit, **when** the
   developer starts it, **then** it uses `background=true` and polls, with
   heartbeats, instead of a foreground command.

### 4. Two runs never share a prompt file, and a retry knows why (P2)

**Acceptance scenarios**

1. **Given** `$HERMES_KANBAN_TASK` is empty, **then** the prompt file is named
   from the id `kanban_show()` printed.
2. **Given** a first run that failed, **when** the developer retries,
   **then** the prompt names the failure and asks opencode to deal with any
   uncommitted changes it left.

## Requirements

- **FR-001** The DONE check uses `log <start>..HEAD`, `<start>` being HEAD
  just before the run. `base:` keeps its meaning for the reviewer.
- **FR-002** The runner ignores `OUTCOME:` lines that contain `<reason>`.
  No line of the prompt template starts with `OUTCOME:`.
- **FR-003** The developer always starts the runner in the background and
  polls it.
- **FR-004** The prompt file is `backroom-prompt-<task id>.txt`.
- **FR-005** A retry prompt carries the first run's reason.
- **FR-006** The runner sets `OPENCODE_DISABLE_CLAUDE_CODE_SKILLS=1`.
- **FR-007** `install.sh` copies each folder of `opencode/skills/` to
  opencode's skills folder, marks each copy with `.installed-by-backroom`,
  and replaces a folder there only if it has that mark.
- **FR-008** The headless exception tells opencode to hold the
  `constraint-driven-development` Floor, never run its interview, and end
  with `DEVIATION` when green needs a lower bar or the tests fail for a
  reason the plan does not cover. Added with the owner's approval on
  2026-11-22; see `need-review/2026-11-22-constraint-driven-development-skill.md`.

## Failure handling

| Failure | Result |
|---|---|
| opencode really ends with a reason that contains `<reason>` | Read as no outcome line, so the run counts as failed. Accepted: a real reason never holds the placeholder. |

## Success criteria

- **SC-001** `bash tests/run.sh` prints `ALL PASSED`.

## Assumptions

- The Hermes terminal's `background=true` and the process tool's `poll` and
  `log` actions are the ones the Hermes `opencode` skill documents.

## Out of scope

opencode 2, the superpowers pin, a runner-side time limit, JSON output,
refreshing a headless block that is already installed.
