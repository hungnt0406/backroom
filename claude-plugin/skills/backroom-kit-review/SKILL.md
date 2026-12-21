---
name: backroom-kit-review
description: Use for /backroom:review (and the review step of /backroom:build). Runs the Spec, Standards and Break-it reviewers in parallel on origin/dev...HEAD, each on its own model, and writes docs/tasks/<slug>/review.md with one final VERDICT line.
---

# Backroom kit: review

Sources: Matt Pocock two-axis review (spec and standards kept separate, smell
baseline), pstack interrogate and proof by running (Break-it), Superpowers
verification-before-completion (no claim without output).

You never edit the code under review. The only file you write in the repo is
the report.

## 1. Set up

- Worktree: the current checkout if it is on `feature/<slug>`, else
  `.worktrees/feature/<slug>`. Its spec is `docs/tasks/<slug>/spec.md`.
- `git -C <worktree> fetch origin`. The change under review is
  `git -C <worktree> diff origin/dev...HEAD`.
- Save `git -C <worktree> rev-parse HEAD` as the reviewed commit.
- e2e: the `e2e:` line under `## Tests` in `AGENTS.md`, if any.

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
     Allow it a long timeout (up to 30 minutes).
   - Otherwise (`opus`, `sonnet`, `haiku`, `inherit`): start a
     `backroom-kit-reviewer` subagent on that model (`inherit` passes no
     model) with the prompt file's contents as its prompt.

Start all three in the same message so they run at the same time. Wait for
all three.

## 3. The reviewer prompt

```
BACKROOM KIT REVIEW
Worktree: <absolute worktree path>
Axis: <Spec | Standards | Break-it>
Spec: docs/tasks/<slug>/spec.md
Diff: git diff origin/dev...HEAD
Test command: <from AGENTS.md>
e2e: <command, or "not set up">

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
  bad state, concurrency, failure paths, security. Keep only findings you
  proved by running something; give the exact command and its output. A
  finding you could not reproduce is dropped.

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
