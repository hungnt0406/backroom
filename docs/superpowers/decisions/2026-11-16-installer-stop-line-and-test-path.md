# Installer stop line stays last; test PATH for a missing tool

- **Decision** — (1) `stop` in `install.sh` first prints the existing
  "Not installed" or "Stopped at" message, then the
  `install.sh: <cause>. <action>.` line, so the stop line is always the last
  line. (2) The Hermes "no model" check treats only empty stdout as no model,
  not the words `None` or `null`. (3) The "git missing" and "curl missing"
  tests run the installer with a PATH made of symlinks to every tool it uses
  except the one under test (`path_without` in `tests/test_install.sh`).
  (4) The model checks sit right after the existing source checks, and the
  program installs sit before them.
- **Context** — FR-002 says the stop line is the last line printed. The
  installer's exit trap prints its own message after `exit`, which would come
  last. The plan's test for a missing `curl` hides only the `curl` stub, but
  `/usr/bin/curl` exists on macOS and Linux, so that test would not simulate
  a missing `curl`.
- **Options considered** — (1) Silence the trap for stops, or let the trap
  print last. (2) Match `None|null` as the plan's snippet does. (3) Hide the
  stub only, or build a restricted PATH. (4) Put the model checks before the
  source checks.
- **Reasoning** — (1) Keeps the "nothing was changed" hint and meets FR-002.
  (2) Task 1 recorded that an unset model prints nothing on stdout; a model
  literally named `None` is not a case the record found. (3) Only a PATH
  without the tool tests the real condition. (4) A wrong ref or missing
  source file is cheaper to report than a model problem and needs no Hermes
  call.
- **Impact** — Stop messages in phases 1 and 2 print two lines of context and
  then the stop line. Tests do not depend on what is in `/usr/bin`, except
  that git, curl and the shell tools exist on the machine running them. If
  Hermes ever prints `None` for no model, the check will pass wrongly.
- **Next steps** — Tasks 3 and 4 call `stop` for the fork and plugin checks.
  The reviewer may revisit (2) if a Hermes release changes the empty output.
