# Review: kit-flow

Reviewed: 038daf0dfc97d531eec00276e246f0568b758c65
Full review: 038daf0dfc97d531eec00276e246f0568b758c65
Diff: origin/dev...038daf0dfc97d531eec00276e246f0568b758c65

This is the second full review. The first passed at `29daf67`; the branch then took
in `origin/dev` (merge `038daf0`).

No live `/backroom:flow` session was run. The evidence is the command's text,
traced through the skills it calls, and the text checks, as the spec's
Assumptions accept.

## Spec

Model: opus. Blocking: none. The flow still fits the design skill `dev` changed.
Minor: a draft spec can go unapproved when an old review passed (Break-it 1), and
the glossary's hard stop is too narrow (Standards 2).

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
   Found in the first review; still open.
2. `claude-plugin/commands/flow.md`, section 4, "Work from an earlier run": the
   `git log` check also lists commits merged in from `dev`, so the first builder
   can be told an earlier run stopped when nothing was built. Reproduce: commit a
   spec and plan, merge a `dev` commit, run the check. The builder still starts at
   task 1. Resolve: add `--not origin/dev`.

Reviewer verdict: VERDICT: PASS

## Tests

`bash tests/run.sh` on the reviewed commit: 1132 checks ok, `ALL PASSED`, exit 0.
`dev` fixed the flaky `has` helper that failed once in the first review.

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
