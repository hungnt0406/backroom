# check_install.sh: per-project lines, shared checks once

- **Decision** — `tests/check_install.sh` loops over the registry. Every
  per-project line starts with `<name>: ` (SOUL.md files, runner, `.env` keys,
  per-profile settings, models, PM skills, board, `dev` branch and checkout).
  Checks that do not belong to a project (`default` board limits, headless
  exception, superpowers plugin) run once. An empty or missing registry fails
  one line, `a project is registered`. The `default` check for
  `kanban.max_in_progress` expects 2 × the registered projects and a new check
  covers `max_in_progress_per_profile 1`. `--rerun` runs `install.sh` with no
  flags and snapshots every project's files. The old live-install lines for
  the plain `pm`, `developer` and `reviewer` profiles are gone.
  `tests/test_check_install.sh` was rewritten to run the whole script against a
  sandbox registry and a file-backed stub `hermes`, and it keeps the old
  reviewer-model cases.
- **Context** — Task 7 asks that `check_install.sh` check every registered
  project, naming the project in each line. The plan leaves the line wording,
  the shared/per-project split and the `--rerun` behaviour open.
- **Options considered** — (a) Prefix only the lines that fail. (b) Prefix
  every per-project line, as chosen. (c) Run the old checks once per project
  by re-invoking the script with a project argument.
- **Reasoning** — A prefix on every line lets the owner scan one project's
  lines and lets the tests assert on a fixed label. A loop in one script is
  smaller than re-invocation. Reading the registry with fd 3 keeps `hermes`
  and `opencode` from consuming the loop's stdin. `--rerun` without flags
  matches how the PM reinstalls and needs no token, because the installer
  keeps each project's own.
- **Impact** — The owner sees about 35 lines per project. The check no longer
  works on an install that was never migrated: it says `a project is
  registered` failed, which is true. `--rerun` re-runs every project's
  install, so it takes longer with more projects.
- **Next steps** — The owner runs `bash tests/check_install.sh` after
  `./install.sh --migrate`. Nobody else needs to act.
