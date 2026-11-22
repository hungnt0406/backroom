# check_project sets P_PATH instead of printing the path

- **Decision** — Pending owner decision. Recommended: accept `check_project <name> <path>` setting the global `P_PATH` and update the plan's interface to match.
- **Context** — Task 1 of the multi-project plan (t_a5da40d6). The plan said `check_project` "prints the absolute path on success". The developer made it set `P_PATH` instead (see `docs/superpowers/decisions/2026-11-22-check-project-sets-p-path.md`). The reviewer blocked the task because the change alters an interface later tasks rely on. Tests pass.
- **Options considered** — (a) Accept the global `P_PATH`, update the plan. (b) Keep the printed path, captured with `$(...)`, and change `stop` so it works inside a subshell.
- **Reasoning** — `check_project` calls `stop`, which exits. Inside `$(...)` that exit only ends the subshell, so the installer prints a second "Not installed" block after the real error, breaking the one-cause-one-action rule. A global avoids it with no change to `stop`.
- **Impact** — (a) Tasks 2 to 4 read `$P_PATH` after the call and must call `check_project` in the main shell. (b) More code in the error path, a new rework round for Task 1.
- **Next steps** — Owner decides. PM updates the plan, archives t_a5da40d6 and its dependents, and recreates them.
- **Why this needs review** — It changes an interface that the approved plan defined for later tasks.
- **Trade-off** — Matching the plan exactly versus a simpler, safer error path.
- **Alternatives — pros & cons** — (a) Pros: no extra code, clean error output, already done and tested. Cons: a global variable, and later callers must not use a subshell. (b) Pros: matches the plan, no shared state. Cons: rework, `stop` needs subshell-aware handling, more ways for error output to go wrong.
