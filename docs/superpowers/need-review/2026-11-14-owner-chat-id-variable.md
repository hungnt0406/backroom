# The owner's chat id is passed to the PM as BACKROOM_OWNER_CHAT_ID

- **Decision** — `install.sh` writes a fifth key, `BACKROOM_OWNER_CHAT_ID`,
  to the PM profile's `.env`, holding the owner's Telegram user ID. The PM's
  subscribe command uses `--chat-id "$BACKROOM_OWNER_CHAT_ID"` instead of
  `"$TELEGRAM_ALLOWED_USERS"`. `TELEGRAM_ALLOWED_USERS` is still written, as
  the allow-list.
- **Context** — The plan's subscribe command reads the chat id from
  `TELEGRAM_ALLOWED_USERS`. The review of Task 6 read the installed Hermes
  source (v0.23.1): that variable is registered as a messaging setting
  (`hermes_cli/config_defaults.py:2951-2954`), and Hermes removes every
  messaging variable from the environment of commands the agent runs
  (`tools/environments/local_env_policy.py:76-82`). The command would get an
  empty chat id, the wake-up would not be set up, and the PM would never
  hear that a task finished or blocked.
- **Options considered** — A separate variable; having the PM read the id
  out of its `.env` file with `grep`.
- **Reasoning** — A variable of our own is not on Hermes's list, so it
  reaches the command. Reading `.env` from the PM's shell would put the bot
  token in reach of the same command line.
- **Impact** — The owner's user ID is stored twice in the PM's `.env` and
  nowhere in the repo. The ID is now visible to commands the PM runs; the
  bot token still is not. `tests/check_install.sh` checks the new key.
- **Next steps** — Owner: Task 8 Step 6 shows whether task events wake the
  PM without a message. If they do not, check first that
  `BACKROOM_OWNER_CHAT_ID` is non-empty in the PM's shell.
- **Why this needs review** — Made without asking, because the planned
  command cannot work. It adds a key to the installer's output and rests on
  reading source, not on a live run.
- **Trade-off** — A working wake-up against exposing the owner's user ID
  (not a secret on its own) to the PM's shell.
- **Alternatives — pros & cons**
  - *Separate variable (chosen)* — Pros: simple; token stays hidden. Cons:
    the same ID in two keys.
  - *PM greps its `.env`* — Pros: no new key. Cons: teaches the PM to read
    the file that holds the bot token.
