# Install Backroom (for an AI agent)

You are an AI coding agent. A person asked you to install Backroom on their
machine (macOS or Linux). This file is your procedure. Follow it in order.

## 1. Before you start

- You may run `./install.sh` (with `--project` and `--name`, with `--global`, or with no flags) and write under `~/.hermes` and
  `~/.config/opencode` only for this install. Nothing else changes.
- You never type, print, save or paste a bot token, a model key or any other
  secret. When a step needs one, the person types it in their own terminal. You
  also never put one in a file, a command line you echo, or your reply.
- You never edit the person's `opencode.json`.
- You never run `./install.sh --migrate`. It replaces the profile an agent may be running in, so only the person runs it, from their own terminal.
- Run everything from the root of the Backroom clone. If there is no clone, ask
  the person for the repo URL and `git clone` it.

## 2. Ask the person

Ask for these, one at a time:

0. The project: the path of its git repo and a short name (1 to 20 lowercase letters, digits and `-`, starting with a letter; not `pm`, `developer`, `reviewer` or `default`). The repo needs a `main` branch and a github.com `origin`. To install Backroom's own team, the project is this clone and the name is `backroom`.
1. `TELEGRAM_BOT_TOKEN`: the token of a new bot from @BotFather, one bot for each project. Tell them to
   run `export TELEGRAM_BOT_TOKEN=...` in the terminal themselves. Do not ask
   them to paste it to you.
2. `TELEGRAM_OWNER_ID`: their numeric Telegram user id. They `export` it too.
3. The models. Ask whether to keep the defaults, developer
   `cliproxy/claude-sonnet-5-5` and reviewer `gpt-6.1-sol`, or to set
   `BACKROOM_DEVELOPER_MODEL` and `BACKROOM_REVIEWER_MODEL` (they `export`
   them). The developer model must be one that `opencode models` lists.

## 3. Run

```bash
./install.sh --project <path> --name <name> [--target hermes|claude|both]
```

`--target` defaults to `hermes` for a new project. Use `claude` to run Backroom inside a Claude Code session instead (no Hermes, no Telegram token and no owner id; Claude Code must be installed and logged in, which only the person can do with `claude auth login`), or `both`. Ask the person which they want before you run it. A project keeps its target on later runs.

If the person only wants the Claude Code plugin (`/backroom:pm` and the `/backroom:*` kit) in every repo, with no project, run `./install.sh --global` alone instead. It needs only Claude Code, installed and logged in, and asks for nothing in section 2.

To refresh every project already installed, with no new token, run `./install.sh` with no flags.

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
| `--project and --name go together` | Give both flags, or neither. |
| `invalid target <value>` or `--target goes with --project and --name` | Use `--target hermes`, `claude` or `both`, together with `--project` and `--name`. |
| `claude is not installed` | Ask the person to install Claude Code (`npm install -g @anthropic-ai/claude-code`), then rerun. |
| `claude is not logged in` | The person runs `claude auth login`. Then rerun. |
| `no projects installed` | Run it with `--project` and `--name` instead, or with `--global` for the Claude Code plugin in every repo. |
| `--global takes no other option` | Run `./install.sh --global` alone. |
| `--claude-scope was removed` | Use `./install.sh --global` for every repo, or `--project <path> --name <name> --target claude` for one repo. |
| `invalid project name` or `project name <name> is reserved` | Ask the person for another name. |
| `<path> is not a git repo`, `... has no github.com origin` or `... has no main branch` | Ask the person to fix the repo, or give another path. You change nothing in it. |
| `project name <name> is already used by ...` or `this bot token is already used by project ...` | Ask for another name, or for a new bot's token. Never ask the person to paste the token to you. |
| `<path> has uncommitted changes and is not on dev` | Ask the person to commit or stash their changes in that repo, then rerun. |
| `Stopped at: <n>/9 ...` (a step failed) | Show the person the error above it. Earlier steps are done. Rerun after it is fixed. |

If the same message appears twice, stop and ask the person what to do.

## 5. Check

When `./install.sh` prints `Installed`, run:

```bash
bash tests/check_install.sh
```

It checks every installed project; each line starts with the project's name. Report `INSTALL OK`, or the `FAIL` lines, to the person. Do not report success
before `INSTALL OK`.

## 6. Notes to tell the person

- Every project has its own bot. One gateway serves all of them, and one bot
  token can serve only one running gateway. A second machine needs its own
  bots, or the first gateway must be stopped.
- If the person used Backroom 1.x, they run `./install.sh --migrate` themselves,
  once, from a terminal (see `docs/setup.md`). You do not.
- On Linux without a desktop session, the gateway may stop when the person logs
  out unless systemd lingering is on. Tell them to run
  `loginctl enable-linger "$USER"` (it needs sudo). You do not run it.
- To change a project's model later, the person exports the new value and runs
  `./install.sh --project <path> --name <name>` again, then restarts the gateway with
  `hermes -p default gateway restart`.
