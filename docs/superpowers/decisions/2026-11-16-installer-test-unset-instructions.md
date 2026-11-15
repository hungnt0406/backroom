# Tests run "no OPENCODE_INSTRUCTIONS" with an empty value

- **Decision** — `install_bare_out` in `tests/test_install.sh` runs the
  installer with `OPENCODE_INSTRUCTIONS=` (empty) instead of removing the
  variable with `env -u`.
- **Context** — The plan says to use `env -u OPENCODE_INSTRUCTIONS` in a
  variant of `install_out`. `install_out` builds its own `env` call that sets
  the variable, so a wrapper cannot unset it without restructuring the helper.
- **Options considered** — (a) Pass an empty value. (b) Rewrite `install_out`
  to take an optional unset list. (c) Duplicate `install_out` for the bare case.
- **Reasoning** — `install.sh` reads the variable with `${OPENCODE_INSTRUCTIONS:-}`
  and `-n`, so empty and unset behave the same. (a) is one line and leaves the
  existing helper alone.
- **Impact** — The tests cover the same installer branch. If the installer later
  distinguishes unset from empty (it should not), these tests would not notice.
- **Next steps** — None.
