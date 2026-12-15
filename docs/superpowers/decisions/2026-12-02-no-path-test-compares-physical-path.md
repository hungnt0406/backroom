# The no-path launcher tests compare physical paths

- **Decision** — In `tests/test_backroom_claude.sh`, the two new "no path" checks
  compare the folder the fake `claude` ran in with `pwd -P` of the repo, not the
  plan's `pwd`. `bin/backroom-claude` is as the plan and FR-001 say.
- **Context** — FR-001 takes the parent of `git rev-parse --path-format=absolute
  --git-common-dir`. Git gives the physical path. On macOS the test's temp folder
  is `/var/...`, a symlink to `/private/var/...`, so the launcher starts the
  session in `/private/var/...` while the plan's test expected `/var/...` and
  failed on a correct launcher.
- **Options considered** — (a) Compare with `pwd -P` in the test. (b) Make the
  launcher turn the path back into the logical one. (c) Leave the test failing.
- **Reasoning** — (a) tests the same thing (the same folder) and keeps the
  launcher on the spec. (b) is extra code and cannot always recover the logical
  path. The path-argument tests are untouched; they still use `pwd`.
- **Impact** — The test passes on macOS and on systems with no symlinked temp
  folder. No change to shipped behaviour.
- **Next steps** — None.
