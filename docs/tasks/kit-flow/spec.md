# /backroom:flow: design

**Date:** 2026-12-25
**Status:** Approved by the owner, 2026-12-25

## Summary

`/backroom:flow [<slug>]` takes a designed feature to a clean review without
the owner. It writes whatever is still missing (the spec, the plan), builds,
then reviews and fixes until no finding is blocking, for at most 5 reviews.
Today the owner starts each kit command by hand, approves the spec after
already answering every question, and `/backroom:build` stops after one fix.

## User stories

### 1. From answered questions to a clean review (P1)

The owner has answered the design questions and types `/backroom:flow`. The
session writes the spec and the plan, builds and reviews, with no approval
step in between. Running the command is the owner's approval of the spec.

**Independent test:** in a scratch repo, run `/backroom:design` up to the last
answer, then `/backroom:flow`; send nothing more and read the final report.

**Acceptance scenarios**

1. **Given** a design session with every question answered and no spec, **when**
   the owner runs `/backroom:flow`, **then** it writes and commits the spec with
   the status `Approved by the owner through /backroom:flow, YYYY-MM-DD`, then
   the plan and its plan review, then builds and reviews, without asking for
   approval.
2. **Given** a design session with questions still open, **when** the owner runs
   `/backroom:flow`, **then** it asks all of them first, and starts writing only
   once they are answered.
3. **Given** a spec whose status is still a draft, **when** the owner runs
   `/backroom:flow`, **then** it sets the approved status, commits it and goes on
   to the plan.
4. **Given** no spec and no design under way, **when** the owner runs
   `/backroom:flow`, **then** it changes nothing and says to run
   `/backroom:design` first.

### 2. From a finished plan (P1)

**Independent test:** in a scratch repo with a committed spec and plan, run
`/backroom:flow <slug>`; the first subagent started is the builder.

**Acceptance scenarios**

1. **Given** a plan with its `## Plan review` section and nothing built, **when**
   the owner runs `/backroom:flow <slug>`, **then** it starts at the build and
   leaves the spec and plan as they are.
2. **Given** a plan with no `## Plan review` section, **when** the owner runs
   `/backroom:flow <slug>`, **then** it runs the plan review before the build.

### 3. Review and fix until nothing blocks (P1)

One round is one review. Round 1 is the full review by three reviewers; rounds
2 to 5 are rechecks, which turn into a full review by the existing recheck
rules.

**Independent test:** run the flow on a feature whose first review blocks; read
the review and fix commits on the branch.

**Acceptance scenarios**

1. **Given** a review that ends `VERDICT: PASS`, **when** the flow reads it,
   **then** it stops and says the next step is `/backroom:ship <slug>`. Minor
   findings are reported and not fixed.
2. **Given** round 1, 2, 3 or 4 ends `VERDICT: BLOCKING <n>`, **when** no stop
   rule applies, **then** one fresh builder fixes exactly the blocking findings,
   copied word for word, and the next round runs.
3. **Given** round 5 ends `VERDICT: BLOCKING <n>`, **when** the flow reads it,
   **then** it stops with no further fix and lists what still blocks.
4. **Given** the same blocking finding is still open after two fix attempts,
   **when** the flow reads that review, **then** it stops early and shows the
   finding and both attempts.

### 4. Decisions while nobody is there (P1)

**Independent test:** run the flow on a plan that makes the builder report a
deviation inside the owner's answers; a record is committed and the build goes
on.

**Acceptance scenarios**

1. **Given** a plan-review finding or a builder deviation that needs an owner
   decision, **when** it is not a hard stop, **then** the flow takes the option it
   would have recommended, commits a record in `docs/tasks/<slug>/need-review/`,
   changes the plan (and the spec when the decision changes it), and goes on.
2. **Given** such a decision contradicts an answer the owner gave or the spec
   they approved, adds a dependency, risks losing data, or weakens security,
   **when** it comes up, **then** the flow stops, commits the record and asks.
3. **Given** the flow ends, for any reason, **when** it reports, **then** it lists
   every decision it took, each with its record's path.

### 5. Run it again after a stop (P2)

**Independent test:** stop a flow after a blocking review and run it again; it
does not rebuild the feature.

**Acceptance scenarios**

1. **Given** a blocking review with no commit after it but the report's own,
   **when** the owner runs `/backroom:flow <slug>`, **then** it starts with a fix,
   and counts 5 new rounds.
2. **Given** a review with later commits, **when** the owner runs it, **then** it
   starts with a recheck.
3. **Given** a passing review with no later commits, **when** the owner runs it,
   **then** it only says the next step is `/backroom:ship <slug>`.
4. **Given** some plan tasks are committed and there is no review, **when** the
   owner runs it, **then** the builder keeps the committed tasks and does the
   rest.

## Architecture

One new command file, `claude-plugin/commands/flow.md`. It runs in the owner's
session and holds only the order, the start point, the round count and the stop
rules. The work stays in the existing design, plan and review skills and in
steps 1 to 3 of `/backroom:build`; the flow says where it differs from them (no
spec approval, no question for an ordinary decision, its own fix loop in place
of build's step 4). No new skill, subagent, script, model setting or
dependency. `install.sh` already copies every file in `claude-plugin/commands`.

`/backroom:build` run by itself is unchanged: one fix, then it stops.

## Requirements

- **FR-001** The flow must pick its start point from the feature's files and
  commits, and say which one it picked.
- **FR-002** The slug is the argument, else the feature being designed in this
  session, else the current branch's `feature/<slug>`; otherwise it asks.
- **FR-003** After the open design questions are answered, the flow must not ask
  the owner anything except at a stop.
- **FR-004** It must run at most 5 reviews in one run, and never end on a fix
  that no review has checked, except when a later step failed; it then says so.
- **FR-005** A fix must contain exactly the blocking findings of the last
  report, word for word, including failing tests and scenarios with no evidence.
- **FR-006** It must say each round's number and verdict as it goes, for example
  `Round 2 of 5: BLOCKING 1`.
- **FR-007** The final report gives the verdict, the rounds used, what was fixed,
  what still blocks, the minor findings, the deslop result, and the decisions
  taken.
- **FR-008** It must never push, merge, open a pull request, rewrite history or
  edit the feature's code itself.
- **FR-009** `/backroom:design` and `/backroom:plan` must name `/backroom:flow`
  as a next step, and the README, usage guide and changelog must describe it.
- **FR-010** The `review-spec` and `review-break-it` defaults `/backroom:init`
  writes are `cliproxy/gpt-6.2-sol`. The usage guide shows the same defaults. This
  repo's own `AGENTS.md` uses `opus` for `review-plan`, `review-spec` and
  `review-break-it` for now, because `gpt-6.2-sol` is rate limited. Repos that
  already have a `## Models` section keep theirs.

## Failure handling

| Failure | Result |
|---|---|
| Uncommitted changes at the start | Shows them and stops |
| The plan reviewer fails or gives no verdict | As today: the plan stands, unreviewed; the final report says so |
| A builder fails, in the build or in a fix | One retry with the reason, then stops |
| The builder reports the same deviation again after the decision was written | Stops and asks |
| Deslop fails | As today: skipped, and the report says so |
| A reviewer crashes (`VERDICT: FAILED`) | Runs that reviewer once more in the same round. A second crash stops the flow; no builder is sent to fix a crash |
| The session ends midway | Commits stay; running the flow again picks up from them |

## Success criteria

- **SC-001** With every question answered and no hard stop, the owner types one
  command and nothing else before the final report.
- **SC-002** No run has more than 5 review rounds.
- **SC-003** After a passing flow, `/backroom:ship` accepts the branch without
  another review.
- **SC-004** The repo's tests pass, with checks for the flow command's start
  points, round limit, stop rules and never-push rule.

## Assumptions

- The repo's tests check the text of the kit files, as they do for the other kit
  commands. They cannot prove how a live session behaves; that needs a real run.
- `feature/spec-visuals` and `feature/remove-claude-pm` touch the same docs and
  tests. Whichever merges later may have small conflicts to resolve.

## Out of scope

- Shipping: the owner still runs `/backroom:ship`.
- Fixing minor findings.
- A setting for the number of rounds.
- The Hermes and Telegram flow.
