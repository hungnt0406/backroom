# One installer for any machine: design

**Date:** 2026-11-15
**Status:** Draft, awaiting review

## Summary

Today `install.sh` only works on a machine that is already set up the way the
owner's Mac is: Hermes, opencode and the superpowers fork installed, an
opencode config that points at the fork's plugin and at `instructions.md`,
and the gateway installed by hand. This feature makes `./install.sh` the one
step on any macOS or Linux machine. It installs Hermes and opencode if they
are missing, clones the superpowers fork at a pinned commit, connects
Backroom to opencode through the places opencode reads with no config, makes
both models settings instead of fixed names, and installs and starts the
gateway on a fresh machine. When something needs a person (model keys, a
Telegram token) it stops with one line that says what to do, and running it
again carries on. A new `INSTALL.md` tells an AI agent how to drive the
install for someone.

## User stories

### 1. A fresh machine needs only the repo and `./install.sh` (P1)

The owner clones Backroom on a new Linux machine that has git and curl, sets
the Telegram token and id, and runs `./install.sh`. After the steps that need
a person (logging Hermes and opencode in to a model provider), the team runs.

**Independent test:** on a clean Linux user account with only git, curl and
bash, run `./install.sh`, follow each stop message, rerun until it prints
`Installed`, then run `bash tests/check_install.sh` and get `INSTALL OK`.

**Acceptance scenarios**

1. **Given** no `hermes` on the PATH, **when** `install.sh` runs, **then** it
   installs Hermes with the official installer, skipping its setup wizard,
   and continues using the new `hermes`.
2. **Given** no `opencode` on the PATH, **when** `install.sh` runs, **then** it
   installs opencode with the official installer and continues.
3. **Given** Hermes has no model set, **when** `install.sh` runs, **then** it
   stops before changing any Backroom setting and prints that the person
   must run `hermes setup` and then run `install.sh` again.
4. **Given** opencode does not list the developer model, **when**
   `install.sh` runs, **then** it stops before changing any Backroom setting
   and prints the model it looked for, `opencode auth login`, and how to pick
   another model with `BACKROOM_DEVELOPER_MODEL`.
5. **Given** no `~/superpowers-fork`, **when** `install.sh` runs, **then** it
   clones `https://github.com/hungnt0406/superpowers` there and checks out the
   pinned commit.
6. **Given** every check passes on a machine with no gateway installed,
   **when** `install.sh` finishes its steps, **then** it installs and starts
   the `default` gateway.

### 2. The owner's machines keep working unchanged (P1)

**Independent test:** on the owner's Mac, which is already installed, run
`bash tests/check_install.sh --rerun` and confirm nothing changes and the
result is `INSTALL OK`.

**Acceptance scenarios**

1. **Given** the headless section is already in
   `~/.config/opencode/instructions.md`, **when** `install.sh` runs with no
   `OPENCODE_INSTRUCTIONS` set, **then** it leaves the section there and adds
   no second copy anywhere.
2. **Given** `~/superpowers-fork` already exists, **when** `install.sh` runs,
   **then** it uses the folder as it is: no clone, fetch or checkout.
3. **Given** a superpowers plugin is already loaded by opencode (a file or
   link at `~/.config/opencode/plugins/superpowers.js`, or a
   `superpowers.js` entry in `~/.config/opencode/opencode.json`), **when**
   `install.sh` runs, **then** it creates no plugin link.
4. **Given** no model settings, **when** `install.sh` runs, **then** the
   developer model is `cliproxy/claude-sonnet-5-5` and the reviewer model is
   `gpt-6.1-sol`, as today.
5. **Given** the gateway is already installed, **when** `install.sh` runs,
   **then** it does not install, start or restart the gateway, and prints
   that a restart is needed, as today.

### 3. The PM's reinstall after a promotion still runs unattended (P1)

**Independent test:** run `install.sh` with stdin closed (`</dev/null`) on an
installed machine and confirm it finishes with no prompt.

**Acceptance scenarios**

1. **Given** an installed machine, **when** the PM runs `install.sh` after a
   promotion, **then** it never waits for input and never restarts the
   gateway.

### 4. Models are settings (P2)

**Independent test:** run `install.sh` with `BACKROOM_DEVELOPER_MODEL` and
`BACKROOM_REVIEWER_MODEL` set to other values, then start a plan and check
that the PM's mode and model question names those models.

**Acceptance scenarios**

1. **Given** `BACKROOM_REVIEWER_MODEL=x`, **when** `install.sh` runs, **then**
   the reviewer profile's `model.default` is `x` and the PM's `.env` has
   `BACKROOM_REVIEWER_MODEL=x`.
2. **Given** `BACKROOM_DEVELOPER_MODEL=y`, **when** `install.sh` runs, **then**
   the PM's `.env` has `BACKROOM_DEVELOPER_MODEL=y`, and the PM proposes `y`
   in the mode and model question.
3. **Given** a later run with neither variable set, **when** `install.sh`
   runs, **then** it keeps the values already in the PM's `.env`, the same
   way it keeps the bot token.

### 5. An agent can install Backroom for someone (P2)

**Independent test:** in a fresh clone, ask a coding agent to "install
Backroom" and confirm it follows `INSTALL.md`: it asks the person for the
token and id, asks the person to run the login commands, never types a key,
and stops at `INSTALL OK`.

**Acceptance scenarios**

1. **Given** a coding agent reads `AGENTS.md`, **when** it is asked to install
   Backroom, **then** `AGENTS.md` sends it to `INSTALL.md` and allows it to
   run `install.sh` for that purpose.
2. **Given** `install.sh` stops, **when** the agent reads the output, **then**
   the last lines name one cause and one action, which `INSTALL.md` maps to
   what the agent does or asks.

## Requirements

### Order of work

- **FR-001** `install.sh` runs in three phases. (1) Programs: check for git
  and curl, then install Hermes and opencode if missing. (2) Checks: Hermes
  model, developer model, superpowers fork, and the existing source checks.
  (3) The existing seven steps plus the new ones. No Backroom setting,
  profile, file under `~/.hermes` or opencode file is changed until every
  phase 2 check passes.
- **FR-002** Each stop prints, as its last line, `install.sh: <cause>. <action>.`
  and exits non-zero. Running `install.sh` again after the action continues.

### Programs

- **FR-003** If `git` or `curl` is missing, stop and name it. The installer
  does not install them.
- **FR-004** If `hermes` is missing, run
  `curl -fsSL https://hermes-agent.nousresearch.com/install.sh | bash -s -- --skip-setup`.
- **FR-005** If `opencode` is missing, run the official opencode install
  script (`curl -fsSL https://opencode.ai/install | bash`).
- **FR-006** After installing a program, add the directories those installers
  use (`$HOME/.local/bin`, `$HOME/.opencode/bin`, `$HOME/.hermes/bin`) to the
  installer's own `PATH`, then look for the command again. If it still is not
  found, stop and say to open a new shell and rerun.
- **FR-007** A failed download or install script stops the installer with the
  program's name and the script's exit status.

### Model checks

- **FR-008** If `hermes -p default config get model.default` prints nothing,
  stop: `install.sh: Hermes has no model. Run hermes setup, then run install.sh again.`
- **FR-009** The developer model is `BACKROOM_DEVELOPER_MODEL`, else the value
  in the PM's `.env`, else `cliproxy/claude-sonnet-5-5`. If `opencode models`
  does not print it as a whole line, stop, naming the model,
  `opencode auth login` and `BACKROOM_DEVELOPER_MODEL`.
- **FR-010** The reviewer model is `BACKROOM_REVIEWER_MODEL`, else the value in
  the PM's `.env`, else `gpt-6.1-sol`. It is not checked against a provider
  list (Hermes has no listing command we rely on); the install check reports
  it.
- **FR-011** Both models are written to the PM's `.env`, and added to the PM's
  `terminal.env_passthrough` with `BACKROOM_REPO` and `BACKROOM_OWNER_CHAT_ID`.
  The reviewer's `model.default` is set to the reviewer model.
- **FR-012** `profiles/pm/SOUL.md` proposes `$BACKROOM_DEVELOPER_MODEL` and
  `$BACKROOM_REVIEWER_MODEL` instead of fixed names, and tells the owner to
  rerun `install.sh` if either is empty.

### Superpowers

- **FR-013** A file `superpowers.pin` at the repo root holds the fork's URL on
  line 1 and a full commit id on line 2. It starts at
  `https://github.com/hungnt0406/superpowers` and
  `80bcfc94e2f8458340dcecd8998b25f236b8109f`. `install.sh` reads it from the
  ref, like every other source.
- **FR-014** If `SUPERPOWERS_DIR` (default `~/superpowers-fork`) does not
  exist, clone the URL there and check out the pinned commit (detached). If
  it exists, use it unchanged.
- **FR-015** After cloning, the existing check for `brainstorming` and
  `writing-plans` runs, plus a check for `.opencode/plugins/superpowers.js`.

### opencode

- **FR-016** The headless section goes to `OPENCODE_INSTRUCTIONS` if set.
  Otherwise, if `~/.config/opencode/instructions.md` already contains
  `BACKROOM_HEADLESS_START`, it stays there. Otherwise it goes to
  `~/.config/opencode/AGENTS.md`, created if missing. It is never added to
  more than one file.
- **FR-017** If no superpowers plugin is already loaded (US 2 scenario 3),
  link `~/.config/opencode/plugins/superpowers.js` to the fork's
  `.opencode/plugins/superpowers.js`, creating the folder if needed.
  `opencode.json` is never edited.
- **FR-018** The first plan task confirms on a real opencode that a rule in
  `~/.config/opencode/AGENTS.md` and a plugin in `~/.config/opencode/plugins/`
  are loaded with no `opencode.json`. If either is not, the task blocks with
  `deviation: ` so the design can change to a developer-only `OPENCODE_CONFIG`.

### Gateway

- **FR-019** If the `default` gateway is not installed, run
  `hermes -p default gateway install` and `hermes -p default gateway start`.
  If it is installed, do neither and print the restart command, as today.
  The installer never restarts a running gateway.

### Checks and docs

- **FR-020** `tests/check_install.sh` also checks: the PM's `.env` has both
  models; the reviewer's `model.default` equals the PM's reviewer model;
  `opencode models` lists the developer model; the headless section is in
  exactly one of the two files of FR-016; a superpowers plugin is loaded
  (FR-017's rule).
- **FR-021** `INSTALL.md` at the repo root is written for an AI agent: clone,
  ask the person for `TELEGRAM_BOT_TOKEN`, `TELEGRAM_OWNER_ID` and the two
  models, run `./install.sh`, and for each stop message what to do. It says
  that the person runs `hermes setup` and `opencode auth login` and types
  every key, that the agent never types, prints or saves a token or key, and
  that one bot token can serve only one running gateway. It ends with
  `bash tests/check_install.sh`.
- **FR-022** `AGENTS.md` gets one line: an agent asked to install Backroom
  follows `INSTALL.md`, and that is the one case where it may run
  `install.sh` and write under `~/.hermes` and `~/.config/opencode`.
- **FR-023** `README.md` and `docs/setup.md` point to `INSTALL.md`, and
  `docs/setup.md` describes the new phases, variables and the pin.
- **FR-024** `tests/test_install.sh` covers FR-001 to FR-019 in its sandbox,
  with stub `hermes`, `opencode`, `curl` and `git clone` targets. No test
  downloads anything or touches the real install.

## Failure handling

| Failure | Result |
|---|---|
| git or curl missing | Stop before changing anything, name the program. |
| Hermes or opencode install script fails | Stop, name the program and exit status. Nothing of Backroom changed. |
| Program installed but not on PATH | Stop: open a new shell and rerun. |
| Hermes has no model | Stop: run `hermes setup`, rerun. |
| Developer model not listed by opencode | Stop: name the model, `opencode auth login`, `BACKROOM_DEVELOPER_MODEL`. |
| Fork clone or checkout fails | Stop with git's message. A half-cloned folder is removed so the rerun clones again. |
| Fork has no plugin or skills | Stop, naming what is missing. |
| Gateway install or start fails | Stop at that step with Hermes's output; earlier steps are done, rerun after fixing. |
| A run with no terminal (the PM) hits any of the above | Same messages; nothing waits for input. |

## Success criteria

- **SC-001** On a clean Linux account with git, curl and bash, a person
  reaches `INSTALL OK` with no commands besides `./install.sh`, the two login
  commands it names, and the check.
- **SC-002** On the owner's installed Mac, `tests/check_install.sh --rerun`
  reports `INSTALL OK` and no changed files.
- **SC-003** `bash tests/run.sh` prints `ALL PASSED`.
- **SC-004** A coding agent given only "install Backroom" in a fresh clone
  reaches `INSTALL OK` without typing any key or token itself.

## Assumptions

- macOS (Apple Silicon) and Linux only; Windows and Intel Macs are not
  supported by Hermes's installer.
- The person clones Backroom first. There is no `curl | bash` one-liner for
  Backroom itself.
- "Hermes has a model" means `model.default` of the `default` profile is not
  empty; profiles are cloned from `default`, so they share it.
- Whether the gateway is installed is read from
  `hermes -p default gateway status`; the plan's first task confirms the
  exact output to match.
- On headless Linux the gateway may need systemd user lingering to survive
  logout; `INSTALL.md` tells the agent to mention it, the installer does not
  change system settings.
- The opencode install URL is confirmed by the plan's first task before use.
- The fork is public, so cloning needs no login (checked on 2026-11-15).

## Out of scope

- Installing git, curl or any system package.
- Entering, storing or passing model API keys or provider settings.
- Editing the person's `opencode.json`.
- Updating an existing `~/superpowers-fork` to the pin.
- Restarting a running gateway.
- Windows.
