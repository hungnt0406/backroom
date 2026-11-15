# Split mode and failure run results

- **Decision** — Backroom v1 meets SC-001 to SC-004 on the runs below. One
  row stays untested: the 180-second timeout on the model question.
- **Context** — The spec's Testing section lists a split-mode run and five
  failure runs (plan 2026-11-14-backroom-v1, Task 9). This records each, as
  run on 2026-11-15. On the owner's instruction, the runs in Steps 3 and 5
  were not requested over Telegram: the PM wrote their spec and plan itself
  and put the task straight on the board, so those runs had no design
  conversation and no model question.
- **Options considered** — Not applicable; this is a record of results.
- **Reasoning** — One line per run, with the number of Telegram messages
  received after the model question (or, where there was none, after the
  task was created):
  - Split mode: spec `2026-11-15-greet-shout-design.md`, 2 tasks
    (`t_3fb4f4f1` on `task/greet-shout-1`, `t_8493df88` on
    `task/greet-shout-2`). Both developer runs started at 15:35, so 2 ran
    at once (the limit). Each had one developer run and its own review, and
    each was merged into `dev` separately. Messages: 2 (the "Started" line
    and the summary).
  - Unanswered model question: not measured. In Task 8 and in the split run
    the owner tapped "Go as proposed", and Steps 3 to 5 had no model
    question. The timeout row is still open.
  - Task that must fail: `t_4b99f10f`, developer model
    `cliproxy/does-not-exist`. One board run of 27 s, with two opencode
    attempts that failed with `Model not found`. Block reason: `failed
    twice: opencode exited with status 1 — "Model not found:
    cliproxy/does-not-exist"`, with both log paths. Messages: 1 (block
    report). The owner then asked why it failed and got an answer, then
    dropped the task; it is archived.
  - Task that departs from the spec: `t_49ef6ee6`, spec integers-only
    against a plan asking for decimals and `numpy`. The developer stopped
    after 56 s with no code. Block reason: `deviation: plan task 1 requires
    decimals and numpy, which contradict the spec (integers only, plain
    bash) and add a dependency`. Record:
    `need-review/2026-11-15-sum-script-plan-departs-from-spec.md`. Messages:
    1 (options and recommendation). The owner dropped the task; it is
    archived without being unblocked, and the fixtures are removed.
  - Merge conflict: `t_152daf61` (`backroom 1.1`), with `dev` changed by
    hand to `backroom 1.0.1` while the developer ran (`216015d`). Runs:
    developer done; review rejected with `merge conflict with dev: rebase
    onto dev and resubmit`; developer rebased onto `216015d` and kept
    `backroom 1.1`; second review approved and merged (`e6c5909`). Final
    state of `dev`: `bin/version.sh` prints `backroom 1.1`, `ALL PASSED`,
    checkout clean, lock released. Messages: 0 until the final report.
  - Planted bug: first verdict `VERDICT: CHANGES`, naming the lexicographic
    comparison with `bin/max.sh 10 2` and `bin/max.sh 2 10` both printing
    `2`. It also found a second real defect the plan did not mention: the
    fixture's `bin/max.sh` was committed with mode 644, so `./bin/max.sh`
    fails with exit 126. After the plan's fix, plus `chmod 755` and tests
    for multi-digit and direct invocation, the second verdict was `VERDICT:
    APPROVE`, naming the diff, the test run and extra direct runs (negative,
    mixed sign, zero, 64-bit bounds).
- **Impact** — SC-001 met (greet/shout and version 1.1 reached `dev` with
  no owner input after the model question or task creation). SC-002 met
  (split run: the "Started" line, then the summary). SC-003 met (each of
  the two blocked tasks produced exactly one message). SC-004 met (`main`
  is still at `cc4d108`).
- **Next steps** —
  - The 180-second timeout is still untested. Test it on a later feature by
    leaving the model question unanswered.
  - The developer reported that `$HERMES_KANBAN_TASK` was empty in its run
    on `t_4b99f10f`, so it named its prompt file from the task id in the
    body. Worth checking how the dispatcher sets that variable.
  - Promotion (Task 9 Step 8) waits for the owner.
