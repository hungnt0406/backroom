# Repo docs and README: design

**Date:** 2026-11-15
**Status:** Draft, awaiting review

## Summary

Backroom has no README and no owner-facing docs; what it does and how to run
it is spread across the design spec, `install.sh` comments and about twenty
decision records. This feature adds a polished, visually appealing
`README.md` as the repo's front page, six supporting docs, and a test that
keeps their links from breaking. No existing file is moved or removed.

## User stories

### 1. Understand Backroom from the front page (P1)

A visitor opening the repo on GitHub sees an attractive README that explains
what Backroom is, how a request flows through it, and where to go next.

**Independent test:** open `README.md` rendered on GitHub (or any GitHub-
flavoured Markdown preview) and confirm every section in FR-001 is present and
the diagram renders.

**Acceptance scenarios**

1. **Given** the repo page on GitHub, **when** the README renders, **then** it
   shows a centred title block with a one-line tagline and badges, a Mermaid
   flow diagram, and a linked table of contents.
2. **Given** the README, **when** a reader follows any relative link, **then**
   it opens a file that exists in the repo.

### 2. Install and use Backroom from the docs (P1)

The owner (or someone new) can install, use and debug Backroom by reading
`docs/` only, without reading the design spec or the scripts.

**Independent test:** read `docs/setup.md` and `docs/usage.md` and confirm
each command they show exists in `install.sh`, `tests/`, the PM's SOUL.md or
the Hermes CLI as used in this repo.

**Acceptance scenarios**

1. **Given** a fresh machine with the prerequisites, **when** the reader
   follows `docs/setup.md`, **then** it names every step `install.sh` needs
   (inputs, environment variables, gateway restart) and how to check the
   install.
2. **Given** a running team, **when** a task is blocked, **then**
   `docs/troubleshooting.md` says what the message means and what to do.

### 3. Find past decisions (P2)

**Independent test:** open `docs/superpowers/README.md` and confirm it lists
every file under `docs/superpowers/` with a one-line summary.

## Requirements

- **FR-001** `README.md` at the repo root, in English, with in this order:
  a centred header (HTML `<div align="center">`) holding the name, a one-line
  tagline and shields.io static badges (at least: version 1.1, bash 3.2+,
  macOS, powered by Hermes Agent, coded by opencode); a short "What is
  Backroom" paragraph; a table of contents; a "How it works" section with a
  Mermaid flowchart (owner → PM → board → developer → reviewer → `dev` →
  owner promotes to `main`) and a table of the three roles; a features list
  with one emoji per item; a "Quick start" with copy-paste commands;
  a "Repository layout" tree in a code block; a "Documentation" table
  linking every doc in FR-002; a "Development" section (tests, conventions,
  pointing to `AGENTS.md`); and a footer with credits.
- **FR-002** These docs, each with a title, a one-paragraph intro and a
  "Back to README" link at the end:
  - `docs/setup.md` — prerequisites, the Telegram bot, what `install.sh`
    does step by step, environment variables (`BACKROOM_REF`, and that
    `BACKROOM_REPO` / `BACKROOM_OWNER_CHAT_ID` are set by the installer),
    the gateway restart, `tests/check_install.sh`, and when to re-run the
    installer.
  - `docs/usage.md` — the owner's guide: requesting a feature, design
    questions, spec approval, the mode/model question and its 3-minute
    default, `/kanban list`, deviations and blocked tasks, the final summary,
    promoting `dev` to `main`.
  - `docs/architecture.md` — roles, task lifecycle on the board (with a
    Mermaid state diagram), branches and worktrees, the merge lock, single
    vs split mode, when the PM may message the owner, why install reads
    from `main`.
  - `docs/troubleshooting.md` — stuck merge lock, `failed twice` /
    `rejected three times`, timeouts, bot silent, where logs are; each as
    symptom → cause → fix.
  - `docs/superpowers/README.md` — index of specs, plans, decisions and
    need-review records, one line each, grouped and dated.
  - `CHANGELOG.md` — Keep a Changelog format; 1.0 and 1.1, plus an
    Unreleased entry for these docs.
- **FR-003** Facts in the docs must match the repo: commands, paths, model
  names, limits (e.g. `max_in_progress 2`, `failure_limit 2`, 1h/2h
  runtimes) are taken from `install.sh`, `profiles/*/SOUL.md`, `AGENTS.md`
  and the design spec. Where these disagree, the code (`install.sh`,
  SOUL.md files) wins.
- **FR-004** `tests/test_docs.sh` checks that `README.md` and every doc in
  FR-002 exist, and that every relative Markdown link in them points to an
  existing file. It runs under `tests/run.sh` and uses only bash 3.2 and
  standard macOS tools.
- **FR-005** No secrets, chat ids, user names or tokens appear in any doc;
  examples use placeholders such as `<your-chat-id>`.

## Failure handling

| Failure | Result |
|---|---|
| A doc links to a file that does not exist | `tests/test_docs.sh` fails and names the file and link |
| A fact cannot be confirmed from the repo | The doc leaves it out rather than guessing |

## Success criteria

- **SC-001** `bash tests/run.sh` prints `ALL PASSED`.
- **SC-002** All 7 new files exist and every relative link in them resolves.
- **SC-003** The README renders on GitHub with its header, badges and
  diagram, and contains every section listed in FR-001.

## Assumptions

- Docs are in English, matching the rest of the repo.
- Badges are shields.io static badges (no CI exists to drive dynamic ones).
- Mermaid is used because GitHub renders it natively; no image files are
  added.
- No LICENSE file: the license is the owner's choice and is not added here.
- `AGENTS.md` stays as it is; the README links to it.

## Out of scope

- Moving, renaming or deleting existing files, including the trial scripts.
- Changes to `install.sh`, profiles or existing tests.
- A logo, screenshots or a docs website.
