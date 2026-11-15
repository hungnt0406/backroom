# Wording choices in the repo docs

- **Decision** — Three small choices in the docs:
  1. The troubleshooting guide does not name the runner's log folder or its
     override variable. It tells the reader to use the path printed as
     `LOG: <path>` in the runner's output and in the block reason.
  2. The README quick start exports `TELEGRAM_BOT_TOKEN` and
     `TELEGRAM_OWNER_ID` (as placeholders) before `./install.sh`, because the
     installer stops without them.
  3. The 1.0 entry in `CHANGELOG.md` is dated 2026-11-15, the day
     `bin/version.sh` first printed `backroom 1.0`, although the installer
     and profiles were committed on 2026-11-14.
- **Context** — Task 3 Step 4 of the plan says to include a log location only
  if the SOUL files or `install.sh` name one. The developer SOUL says the
  runner prints `LOG: <path>` and that the path goes in the block reason, but
  neither it, the other profiles nor `install.sh` names the folder. The folder
  only appears in `bin/run-opencode.sh`. The plan also says to confirm
  changelog dates with `git log`; it does not say whether the quick start
  shows the installer's required variables.
- **Options considered** — (1) Name the log folder from the runner script.
  (2) Leave the folder out and point to the `LOG:` path. For the changelog
  date: 2026-11-14 or 2026-11-15.
- **Reasoning** — The plan's restriction is explicit, and a reviewer rejected
  an earlier draft that named the folder. The `LOG:` path is enough to find
  the log. The 1.0 version string, which is what the version number refers
  to, first appeared on 2026-11-15, and the plan names that date.
- **Impact** — The docs stay correct if the runner's log folder changes. A
  reader must copy the path from the block reason instead of knowing the
  default folder. No code changes.
- **Next steps** — The reviewer checks the statements against the SOUL files
  and `install.sh`. The owner may change the 1.0 date.
