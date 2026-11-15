# Pinned fork: check order and the changed "missing skills" test

- **Decision** — (1) In `install.sh` the fork clone comes first, then the
  skills check, then the plugin check (`.opencode/plugins/superpowers.js`).
  (2) Both fork checks use `stop`, so they end with the
  `install.sh: <cause>. <action>.` line. (3) The existing test "a missing
  skills folder fails" now points `SUPERPOWERS_DIR` at an existing folder that
  has the plugin but no skills (`$tmp/sp-noskills`), instead of a path that
  does not exist. (4) The installer prints `cloned superpowers` through `did`
  after a clone; tests read that line to tell a clone from a reuse. (5) The
  sandbox repo has extra refs `badpin` and `noplugin` (selected with
  `BACKROOM_REF`) holding other `superpowers.pin` files.
- **Context** — Task 3 makes a missing `SUPERPOWERS_DIR` a clone, not a
  failure, so the old test would now clone the fixture fork and pass. The plan
  lists the plugin check before the skills check in its snippet.
- **Options considered** — (1) Plugin check before skills check, as in the
  plan's snippet. (3) Delete the old test, or point it at an empty folder.
  (5) Run the installer from a second sandbox repo, or rewrite the pin in the
  one repo between runs.
- **Reasoning** — (1) Keeps the existing skills check first, as FR-015 says
  ("the existing check ... runs, plus a check for the plugin"), and lets one
  test per message work with a folder that lacks only one thing. (3) Keeps
  coverage of the skills message with the smallest change. (5) The installer
  reads the pin from the ref, so a ref per pin needs no change to
  `install_out`.
- **Impact** — A folder with neither skills nor plugin reports the skills
  first. The fork is cloned before the Hermes and opencode model checks, so a
  model stop can leave a cloned fork; the next run reuses it unchanged.
- **Next steps** — Task 4 links the plugin file this task guarantees. No
  action for the owner.
