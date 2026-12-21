# Setup

This guide takes you from a fresh machine to a running Backroom team for a
project: what to have ready, what `install.sh` does, how to add more projects
and upgrade from 1.x, how to start the gateway and how to check that the
install is sound. The installer is safe to run again.

## Prerequisites

- git and curl. The installer does not install them.
- A clone of this repo (Backroom itself). The clone must have a `main` branch.
- The project you want a team for: a git repo with a `main` branch (local or on `origin`) and a `github.com` `origin` remote. It may be this repo.
- `gh` (GitHub CLI), logged in with push access to the repo: check with `gh auth status`. The reviewer pushes feature branches and opens pull requests with it, and the PM opens the promotion pull request.
- A Telegram bot token for each project. Message @BotFather, create a bot and copy the token. One bot per project: two projects cannot share a bot.
- Your numeric Telegram user id. The bot answers only this user.

[Hermes Agent](https://hermes-agent.nousresearch.com/docs), opencode and the superpowers fork are installed for you if they are missing. macOS (Apple Silicon) and Linux only.

Setting up with an AI agent? Point it at [INSTALL.md](../INSTALL.md).

## What `install.sh` asks for

To install a project it takes a path and a name, and reads two values from the environment. It stops if either value is missing:

```bash
export TELEGRAM_BOT_TOKEN=<the-project's-bot-token>
export TELEGRAM_OWNER_ID=<your-chat-id>
./install.sh --project <path> --name <name>
```

The name is 1 to 20 characters of lowercase letters, digits and `-`, starting with a letter. It is also the board and the profile suffix. `pm`, `developer`, `reviewer` and `default` are refused. The token and id are written to the project's PM profile and never into a repo.

Before any change the installer checks that the path is a git repo with a github.com `origin` and a `main` branch, and that no other project already uses the name or the bot token. A failed check stops it with one cause and one action.

## What `install.sh` does

Run it from the Backroom repo root:

```bash
./install.sh --project <path> --name <name>   # install or update one project
./install.sh                                  # update every installed project
./install.sh --migrate                        # upgrade from 1.x, once (see below)
```

`--project` and `--name` go together; one alone is a usage error. With neither flag, the installer updates every project in the registry (`$HERMES_HOME/backroom/projects`, one `<name> <repo path>` line per project, no secrets) and keeps each project's bot token, owner id and models. With an empty registry it stops and tells you to install a project first.

It works in three phases. Nothing Backroom owns changes until phase 2 passes.

- **Phase 1, programs.** Checks for git and curl, then installs Hermes (`--skip-setup`) and opencode with their official installers if they are missing.
- **Phase 2, checks.** Hermes has a model (otherwise run `hermes setup`). opencode lists the developer model (otherwise run `opencode auth login`, or set `BACKROOM_DEVELOPER_MODEL`). The `main` branch (or `BACKROOM_REF`) holds every file it installs. The superpowers fork exists: if `SUPERPOWERS_DIR` is missing, it is cloned from the URL in `superpowers.pin` and checked out at the pinned commit. An existing folder is used as it is.
- **Phase 3, steps.** The nine steps below. Steps 1 to 6 run once for each project being installed; steps 7 to 9 are shared and run once.

1. **Profiles.** Creates the `pm-<name>`, `developer-<name>` and `reviewer-<name>` Hermes profiles (cloned from `default`) if they are missing, and copies each role's `profiles/<role>/SOUL.md` from the ref into its profile.
2. **Developer runner.** Installs `bin/run-opencode.sh` into the `developer-<name>` profile and makes it executable. Next to it go the Claude Code runner `bin/run-claude.sh` (used when the developer model starts with `claude-code/`) and its files: `claude-settings.json` (from `claude/settings.json`), `claude-headless.md`, `superpowers-dir`, and the assembled `claude-plugin/` folder with Backroom's skills.
3. **Only the PM may have Telegram.** Removes any `TELEGRAM_*` setting from the developer and reviewer profiles.
4. **Settings.**
   - The reviewer's model is the project's reviewer model (default `gpt-6.1-sol`).
   - On `pm-<name>`: question timeout 180 seconds, no auto-subscribe on task creation, kanban tools enabled on Telegram, and the shell receives `BACKROOM_PROJECT`, `BACKROOM_REPO`, `BACKROOM_HOME`, `BACKROOM_OWNER_CHAT_ID`, `BACKROOM_DEVELOPER_MODEL` and `BACKROOM_REVIEWER_MODEL`.
   - Hermes self-improvement off for the project's three profiles.
   - The PM's `.env` gets the bot token, the allowed user, `TELEGRAM_ALLOW_ALL_USERS=false`, `HERMES_KANBAN_BOARD=<name>`, `BACKROOM_PROJECT`, `BACKROOM_REPO` (the project), `BACKROOM_HOME` (Backroom), `BACKROOM_OWNER_CHAT_ID` and both models.
5. **Skills.** Copies the `brainstorming` and `writing-plans` skills into the PM profile. Then copies each skill in `profiles/shared/skills/` into all three profiles, and each skill in `profiles/<role>/skills/` into that role's profile, at the same path (for example `skills/creative/drawio`). If the same path is in both, the role's copy is used. Each copy is marked with an empty `.installed-by-backroom` file; a folder there without the mark is left alone. Today the only shared skill is `drawio`, from `jgraph/drawio-mcp` at commit `a7d1ead` (Apache-2.0).
6. **Board and dev branch.** Creates the `<name>` board if it is missing, sets the project repo as its default workdir, and registers the project. If the repo has no `dev` branch it creates one from `origin/dev` if that exists, else from `main`; it never pushes. It checks out `dev` only when the working tree is clean, and stops before any change otherwise.
7. **opencode headless exception.** Adds `opencode/headless-exception.md` to one file: `OPENCODE_INSTRUCTIONS` if set; else `~/.config/opencode/instructions.md` if it already has the section; else `~/.config/opencode/AGENTS.md`, created if missing. It is never added to a second file. An existing block is left as it is; delete it by hand to refresh it.
8. **opencode superpowers plugin and skills.** Links `~/.config/opencode/plugins/superpowers.js` to the fork's `.opencode/plugins/superpowers.js`, unless opencode already loads a superpowers plugin (a file or link there, or a `superpowers.js` entry in `opencode.json`). `opencode.json` is never edited. Then copies each folder in `opencode/skills/` to `~/.config/opencode/skills/`, and marks each copy with an empty `.installed-by-backroom` file. A folder there is replaced only if it has that mark, so a skill of the same name that you wrote is left alone. Today that is `constraint-driven-development`, from `addyosmani/agent-skills` at commit `8c99fa3` (MIT). It also copies each skill in `profiles/shared/skills/` and `profiles/developer/skills/` to `~/.config/opencode/skills/<name>`, by the skill's folder name without its category, with the same mark rule. The installer stops before changing anything if two skills would get the same name there.
9. **Gateway.** Installs and starts the `default` gateway only when none is installed or running. If one exists it is left alone, never restarted, and the installer prints the restart command.

After the projects, on `default`, which runs the dispatcher for every board: `kanban.max_in_progress_per_profile 1`, `kanban.max_in_progress` 2 times the number of registered projects, `kanban.failure_limit 2` and `kanban.auto_decompose false`. Each project then runs at most one developer or reviewer task at a time, and neither blocks the other.

If one project fails during a run with no flags, the others are still updated; the installer names the failed project and exits non-zero. Run it again after fixing the cause.

The installer never waits for input, so the PM can run it after a promotion. When it stops, its last line is `install.sh: <cause>. <action>.`; do the action and run it again.

### Adding a skill

Put the folder (holding a `SKILL.md`) under `profiles/shared/skills/<category>/<name>/` for every role, or `profiles/<role>/skills/<category>/<name>/` for one role. Merge it to `main`, then run `install.sh`. A skill removed from the repo is not removed from the profiles; delete it by hand.

## Hermes, Claude Code or both

Each project is installed for a target:

```bash
./install.sh --project <path> --name <name> --target hermes|claude|both
```

- `hermes` (the default for a new project) is everything described above: Telegram, the board and the three profiles.
- `claude` runs Backroom inside a Claude Code session instead (see [usage](usage.md#backroom-in-a-claude-code-session)). It needs Claude Code installed and logged in (`claude auth login`), the superpowers fork, and the project repo. It needs no Hermes, no Telegram token and no owner id, and creates no profiles, board or bot.
- `both` does both installs for the project.

A `claude` install registers the project, creates the repo's `dev` branch if it is missing, puts the repo's checkout on `dev` (the promotion step needs it there; it never pushes) and sets up, shared by every Claude Code project:

```text
$HERMES_HOME/backroom/claude/settings.json          the deny list (claude/settings.json), used by headless runs
$HERMES_HOME/backroom/claude/session-settings.json  the same list without `git push`, used by the launcher
$HERMES_HOME/backroom/claude/pm.md                  the session PM's instructions
$HERMES_HOME/backroom/claude/superpowers-dir        the superpowers fork's path
$HERMES_HOME/backroom/claude/backroom-home          this Backroom clone's path
$HERMES_HOME/backroom/claude/marketplace/           the local marketplace `backroom-local`; its plugin `backroom` (in `backroom/`) holds the subagents, Backroom's skills, `/backroom:pm` and the push guard
$HERMES_HOME/backroom/claude-global                 written by `--global`: the plugin is in Claude Code for every repo
~/.local/bin/backroom-claude                        the launcher
```

If the checkout is not on `dev` and has uncommitted changes, the installer stops before changing anything; commit or stash them and run it again. The installer never writes to `~/.claude` or a repo's `.claude/` itself: only the `claude plugin` commands below change Claude Code's settings. Put `~/.local/bin` on your `PATH` to run `backroom-claude`.

#### Global or repo install

The Backroom plugin can also go into Claude Code itself, so `/backroom:pm` and the `/backroom:*` kit work from a plain `claude` session. There are two ways:

```bash
./install.sh --global                                           # every repo on this machine, no project
./install.sh --project <path> --name <name> --target claude     # that repo only, when there is no global install
```

- `--global` takes no other option. It needs Claude Code installed and logged in and the superpowers fork, and nothing else: no Hermes, opencode, Telegram token or owner id, and no project. It builds the shared files above, runs `claude plugin marketplace add <marketplace folder> --scope user` (or `marketplace update backroom-local` if it is known) and then `claude plugin install backroom@backroom-local --scope user` (or `claude plugin update` if it is installed), from your home folder, and writes `$HERMES_HOME/backroom/claude-global` (content `user`). The kit then works in every repo; `/backroom:pm` says "not a Backroom project" in a repo that is not registered.
- With no global install, a `claude` or `both` project gets a repo install: the same commands with `--scope local`, run from the project repo. Claude Code keeps that in the repo's `.claude/settings.local.json`; the installer checks that git ignores it and, if not, adds it to `.git/info/exclude`. Nothing is added to the repo's commits.
- With a global install, a `claude` or `both` project gets no repo install: the installer says `plugin: global install covers <name>`.

`./install.sh` with no flags refreshes the global install (once, at user scope), even when no project is registered, and each project's repo install when there is no global one. With no global install and no project it stops with `no projects installed`. A `claude plugin` command that fails stops the installer with its output; run it again to retry.

`--claude-scope` was removed: the installer stops with `--claude-scope was removed` before it changes anything. An older install saved a scope per project in `$HERMES_HOME/backroom/claude-scopes`. The next run of `install.sh` reads it once and deletes it: a `user` line makes the machine globally installed (it writes `claude-global`, and the plugin already installed at user scope is updated, not installed again), and a `repo` or `none` line becomes a repo install.

`install.sh` never removes a plugin. To remove it:

```bash
claude plugin uninstall backroom@backroom-local --scope user    # the global install; then delete $HERMES_HOME/backroom/claude-global
claude plugin uninstall backroom@backroom-local --scope local   # a repo install, run in the repo
```

Each project's target is saved in `$HERMES_HOME/backroom/targets`, one `<name> <target>` line per project. A project with no line is `hermes`, so projects installed before this option keep working. `./install.sh` with no flags updates every project for its own saved target. `--target` goes with `--project` and `--name`; installing a `hermes` project again with `--target both` keeps its token, owner id and models and adds the Claude Code side. Any other `--target` value stops the installer before it changes anything.

A Hermes project can also use Claude Code as its developer, whatever its target: give the developer model as `claude-code/<model>`, for example `BACKROOM_DEVELOPER_MODEL=claude-code/opus`. The installer then checks that `claude` is installed instead of asking `opencode models`.

#### Protect `main` and `dev` on GitHub

The push guard is a safety net for agent mistakes, not a sandbox: it reads the command text, so it cannot stop someone who builds a push on purpose (for example by assembling the word from variables). The hard stop is on GitHub. Turn on branch protection for `main` and `dev` on the project's repo (Settings → Branches → Add rule): require a pull request before merging, block force pushes and do not allow deletions. Private repos need GitHub Pro (or make the repo public).

## Environment variables

| Variable | Used by | Meaning |
|---|---|---|
| `CLAUDE_BIN` | `install.sh`, `run-claude.sh`, `backroom-claude` | The Claude Code program. Default `claude`. Tests set it to a fake. |
| `BACKROOM_REF` | `install.sh`, `tests/check_install.sh` | The branch the installer reads files from. Default `main`. |
| `TELEGRAM_BOT_TOKEN` | `install.sh` | The project's bot token from @BotFather. Required the first time a project is installed. On a later run it may be left out; the installer keeps the token that project's PM already has. |
| `TELEGRAM_OWNER_ID` | `install.sh` | Your numeric Telegram user id. Required the first time a project is installed; kept after that. |
| `BACKROOM_DEVELOPER_MODEL` | `install.sh` | The model the developer runs. Default `cliproxy/claude-sonnet-5-5`. Must be listed by `opencode models`, or start with `claude-code/` to use Claude Code. A value given now wins, then the one that project's PM already has, then the default. |
| `BACKROOM_REVIEWER_MODEL` | `install.sh` | The reviewer's model. Default `gpt-6.1-sol`. Not checked against a provider list. Chosen the same way. |
| `SUPERPOWERS_DIR` | `install.sh` | Where the superpowers fork is, or is cloned to. Default `~/superpowers-fork`. |
| `OPENCODE_INSTRUCTIONS` | `install.sh`, `tests/check_install.sh` | Overrides the file that gets the headless section. |
| `OPENCODE_HOME` | `install.sh`, `tests/check_install.sh` | opencode's config folder. Default `~/.config/opencode`. |
| `BACKROOM_PROJECT` | the PM | The project's name. Set by the installer in the PM's `.env`. |
| `BACKROOM_REPO` | the PM | Path of the project's repo. Set by the installer in the PM's `.env`. |
| `BACKROOM_HOME` | the PM | Path of the Backroom repo, where the spec template and `install.sh` live. Set the same way. |
| `BACKROOM_OWNER_CHAT_ID` | the PM | Your chat id. Set by the installer in the PM's `.env`. |

You do not set `BACKROOM_PROJECT`, `BACKROOM_REPO`, `BACKROOM_HOME` or `BACKROOM_OWNER_CHAT_ID` yourself. The PM proposes the two models from `BACKROOM_DEVELOPER_MODEL` and `BACKROOM_REVIEWER_MODEL`. If any of these six is empty in the PM's shell, the PM tells you to run `install.sh` again.

`install.sh` reads files from `main`, not from your working tree. A change goes live only after you merge the promotion pull request from `dev` to `main` and the installer runs again.

## Add another project

Each project has its own team and its own bot.

1. Create a new bot with @BotFather and copy its token.
2. In the Backroom clone, export the token and your id, then install:

   ```bash
   export TELEGRAM_BOT_TOKEN=<the-new-bot-token>
   export TELEGRAM_OWNER_ID=<your-chat-id>
   ./install.sh --project ~/code/blog --name blog
   ```

3. Restart the gateway so it starts polling the new bot: `hermes -p default gateway restart`.
4. Message the new bot. Its PM works only on the `blog` board and in the `blog` repo.

If the project has no `AGENTS.md` with a test command, the PM asks for the command on your first request and makes adding `AGENTS.md` the plan's first task, so it reaches `dev` through that feature's pull request.

## Upgrading from 1.x

Backroom 1.x had one team, `pm`, `developer` and `reviewer`, for this repo. After you merge this feature to `main`, run the migration once, from a terminal (not through an agent):

```bash
./install.sh --migrate
```

It makes the old team the project `backroom`:

- Copies `pm`, `developer` and `reviewer` to `pm-backroom`, `developer-backroom` and `reviewer-backroom` with Hermes' own profile copy, so the PM's memory, skills, config, bot token, owner id and models come along. Chat history is not copied; the old `pm` keeps it.
- Rewrites each `SOUL.md` from `main` and sets the new `.env` keys.
- Reassigns open tasks on the `backroom` board to the new profiles and moves the PM's notification subscriptions to `pm-backroom`.
- Registers `backroom`, sets the board limits and takes the bot token off the old `pm`, so only one profile polls the bot.
- Runs `hermes -p default gateway restart`; Hermes may ask y/N. If you say no or it fails, the migration still finishes and prints the command.

You keep chatting in the same Telegram chat. Nothing is deleted: the old profiles stay as a backup, and the migration prints how to remove them by hand once you are happy. It stops before any change if a task on the `backroom` board is running, or if it runs inside an agent. Run again after it finished and it says `already migrated` and changes nothing. If it stopped part way, run it again; the old `pm` keeps its token until the last step, so the current bot keeps working.

Until you migrate, the old `pm` cannot reinstall Backroom: a run with no flags and an empty registry stops with `no projects installed`.

## The superpowers pin

`superpowers.pin` at the repo root has two lines: the fork's URL and a full commit id. `install.sh` clones the fork there and checks out that commit (detached) when `SUPERPOWERS_DIR` does not exist. It never updates an existing folder. To bump the pin, edit the file, merge the change into `main`, and update `~/superpowers-fork` by hand.

## Start the gateway

Hermes runs one gateway per machine. The `default` profile's gateway serves every project's PM, each with its own bot from its own `.env`, and runs every board's dispatcher. On a machine with no gateway, `install.sh` installs and starts it. When one already exists, restart it to load the settings, and after adding a project:

```bash
hermes -p default gateway restart
```

One Telegram bot token can serve only one running gateway.

## Check the install

```bash
bash tests/check_install.sh
```

It checks the live install on your machine, once for every registered project for its target (each line starts with the project's name): the Hermes team for `hermes` and `both`, the Claude Code files for `claude` and `both`. The shared Hermes and opencode settings are checked only if some project has a Hermes part. With a global install, lines starting `global:` check the shared Claude Code files and that `backroom@backroom-local` is enabled at user scope, even with no project; without one, each `claude` or `both` project's repo install is checked at local scope. It ends with `INSTALL OK` or `INSTALL BROKEN`. Add `--rerun` to also run `install.sh` with no flags and confirm that nothing changes. This check is yours to run; the test suite (`bash tests/run.sh`) does not run it.

## When to re-run the installer

- After you merge a change to Backroom itself (profiles, the runner, `install.sh`) into `main`. The `backroom` project's PM does this for you after `merged`, and it updates every project's team. Other projects' PMs never reinstall.
- When a PM says one of its six `BACKROOM_` names is empty.
- After a failed install. It tells you which step stopped; earlier steps are done, so fix the error and run it again.

---

[← Back to README](../README.md)
