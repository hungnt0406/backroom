# Setup

This guide takes you from a fresh machine to a running Backroom team: what to
have ready, what `install.sh` does, how to start the gateway and how to check
that the install is sound. The installer is safe to run again.

## Prerequisites

- git and curl. The installer does not install them.
- A clone of this repo. The clone must have a `main` branch.
- `gh` (GitHub CLI), logged in with push access to the repo: check with `gh auth status`. The reviewer pushes feature branches and opens pull requests with it, and the PM opens the promotion pull request.
- A Telegram bot token. Message @BotFather, create a bot and copy the token.
- Your numeric Telegram user id. The bot answers only this user.

[Hermes Agent](https://hermes-agent.nousresearch.com/docs), opencode and the superpowers fork are installed for you if they are missing. macOS (Apple Silicon) and Linux only.

Setting up with an AI agent? Point it at [INSTALL.md](../INSTALL.md).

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

It works in three phases. Nothing Backroom owns changes until phase 2 passes.

- **Phase 1, programs.** Checks for git and curl, then installs Hermes (`--skip-setup`) and opencode with their official installers if they are missing.
- **Phase 2, checks.** Hermes has a model (otherwise run `hermes setup`). opencode lists the developer model (otherwise run `opencode auth login`, or set `BACKROOM_DEVELOPER_MODEL`). The `main` branch (or `BACKROOM_REF`) holds every file it installs. The superpowers fork exists: if `SUPERPOWERS_DIR` is missing, it is cloned from the URL in `superpowers.pin` and checked out at the pinned commit. An existing folder is used as it is.
- **Phase 3, steps.** The nine steps below.

1. **Profiles.** Creates the `pm`, `developer` and `reviewer` Hermes profiles (cloned from `default`) if they are missing, and copies each `profiles/<name>/SOUL.md` from the ref into its profile.
2. **Developer runner.** Installs `bin/run-opencode.sh` into the developer profile and makes it executable.
3. **Only the PM may have Telegram.** Removes any `TELEGRAM_*` setting from the developer and reviewer profiles.
4. **Settings.**
   - The reviewer's model is the reviewer model (default `gpt-6.1-sol`).
   - On `pm`: question timeout 180 seconds, no auto-subscribe on task creation, kanban tools enabled on Telegram, and the shell receives `BACKROOM_REPO`, `BACKROOM_OWNER_CHAT_ID`, `BACKROOM_DEVELOPER_MODEL` and `BACKROOM_REVIEWER_MODEL`.
   - Hermes self-improvement off for `pm`, `developer` and `reviewer`.
   - On `default`, which runs the board's dispatcher: `kanban.auto_decompose false`, `kanban.max_in_progress 2`, `kanban.failure_limit 2`. These apply to every board on the machine.
   - The PM's `.env` gets the bot token, the allowed user, `TELEGRAM_ALLOW_ALL_USERS=false`, `HERMES_KANBAN_BOARD=backroom`, `BACKROOM_REPO`, `BACKROOM_OWNER_CHAT_ID` and both models.
5. **PM skills.** Copies the `brainstorming` and `writing-plans` skills into the PM profile.
6. **Board and dev branch.** Creates the `backroom` board if it is missing, sets the repo as its default workdir, creates the `dev` branch from the ref if it does not exist, and checks out `dev` in the repo.
7. **opencode headless exception.** Adds `opencode/headless-exception.md` to one file: `OPENCODE_INSTRUCTIONS` if set; else `~/.config/opencode/instructions.md` if it already has the section; else `~/.config/opencode/AGENTS.md`, created if missing. It is never added to a second file. An existing block is left as it is; delete it by hand to refresh it.
8. **opencode superpowers plugin.** Links `~/.config/opencode/plugins/superpowers.js` to the fork's `.opencode/plugins/superpowers.js`, unless opencode already loads a superpowers plugin (a file or link there, or a `superpowers.js` entry in `opencode.json`). `opencode.json` is never edited.
9. **Gateway.** Installs and starts the `default` gateway only when none is installed or running. If one exists it is left alone, never restarted, and the installer prints the restart command.

The installer never waits for input, so the PM can run it after a promotion. When it stops, its last line is `install.sh: <cause>. <action>.`; do the action and run it again.

## Environment variables

| Variable | Used by | Meaning |
|---|---|---|
| `BACKROOM_REF` | `install.sh`, `tests/check_install.sh` | The branch the installer reads files from. Default `main`. |
| `TELEGRAM_BOT_TOKEN` | `install.sh` | Bot token from @BotFather. Required on the first run. On a later run it may be left out; the installer keeps the token the PM already has. |
| `TELEGRAM_OWNER_ID` | `install.sh` | Your numeric Telegram user id. Required. |
| `BACKROOM_DEVELOPER_MODEL` | `install.sh` | The model opencode runs for the developer. Default `cliproxy/claude-sonnet-5-5`. Must be listed by `opencode models`. A later run without it keeps the value in the PM's `.env`. |
| `BACKROOM_REVIEWER_MODEL` | `install.sh` | The reviewer's model. Default `gpt-6.1-sol`. Not checked against a provider list. Kept the same way. |
| `SUPERPOWERS_DIR` | `install.sh` | Where the superpowers fork is, or is cloned to. Default `~/superpowers-fork`. |
| `OPENCODE_INSTRUCTIONS` | `install.sh`, `tests/check_install.sh` | Overrides the file that gets the headless section. |
| `OPENCODE_HOME` | `install.sh`, `tests/check_install.sh` | opencode's config folder. Default `~/.config/opencode`. |
| `BACKROOM_REPO` | the PM | Path of this repo. Set by the installer in the PM's `.env`. |
| `BACKROOM_OWNER_CHAT_ID` | the PM | Your chat id. Set by the installer in the PM's `.env`. |

You do not set `BACKROOM_REPO` or `BACKROOM_OWNER_CHAT_ID` yourself. The PM proposes the two models from `BACKROOM_DEVELOPER_MODEL` and `BACKROOM_REVIEWER_MODEL`. If any of these four is empty in the PM's shell, the PM tells you to run `install.sh` again.

`install.sh` reads files from `main`, not from your working tree. A change goes live only after you merge the promotion pull request from `dev` to `main` and the installer runs again.

## The superpowers pin

`superpowers.pin` at the repo root has two lines: the fork's URL and a full commit id. `install.sh` clones the fork there and checks out that commit (detached) when `SUPERPOWERS_DIR` does not exist. It never updates an existing folder. To bump the pin, edit the file, merge the change into `main`, and update `~/superpowers-fork` by hand.

## Start the gateway

The `default` profile's gateway serves the PM and runs the board. On a machine with no gateway, `install.sh` installs and starts it. When one already exists, restart it to load the settings:

```bash
hermes -p default gateway restart
```

One Telegram bot token can serve only one running gateway.

## Check the install

```bash
bash tests/check_install.sh
```

It checks the live Hermes install on your machine and ends with `INSTALL OK` or `INSTALL BROKEN`. Add `--rerun` to also run `install.sh` again and confirm that nothing changes. This check is yours to run; the test suite (`bash tests/run.sh`) does not run it.

## When to re-run the installer

- After you merge a change to Backroom itself (profiles, the runner, `install.sh`) into `main`.
- When the PM says `BACKROOM_REPO` or `BACKROOM_OWNER_CHAT_ID` is empty.
- After a failed install. It tells you which step stopped; earlier steps are done, so fix the error and run it again.

---

[← Back to README](../README.md)
