<div align="center">

# 🏚️ Backroom

**A three-agent coding team you run from Telegram.**

![version 1.1](https://img.shields.io/badge/version-1.1-blue?style=for-the-badge)
![bash 3.2+](https://img.shields.io/badge/bash-3.2%2B-4EAA25?style=for-the-badge&logo=gnubash&logoColor=white)
![macOS](https://img.shields.io/badge/macOS-supported-000000?style=for-the-badge&logo=apple&logoColor=white)
[![powered by Hermes Agent](https://img.shields.io/badge/powered%20by-Hermes%20Agent-8A2BE2?style=for-the-badge)](https://hermes-agent.nousresearch.com/docs)
![coded by opencode](https://img.shields.io/badge/coded%20by-opencode-orange?style=for-the-badge)

[Quick start](#quick-start) · [Docs](#documentation) · [How it works](#how-it-works)

</div>

## What is Backroom

Backroom is a small coding team that runs on your Mac. You message a PM bot on
Telegram with a feature request. The PM asks design questions, writes a spec
and a plan, and puts the work on a Hermes kanban board. A developer (opencode)
and a reviewer then work through the tasks silently on one `feature/<slug>`
branch. When the last task is done, the reviewer opens a pull request to `dev`
and you merge it on GitHub. Reply `promote` and the PM opens a pull request
from `dev` to `main`; you merge that too, reply `merged`, and the PM reinstalls.
Backroom builds itself: its first project is this repo.

## Contents

- [How it works](#how-it-works)
- [Features](#features)
- [Quick start](#quick-start)
- [Repository layout](#repository-layout)
- [Documentation](#documentation)
- [Development](#development)

## How it works

```mermaid
flowchart LR
    Owner([Owner]) -->|request| PM["PM (Telegram)"]
    PM -->|spec + plan| Board[("Kanban board")]
    Board --> Dev["Developer (opencode)"]
    Dev -->|review requested| Rev[Reviewer]
    Rev -->|reject| Dev
    Rev -->|final review: push, PR| PR1[["PR to dev"]]
    PR1 -->|owner merges| DevBranch[["dev branch"]]
    DevBranch -->|PM opens PR, owner merges| Main[["main branch"]]
    Board -.->|blocked| PM
    PM -.->|decision needed| Owner
```

| Role | Runs on | Does |
|---|---|---|
| **PM** | Hermes profile `pm`, on Telegram | Talks to you, writes the spec and plan, creates the board tasks, reports blocked tasks and the final summary. Never writes code. |
| **Developer** | Hermes profile `developer`, running opencode with `cliproxy/claude-sonnet-5-5` | Runs opencode headless on a task in its own worktree and reports the outcome to the board. |
| **Reviewer** | Hermes profile `reviewer`, model `gpt-6.1-sol` | Reviews the diff, runs the tests, then approves or sends the task back. After the last task it reviews the whole feature, pushes the feature branch and opens a pull request to `dev`. |

## Features

- 💬 **Design by chat.** The PM asks at most 10 questions per feature, one at a time, each with options and a recommendation.
- 📝 **Specs and plans in git.** Every feature leaves an approved spec and a plan under `docs/superpowers/`.
- 🤫 **Silent execution.** After the model question you hear about blocked tasks and one final summary, not progress.
- 🔀 **Single or split mode.** One developer run for small plans, one task per plan step for larger ones.
- 🌿 **One branch per feature.** Every task of a feature commits on `feature/<slug>`; you merge two pull requests on GitHub, one to `dev` and one to `main`.
- 🔒 **Merge lock.** Guards the checkout while the PM fast-forwards `dev`.
- 🧾 **Decision records.** Choices the agents make on their own are written down, one file each.
- 🛡️ **Install from `main` only.** A change the agents make reaches the live profiles only after you approve the promotion.

## Quick start

You need git, curl, a Telegram bot token from @BotFather and your numeric Telegram user id. `install.sh` installs [Hermes Agent](https://hermes-agent.nousresearch.com/docs), opencode and the superpowers fork if they are missing. See [docs/setup.md](docs/setup.md) for details. Setting up with an AI agent? Point it at [INSTALL.md](INSTALL.md).

```bash
git clone <your-backroom-remote> backroom
cd backroom
export TELEGRAM_BOT_TOKEN=<your-bot-token>
export TELEGRAM_OWNER_ID=<your-chat-id>
./install.sh
hermes -p default gateway restart
bash tests/run.sh
```

Then message your PM bot: *Add a script that …*

## Repository layout

```text
backroom/
├── AGENTS.md          test command, branch rules, conventions
├── install.sh         installs or updates the three Hermes profiles
├── opencode.json      opencode deny rules for unattended runs
├── bin/               scripts, including the opencode runner
├── docs/              guides; docs/superpowers/ holds specs, plans, records
├── opencode/          headless-run exception added to opencode's instructions
├── profiles/          SOUL.md instructions for pm, developer and reviewer
├── templates/         the spec template the PM copies
└── tests/             test suite, run with tests/run.sh
```

## Documentation

| Doc | What's inside |
|---|---|
| [Setup](docs/setup.md) | Prerequisites, the Telegram bot, what `install.sh` does, checking the install |
| [Usage](docs/usage.md) | The owner's guide, from a feature request to the pull requests to `dev` and `main` |
| [Architecture](docs/architecture.md) | Roles, task lifecycle, branches, merge lock, single and split mode |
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
