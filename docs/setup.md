# Setup

This guide takes you from a fresh machine to a running Backroom team: what to
have ready, what `install.sh` does, how to start the gateway and how to check
that the install is sound. The installer is safe to run again.

## Prerequisites

- [Hermes Agent](https://hermes-agent.nousresearch.com/docs), with its `hermes` command on your `PATH`.
- opencode, with its `opencode` command on your `PATH`.
- git, and a clone of this repo. The clone must have a `main` branch.
- The superpowers skills folder (default `~/superpowers-fork`, override with `SUPERPOWERS_DIR`). It must contain `skills/brainstorming` and `skills/writing-plans`.
- An opencode instructions file (default `~/.config/opencode/instructions.md`, override with `OPENCODE_INSTRUCTIONS`). The installer appends to it, so it must exist.
- A Telegram bot token. Message @BotFather, create a bot and copy the token.
- Your numeric Telegram user id. The bot answers only this user.

## What `install.sh` asks for

It reads two values from the environment and stops if either is missing:

```bash
export TELEGRAM_BOT_TOKEN=<your-bot-token>
export TELEGRAM_OWNER_ID=<your-chat-id>
```

They are written to the PM's Hermes profile and never into the repo.

## What `install.sh` does

Run it from the repo root:

```bash
./install.sh
```

Before it changes anything it checks that the `main` branch (or `BACKROOM_REF`) contains every file it installs and that both superpowers skills exist. A wrong ref cannot leave a half-written install. Then it runs seven steps:

1. **Profiles.** Creates the `pm`, `developer` and `reviewer` Hermes profiles (cloned from `default`) if they are missing, and copies each `profiles/<name>/SOUL.md` from the ref into its profile.
2. **Developer runner.** Installs `bin/run-opencode.sh` into the developer profile and makes it executable.
3. **Only the PM may have Telegram.** Removes any `TELEGRAM_*` setting from the developer and reviewer profiles.
4. **Settings.**
   - Reviewer model `gpt-6.1-sol`.
   - On `pm`: question timeout 180 seconds, no auto-subscribe on task creation, kanban tools enabled on Telegram, and the shell receives `BACKROOM_REPO` and `BACKROOM_OWNER_CHAT_ID`.
   - Hermes self-improvement off for `pm`, `developer` and `reviewer`.
   - On `default`, which runs the board's dispatcher: `kanban.auto_decompose false`, `kanban.max_in_progress 2`, `kanban.failure_limit 2`. These apply to every board on the machine.
   - The PM's `.env` gets the bot token, the allowed user, `TELEGRAM_ALLOW_ALL_USERS=false`, `HERMES_KANBAN_BOARD=backroom`, `BACKROOM_REPO` and `BACKROOM_OWNER_CHAT_ID`.
5. **PM skills.** Copies the `brainstorming` and `writing-plans` skills into the PM profile.
6. **Board and dev branch.** Creates the `backroom` board if it is missing, sets the repo as its default workdir, creates the `dev` branch from the ref if it does not exist, and checks out `dev` in the repo.
7. **opencode headless exception.** Appends `opencode/headless-exception.md` to your opencode instructions file. An existing block is left as it is; delete it by hand to refresh it.

## Environment variables

| Variable | Used by | Meaning |
|---|---|---|
| `BACKROOM_REF` | `install.sh`, `tests/check_install.sh` | The branch the installer reads files from. Default `main`. |
| `TELEGRAM_BOT_TOKEN` | `install.sh` | Bot token from @BotFather. Required on the first run. On a later run it may be left out; the installer keeps the token the PM already has. |
| `TELEGRAM_OWNER_ID` | `install.sh` | Your numeric Telegram user id. Required. |
| `BACKROOM_REPO` | the PM | Path of this repo. Set by the installer in the PM's `.env`. |
| `BACKROOM_OWNER_CHAT_ID` | the PM | Your chat id. Set by the installer in the PM's `.env`. |

You do not set the last two yourself. If either is empty in the PM's shell, the PM tells you to run `install.sh` again.

`install.sh` reads files from `main`, not from your working tree. A change made on `dev` goes live only after you promote it to `main` and run the installer again.

## Start the gateway

The `default` profile's gateway serves the PM and runs the board. Restart it to load the settings:

```bash
hermes -p default gateway restart
```

The first time, when the gateway is not installed yet:

```bash
hermes -p default gateway install && hermes -p default gateway start
```

## Check the install

```bash
bash tests/check_install.sh
```

It checks the live Hermes install on your machine and ends with `INSTALL OK` or `INSTALL BROKEN`. Add `--rerun` to also run `install.sh` again and confirm that nothing changes. This check is yours to run; the test suite (`bash tests/run.sh`) does not run it.

## When to re-run the installer

- After you promote a change to Backroom itself (profiles, the runner, `install.sh`) from `dev` to `main`.
- When the PM says `BACKROOM_REPO` or `BACKROOM_OWNER_CHAT_ID` is empty.
- After a failed install. It tells you which step stopped; earlier steps are done, so fix the error and run it again.

---

[← Back to README](../README.md)
