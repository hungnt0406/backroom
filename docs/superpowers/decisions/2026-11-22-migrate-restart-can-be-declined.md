# A declined or failed gateway restart does not fail the migration

- **Decision** — The last step runs `hermes -p default gateway restart` in the foreground, without `-y`, and not through `quiet`. If it fails, migration still finishes: it prints that the gateway was not restarted and the command to run, then exits 0.
- **Context** — Without `-y`, Hermes names live sessions and asks y/N on the terminal (and refuses with no terminal). `--migrate` runs only from a terminal, so the owner can answer. By then the old pm has lost its bot token, so a failure here must not make the next run say anything but `already migrated`.
- **Options considered** — (a) `-y`: interrupts live chats without asking. (b) Let a failed restart fail the run: a rerun would answer `already migrated` and never restart. (c) Ask, and tolerate a "no", as chosen.
- **Reasoning** — The owner chooses when to interrupt live work. The message tells them how to restart later.
- **Impact** — Until the gateway restarts, the old process may still serve the bot from its loaded settings.
- **Next steps** — Task 7 mentions the restart command in `docs/setup.md`.
