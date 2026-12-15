# Failed `claude plugin` listings stop the installer

- **Decision** — `plugin list` and `plugin marketplace list` in `install.sh` now go through `claude_plugin`, like every other `claude plugin` command. `claude_plugin` leaves the command's output in the global `PLUGIN_OUT`; `plugin_at` and `plugin_into` read it. A failing listing prints its output (stdout and stderr) and stops the installer with the step. A successful empty listing is still the normal add/install path.
- **Context** — A reviewer found that the listings ran with `2>/dev/null` and `|| o=''`, so a failing listing looked like an empty one and the installer went on to add/install and reported success. FR-012 and the failure table require a failing `claude plugin` command to stop the installer with its output. The plan's pseudocode had the same suppression.
- **Options considered** — (a) A second helper that returns the output on stdout (`o=$(...)`): `stop` would only exit the subshell. (b) Check the listing's status inline at each call site: duplicates the stop message. (c) Reuse `claude_plugin` with a global output variable (chosen).
- **Reasoning** — One place owns the failure contract. A global is the smallest way to get the output out without a subshell that would swallow `stop`; bash 3.2 has no namerefs.
- **Impact** — No interface change. The tests' fake `claude` gets `STUB_FAIL_ON=<text>` and five regressions cover failed `plugin list`, `plugin marketplace list`, `marketplace add`, `marketplace update` and `plugin update`.
- **Next steps** — None.
