# check_install.sh with a global install and no registry

- **Decision** — With `claude-global` present, `tests/check_install.sh` skips the "a project is registered" check, reads the registry through `3< <(cat "$REG" 2>/dev/null)` so a missing file is an empty registry, and checks the shared Claude Code files and the user-scope plugin in four lines starting `global:`. Without the marker, each `claude`/`both` project gets a `(repo)` local-scope plugin check.
- **Context** — Spec story 5 says the global check works with no registered project; before this, an empty registry was a FAIL and a missing one printed a shell error from the `3<` redirect.
- **Options considered** — keep "a project is registered" as a FAIL even with the marker (a global-only machine could never be `INSTALL OK`); create the registry file (the check must not write); guard each loop with `[ -f "$REG" ]`.
- **Reasoning** — Process substitution is one change per loop, works on bash 3.2, and keeps the loops as they were.
- **Impact** — A global-only machine reports `INSTALL OK`. A machine with neither a marker nor a project still fails "a project is registered".
- **Next steps** — None.
