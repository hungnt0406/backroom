# Review: kit-flow

Reviewed: 29daf6771ba0ec9bd65a14652764b43817f5309e
Full review: 29daf6771ba0ec9bd65a14652764b43817f5309e
Diff: origin/dev...29daf6771ba0ec9bd65a14652764b43817f5309e

No live `/backroom:flow` session was run. The evidence is the command's text,
traced through the skills it calls, and the text checks, as the spec's
Assumptions accept.

## Spec

Model: opus. No findings, blocking or minor. Every scenario, requirement and
failure row was traced to the text.

Reviewer verdict: VERDICT: PASS

## Standards

Model: opus. Blocking: none. Minor:

1. `claude-plugin/agents/backroom-kit-builder.md` does not match its new caller.
   The flow starts this builder and adds a `Decisions: <paths>` line to its
   prompts, but the agent file says only `/backroom:build` starts it and does not
   name `Decisions:`. Reproduce: `grep -n 'Decisions\|backroom:flow'` on the file
   prints nothing. No wrong build was shown. Resolve: name `/backroom:flow` as a
   caller and `Decisions:` as an optional field whose records it reads.
2. `GLOSSARY.md:5`: the hard stop entry says "contradicts their answers"; the flow
   and scenario 4.2 also say "or the spec they approved". Resolve: add it.

Reviewer verdict: VERDICT: PASS

## Break-it

Model: opus. Blocking: none. Minor:

1. `claude-plugin/commands/flow.md:28-30`: "Approve" is skipped whenever
   `review.md` ends `VERDICT: PASS`, even with later commits, so a draft spec with
   an old passing review stays a draft while the flow reviews and fixes.
   Reproduce: commit a draft spec, a plan, a passing `review.md`, then a code file.
   Resolve: skip it only when nothing but `review.md` changed since `Reviewed:`.

Reviewer verdict: VERDICT: PASS

## Tests

`bash tests/run.sh`, run twice on the reviewed commit:

- First run: `FAILED`, one check: `FAIL claude-plugin/commands/review.md
  claude-plugin/skills/backroom-kit-review/SKILL.md has backroom-kit-review`.
- Second run: 1364 checks ok, `ALL PASSED`, exit 0.

The failure is a flaky check that this branch did not add: the `has` helper in
`tests/test_kit_files.sh` pipes `cat` into `grep -q` under `pipefail`. The
Standards reviewer saw the same check fail in 4 of 15 runs of a copy of
`origin/dev`. It is not counted as blocking.

e2e: not set up (run /backroom:e2e)

## Acceptance scenarios

Lines are in `claude-plugin/commands/flow.md`; the `flow section <n>` checks in
`tests/test_kit_files.sh` cover the same text.

| Scenario | Evidence |
|---|---|
| 1.1 Answered design, no spec | 40, 50-57 |
| 1.2 Open questions first | 47-49 |
| 1.3 Draft spec | 28-30, 39, 51-54 (see Break-it 1) |
| 1.4 No spec, no design | 41 |
| 2.1 Reviewed plan | 37 |
| 2.2 Plan without a review | 38 |
| 3.1 PASS | 131-132, 164, 171-172 |
| 3.2 BLOCKING in rounds 1 to 4 | 138, 140-147 |
| 3.3 Round 5 | 137, 164 |
| 3.4 Same finding after two fixes | 134-136 |
| 4.1 Ordinary decision | 71-79 |
| 4.2 Hard stop | 61-69, 80-84 |
| 4.3 Decisions listed | 170 |
| 5.1 Blocking review, no later commit | 122, 157 |
| 5.2 Later commits | 125-126, 152-154 |
| 5.3 Passing review | 155-156 |
| 5.4 Some tasks committed | 108-118 |

VERDICT: PASS
