# Migrate test sandbox copies the Claude Code files

- **Decision** — `tests/test_migrate.sh` now copies `claude` and `claude-plugin`
  into its sandbox repo, next to `bin` and `opencode`. The developer SOUL's
  first paragraph also says "the runner (opencode or Claude Code)" instead of
  "opencode".

- **Context** — Task 3 makes `install.sh` check `bin/run-claude.sh`,
  `claude/settings.json` and `claude-plugin/.claude-plugin/plugin.json` on the
  ref before any change. `tests/test_migrate.sh` builds its own sandbox repo,
  which the plan's Task 3 does not list, and without these files every
  migrate run stopped at that check.

- **Options considered** — Copy the files in the migrate test (chosen); drop
  the new files from `install.sh`'s up-front check; make the check optional.

- **Reasoning** — The check is what keeps a wrong ref from leaving a
  half-written install, and the migrate test installs through the same code, so
  its sandbox must hold what a real repo holds. The SOUL wording follows the
  plan's instruction to say "the runner" instead of "opencode".

- **Impact** — A one-line change in a test. No change in behaviour.

- **Next steps** — Later tasks that add files `install.sh` checks up front
  (Tasks 4 to 9) should add them to this copy line as well.
