# A missing bot token or owner id stops through `stop`

- **Decision** — The two `: "${VAR:?...}"` lines for `TELEGRAM_BOT_TOKEN` and `TELEGRAM_OWNER_ID` became `[ -n ... ] || stop "no bot token" ...` and `stop "no owner id" ...`. `tests/test_repo.sh` now looks for `set TELEGRAM_OWNER_ID to it` instead of `TELEGRAM_OWNER_ID:?`.
- **Context** — Task 1 moves the token lines below the argument parsing and checks, so that a bad flag or project stops first. That puts them after `trap on_exit EXIT`.
- **Options considered** — (a) Keep `:?` after the trap. (b) Use `stop`. (c) Keep `:?` and put it before the trap, ahead of the new checks.
- **Reasoning** — With `:?` after the trap, bash 3.2 exits with status 0, because the trap function's own status replaces it. The existing test "no token anywhere fails and changes nothing" caught this. (c) would run the token checks before the project checks and before `stop` exists. `stop` gives one cause, one action and exit status 1, as FR-003 asks.
- **Impact** — The messages are `install.sh: no bot token. Create a bot with @BotFather, set TELEGRAM_BOT_TOKEN to its token, then run install.sh again.` and the same shape for the owner id. The exit status is 1. One assertion in `tests/test_repo.sh` changed with it.
- **Next steps** — Task 2 refines "new project" (token and owner id required only when no `pm-<name>/.env` has them). Task 7 updates the docs that quote the old text, if any.
