# Kit deslop: design

**Date:** 2026-12-21
**Status:** Draft, awaiting review

## Summary

`/backroom:build` gets one new last step. After the builder has finished every
plan task, a fresh builder runs a new `backroom-kit-deslop` skill over the
feature branch's code diff and removes the AI slop the branch introduced,
without changing behaviour. The idea comes from pstack (poteto), where
`deslop` runs in the build phase, before commit. Review and ship do not
change. Only the Claude kit gets this; the Telegram team is unchanged.

## User stories

### 1. Cleaner code reaches review (P1)

When the owner runs `/backroom:build <slug>`, the code the reviewers see has
already had needless comments, defensive checks on trusted paths, type-bypass
casts, deep nesting and off-pattern code removed, so review spends its time on
correctness instead of smells.

**Independent test:** `tests/test_kit_files.sh` finds the deslop step in
`build.md` after the builder step and before the review step, naming the
`backroom-kit-deslop` skill and the `Work: Deslop` prompt.

**Acceptance scenarios**

1. **Given** the builder ended `OUTCOME: DONE` and its checks passed, **when**
   `/backroom:build` goes on, **then** it starts one fresh
   `backroom-kit-builder` with `Work: Deslop the branch diff` before it runs
   the review.
2. **Given** deslop made edits and the tests and e2e pass, **when** it ends,
   **then** there is exactly one new commit `refactor: deslop <slug>` and the
   tree is clean.
3. **Given** deslop found nothing to clean, **when** it ends, **then** it
   reports `OUTCOME: DONE nothing to clean`, adds no commit, and the review
   runs.

### 2. A failed cleanup never blocks the feature (P1)

The feature is already built when deslop runs. If deslop fails, its edits are
dropped and the build goes on to review as before.

**Independent test:** `tests/test_kit_files.sh` finds in `build.md` the
skip-on-failure wording: discard uncommitted edits, `git revert` for a
deslop commit that should not stay, `deslop skipped: <reason>`, then review;
and finds no `git reset` in the deslop step.

**Acceptance scenarios**

1. **Given** the tests fail after the cleanup, **when** deslop ends, **then**
   its uncommitted edits are discarded, nothing is committed, it ends
   `OUTCOME: FAILED <reason>`, `/backroom:build` tells the owner
   `deslop skipped: <reason>` and runs the review.
2. **Given** deslop ended `OUTCOME: FAILED` but left a deslop commit,
   **when** `/backroom:build` checks it, **then** the commit is undone with
   `git revert` (history is not rewritten) and the review runs.

### 3. The skill is installed with the kit (P2)

**Independent test:** `tests/test_install.sh` finds
`skills/backroom-kit-deslop/SKILL.md` in the installed plugin.

**Acceptance scenarios**

1. **Given** `install.sh --claude-scope` (or `--global`) runs, **when** it
   copies the plugin, **then** the new skill is installed with the others.

## Architecture

![Flow](images/2026-12-21-kit-deslop-design-flow.drawio.svg)

New: the skill `claude-plugin/skills/backroom-kit-deslop/SKILL.md` and one
step in `claude-plugin/commands/build.md` between "Start one builder" and
"Hand off to review". It reuses the `backroom-kit-builder` agent with a new
`Work:` value; no new agent. Unchanged: the builder's per-task loop, the
review command and skill, `/backroom:ship`, the Telegram team.

## Requirements

- **FR-001** `/backroom:build` runs the deslop step only after the builder
  ended `OUTCOME: DONE` and its checks passed, and before the review.
- **FR-002** The step starts one fresh `backroom-kit-builder` on the same
  `build:` model with the build prompt and
  `Work: Deslop the branch diff (load the backroom-kit-deslop skill)`.
- **FR-003** The skill's scope is the code files changed in
  `git diff origin/dev...HEAD`, and only lines the branch added or changed.
  It does not edit Markdown, anything under `docs/`, or test fixtures.
- **FR-004** The skill removes: comments that add nothing or break the
  file's style; defensive checks and `try/catch` on trusted internal paths;
  casts (such as `any`) used only to bypass the type checker; deep nesting an
  early return flattens; patterns inconsistent with the surrounding file.
- **FR-005** The skill keeps behaviour unchanged, makes minimal edits rather
  than rewrites, and keeps checks at real boundaries (user input, network,
  files, environment, process exit codes).
- **FR-006** After editing, the skill runs the `## Tests` command from
  `AGENTS.md`, and the `e2e:` command when set. Only when all pass does it
  commit once, `refactor: deslop <slug>`.
- **FR-007** The skill ends with a 1 to 3 sentence summary and one line:
  `OUTCOME: DONE`, `OUTCOME: DONE nothing to clean`, or
  `OUTCOME: FAILED <reason>`.
- **FR-008** On a failure the skill discards its uncommitted edits and
  commits nothing. `/backroom:build` checks that `git status --porcelain`
  prints nothing and that `HEAD` is the pre-deslop commit; if a deslop commit
  is there after `OUTCOME: FAILED`, it undoes it with `git revert --no-edit`.
  It never uses `git reset` or rewrites history.
- **FR-009** On a failure `/backroom:build` tells the owner
  `deslop skipped: <reason>` and runs the review. There is no retry.
- **FR-010** The skill names its sources: pstack's `deslop` (poteto, via
  `cursor-team-kit`), in the same `Sources:` style as the other kit skills.
- **FR-011** `build.md`'s report to the owner says whether deslop committed,
  found nothing, or was skipped.

## Failure handling

| Failure | Result |
|---|---|
| Tests or e2e fail after the cleanup | Edits discarded, no commit, `deslop skipped: <reason>`, review runs |
| Deslop ends `OUTCOME: FAILED` | Same as above |
| A deslop commit exists after `OUTCOME: FAILED` | `git revert --no-edit` of that commit, then review |
| Tree not clean after deslop | Uncommitted edits discarded (`git checkout -- .` and `git clean -fd` on files deslop touched), then as a failure |
| Nothing to clean | No commit, review runs |

## Success criteria

- **SC-001** Every `/backroom:build` that reaches review has run the deslop
  step first, or reported why it was skipped.
- **SC-002** A failed deslop never stops a build or rewrites branch history.
- **SC-003** `bash tests/run.sh` prints `ALL PASSED` with the new checks.

## Assumptions

- Base for the diff is `origin/dev`, the branch the feature PR targets.
- The deslop pass runs once per build, on the whole branch diff, not per
  task. The fix round in step 3 (after a blocking review) does not run
  deslop again, so the next review sees exactly the fixes.
- Deslop reuses the builder agent and its model; no new model setting.
- The skill is written in our own words, credited, since the pstack
  `deslop` is not installable in Claude Code.
- `/backroom:review` and its reviewers stay as they are: smells are still
  minor findings there.

## Out of scope

- The Telegram team (developer, reviewer, PM): no deslop step.
- Prose cleanup (pstack's `unslop`) of Markdown and docs.
- Running deslop per task or before every commit.
- A standalone `/backroom:deslop` command.
