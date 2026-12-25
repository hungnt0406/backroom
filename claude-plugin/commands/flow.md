---
description: Take a designed feature to a clean review without the owner, in at most 5 review rounds; --ship then opens the pull request to dev, --merge merges it (Backroom kit)
argument-hint: "[<slug>] [--ship [--merge]]"
---
# /backroom:flow

The feature slug: $ARGUMENTS

Takes a designed feature to a clean review without the owner. You run the steps;
subagents write and review the code. You never edit the feature's code yourself.
Running this command is the owner's approval of the spec. From here on, ask the
owner nothing except the open design questions in section 1 and at a stop.

## 1. Pick the start point

Take `--ship` and `--merge` off the arguments first; what is left is the slug.
`--ship` turns on section 6, whichever row below matches. `--merge` without `--ship`:
say it needs `--ship`, and stop before changing anything.

Slug: as given, else the feature being designed in this session, else the
current branch's `feature/<slug>`; otherwise ask. Worktree: the current checkout if
it is on `feature/<slug>`, else `.worktrees/feature/<slug>`. Everything below
happens there.

With a worktree, check first:

- `git status --porcelain` prints nothing. If not, show it and stop.
- `"${CLAUDE_PLUGIN_ROOT}/bin/backroom-kit-models" <worktree> build` prints a
  Claude name or `inherit`. If not, say `build:` must be a Claude name, and stop.
- A record in `docs/tasks/<slug>/need-review/` that says `Waiting for the owner`:
  ask the owner about it now, then finish it as section 3 says.
- `spec.md` exists and its status does not start with `Approved`: do "Approve"
  (section 2) now, whichever row below matches. Skip this when `review.md` ends
  `VERDICT: PASS`.

Then take the first row that matches, and tell the owner which one:

| Found | Start |
|---|---|
| `review.md` | section 5, "Starting from an earlier review" |
| `plan.md` with a `## Plan review` section | section 4 |
| `plan.md` without one | the plan review (section 2), then section 4 |
| `spec.md` | section 2, from "Plan" |
| A design under way in this session (the owner's request was played back) | section 2, from the top |
| None of these | change nothing, say to run `/backroom:design` first, and stop |

## 2. Spec and plan

Load the `backroom-kit-design` skill, unless it is loaded already.

- **Questions.** Finish its sections 1 to 5: ask everything still open, in its
  rounds, and wait for the answers. A `NEEDS CLARIFICATION` in a spec is an open
  question too. When none is left, ask nothing more.
- **Spec.** Follow its sections 6 and 7. Skip section 8: do not ask for approval.
- **Approve.** When the spec's status does not start with `Approved`, first ask
  any question still open, then set
  `**Status:** Approved by the owner through /backroom:flow, YYYY-MM-DD` and
  commit `docs: approve the spec for <slug>`.
- **Plan.** Load the `backroom-kit-plan` skill and follow its sections 1 to 4.
  Where it says to ask the owner about a finding, use section 3 below instead.
  Skip its hand-off and go on to section 4.

## 3. Decisions without the owner

For a plan-review finding or a builder's `OUTCOME: DEVIATION` that needs an owner
decision. It is a **hard stop** when any choice you would recommend:

- contradicts an answer the owner gave or the spec they approved,
- adds a dependency,
- risks losing or corrupting data, or
- weakens security.

When unsure, it is a hard stop.

Every decision gets a record, `docs/tasks/<slug>/need-review/YYYY-MM-DD-<topic>.md`,
in the format `AGENTS.md` gives. A builder that deviated has already committed
one: edit it.

- **Not a hard stop:** take the option you would recommend and write it under
  **Decision**. Change the plan, and the spec too when it now says something
  different. Commit them together as `docs: decide <topic> for <slug>` and go on.
  When the decision changes work that is already committed, add that change as a
  new task at the end of the plan: builders skip tasks already committed.
- **Hard stop:** write `Waiting for the owner` under **Decision**, and commit. Settle
  the other findings first, then ask about all hard stops in one message, each
  with your recommendation. When the owner answers, replace that line with the
  answer, change the plan and spec to match in the same way, commit, and go on from the same
  place with the same round count.

In a plan review, write and commit `## Plan review` before you ask, naming the
record of each finding that waits.

After a builder's deviation is decided, start a fresh builder with the same
prompt plus:

    Retry: the last builder stopped for a decision: <reason>
    The decision is in <record path>. Tasks already committed stay done.

Save a new start commit after the `docs: decide` commit, so the check for new
commits counts only what this builder adds. From then on, every builder prompt,
fixes and later runs included, has the line `Decisions: <paths of the decided
records>`. This does not use up the one retry a failed builder gets. The same deviation
again after its decision is a hard stop.

## 4. Build

Read `${CLAUDE_PLUGIN_ROOT}/commands/build.md` and follow its steps 1, 2 and 3
only. Never its step 4: section 5 takes its place. `${CLAUDE_PLUGIN_ROOT}` in that
file means the same folder as here. The differences:

- `OUTCOME: DEVIATION`: use section 3.
- Work from an earlier run: find the commit that added the plan
  (`git log --diff-filter=A --format=%H -- docs/tasks/<slug>/plan.md`, the last
  line). When `git log --oneline <that commit>..HEAD -- . ':!docs/tasks/<slug>'`
  prints anything, add to the first builder's prompt:

      Retry: an earlier run stopped before the plan was finished.
      Tasks already committed stay done.

  The start commit stays the HEAD this builder starts from. No new commit is
  fine only when the builder names, for every plan task, the commit that already
  did it, and `git log` shows those commits.

## 5. Review and fix, at most 5 rounds

One round is one review. Count from 1 in every run of this command.

1. **Review.** Load the `backroom-kit-review` skill and follow it. With no
   `review.md`, run the full review. Otherwise run its recheck (section 7), which
   turns into a full review by its own rules.
   A reviewer that ends `VERDICT: FAILED`, or with no verdict line, is run once
   more before the report is written.
2. Say `Round <r> of 5: <PASS or BLOCKING n>`.
3. Take the first that applies:
   - `VERDICT: PASS`: go to section 6. Commit nothing more, or `/backroom:ship` will refuse
     the branch.
   - A reviewer crashed twice: stop. Never send a builder to fix a crash.
   - A blocking finding is still open after two fix attempts in this run: stop,
     and show the finding and both attempts. The same failure in other words is
     the same finding.
   - This was round 5: stop, with no further fix.
   - Otherwise fix, then start the next round.

**Fix.** Save `git rev-parse HEAD`. Start one fresh builder with the prompt of
build step 2, but with `Work: Fix exactly these reviewer findings, nothing else:`
followed by what still blocks, copied word for word from `review.md`: the open
blocking findings, failing tests or e2e with their output, and scenarios with no
evidence. In a report with a recheck, only its last recheck, `## Tests` and
`## Acceptance scenarios` say what is open. Check the commits, retry once on
`OUTCOME: FAILED`, and use section 3 on `OUTCOME: DEVIATION`, as in the build. A
second `OUTCOME: FAILED` stops the flow. Never run deslop again.

**Starting from an earlier review.** Take the commit on the `Reviewed:` line and
run `git diff --name-only <reviewed>..HEAD`. Take the first that applies:

- The command fails, there is no `Reviewed:` line, a reviewer ended
  `VERDICT: FAILED`, or a file other than `docs/tasks/<slug>/review.md` is listed:
  start with round 1.
- The last line is `VERDICT: PASS`: go to section 6.
- Otherwise: start with a fix, then round 1.

## 6. Ship, with `--ship` only

Without `--ship`, skip this section. With it, run this only after a `VERDICT: PASS`:
the flag is the owner's request to push the feature branch and open its pull
request to `dev`. `--merge` is the owner's request to merge that one pull request too.

Read `${CLAUDE_PLUGIN_ROOT}/commands/ship.md` and follow its sections 1 and 2 for
this slug, then take the CI status as its section 3 says. Only with `--merge`, follow
its section 4 as `/backroom:ship <slug> --merge` does. Do not ask about the worktree; keep it.

If a check fails, or the push, the pull request or the merge does, stop and report it with the
output; do not fix it. Once the owner has, `/backroom:flow <slug> --ship` tries again
(with `--merge` if it was given),
and reviews first if the branch changed.

## 7. Final report

At every stop after section 1, tell the owner:

- the verdict, the rounds used, and why the flow stopped;
- what was fixed, what still blocks, and the minor findings, which are not fixed;
- whether deslop committed, found nothing to clean, or was skipped;
- whether the plan went unreviewed because its reviewer failed;
- any commit that no review has checked;
- what `git status --porcelain` prints, if anything: these edits must be committed
  or discarded before the flow can carry on;
- each record in `docs/tasks/<slug>/need-review/`: its path and what was decided;
- with `--ship`: the pull request's link, its CI status and, with `--merge`, the merge
  commit; or which check or command
  failed and why;
- the next step: `/backroom:ship <slug>` after a PASS that was not shipped; after a
  shipped but not merged one, merging is the owner's call; else what the owner must
  decide, and that `/backroom:flow <slug>` carries on.

## Never

Never merge without `--merge`, and then only into `dev`; never rewrite history. Never push or open a pull request without `--ship`.
