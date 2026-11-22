# Migration reads a task body with `python3`, writes it back raw

- **Decision** — `bin/migrate.sh` reads the body out of `hermes kanban --board backroom show <id> --json` with `python3 -c` (`json.load`), and passes the edited text to `hermes kanban --board backroom edit <id> --body <text>` unescaped. `add_project_line` itself is plain bash.
- **Context** — Task 8 says to parse with `python3 -c` "as the file already does for JSON, or the existing parser". `migrate.sh` has no `python3` call; its parser is awk and reads only flat, one-key-per-line fields. A body is one JSON string with `\n`, `\"`, `\\` and possibly `\uXXXX` escapes.
- **Options considered** — (1) `python3 -c`. (2) Unescape the string in awk. (3) Edit the escaped text and unescape it with `printf '%b'`.
- **Reasoning** — (1) decodes every escape correctly, including non-ASCII, so a body is never corrupted on the way back. macOS awk cannot decode `\uXXXX`, and (3) mangles bodies that contain a literal backslash. Hermes is itself a Python program, so `python3` is not a new dependency; the plan names it.
- **Impact** — `--migrate` needs `python3` on the owner's `PATH`. If it is missing or fails, the run stops with one cause and one action, before the old `pm` loses its token. Tests that use it run with `PATH=$tmp/stub:/usr/bin:/bin`, which has `python3` on macOS.
- **Next steps** — None.
