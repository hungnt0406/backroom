# PM restart log keeps its name

- **Decision** — The PM's scheduled gateway restart still logs to
  `${TMPDIR:-/tmp}/backroom-restart.log`. The file name does not take
  `pm-$BACKROOM_PROJECT`. The registry for the running-task check is read as
  `backroom/projects` under `$HERMES_HOME`, as the plan says.
- **Context** — Plan Task 5 says "Restart log path uses `pm-$BACKROOM_PROJECT`".
  The restart now runs only for the `backroom` project, so there is one log and
  one writer. `docs/troubleshooting.md` and the 2026-11-15 promote spec name
  `backroom-restart.log`, and `tests/test_repo.sh` checks the name.
- **Options considered** — (a) rename to `pm-backroom-restart.log` by
  interpolating the variable; (b) keep the name.
- **Reasoning** — A name built from the variable would always be the same value
  for the only project that restarts, and would break the documented path for
  no gain. The plan line is ambiguous about which path it means.
- **Impact** — None for the owner: the troubleshooting path is unchanged. If
  the owner wants the project in the name, it is a one-line edit in the PM file,
  the doc and the test.
- **Next steps** — Task 7 docs keep `backroom-restart.log`. Owner may ask for
  the rename at final review.
