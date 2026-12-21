# Old claude-scopes are migrated before the mode checks

- **Decision** — `install.sh` reads and deletes `$HERMES_HOME/backroom/claude-scopes` right after the command-line checks and the registry and marker definitions, before the per-mode checks (project name, repo, claude login, and so on), in every mode except `--migrate`. A `user` line writes `claude-global`.
- **Context** — The plan says the migration runs "right after argument checks pass and before any other change". Mode `all` must see the marker the migration writes, both to skip the `no projects installed` stop and to set the Claude Code part, so the migration has to run before the mode `case`.
- **Options considered** — migrate before the mode checks; migrate after all checks (then a `user`-only machine with no registry would stop with `no projects installed` before it could migrate); migrate inside each mode.
- **Reasoning** — Only the early position gives the right result for every mode with one block of code. The migration does not change what the plugin does: a `user` line already meant a user-scope install, and `repo`/`none` lines now mean the default repo install.
- **Impact** — If a later check stops the run, the migration has already happened while the stop line still says "Nothing was changed". The new state is equivalent to the old one, so nothing breaks; the wording is slightly off in that one case, once per machine.
- **Next steps** — None. The reviewer may ask for a different stop message if this matters.
