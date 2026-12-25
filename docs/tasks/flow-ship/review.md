# Review: flow-ship

Reviewed: 848175781f40ab720ba3837d4ffef81fb0668526
Full review: 848175781f40ab720ba3837d4ffef81fb0668526
Diff: origin/dev...848175781f40ab720ba3837d4ffef81fb0668526

This is the second full review. The first passed at `77b3d2b`; the branch then took
in `origin/dev`, whose `/backroom:ship` already has `--merge` and runs
`/backroom:tend`, and dropped its own merge step.

No live flow, push, pull request or merge was run. The evidence is the commands'
text and the text checks, as the spec's Assumptions accept.

## Spec

Model: opus. Blocking: none. No drift. Minor:

1. `claude-plugin/commands/flow.md`, sections 6 and 7: after a failed ship check,
   section 6 says `/backroom:flow <slug> --ship` tries again and section 7 says
   `/backroom:ship <slug>`, which refuses once the fix is committed. Resolve: name the
   flow command in both.

Reviewer verdict: VERDICT: PASS

## Standards

Model: opus. Blocking: none. No drift. Minor:

1. `GLOSSARY.md:3`: the Flow entry does not mention shipping with `--ship`.
2. `claude-plugin/commands/flow.md`, section 7, last bullet: `/backroom:flow <slug>`
   carries on, but drops the flags the owner gave. Resolve: "with the same flags".
3. `tests/test_kit_files.sh`: the check of the ship sections the flow names matches
   headings only. (Another check in that file covers ship passing `--merge` on.)
4. `claude-plugin/commands/flow.md`: some edited lines are not wrapped like the rest.

Reviewer verdict: VERDICT: PASS

## Break-it

Model: opus. Blocking: none. No drift. Minor:

1. `claude-plugin/commands/flow.md:172-175,190-192`: when tend stopped with the pull
   request open and `dev` then conflicts, a rerun of the flow stops at ship check 6.
   Reproduced with `git merge-tree` in a scratch repo. `/backroom:tend <slug>` would
   resolve it. Resolve: name tend as the next step in that case.

Reviewer verdict: VERDICT: PASS

## Tests

`bash tests/run.sh`: 1276 checks ok, `ALL PASSED`, exit 0.

e2e: not set up (run /backroom:e2e)

## Acceptance scenarios

The checks in `tests/test_kit_files.sh` cover the same text.

| Scenario | Evidence |
|---|---|
| 1.1 PASS ships and tends | `flow.md` sections 5 to 7 |
| 1.2 Earlier passing review | `flow.md` section 5, "Starting from an earlier review" |
| 1.3 No PASS, no push | `flow.md` section 6, "only after a `VERDICT: PASS`" |
| 1.4 Failed ship check | `ship.md` section 1, `flow.md` section 6 |
| 1.5 No flag | `flow.md` section 6, first line, and section 7 |
| 2.1 `--ship --merge` | `flow.md` section 6, `ship.md` section 3, `tend.md` section 7 |
| 2.2 `--merge` without `--ship` | `flow.md` section 1 |
| 2.3 `--ship` without `--merge` | `flow.md` section 6, `tend.md` section 7 |

VERDICT: PASS
