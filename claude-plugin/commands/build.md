---
description: Build every task of a feature's plan with one builder subagent, then review it (Backroom kit)
argument-hint: "<slug>"
---
# /backroom:build

The feature slug: $ARGUMENTS

You run the build; the `backroom-kit-builder` subagent writes the code. You do
not edit code yourself.

## 1. Check the inputs

- Slug: as given, or the current branch's `feature/<slug>`; otherwise ask.
- Worktree: the current checkout if it is on `feature/<slug>`, else
  `.worktrees/feature/<slug>`. It must exist and be on `feature/<slug>`.
- `docs/tasks/<slug>/spec.md` and `docs/tasks/<slug>/plan.md` must exist
  there. If the plan is missing, tell the owner to run `/backroom:plan`.
- `git status --porcelain` must print nothing. If not, show it and stop.
- Model: `"${CLAUDE_PLUGIN_ROOT}/bin/backroom-kit-models" <worktree> build`.
  A Claude name (`opus`, `sonnet`, `haiku`) is passed as the subagent's
  model; `inherit` passes none. A `provider/model` value cannot run the
  builder: tell the owner `build:` must be a Claude name, and stop.
- e2e: if `AGENTS.md` has an `e2e:` line under `## Tests`, note the command.
  If not, say `e2e: not set up (run /backroom:e2e)`.

## 2. Start one builder

Save `git rev-parse HEAD` as the start commit. Start one fresh
`backroom-kit-builder` subagent on that model, with this prompt:

```
BACKROOM KIT BUILD
Worktree: <absolute worktree path>
Branch: feature/<slug>
Slug: <slug>
Spec: docs/tasks/<slug>/spec.md
Plan: docs/tasks/<slug>/plan.md
e2e: <the e2e command, or "not set up">
Work: Implement every task in the plan, in plan order.
```

It ends with one line: `OUTCOME: DONE`, `OUTCOME: DEVIATION <reason>` or
`OUTCOME: FAILED <reason>`.

- `OUTCOME: DEVIATION`: the builder has written and committed a record in
  `docs/tasks/<slug>/need-review/`. Stop the build, show the owner that
  record, and ask what to do. Do not guess.
- `OUTCOME: FAILED`: one retry. Start one more fresh builder with the same
  prompt plus these lines, the reason copied word for word:

  ```
  Retry: the first try failed: <reason>
  Run git status first. Its uncommitted changes may still be there: finish
  or revert them. Tasks already committed stay done.
  ```

  A second `OUTCOME: FAILED` stops the build: tell the owner which task
  failed and why.
- `OUTCOME: DONE`: check it yourself. `git status --porcelain` prints
  nothing and `git log --oneline <start commit>..HEAD` shows new commits. If
  either check fails, treat it as `OUTCOME: FAILED <what the check showed>`.

## 3. Deslop

Run this only after the builder ended `OUTCOME: DONE` and its checks passed.
Save `git rev-parse HEAD` as the pre-deslop commit. Start one fresh
`backroom-kit-builder` subagent on the same model, with the prompt from step 2
but with this `Work:` line:

```
Work: Deslop the branch diff (load the backroom-kit-deslop skill)
```

It ends with `OUTCOME: DONE`, `OUTCOME: DONE nothing to clean` or
`OUTCOME: FAILED <reason>`.

- `OUTCOME: DONE`: check it yourself. `git status --porcelain` prints nothing
  and `git log --oneline <pre-deslop commit>..HEAD` shows exactly one commit.
  If either check fails, treat it as `OUTCOME: FAILED <what the check showed>`.
- `OUTCOME: DONE nothing to clean`: no new commit. Go on.
- `OUTCOME: FAILED <reason>`, or a failed check: if `git status --porcelain`
  prints anything, discard those uncommitted edits. For each commit in
  `<pre-deslop commit>..HEAD`, newest first, run `git revert --no-edit <commit>`.
  Never rewrite history. Tell the owner `deslop skipped: <reason>`. Do not
  retry.

Then go on to step 4. The fix round in step 4 does not run deslop again.

## 4. Hand off to review

When every task is done and deslop has run or been skipped, run the review
yourself: follow the `/backroom:review` steps (load the `backroom-kit-review`
skill) for this slug.

- `VERDICT: PASS`: tell the owner, and say the next step is
  `/backroom:ship <slug>`.
- `VERDICT: BLOCKING <n>` or a reviewer `VERDICT: FAILED`: start one fresh
  builder with the prompt above, but with
  `Work: Fix exactly these reviewer findings, nothing else:` followed by the
  blocking findings copied word for word from `review.md`. Check its commits
  as above. Then stop and report to the owner what was fixed, and that
  `/backroom:review <slug> --recheck` should run next. Never run a second fix round.

Either way, the report to the owner says whether deslop committed, found
nothing to clean, or was skipped.

Never push. Never merge.
