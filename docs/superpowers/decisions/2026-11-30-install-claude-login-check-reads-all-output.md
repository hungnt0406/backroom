# The claude login check reads all of `claude auth status`

- **Decision** — `install.sh` checks the login with
  `claude auth status 2>/dev/null | grep -E '"loggedIn":[[:space:]]*true' >/dev/null`,
  not `grep -Eq`.

- **Context** — Task 9 of the plan wrote the check with `grep -Eq`. `install.sh`
  runs with `pipefail`, and the file already explains why `grep -q` is avoided in
  the `opencode models` check: `grep -q` exits at the first match, the command on
  the left can then die of SIGPIPE, and `pipefail` reports a failure.

- **Options considered** — (a) `grep -Eq` as the plan wrote it. (b) Redirect
  `grep -E` to `/dev/null` so it reads everything. (c) Capture the output in a
  variable first.

- **Reasoning** — (b) has the same result as (a) when `claude` prints a small
  JSON line, cannot fail by SIGPIPE, and matches the existing `opencode models`
  check. (c) is longer for no gain.

- **Impact** — None visible. A logged-in `claude` can no longer fail the check by
  a race.

- **Next steps** — None.
