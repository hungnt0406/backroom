# Wording choices in the repo docs

- **Decision** — Three small choices in the docs, none of which the plan
  fixed:
  1. The troubleshooting guide names the runner's default log folder
     (`${TMPDIR:-/tmp}/backroom-logs`, or `$BACKROOM_LOG_DIR`), taken from
     `bin/run-opencode.sh`.
  2. The README quick start exports `TELEGRAM_BOT_TOKEN` and
     `TELEGRAM_OWNER_ID` (as placeholders) before `./install.sh`, because the
     installer stops without them.
  3. The 1.0 entry in `CHANGELOG.md` is dated 2026-11-15, the day
     `bin/version.sh` first printed `backroom 1.0`, although the installer
     and profiles were committed on 2026-11-14.
- **Context** — The plan says to name a log path only if the SOUL files or
  `install.sh` name one, and to confirm changelog dates with `git log`. The
  developer SOUL says the runner prints `LOG: <path>` and that the path goes
  in the block reason, but not where the folder is.
- **Options considered** — (1) Leave the log folder out. (2) Name it, from
  the runner script and its test. For the changelog date: 2026-11-14 or
  2026-11-15.
- **Reasoning** — Someone debugging a `failed twice` block needs to know where
  the logs go, and the runner script is part of the repo and covered by
  `tests/test_run_opencode.sh`. The 1.0 version string, which is what the
  version number refers to, first appeared on 2026-11-15, and the plan names
  that date.
- **Impact** — The log folder statement can go stale if the runner changes;
  the docs would then need an edit. No code changes.
- **Next steps** — The reviewer checks the statements against
  `bin/run-opencode.sh`. The owner may change the 1.0 date.
