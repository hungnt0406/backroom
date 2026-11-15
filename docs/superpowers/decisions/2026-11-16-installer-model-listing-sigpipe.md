# Read the whole `opencode models` listing

- **Decision** — `install.sh` checks the developer model with
  `opencode models 2>/dev/null | grep -Fx -- "$DEV_MODEL" >/dev/null` instead of
  `grep -Fxq`. The test stub for `opencode` gets two knobs, `STUB_MODELS_MORE=N`
  (stream N more lines after the model) and `STUB_MODELS_FAIL=<status>` (exit
  status of `opencode models`), plus two test cases that use them.
- **Context** — `grep -q` exits at the first match. A listing that is still
  being written then dies of SIGPIPE (status 141), and with `pipefail` the
  pipeline fails, so a model that is listed was rejected (FR-009). Reproduced
  with a 10,000-line listing that has the model first.
- **Options considered** — (a) `grep -Fx ... >/dev/null`, which reads all of
  the input. (b) Capture the listing in a variable and grep it. (c) Drop
  `pipefail` for this line.
- **Reasoning** — (a) is a one-token change, keeps whole-line matching, and keeps
  `pipefail`, so a failing `opencode models` still stops the install. (b) holds a
  large listing in memory and needs a here-string whose pipe behaviour differs
  between bash 3.2 and newer versions. (c) would hide real failures.
- **Impact** — Listed models are accepted however long the listing is. A failing
  `opencode models` still stops the install before any change. The extra case
  for the failing listing is not in the reviewer's finding; it pins the
  "genuine command-failure handling" the finding asked to keep.
- **Next steps** — None. `tests/check_install.sh` (Task 5) must not use
  `grep -q` on `opencode models` either; Task 5 follows the same form.
