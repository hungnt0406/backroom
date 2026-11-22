# Task 2 stops no-flag runs and keeps the old board limits until Task 3

- **Decision** — After Task 2, `install.sh` with no flags and a non-empty registry stops with `updating every project is not available yet`. The three default-profile limits (`max_in_progress 2`, `failure_limit 2`, `auto_decompose false`) stay as a plain block after `install_project`, written for one project. `max_in_progress_per_profile` is not set yet.
- **Context** — Task 1 let a no-flag run with a registry fall into the old install body. Task 2 replaces that body with `install_project`, which needs a name and a path. The loop over the registry and `apply_limits` are Task 3.
- **Options considered** — (a) Loop over the registry now. (b) Stop with a message. (c) Pull `apply_limits` forward.
- **Reasoning** — (a) and (c) are Task 3's tests and failure handling. (b) is one line, the same pattern as `--migrate` in Task 1, and cannot run a wrong install.
- **Impact** — Until Task 3, only `--project/--name` installs anything. The limits line in the output still says 2 running.
- **Next steps** — Task 3 replaces the stop with the loop and the limits block with `apply_limits`.
