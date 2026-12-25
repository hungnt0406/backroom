# Review: flow-ship

Reviewed: 77b3d2b4d67d11d9dbeac5634dc63c75bc9ab796
Full review: 77b3d2b4d67d11d9dbeac5634dc63c75bc9ab796
Diff: origin/dev...77b3d2b4d67d11d9dbeac5634dc63c75bc9ab796

No live push, pull request or merge was run. The evidence is the commands' text,
the text checks and read-only `gh` commands, as the spec's Assumptions accept.

## Spec

Model: opus. Blocking: none. Minor:

1. `claude-plugin/commands/ship.md:70-71`: `gh pr checks --watch` has no time limit
   and a foreground command may run at most 10 minutes, so the 30-minute wait can
   end early. Resolve: run it in the background, or repeat it.
2. `claude-plugin/commands/ship.md:67-69`: `mergeable` can be `UNKNOWN` just after a
   pull request opens. Resolve: ask again after a few seconds.

Reviewer verdict: VERDICT: PASS

## Standards

Model: opus. Blocking: none. Minor:

1. `claude-plugin/commands/init.md:34,36` and `docs/architecture.md:44` still say only
   `/backroom:ship` pushes or merges. Resolve: name `/backroom:flow --ship` too.
2. `claude-plugin/commands/ship.md:67-72`: with `--merge`, the wait comes after "wait
   for the owner", and the status is not read again after it. Resolve: wait first.
3. `tests/test_kit_files.sh:157-158`: the check of the ship sections the flow names
   leaves out section 3. Resolve: add it.
4. `tests/test_kit_files.sh`: `merge_step` repeats what `flow_section` and `flow_has`
   do. Resolve: give the helpers a file argument.
5. `ship.md`, `flow.md` and `docs/tasks/ship-rules.md`: some edited lines are not
   wrapped like the rest.

Reviewer verdict: VERDICT: PASS

## Break-it

Model: opus. Blocking: none. Minor:

1. `claude-plugin/commands/ship.md:67-72`: `UNKNOWN` is not handled (Spec 2). Shown
   with `gh pr view <url> --json mergeable` twice: `UNKNOWN`, then `CONFLICTING`.
2. `claude-plugin/commands/ship.md:71-72`: checks from outside services leave no
   workflow file, so an empty first list gets no second look and the merge can come
   before the check. Resolve: always look again after 30 seconds.

Reviewer verdict: VERDICT: PASS

## Tests

`bash tests/run.sh`: 1157 checks ok, `ALL PASSED`, exit 0.

e2e: not set up (run /backroom:e2e)

## Acceptance scenarios

The checks in `tests/test_kit_files.sh` cover the same text.

| Scenario | Evidence |
|---|---|
| 1.1 PASS ships | `flow.md` sections 5 and 6, `ship.md` section 2 |
| 1.2 Earlier passing review | `flow.md` section 5, "Starting from an earlier review" |
| 1.3 No PASS, no push | `flow.md` section 6, "only after a `VERDICT: PASS`" |
| 1.4 Failed ship check | `ship.md` section 1, `flow.md` section 6 |
| 1.5 No flag | `flow.md` section 6, first line, and section 7 |
| 2.1 `--merge` on ship | `ship.md` sections 3 and 4 |
| 2.2 `--ship --merge` on the flow | `flow.md` section 6 |
| 2.3 Waits for checks | `ship.md` section 4 |
| 2.4 `--merge` without `--ship` | `flow.md` section 1 |
| 2.5 No `--merge` | `ship.md` opening lines and section 3 |

VERDICT: PASS
