# Task 1 leaves the install body as it was and stops on --migrate

- **Decision** — After the new checks, `install.sh` still installs the old `pm`, `developer` and `reviewer` team and does not write the registry. `--migrate` is parsed and then stops with `--migrate is not available yet`. A run with no flags and a non-empty registry still falls through to the old body.
- **Context** — Task 1 covers flags, checks and registry helpers only. `install_project` and `reg_add` calls come in Task 2, the all-projects loop in Task 3 and the migration in Task 4.
- **Options considered** — (a) Do nothing special for `--migrate` and fall into the old install. (b) Stop with a message. (c) Pull Task 2 and 4 work forward.
- **Reasoning** — (a) would silently run the old install when the owner asked to migrate. (c) is outside Task 1. (b) is one line and Task 4 replaces it. `reg_add` has no caller yet, so the test pulls it out of `install.sh` with `grep` and `sed` and runs it alone.
- **Impact** — The repo is only usable for real after Tasks 2 to 4. Nobody should run this `install.sh` against the real `~/.hermes` before then (the plan already says so).
- **Next steps** — Task 2 calls `reg_add` and `check_project`'s `P_PATH`; Task 4 replaces the `--migrate` stop and its test line `--migrate cannot be mixed with a project` stays.
