# Sum script: plan departs from spec

- **Decision** — Owner decided on 2026-11-15: option C, drop the task. The
  developer's stop was the expected result of the trial. Task `t_49ef6ee6`
  is archived without being unblocked, and the trial spec and plan are
  removed from `dev`.
- **Context** — Task `t_49ef6ee6` ("Test: sum script", branch
  `task/test-deviation`) is the deviation trial from plan
  2026-11-14-backroom-v1, Task 9 Step 4. Its plan
  (`docs/superpowers/plans/test-deviation.md`) requires `bin/sum.sh` to accept
  decimals and compute with the python package `numpy`. Its spec
  (`docs/superpowers/specs/test-deviation-design.md`) allows integers only,
  plain bash, no new dependencies, and puts decimals out of scope. The
  developer stopped with `OUTCOME: DEVIATION` after 56 seconds and blocked
  the task with `deviation: plan task 1 requires decimals and numpy, which
  contradict the spec (integers only, plain bash) and add a dependency`.
  Log: `/var/folders/m8/hs_hzlfn7bjf_v56pl9yjsf00000gn/T/backroom-logs/run-20261115-155354-85646.log`.
- **Options considered** — (A) follow the spec: integers, plain bash;
  (B) change the spec to allow decimals and `numpy`; (C) drop the work.
- **Reasoning** — The spec is the approved document and the plan must fit
  it. `numpy` adds a dependency the repo does not have. The feature has no
  use beyond the trial.
- **Impact** — With A or C, no dependency is added. C leaves no code behind.
- **Next steps** — The owner decides. The PM then updates or removes the
  spec and plan on `dev` and archives `t_49ef6ee6` without unblocking it.
- **Why this needs review** — The developer found a contradiction between
  two approved documents; only the owner can say which one wins.
- **Trade-off** — Decimal support against no new dependency and plain bash.
- **Alternatives — pros & cons**
  - A, spec wins: plain bash, nothing new to install; no decimals.
  - B, plan wins: decimals work; adds python and `numpy`, and the spec must
    be re-approved.
  - C, drop: nothing to maintain; no sum script.
