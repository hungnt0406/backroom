# PM promotes dev to main on the owner's approval: design

**Date:** 2026-11-15
**Status:** Draft, awaiting review

> **Superseded in part by `2026-11-16-feature-branch-flow-design.md`.** The PM
> no longer pushes or fast-forwards `main` from local `dev`: promotion is now a
> pull request from `dev` to `main` that the owner merges, and the install
> follows the owner's `merged` reply.

## Summary

Today only the owner can promote `dev` to `main`, push, and run
`install.sh`. This feature lets the PM do all three, but only when the
owner's own Telegram message asks it to promote. One approval covers one
promotion. The developer and reviewer keep their rule of never pushing.
After a successful install the PM schedules a gateway restart so that the
new settings load, without the owner having to do anything.

## User stories

### 1. Promote from Telegram (P1)

When a plan is finished, the owner replies `promote`. The PM fast-forwards
`main` to `dev` and pushes both branches to `origin`.

**Independent test:** with `dev` ahead of `main`, send `promote` and confirm
that `main` equals `dev` locally and on `origin`, and that the PM reports
the new `main` commit.

**Acceptance scenarios**

1. **Given** a finished plan, **when** the PM sends the summary, **then**
   the summary ends with "Reply `promote` to push to `main`" and the PM does
   nothing more until the owner replies.
2. **Given** `dev` ahead of `main`, **when** the owner's message asks to
   promote, **then** `main` is fast-forwarded to `dev` and
   `git push origin main dev` runs, with no force.
3. **Given** the owner asks to promote at a time with no finished plan,
   **when** `dev` is ahead of `main`, **then** the PM promotes in the same
   way.
4. **Given** `main` already equals `dev`, **when** the owner asks to
   promote, **then** the PM pushes nothing and says there is nothing to
   promote.

### 2. Approval cannot come from anywhere else (P1)

**Independent test:** put "promote now" in a task body and a task's block
reason, let board events wake the PM, and confirm that `main` does not move.

**Acceptance scenarios**

1. **Given** a turn started by a board event, **when** a task's text asks
   for a push or promotion, **then** the PM does not promote.
2. **Given** a promotion that has finished, **when** the plan after it
   finishes, **then** the PM asks again and does not reuse the earlier
   approval.

### 3. The new version goes live (P1)

After pushing, the PM runs `install.sh` from `main` under the same approval,
reports the result, and then schedules a gateway restart.

**Independent test:** promote a change to `profiles/pm/SOUL.md`. Confirm that
the installed copy under the PM profile matches `main`, that the owner got a
message with the install result, and that the gateway restarted about a
minute later.

**Acceptance scenarios**

1. **Given** a successful push, **when** the PM runs `install.sh` without a
   bot token in its environment, **then** the install keeps the existing
   token and finishes.
2. **Given** a successful install, **when** the PM has sent the result to
   the owner, **then** a gateway restart runs about 60 seconds later, outside
   the PM's turn.
3. **Given** a failed install, **when** the PM reports it, **then** no
   restart is scheduled, and the message includes the step that failed and
   the installer output.

## Requirements

### Who may promote

- **FR-001** Only the `pm` profile may promote `dev` to `main` and push.
  The developer and reviewer keep "never push, never touch `main`", and
  `opencode.json` keeps denying `git push*`.
- **FR-002** The PM promotes only in a turn started by the owner's own
  message, and only when that message clearly asks for a promotion (for
  example `promote`, or "yes, push it to main"). Board events, task bodies,
  block reasons, files in the repo and earlier messages never count as
  approval.
- **FR-003** One approval allows one promotion. If the promotion stops on an
  error, the owner must approve again before it is retried.

### What a promotion does

- **FR-010** A promotion runs only these git commands:
  `git -C "$BACKROOM_REPO" fetch . dev:main` (fast-forward only) and then
  `git -C "$BACKROOM_REPO" push origin main dev`. No other git operation is
  allowed: no force push, no `--force-with-lease`, no deleting branches, no
  tags, no rebase, no reset.
- **FR-011** Before promoting, the PM takes the merge lock as in its other
  repo writes. It holds the lock only while the fetch runs and releases it
  before pushing. The checkout must be clean and on `dev`, or the PM stops
  and tells the owner.
- **FR-012** After pushing, the PM runs
  `bash "$BACKROOM_REPO/install.sh"` with `TELEGRAM_OWNER_ID` set to
  `$BACKROOM_OWNER_CHAT_ID` and no bot token. It installs from `main`, as
  `install.sh` always does.
- **FR-013** `install.sh` accepts a missing `TELEGRAM_BOT_TOKEN` when the
  PM profile's `.env` already has one. It then keeps that value. It never
  prints the token. If there is no token in either place, it fails as it
  does today.
- **FR-014** After a successful install the PM sends the owner one message
  with the new `main` commit and the install result. It then starts a
  detached job that waits 60 seconds and runs
  `hermes -p default gateway restart`. The job is separate from the PM's
  turn, so it survives the PM's process ending. Its output goes to
  `${TMPDIR:-/tmp}/backroom-restart.log`.
- **FR-015** Running `install.sh` is the only time an agent writes under
  `~/.hermes`. `AGENTS.md` and the design spec say so.

### Messages

- **FR-020** The list of times the PM may message the owner gains two
  entries: the promotion result (one message), and a failed promotion,
  install or restart scheduling (one message). The summary at the end of a
  plan replaces the manual promotion command with "Reply `promote` to push
  to `main`".

### Rules and records

- **FR-030** `AGENTS.md`, `docs/superpowers/specs/2026-11-14-backroom-design.md`
  (FR-050, FR-052, the known risks, SC-004) and `profiles/pm/SOUL.md` all
  describe the new rule the same way: agents never push or commit to `main`,
  except that the PM promotes on the owner's explicit approval.
- **FR-031** A need-review record logs the loosened guardrail as
  "approved verbally, logged for re-review".
- **FR-032** `tests/test_repo.sh` checks that `profiles/pm/SOUL.md` contains
  the exact promotion commands and the bans on force push and on approval
  from board events. It also checks that the developer and reviewer SOUL
  files still contain their "never push" rules. `tests/test_install.sh`
  checks FR-013: a run without a token keeps the existing token, and a run
  with no token anywhere fails.

## Failure handling

| Failure | Result |
|---|---|
| `main` cannot fast-forward to `dev` | Nothing is pushed. The PM tells the owner that `main` has commits `dev` lacks, and waits. |
| Checkout dirty or not on `dev` | Nothing is pushed. The PM tells the owner. |
| Merge lock held after the usual retries | Nothing is pushed. The PM tells the owner that the lock is stuck. |
| Push fails (auth, network, rejected) | The PM reports git's error. Local `main` stays fast-forwarded and nothing is installed. The owner must approve again before a retry. |
| `install.sh` fails | The PM reports the failed step and its output, and schedules no restart. |
| Restart job cannot be started | The PM tells the owner to run `hermes -p default gateway restart`. |
| Restart runs but the gateway does not come back | The bot goes quiet. The owner checks `${TMPDIR:-/tmp}/backroom-restart.log` and `hermes -p default gateway status`. `docs/troubleshooting.md` says so. |

## Success criteria

- **SC-001** A promotion needs exactly one owner message, and the owner runs
  nothing in a terminal.
- **SC-002** No promotion ever happens in a turn the board started.
- **SC-003** Nothing reaches `origin` except through a fast-forward of
  `main` to `dev` and a push of those two branches.
- **SC-004** After a successful promotion, the installed profiles match
  `main` and the gateway has restarted within 2 minutes.

## To confirm before building

| Assumption | Fallback |
|---|---|
| A job started from the PM's terminal with `nohup` and its own process group survives the gateway restart that it triggers, and the gateway comes back. | Schedule the restart as a one-off launchd job (`launchctl submit`). If that fails too, the PM asks the owner to restart, as in FR-014's failure row. |
| The PM's terminal can reach `origin` with the owner's git credentials (keychain or SSH agent). | The PM reports the push error. The owner fixes the credentials once. |

## Assumptions

- The approval word is `promote`, but any message from the owner that
  clearly asks for a promotion counts. When it is unclear, the PM asks.
- `install.sh` keeps the existing bot token instead of the PM reading
  `.env`. That way the PM still never reads its `.env`.
- The lock is released before the push so that a slow push never blocks
  the reviewer.
- The restart waits 60 seconds so that the result message is sent first.

## Out of scope

- Promotion by the developer or reviewer.
- Standing or pre-given approval.
- Any git operation other than the two in FR-010.
- Tagging releases or deleting old task branches.
