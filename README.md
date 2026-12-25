<div align="center">

# 🏚️ Backroom

**A three-agent coding team you run from Telegram, for any GitHub repo.**

![version 2.0](https://img.shields.io/badge/version-2.0-blue?style=for-the-badge)
![bash 3.2+](https://img.shields.io/badge/bash-3.2%2B-4EAA25?style=for-the-badge&logo=gnubash&logoColor=white)
![macOS](https://img.shields.io/badge/macOS-supported-000000?style=for-the-badge&logo=apple&logoColor=white)
[![powered by Hermes Agent](https://img.shields.io/badge/powered%20by-Hermes%20Agent-8A2BE2?style=for-the-badge)](https://hermes-agent.nousresearch.com/docs)
![coded by opencode](https://img.shields.io/badge/coded%20by-opencode-orange?style=for-the-badge)

[Quick start](#quick-start) · [Docs](#documentation) · [How it works](#how-it-works)

</div>

## What is Backroom

Backroom is a small coding team that runs on your Mac. Install it onto any git
repo on GitHub and that project gets a team of its own, with its own Telegram
bot. You message the project's PM bot with a feature request. The PM asks design questions, writes a spec
and a plan, and puts the work on a Hermes kanban board. A developer (opencode)
and a reviewer then work through the tasks silently on one `feature/<slug>`
branch. When the last task is done, the reviewer opens a pull request to `dev`
and you merge it on GitHub. Reply `promote` and the PM opens a pull request
from `dev` to `main`; you merge that too and reply `merged`. Backroom builds
itself: its first project, `backroom`, is this repo, and only that project's PM
reinstalls Backroom, which updates every project's team.

Backroom runs on Hermes (with Telegram) or in Claude Code. In Hermes, a developer model that starts with `claude-code/` makes Claude Code the developer instead of opencode. With `install.sh --target claude`, there is no Hermes or Telegram at all: you run the Claude kit yourself. See [setup](docs/setup.md#hermes-claude-code-or-both) and [usage](docs/usage.md#the-claude-kit).

The Claude kit is a Claude Code plugin with commands you run yourself, step by step: `/backroom:init`, `/backroom:design`, `/backroom:plan`, `/backroom:build`, `/backroom:review`, `/backroom:e2e` (optional), `/backroom:ship` and `/backroom:tend`. Ship runs tend, which keeps the PR moving until it is ready to merge. `/backroom:flow` runs the steps from the spec to a clean review for you, and goes on to ship with `--ship`. The models each step uses are set in a `## Models` section of the project's `AGENTS.md`. See [the Claude kit](docs/usage.md#the-claude-kit). To have the kit in every repo on your machine, with no project, run `./install.sh --global` (it needs only Claude Code, logged in); see [setup](docs/setup.md#global-or-repo-install).

## Contents

- [How it works](#how-it-works)
- [Features](#features)
- [Quick start](#quick-start)
- [Repository layout](#repository-layout)
- [Documentation](#documentation)
- [Development](#development)

## How it works

![How it works](docs/images/how-it-works.drawio.svg)

| Role | Runs on | Does |
|---|---|---|
| **PM** | Hermes profile `pm-<project>`, on Telegram | Talks to you, writes the spec and plan, creates the board tasks, reports blocked tasks and the final summary. Never writes code. |
| **Developer** | Hermes profile `developer-<project>`, running opencode with `cliproxy/claude-sonnet-5-5` | Runs opencode headless on a task in its own worktree and reports the outcome to the board. |
| **Reviewer** | Hermes profile `reviewer-<project>`, model `gpt-6.1-sol` | Reviews the diff, runs the tests, then approves or sends the task back. After the last task it reviews the whole feature, pushes the feature branch and opens a pull request to `dev`. |

## Features

- 💬 **Design by chat.** The PM asks at most 10 questions per feature, one at a time, each with options and a recommendation.
- 📝 **Specs and plans in git.** Every feature leaves an approved spec and a plan under `docs/superpowers/`.
- 🤫 **Silent execution.** After the model question you hear about blocked tasks and one final summary, not progress.
- 🔀 **Single or split mode.** One developer run for small plans, one task per plan step for larger ones.
- 🌿 **One branch per feature.** Every task of a feature commits on `feature/<slug>`; you merge two pull requests on GitHub, one to `dev` and one to `main`.
- 🧩 **Many projects.** One team per project: its own bot, `pm-`, `developer-` and `reviewer-` profiles with their own models, and a kanban board named after the project. One gateway serves them all, and projects never share tasks or repos.
- 🔒 **Merge lock.** Guards the checkout while the PM fast-forwards `dev`.
- 🧾 **Decision records.** Choices the agents make on their own are written down, one file each.
- 🛡️ **Install from `main` only.** A change the agents make reaches the live profiles only after you approve the promotion.

## Quick start

You need git, curl, `gh`, a Telegram bot token from @BotFather and your numeric Telegram user id. The project must be a git repo with a `main` branch and a github.com `origin`. `install.sh` installs [Hermes Agent](https://hermes-agent.nousresearch.com/docs), opencode and the superpowers fork if they are missing. See [docs/setup.md](docs/setup.md) for details. Setting up with an AI agent? Point it at [INSTALL.md](INSTALL.md).

Install Backroom onto a project: a path and a short name.

```bash
git clone <your-backroom-remote> backroom
cd backroom
export TELEGRAM_BOT_TOKEN=<the-project's-bot-token>
export TELEGRAM_OWNER_ID=<your-chat-id>
./install.sh --project ~/code/shop --name shop
hermes -p default gateway restart
bash tests/run.sh
```

Then message the `shop` bot: *Add a script that …*

To add a second project, create another bot with @BotFather, run `./install.sh --project <path> --name <name>` with that bot's token, and restart the gateway. Each project needs its own bot. `./install.sh` with no flags updates every project and keeps each one's bot and models.

Upgrading from Backroom 1.x? Run `./install.sh --migrate` once, from a terminal. See [docs/setup.md](docs/setup.md#upgrading-from-1x).

## Repository layout

```text
backroom/
├── AGENTS.md          test command, branch rules, conventions
├── install.sh         installs, updates or migrates the projects' Hermes profiles
├── opencode.json      opencode deny rules for unattended runs
├── bin/               scripts, including the opencode runner and the migration
├── docs/              guides; docs/superpowers/ holds specs, plans, records
├── opencode/          headless-run exception added to opencode's instructions
├── profiles/          SOUL.md instructions for the pm, developer and reviewer roles
├── templates/         the spec template the PM copies
└── tests/             test suite, run with tests/run.sh
```

## Documentation

| Doc | What's inside |
|---|---|
| [Setup](docs/setup.md) | Prerequisites, one Telegram bot per project, what `install.sh` does, upgrading from 1.x, checking the install |
| [Usage](docs/usage.md) | The owner's guide, from a feature request to the pull requests to `dev` and `main` |
| [Architecture](docs/architecture.md) | Projects, roles, task lifecycle, branches, merge lock, single and split mode |
| [Troubleshooting](docs/troubleshooting.md) | Symptom, cause and fix for the common problems |
| [Records index](docs/superpowers/README.md) | Every spec, plan, decision and need-review record |
| [Changelog](CHANGELOG.md) | What changed in each version |

## Development

Run `bash tests/run.sh` from the repo root. It must print `ALL PASSED`.

- Each feature is built on one `feature/<slug>` branch created from GitHub's `dev`.
- The reviewer merges nothing. Its final review pushes the feature branch and opens a pull request to `dev`; you merge it. To promote, the PM opens a pull request from `dev` to `main`; you merge it.
- Agents never push `dev` or `main` and never merge into them. The developer and PM never push; the reviewer's only push is the feature branch.

Conventions, record formats and the rest are in [AGENTS.md](AGENTS.md).

---

<div align="center">
<sub>Built with Hermes Agent and opencode.</sub>
<br>
<sub>Credits: the spec format and question rules are adapted from GitHub's spec-kit (MIT). The task-count target is from ccpm (MIT). The PM process is superpowers (MIT). The review procedure is Hermes Agent's bundled <code>sdlc-review</code> skill (MIT). The bar for a finding is adapted from the OpenAI Codex review rubric (Apache-2.0). Two review rules (prove a finding can happen; check the developer's claims against the code) follow ideas in BMAD-METHOD's code review and are restated here, not copied.</sub>
</div>
