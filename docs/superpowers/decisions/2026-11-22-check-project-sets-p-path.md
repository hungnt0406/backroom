# check_project sets P_PATH instead of printing the path

- **Decision** — `check_project <name> <path>` sets the global `P_PATH` to the absolute path. The plan said it "prints the absolute path on success".
- **Context** — Task 1 of the multi-project plan. A caller would use `P_PATH=$(check_project ...)`. `check_project` calls `stop`, and `stop` runs `on_exit` and `exit`.
- **Options considered** — (a) Print the path and capture it with `$(...)`. (b) Set a global.
- **Reasoning** — In a command substitution `stop` runs in a subshell, so its `finished=1` never reaches the parent. The parent's EXIT trap then prints a second "Not installed" block after the real error, and the last output line is no longer the one cause and one action. A global avoids that without touching `stop` or `on_exit`.
- **Impact** — Later tasks that call `check_project` read `$P_PATH` after the call. The path is still the absolute, logical (`pwd`, not `pwd -P`) form, so it equals what `reg_add` stores and what tests compare.
- **Next steps** — Tasks 2 and 3 use `P_PATH`. Task 3's loop over registered projects must run `check_project` in the current shell, never in a subshell (owner approved this interface: `docs/superpowers/need-review/2026-11-22-check-project-interface.md`).
