# Review: spec-visuals

Reviewed: 13917cbd8b9c880e8fa4b90b247e621690026097
Full review: 13917cbd8b9c880e8fa4b90b247e621690026097
Diff: origin/dev...13917cbd8b9c880e8fa4b90b247e621690026097

This replaces the review of 414deb0 (`VERDICT: PASS`; see 70a50fe). Since then
the branch took in `origin/dev` (02c9fad, which removed the Claude Code PM
session) and fixed that review's minor findings, so this is a full review.

There is no `spec.md` for this branch: the change was agreed with the owner in
chat. The reviewers checked it against those agreed points, listed as R1 to R6
under Acceptance scenarios.

All three reviewers ran on `opus`: `cliproxy/gpt-6.2-sol` was rate limited and
`cliproxy/gpt-6.1-sol` did not answer. Three reviewers on one model are more
likely to share a blind spot.

No finding was dropped.

## Spec

Model: opus. No blocking findings.

Minor:

1. `tests/test_kit_files.sh:31-34`: dropping `grep -q` from `has()` is not part
   of R1 to R6. It affects only the tests and does not weaken the check.
   Resolve: mention it in the pull request.

Reviewer verdict: VERDICT: PASS

## Standards

Model: opus. No blocking findings.

Minor:

1. `templates/spec-template.md:42-44` repeats when a sequence diagram is needed,
   and `profiles/pm/SOUL.md:122-123` repeats what to do without draw.io. Both
   rules are in the `spec-diagrams` skill. The copies agree today. Resolve: keep
   only names, locations and the starting file, and point to the skill.

Reviewer verdict: VERDICT: PASS

## Break-it

Model: opus. No blocking findings.

Minor:

1. Each spec now commits at least one exported SVG, and
   `claude-plugin/agents/backroom-kit-reviewer.md:18` tells reviewers to read the
   whole diff. The concept example with its export is a diff of 186,924 bytes,
   3,981 without the `.drawio.svg`. No review was seen to fail from it. Resolve:
   leave `*.drawio.svg` out of the reviewers' diff.
2. `tests/test_repo.sh` checks the accent colour's code but not the rule. With
   "One accent colour, only" changed to "Many colours", no test fails. Resolve:
   check the sentence.

Reviewer verdict: VERDICT: PASS

## Tests

`bash tests/run.sh`: exit 0, 1028 `ok` lines, no `FAIL`, last line `ALL PASSED`.
`tests/test_kit_files.sh`, which failed about 1 run in 30 before, passed 40 of 40.

e2e: not set up (run /backroom:e2e)

No live `/backroom:design` or Telegram session was run.

## Acceptance scenarios

| Scenario | Evidence |
|---|---|
| R1: concept picture under Summary in every spec | Design skill step 6, `templates/spec-template.md:10-14`, `profiles/pm/SOUL.md:115-116`; test "the concept picture stands on its own" |
| R2: other diagrams only when needed | The table in `spec-diagrams/SKILL.md` |
| R3: readability rules, and the export is checked | "Rules" and "Draw, look, fix" in `spec-diagrams/SKILL.md`, checked in `tests/test_repo.sh`; both examples exported and looked at |
| R4: concept picture shown at play-back, before the questions | Design skill step 1; test "the play-back opens the picture before it asks" |
| R5: files in `docs/tasks/<slug>/images/`, committed, kept by a test | Design skill steps 6 and 7; the matching tests fail when a rule is broken |
| R6: same rules in `/backroom:design` and the PM flow | The design skill, `profiles/pm/SOUL.md` and the template name `spec-diagrams`; `tests/test_install.sh` checks the PM and plugin copies |

VERDICT: PASS
