---
name: backroom-kit-review
description: Use for /backroom:review (and the review step of /backroom:build). Runs the Spec, Standards and Break-it reviewers in parallel on origin/dev...HEAD, each on its own model, and writes docs/tasks/<slug>/review.md with one final VERDICT line. With --recheck, one reviewer checks only the fixes since the last review.
---

# Backroom kit: review

Sources: Matt Pocock two-axis review (spec and standards kept separate, smell
baseline), pstack interrogate and proof by running (Break-it), Superpowers
verification-before-completion (no claim without output).

You never edit the code under review. The only file you write in the repo is
the report.

With `--recheck`, do sections 1 and 7 only.

## 1. Set up

- Worktree: the current checkout if it is on `feature/<slug>`, else
  `.worktrees/feature/<slug>`. Its spec is `docs/tasks/<slug>/spec.md`.
- `git -C <worktree> fetch origin`. The change under review is
  `git -C <worktree> diff origin/dev...HEAD`.
- Save `git -C <worktree> rev-parse HEAD` as the reviewed commit.
- e2e: the `e2e:` line under `## Tests` in `AGENTS.md`, if any.
- Drift: if the caller gives `Drift: yes` (after `/backroom:tend` merged
  `origin/dev` in), put it in every reviewer prompt.

## 2. Three reviewers, in parallel

For each axis `spec`, `standards`, `break-it`:

1. Model: `"${CLAUDE_PLUGIN_ROOT}/bin/backroom-kit-models" <worktree> review-<axis>`.
2. Write the reviewer's prompt (section 3) to
   `${TMPDIR:-/tmp}/backroom-kit-review-<slug>-<axis>.md`, outside the repo.
3. Start the reviewer:
   - The model contains `/` (a `provider/model`, for example
     `cliproxy/gpt-6.1-sol`): run
     `"${CLAUDE_PLUGIN_ROOT}/bin/backroom-kit-review" <worktree> <model> <prompt-file>`
     with the Bash tool. It prints the report and ends with one line
     `VERDICT: PASS`, `VERDICT: BLOCKING <n>` or `VERDICT: FAILED <reason>`.
     It can take 30 minutes, so run it in the background. It stops itself
     after 10 minutes with no output or 30 minutes in all.
   - Otherwise (`opus`, `sonnet`, `haiku`, `inherit`): start a
     `backroom-kit-reviewer` subagent on that model (`inherit` passes no
     model) with the prompt file's contents as its prompt.

Start all three in the same message so they run at the same time. Wait for
all three.

A reviewer that ends `VERDICT: FAILED no output ...` or
`VERDICT: FAILED still running ...` was stopped by the script: that says nothing
about the code. Run that axis once more, as a `backroom-kit-reviewer` subagent
on `opus` with the same prompt, and use its report and verdict instead. In
`review.md` its section starts `Model: opus, after <model> was stopped: <reason>.`

## 3. The reviewer prompt

```
BACKROOM KIT REVIEW
Worktree: <absolute worktree path>
Axis: <Spec | Standards | Break-it>
Spec: docs/tasks/<slug>/spec.md
Diff: git diff origin/dev...HEAD
Test command: <from AGENTS.md>
e2e: <command, or "not set up">
Drift: <yes, or leave out>

<the axis instructions below, and the finding rules>

End with exactly one line: VERDICT: PASS, or VERDICT: BLOCKING followed by
the number of blocking findings.
```

Axis instructions:

- **Spec**: Does the diff do what the spec says, all of it and nothing else?
  Map every acceptance scenario to evidence (a test name, command output you
  produced, or a file and line). A scenario with no evidence is blocking. Work
  the spec does not ask for is a finding.
- **Standards**: Does the diff follow `AGENTS.md` and the code's existing
  conventions? Check it against the smell baseline: duplicated code, long
  functions, shallow modules (an interface as complex as what it hides),
  feature envy, unclear names, dead code, tests that go through internals,
  tautological tests, mocks that drift from the real thing. Smells are minor
  unless they cause a real failure.
- **Break-it**: Try to break the change: edge inputs, empty and huge values,
  bad state, concurrency, failure paths, security. That the plan prescribes a
  behaviour does not make it right. Keep only findings you
  proved by running something; give the exact command and its output. A
  finding you could not reproduce is dropped.

With `Drift: yes`, every axis also looks for drift: code on `origin/dev` that
calls, imports or documents something the branch moved, renamed or deleted.
Each one found and shown is a blocking finding.

Finding rules (all axes). A finding counts only if all are true:

- It is in the diff (introduced by this change).
- It is shown to happen: the input, path or state that triggers it, run or
  traced through the code.
- It affects correctness, security, data, or what the spec requires.

Blocking: wrong behaviour, data loss or corruption, a security exposure, an
unmet acceptance scenario, failing tests. Code smells, style and preference
are minor. Every finding gives the file and line, how to reproduce it, and
what would resolve it. Reviewers never edit files and never write in the repo.

## 4. Run the checks yourself

Run the test command from `AGENTS.md` in the worktree and keep its output.
If `e2e:` is set, run it too; otherwise write `e2e: not set up (run /backroom:e2e)`.
Map every acceptance scenario in the spec to evidence.

## 5. Write the report

Write `docs/tasks/<slug>/review.md`:

```markdown
# Review: <slug>

Reviewed: <reviewed commit>
Full review: <reviewed commit>
Diff: origin/dev...<reviewed commit>

## Spec
Model: <model>. <the reviewer's findings, blocking first, then minor>
Reviewer verdict: <its VERDICT line>

## Standards
...

## Break-it
...

## Tests
<command and its output, trimmed to the summary>
<e2e command and output, or "e2e: not set up (run /backroom:e2e)">

## Acceptance scenarios
| Scenario | Evidence |
|---|---|

VERDICT: PASS
```

Keep the three reviewer sections separate; do not merge or re-rank their
findings. Drop any finding that breaks the finding rules, and say so in one
line.

The last line is exactly one of:

- `VERDICT: PASS`: no blocking findings, every reviewer returned a verdict,
  the tests (and e2e, if set up) pass, and every scenario has evidence.
- `VERDICT: BLOCKING <n>`: otherwise. `<n>` counts the blocking findings,
  plus one for each reviewer that returned `VERDICT: FAILED` (say why in its
  section), plus one for failing tests or e2e, plus one for each scenario
  with no evidence.

## 6. Commit

Commit only the report, on the feature branch: `docs: review for <slug>`.
Never push. Tell the owner the verdict and the blocking findings. On PASS the
next step is `/backroom:ship <slug>`; on BLOCKING it is `/backroom:build <slug>`
with those findings.

## 7. Recheck (`--recheck`)

One reviewer checks the fixes made since the last review. `<last>` is the
commit on the `Reviewed:` line of `docs/tasks/<slug>/review.md`; `<full>` is
the one on its `Full review:` line, or `<last>` when there is no such line.

First check that a recheck is enough. In these cases say why, and run the full
review (sections 1 to 6) instead:

- There is no `review.md`, or a reviewer in it ended `VERDICT: FAILED`.
- `git merge-base --is-ancestor <last> HEAD` fails.
- `git merge-base origin/dev <full>` and `git merge-base origin/dev HEAD` print
  different commits: the branch took in `dev` since, so its diff is a new one.
- A commit in `<last>..HEAD` does something other than fix the report's
  findings. What goes with a fix is part of it: its tests, its decision record,
  and plan or doc lines that describe the fixed behaviour. The report's own
  commit does not count.
- `<full>..HEAD` changes the spec, a public interface, the data model or a
  dependency.
- `git diff --shortstat <full>..HEAD`, leaving out `docs/` and the tests, shows
  more than 300 lines added and deleted.

If `git diff --name-only <last>..HEAD` lists nothing but `review.md`, there is
nothing to recheck: say so and stop.

Start one reviewer, as in section 2, on the `review-break-it` model, with the
prompt of section 3, but with these lines:

```
Axis: Recheck
Report: docs/tasks/<slug>/review.md
Diff: git diff <last>..HEAD -- . ':!docs/tasks/<slug>/review.md'
```

and these axis instructions:

- **Recheck**: Do the commits in `Diff:` really fix the findings in `Report:`?
  1. Run the reproduction of every blocking finding, and of every minor one
     the commits claim to fix. Say of each: fixed or not, with the output.
  2. Look for other paths to the same failure anywhere in the feature
     (`git diff origin/dev...HEAD`), not only on the path the finding named.
  3. Go through every change in `Diff:` and look for new problems, against the
     spec and `AGENTS.md`. A change that is not part of a fix is a blocking
     finding, because only a full review covers it. A fix's tests, its decision
     record, and plan or doc lines that describe it are part of the fix.
  In the finding rules, "the diff" means `git diff origin/dev...HEAD`. A
  blocking finding that is not fixed is still blocking. Repeat an old minor
  finding only if you now show it is blocking.

Run the checks of section 4 yourself. Then edit `review.md`:

- `Reviewed:` and the `Diff:` line get the new commit. `Full review:` keeps
  `<full>`; add the line if it is missing.
- Leave the Spec, Standards and Break-it sections as they are. After them add
  `## Recheck of <last>..<new commit>`: the model, each earlier finding with
  fixed or not, the new findings, and `Reviewer verdict: <its VERDICT line>`.
- Replace Tests with the new output, and correct any scenario row whose
  evidence changed.
- The last line follows the rules of section 5, counting only what is still
  open: blocking findings of the recheck, a reviewer that returned
  `VERDICT: FAILED`, failing tests or e2e, and scenarios with no evidence.

Commit as in section 6. Tell the owner this was a recheck, and which commit
had the last full review.
