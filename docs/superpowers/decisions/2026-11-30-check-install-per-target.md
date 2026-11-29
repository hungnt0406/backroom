# check_install.sh: how the per-target checks are split

- **Decision** — `tests/check_install.sh` has two functions, `hermes_project` and
  `claude_project`, and the per-project loop calls each by the project's saved
  target. The expected `kanban.max_in_progress` is 2 times the number of
  registered projects whose target is `hermes` or `both`, not all registered
  projects. A claude-only project gets its own `dev branch exists` check; a
  `both` project gets it once, from the Hermes part. The `--rerun` snapshot also
  covers the targets file, the Claude Code home, `backroom-claude`, and each
  developer profile's Claude runner files and plugin.
- **Context** — Task 10 says to run the Hermes checks only for `hermes` and
  `both`, add Claude Code checks for `claude` and `both`, and run the shared
  Hermes and opencode checks only if some project has a Hermes part. It does
  not say how to count projects for the dispatcher limit, or what to do about
  the dev branch check for `both`.
- **Options considered** — (a) Keep counting every registered project for the
  limit. (b) Count only Hermes projects. For `both`, (c) print `dev branch
  exists` from both parts, or (d) once.
- **Reasoning** — `install.sh`'s `apply_limits` already counts only Hermes
  projects (see `2026-11-30-install-board-limits-count-hermes-projects.md`), so
  (b) is the only count that matches what the installer sets; (a) would report a
  broken install after every claude-only project. (d) avoids a duplicate line.
- **Impact** — A claude-only project no longer changes the expected limit. Output
  for an all-Hermes install is unchanged apart from the new
  `claude runner matches` line per project.
- **Next steps** — The owner runs `bash tests/check_install.sh` on the live
  install. Nothing else to do.
