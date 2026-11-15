# Install Backroom (for an AI agent)

You are an AI coding agent. A person asked you to install Backroom on their
machine (macOS or Linux). This file is your procedure. Follow it in order.

## 1. Before you start

- You may run `./install.sh` and write under `~/.hermes` and
  `~/.config/opencode` only for this install. Nothing else changes.
- You never type, print, save or paste a bot token, a model key or any other
  secret. When a step needs one, the person types it in their own terminal. You
  also never put one in a file, a command line you echo, or your reply.
- You never edit the person's `opencode.json`.
- Run everything from the root of the Backroom clone. If there is no clone, ask
  the person for the repo URL and `git clone` it.

## 2. Ask the person

Ask for these, one at a time:

1. `TELEGRAM_BOT_TOKEN`: the token of a new bot from @BotFather. Tell them to
   run `export TELEGRAM_BOT_TOKEN=...` in the terminal themselves. Do not ask
   them to paste it to you.
2. `TELEGRAM_OWNER_ID`: their numeric Telegram user id. They `export` it too.
3. The models. Ask whether to keep the defaults, developer
   `cliproxy/claude-sonnet-5-5` and reviewer `gpt-6.1-sol`, or to set
   `BACKROOM_DEVELOPER_MODEL` and `BACKROOM_REVIEWER_MODEL` (they `export`
   them). The developer model must be one that `opencode models` lists.

## 3. Run

```bash
./install.sh
```

It installs Hermes and opencode if they are missing, checks the models, clones
the pinned superpowers fork if `~/superpowers-fork` is missing, wires opencode
and sets up the gateway. It never waits for input.

## 4. When it stops

It stops with one last line, `install.sh: <cause>. <action>.`, and a non-zero
exit. Read that line and do what the table says. Then run `./install.sh`
again; it carries on.

| The last line says | What you do |
|---|---|
| `git is not installed` or `curl is not installed` | Ask the person to install it with their system's package manager. You do not install system packages. |
| `could not download the hermes installer` or `... the opencode installer` | Check the network with the person, then rerun. |
| `the hermes installer failed with status N` or `the opencode installer failed with status N` | Show the person the installer's output above the last line. Fix the cause with them, then rerun. |
| `hermes was installed but is not on the PATH` or `opencode was installed but ...` | Ask the person to open a new shell (or `export` the PATH), then rerun there. |
| `Hermes has no model` | The person runs `hermes setup` and types every key. You never type a key. Then rerun. |
| `opencode does not list the developer model <model>` | The person runs `opencode auth login` and types every key, or picks a model that `opencode models` lists and exports it as `BACKROOM_DEVELOPER_MODEL`. Then rerun. |
| `could not clone superpowers from <url> at <commit>` | Check the network and the URL in `superpowers.pin`, then rerun. |
| `<path> exists and is not a folder` | Ask the person to move it aside, or to set `SUPERPOWERS_DIR` to the superpowers fork, then rerun. |
| `no <skill> skill in ...` or `no .opencode/plugins/superpowers.js in ...` | `SUPERPOWERS_DIR` points at the wrong folder. Ask the person to point it at the superpowers fork, then rerun. |
| `set TELEGRAM_BOT_TOKEN (from @BotFather)` or `set TELEGRAM_OWNER_ID ...` | Ask the person to `export` it in their terminal, then rerun. |
| `Stopped at: <n>/9 ...` (a step failed) | Show the person the error above it. Earlier steps are done. Rerun after it is fixed. |

If the same message appears twice, stop and ask the person what to do.

## 5. Check

When `./install.sh` prints `Installed`, run:

```bash
bash tests/check_install.sh
```

Report `INSTALL OK`, or the `FAIL` lines, to the person. Do not report success
before `INSTALL OK`.

## 6. Notes to tell the person

- One Telegram bot token can serve only one running gateway. A second machine
  needs its own bot, or the first gateway must be stopped.
- On Linux without a desktop session, the gateway may stop when the person logs
  out unless systemd lingering is on. Tell them to run
  `loginctl enable-linger "$USER"` (it needs sudo). You do not run it.
- To change a model later, the person exports the new value and runs
  `./install.sh` again, then restarts the gateway with
  `hermes -p default gateway restart`.
