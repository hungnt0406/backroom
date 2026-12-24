# /backroom:flow: plan

Spec: [spec.md](spec.md)

Test command: `bash tests/run.sh` from the repo root. It must print `ALL PASSED`.

## Interfaces

### How it is called

```
/backroom:flow            the design under way, or the current branch's feature
/backroom:flow kit-flow   a named feature
```

It prints its start point (`Starting at: build (the plan is reviewed)`), one
line per round (`Round 2 of 5: BLOCKING 1`) and a final report. It leaves
commits on `feature/<slug>` and nothing anywhere else.

### Module shape

- **New: the flow command.** Owns the start point, the decision rule, the round
  count, the stop rules and the final report. It holds none of the work.
- **Used as they are:** the design skill (sections 1 to 7), the plan skill
  (sections 1 to 4), the review skill, steps 1 to 3 of the build command, both
  subagents and both scripts. The flow says where it differs from them.
- **Changed text only:** the next-step lines of the design and plan commands and
  skills; the default models in the init command.

### Data it reads

| What | Where | Rule |
|---|---|---|
| Spec approved | `**Status:**` line of `spec.md` | starts with `Approved` |
| Plan reviewed | `plan.md` | has a `## Plan review` heading |
| Reviewed commit | `Reviewed:` line of `review.md` | nothing changed since when `git diff --name-only <reviewed>..HEAD` lists only `docs/tasks/<slug>/review.md` or nothing (the rule `/backroom:ship` uses) |
| Verdict | last line of `review.md` | `VERDICT: PASS` or `VERDICT: BLOCKING <n>` |
| Crashed reviewer | a `Reviewer verdict:` line in `review.md` | `VERDICT: FAILED` |
| Decision still open | `docs/tasks/<slug>/need-review/*.md` | contains `Waiting for the owner` |

### The command text

The command file has frontmatter (`description` ending in `(Backroom kit)`,
`argument-hint: "[<slug>]"`), a title, the slug line with `$ARGUMENTS`, and the
sections below with exactly these headings. The builder may tidy the wording but
must keep every rule.

```markdown
Takes a designed feature to a clean review without the owner. You run the steps;
subagents write and review the code. You never edit the feature's code yourself.
Running this command is the owner's approval of the spec. From here on, ask the
owner nothing except the open design questions in section 1 and at a stop.

## 1. Pick the start point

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
   - `VERDICT: PASS`: stop. Commit nothing more, or `/backroom:ship` will refuse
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
- The last line is `VERDICT: PASS`: say the next step is `/backroom:ship <slug>`,
  and stop.
- Otherwise: start with a fix, then round 1.

## 6. Final report

At every stop after section 1, tell the owner:

- the verdict, the rounds used, and why the flow stopped;
- what was fixed, what still blocks, and the minor findings, which are not fixed;
- whether deslop committed, found nothing to clean, or was skipped;
- whether the plan went unreviewed because its reviewer failed;
- any commit that no review has checked;
- what `git status --porcelain` prints, if anything: these edits must be committed
  or discarded before the flow can carry on;
- each record in `docs/tasks/<slug>/need-review/`: its path and what was decided;
- the next step: `/backroom:ship <slug>` after a PASS, else what the owner must
  decide, and that `/backroom:flow <slug>` carries on.

## Never

Never push, merge, open a pull request or rewrite history.
```

## Tasks

### Task 1: The kit's default reviewers use gpt-6.2-sol

- Waits on: none
- Files: `tests/test_kit_files.sh`, `claude-plugin/commands/init.md`, `docs/usage.md`, `CHANGELOG.md`
- Seams: the text of the init command, as `tests/test_kit_files.sh` reads it.
- What: the `review-spec` and `review-break-it` defaults become
  `cliproxy/gpt-6.2-sol` in the init command and the usage guide's copy of them.
  Change the test first and see it fail. Existing `## Models` sections, and the
  Hermes reviewer's own default, stay as they are. Covers FR-010.
- Proof: `bash tests/test_kit_files.sh` shows `ok` for both lines, and
  `git grep -n 'cliproxy/gpt-6.1-sol' -- claude-plugin/commands docs/usage.md`
  prints nothing.

### Task 2: The flow command

- Waits on: none
- Files: `tests/test_kit_files.sh`, `tests/test_install.sh`, `claude-plugin/commands/flow.md`
- Seams: the text of the command, one section at a time (from its `## ` heading
  to the next, as the recheck and deslop checks do), and the files an install
  puts in the plugin.
- What: the command text above, whole, because no part of it runs correctly
  without the others. Work test-first, one section at a time. The checks look
  inside the section that owns the rule:
  - frontmatter description, by adding `flow` to the existing command list;
  - section 1: the slug order (the design under way before the current branch),
    each start row, the clean-tree check, the build model check,
    `Waiting for the owner`, a draft spec approved whichever row matches,
    `/backroom:design` (stories 1.4, 2.1, 2.2);
  - section 2: the approved status line, that section 8 is skipped, open
    questions first (stories 1.1, 1.2, 1.3);
  - section 3: the four hard stops, the record folder, `Waiting for the owner`,
    the `Retry:` and `Decisions:` lines, the new start commit, the new plan task
    for changed work (stories 4.1, 4.2);
  - section 4: build steps 1, 2 and 3 only, never step 4, and the earlier-run
    check (stories 2.1, 5.4);
  - section 5: `at most 5 rounds`, `Round <r> of 5`, the five outcomes in their
    order, the once-more rule for a crashed reviewer, `word for word`, and the
    three earlier-review starts (stories 3.1 to 3.4, 5.1 to 5.3);
  - section 6: `need-review/`, minor findings, unreviewed commits, leftover edits,
    `/backroom:ship <slug>` (stories 3.1, 4.3);
  - `git push`, `gh pr` and `git merge` appear nowhere in the file, and the
    never line does.
  Also check that `build.md` still has the headings of the steps the flow names,
  and add the command to the list of kit files an install must contain.
- Proof: `bash tests/test_kit_files.sh` and `bash tests/test_install.sh` print no
  `FAIL` line, and show `ok   command flow has a description` and
  `ok   plugin has kit file commands/flow.md`.

### Task 3: The owner is told about it

- Waits on: 2
- Files: `tests/test_kit_files.sh`, `tests/test_docs.sh`, `claude-plugin/commands/design.md`, `claude-plugin/commands/plan.md`, `claude-plugin/skills/backroom-kit-design/SKILL.md`, `claude-plugin/skills/backroom-kit-plan/SKILL.md`, `README.md`, `docs/usage.md`, `CHANGELOG.md`
- Seams: the text of those files, through the two test scripts.
- What: covers FR-009.
  - The design command and skill, when asking for approval, say the owner can run
    `/backroom:flow <slug>` instead: it approves the spec and does the rest. The
    plan command and skill name it beside `/backroom:build <slug>`.
  - The usage guide's kit section describes it after the numbered steps: when to
    run it, where it starts, the 5 rounds, the stops, the decision records, and
    that it never pushes. The README's command list and the changelog's
    `Unreleased` `Added` list name it.
- Proof: `bash tests/run.sh` prints `ALL PASSED`.

## Plan review

Model: opus (the owner asked not to use `gpt-6.2-sol`, which was rate limited; its
run was stopped before a verdict). Verdict: `VERDICT: BLOCKING 1`.

1. Blocking: with no slug given, the current branch wins over the feature just
   designed, so the flow could approve and build another feature. Decided by the
   owner: the feature being designed comes first. FR-002 changed to match.
2. Minor: a draft spec that already has a plan was built without approval. Fixed.
3. Minor: a decision that changes finished work, or is answered in a later run,
   might not reach the next builder. Fixed.
4. Minor: the check for new commits passed when a retried builder wrote nothing.
   Fixed.
5. Minor: after a stop with leftover edits the report said a rerun carries on, but
   it would refuse. Fixed.
