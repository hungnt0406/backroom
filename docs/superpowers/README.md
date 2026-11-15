# Specs, plans and records

This folder holds everything Backroom writes down about its own work: the
approved specs, the plans built from them, the choices the agents made on
their own, and the cases the owner should look at. Each list is sorted by
date. The record format is in [AGENTS.md](../../AGENTS.md).

## Specs

- [2026-11-14 — Backroom: design](specs/2026-11-14-backroom-design.md) — the three-role team, its rules, the messages to the owner, and how it is tested.
- [2026-11-15 — Greet and shout scripts](specs/2026-11-15-greet-shout-design.md) — two small scripts that also serve as the split-mode trial.
- [2026-11-15 — Repo docs and README](specs/2026-11-15-repo-docs-design.md) — a README, six supporting docs and a link-check test.
- [2026-11-15 — Today script](specs/2026-11-15-today-script-design.md) — `bin/today.sh`, used as the task-that-must-fail trial.
- [2026-11-15 — Version bump to 1.1](specs/2026-11-15-version-bump-design.md) — `bin/version.sh` prints `backroom 1.1`; the merge-conflict trial.
- [2026-11-15 — Version script](specs/2026-11-15-version-script-design.md) — `bin/version.sh` prints `backroom 1.0`, with a test.

## Plans

- [2026-11-14 — Backroom v1 implementation plan](plans/2026-11-14-backroom-v1.md) — builds the profiles, the opencode runner and the installer, then proves them end to end.
- [2026-11-15 — Greet and shout](plans/2026-11-15-greet-shout.md) — split mode, two independent scripts with a test each.
- [2026-11-15 — Repo docs and README](plans/2026-11-15-repo-docs.md) — single mode, the link-check test first, then the README and six docs.
- [2026-11-15 — Today script](plans/2026-11-15-today-script.md) — run with a model that does not exist, to see a task fail.
- [2026-11-15 — Version bump to 1.1](plans/2026-11-15-version-bump.md) — change one literal in the script and its test.
- [2026-11-15 — Version script](plans/2026-11-15-version-script.md) — single mode, one script and its test.

## Decisions

Choices the agents made without asking.

- [2026-11-14 — Checkout stays on dev, install reads from main](decisions/2026-11-14-checkout-on-dev-install-from-main.md) — task branches start from `dev`, and `install.sh` reads files with `git show` from `main`.
- [2026-11-14 — "A claim is not evidence" on one line](decisions/2026-11-14-claim-phrase-one-line.md) — one sentence in the reviewer's instructions is rewrapped so the plan's check matches.
- [2026-11-14 — Split mode and failure run results](decisions/2026-11-14-failure-run-results.md) — v1 meets its success criteria; only the 180-second timeout is untested.
- [2026-11-14 — Installer hardening](decisions/2026-11-14-installer-hardening.md) — six small differences from the plan, and a sandboxed installer test.
- [2026-11-14 — opencode headless trial results](decisions/2026-11-14-opencode-headless-trial.md) — the headless exception and deny rules work as designed.
- [2026-11-14 — PM skills copied, not the plugin](decisions/2026-11-14-pm-skills-copied-not-plugin.md) — the PM gets two superpowers skills by copy.
- [2026-11-15 — Hermes trial results](decisions/2026-11-15-hermes-trial-results.md) — the Hermes side works end to end, with four corrections.
- [2026-11-15 — Wording choices in the repo docs](decisions/2026-11-15-docs-wording-choices.md) — quick-start exports, the 1.0 changelog date and why no log folder is named.

## Need review

Records the owner should look at.

- [2026-11-14 — Agents run unattended with no sandbox](need-review/2026-11-14-auto-approve-without-sandbox.md) — `--auto` with deny rules, no push and a backup of the Mac as guardrails.
- [2026-11-14 — Which gateway serves the PM](need-review/2026-11-14-gateway-and-dispatcher-ownership.md) — the default profile's gateway serves the PM and runs the board.
- [2026-11-14 — Hermes creates and reuses task worktrees](need-review/2026-11-14-hermes-owns-task-worktrees.md) — after a deviation the PM archives and replaces tasks instead of unblocking.
- [2026-11-14 — A lock around writes to the dev checkout](need-review/2026-11-14-merge-lock-on-dev.md) — reviewer and PM serialize writes with `.git/backroom-merge.lock`.
- [2026-11-14 — The owner's chat id variable](need-review/2026-11-14-owner-chat-id-variable.md) — `BACKROOM_OWNER_CHAT_ID` is passed to the PM.
- [2026-11-14 — The PM creates tasks by command](need-review/2026-11-14-pm-creates-tasks-by-command.md) — `hermes kanban create` instead of the `kanban_create` tool, to set the branch name.
- [2026-11-14 — PM method choice](need-review/2026-11-14-pm-method-choice.md) — superpowers with spec-kit's spec format and question rules.
- [2026-11-14 — The reviewer runs in Hermes](need-review/2026-11-14-reviewer-in-hermes.md) — with the `sdlc-review` skill, not in opencode.
- [2026-11-14 — The developer is a thin wrapper](need-review/2026-11-14-thin-wrapper-profiles.md) — a Hermes profile that shells out to opencode.
- [2026-11-15 — Fixes from the first live run](need-review/2026-11-15-fixes-from-first-live-run.md) — four changes after the first live run, approved by the owner.
- [2026-11-15 — Sum script: plan departs from spec](need-review/2026-11-15-sum-script-plan-departs-from-spec.md) — the deviation trial; the owner dropped the task.

---

[← Back to README](../../README.md)
