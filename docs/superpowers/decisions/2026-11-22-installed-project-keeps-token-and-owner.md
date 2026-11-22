# An installed project keeps its token and owner id; the board name is the project name

- **Decision** — With `--project/--name`, an unset `TELEGRAM_BOT_TOKEN` or `TELEGRAM_OWNER_ID` is read from `pm-<name>/.env` (`TELEGRAM_BOT_TOKEN`, `BACKROOM_OWNER_CHAT_ID`). If still empty, the installer stops with `no bot token` or `no owner id`. The board is created with display name equal to the project name (`--name <name>`).
- **Context** — FR-003 asks for both values for a new project. Before this feature the owner id was always required while the token was kept, and the PM reinstalls without the owner re-entering them. The spec does not give a board display name.
- **Options considered** — (a) Always require both. (b) Keep both when unset. (c) Capitalise the board name as the old `Backroom`.
- **Reasoning** — (b) lets a rerun with the same flags succeed (story 1 scenario 5) and matches what no-flag mode will do in Task 3. (c) needs a case rule nobody asked for.
- **Impact** — A rerun needs no secrets. A wrong value given now still wins, as FR-008 says for models.
- **Next steps** — None.
