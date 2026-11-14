# Installer hardening beyond the plan's text

- **Decision** — `install.sh` and `tests/check_install.sh` differ from the
  plan's text in six small ways, and a new `tests/test_install.sh` runs the
  installer in a sandbox (temporary repo, temporary Hermes home, stub
  `hermes`):
  1. The installer checks that every file exists in the ref, and both
     skills exist, before it changes anything.
  2. It writes `TELEGRAM_ALLOW_ALL_USERS=false` to the PM's `.env`, and the
     install check requires it.
  3. The board is matched by its slug, the first column of the list. A
     longer slug (`backroom-old`) or another board whose display name is
     `backroom` does not count.
  4. The install check compares the repo path as plain text.
  5. The `--rerun` snapshot also covers the runner and every file in the
     two copied skill folders.
  6. Output is restyled: a header, a tick per item under each of the seven
     steps, colour only on a terminal (off with `NO_COLOR`), Hermes's own
     output shown only when a command fails, and on failure a line naming
     the step it stopped at, or "Nothing was changed" if it stopped before
     the first step. The owner asked for a nicer installer.
- **Context** — The review of Task 7 reproduced each of these in a sandbox:
  a ref without `profiles/pm/SOUL.md` emptied the installed file before
  failing; a missing skills folder deleted the installed skill; an existing
  PM profile with `TELEGRAM_ALLOW_ALL_USERS=true` stayed open to everyone
  while the check said "locked to one user"; a board named `backroom-old`
  stopped `backroom` being created; a repo path containing `[` failed the
  check; a changed skill file went unnoticed by `--rerun`.
- **Options considered** — Fix them; leave the plan's text and record them.
- **Reasoning** — Each fix is one to eight lines, two of them prevent an
  existing install being damaged, and one closes access to the bot. The
  installer is the one script that writes to the owner's Hermes home, so it
  gets a behaviour test.
- **Impact** — `bash tests/run.sh` now also runs the sandbox test (about a
  second). Not fixed, by choice:
  - The install check matches config values as words (`2` would match
    `2 retries`). A failed command does not match, because of `pipefail`.
  - If the repo has uncommitted changes that block `git checkout dev`, the
    installer stops at step 6 with profiles and settings already written.
    Running it again after cleaning up finishes the job. The same goes
    for step 7 if the folder of the opencode instructions file is missing,
    and for step 5 if a skill folder exists but cannot be read.
- **Next steps** — None.
