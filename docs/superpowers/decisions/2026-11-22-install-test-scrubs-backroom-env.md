# The installer test removes BACKROOM_* model variables from its environment

- **Decision** — `raw_out` in `tests/test_install.sh` runs the installer under `env -u BACKROOM_DEVELOPER_MODEL -u BACKROOM_REVIEWER_MODEL`. It replaces the old `install_out` body; `install_out` now calls it with `--project "$tmp/repo-proj" --name backroom`. The test also gets a `mkproj` helper and a `$tmp/repo-proj` project.
- **Context** — Before any change, `bash tests/run.sh` printed `FAILED` when run by an agent. The agent's own environment sets `BACKROOM_DEVELOPER_MODEL`, which beat the value the test expected the installer to keep in `pm/.env` ("a later run with no model variables keeps the models").
- **Options considered** — (a) Run the tests with `env -u` by hand. (b) Remove the variables in the harness. (c) Leave it; the owner's shell does not set them.
- **Reasoning** — The developer and reviewer run the suite from agent sessions, and the plan requires it to print `ALL PASSED` there. The harness is the one place that builds the sandbox environment.
- **Impact** — Tests give the same result in an agent and in a plain shell. Tests that set the variables explicitly still work, because `env` applies later assignments after `-u`.
- **Next steps** — `tests/test_migrate.sh` (Task 4) should also remove `HERMES_PROFILE` and `HERMES_KANBAN_TASK` from its sandbox environment unless a case sets them.
