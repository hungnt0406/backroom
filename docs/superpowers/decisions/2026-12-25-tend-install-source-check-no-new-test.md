# Tend: install.sh's source check gets no test of its own

- **Decision** — Task 4 adds `claude-plugin/bin/backroom-kit-pr-wait` to
  `install.sh`'s source check list, with no new test for that one line. The
  existing `backroom-kit-pr-wait` executable check in `tests/test_install.sh`
  (the installed plugin has it) covers that the script is installed.
- **Context** — The plan lists the source-check edit but writes tests only for
  the installed script, ship and init. A test for the check would need a ref
  that lacks the script, as the `kit_clash` tests build.
- **Options considered** — (1) Add a `kit_clash`-style test with a ref that
  lacks the script. (2) Rely on the installed-script check.
- **Reasoning** — Option 2 follows the plan and keeps the diff small. The
  source check is one list entry beside two identical ones, and the
  installed-script check fails if the script stops being copied.
- **Impact** — A ref without the script would stop with the standard
  `has no <file>` message; this is not tested.
- **Next steps** — None. Add a test later if the owner wants one.
