# Backroom: design

**Date:** 2026-11-14
**Status:** Draft, awaiting review

## Summary

Backroom is a three-role coding team run by Hermes Agent, with opencode doing
the coding. The owner talks to a PM over Telegram. The PM writes a spec and a
plan, then a developer and a reviewer work through the tasks on a Hermes kanban
board without messaging the owner. Approved work is merged into `dev`; the
owner promotes `dev` to `main`, or asks the PM to.

The first project Backroom works on is Backroom itself. Version 1 is built by
hand in an opencode session; later changes go through Backroom.

## User stories

### 1. Request a feature from Telegram (P1)

The owner messages the PM with a feature request. The PM asks design questions,
writes a spec, gets approval, and starts the work.

**Independent test:** send a request for a tiny feature (a script with one
test) and confirm a spec file appears and is offered for approval.

**Acceptance scenarios**

1. **Given** a new request, **when** the PM needs a design choice, **then** it
   sends one question with options and a recommendation, and waits with no
   timeout.
2. **Given** an approved spec, **when** the PM writes the plan, **then** it
   does not ask for plan approval and creates the tasks on the board.
3. **Given** a plan, **when** the PM asks which models to use and gets no
   reply for 3 minutes, **then** it proceeds with the default models.

### 2. Work proceeds silently (P1)

After the model question, tasks are built, reviewed and merged with no messages
to the owner.

**Independent test:** run the tiny feature end to end and count Telegram
messages after the model question. Expect exactly one: the final summary.

**Acceptance scenarios**

1. **Given** a ready task, **when** the developer finishes, **then** the task
   moves to review and no message is sent.
2. **Given** a task in review, **when** the reviewer approves, **then** the
   task branch is merged into `dev`, the task is done, and no message is sent.
3. **Given** a task in review, **when** the reviewer rejects, **then** the task
   returns to the developer with the reason and no message is sent.
4. **Given** every task in a plan is done, **when** the last merge lands,
   **then** the PM sends one summary message.

### 3. The owner is pinged only when a decision is needed (P1)

**Independent test:** run a task built to fail and a task that cannot be done
as specified. Expect one message for each.

**Acceptance scenarios**

1. **Given** a running task, **when** it cannot be completed without departing
   from the spec, **then** the task is blocked, a need-review record is
   written, and the PM messages the owner.
2. **Given** a task, **when** it fails twice or is rejected three times,
   **then** it is blocked and the PM messages the owner with what failed.

### 4. The owner can check progress on demand (P2)

**Acceptance scenario**

1. **Given** work in progress, **when** the owner sends `/kanban list`,
   **then** the current tasks and their states are returned as text.

## Requirements

### Roles

- **FR-001** Three Hermes profiles exist: `pm`, `developer`, `reviewer`. The
  existing `default` profile keeps its role, and its gateway also serves
  `pm` and runs the board. The installer changes only three board settings
  on `default` (see FR-053); Hermes may itself record that the gateway
  serves several profiles.
- **FR-002** Only `pm` has a messaging platform (Telegram). `developer` and
  `reviewer` have none.
- **FR-003** The Telegram bot accepts messages only from the owner's Telegram
  user ID.
- **FR-004** `developer` is a thin wrapper: it starts opencode on the task,
  reads its final outcome line, and reports to the board. It does not write
  code itself. `reviewer` does its review inside Hermes and does not use
  opencode.

### PM behaviour

- **FR-010** The PM follows the superpowers `brainstorming` and `writing-plans`
  skills, which `install.sh` copies from the owner's fork into the `pm`
  profile's skills folder.
- **FR-011** The PM asks at most 10 questions per feature, one at a time, each
  with options and a recommendation. It asks only when the answer changes the
  design or the tests. For anything smaller it makes an assumption and records
  it in the spec.
- **FR-012** Design questions and spec approval are ordinary chat messages
  with no timeout.
- **FR-013** The spec is written to
  `docs/superpowers/specs/YYYY-MM-DD-<slug>-design.md` and contains: user
  stories ranked by priority and independently testable, acceptance scenarios
  in given/when/then form, numbered requirements, measurable success criteria,
  assumptions, and what is out of scope. Undecided items are marked
  `NEEDS CLARIFICATION` and must be resolved before approval.
- **FR-014** The owner approves the spec. The plan needs no approval. If a plan
  cannot be made to fit the spec, the PM messages the owner.
- **FR-015** The plan is written to
  `docs/superpowers/plans/YYYY-MM-DD-<slug>.md`, targets 10 tasks or fewer,
  and marks which tasks can run in parallel.
- **FR-016** Once per plan the PM asks which models to use, showing the
  defaults, through the Hermes clarify tool with a 180-second timeout. On
  timeout the defaults apply. The chosen models are written at the top of the
  plan. The developer model is also written into each task body. The reviewer
  model is set on the `reviewer` profile before the first task is created.
- **FR-017** The PM picks a work mode for each plan and records it at the top
  of the plan:
  - **Single:** one developer run implements the whole plan, followed by one
    review. Used when the plan has 5 tasks or fewer and the PM expects it to
    fit one 2-hour run.
  - **Split:** each plan task is built and reviewed separately. Used for
    everything else.

  The PM states the mode in the model question (FR-016), so the owner can
  change it in the same 3 minutes. No separate question is asked.
- **FR-018** In split mode the PM creates one board task per plan task, each
  with a 1-hour runtime cap and links for dependencies. In single mode it
  creates one board task for the whole plan with a 2-hour cap. Every board
  task gets a worktree at `<repo>/.worktrees/<branch>`. Automatic task
  decomposition is turned off so that tasks come only from the plan.
  *Superseded in part by `2026-11-16-feature-branch-flow-design.md`: every
  task of a feature uses one `feature/<slug>` branch and worktree, and split
  tasks run one at a time.*

### Default models

| Role | Model |
|---|---|
| PM (Hermes) | `claude-opus-5-5` |
| Developer (opencode) | `cliproxy/claude-sonnet-5-5` |
| Reviewer (Hermes) | `gpt-6.1-sol` |

Hermes and opencode use the same local CLIProxy endpoint, so the same models
are available to both. The `developer` wrapper profile itself runs on the
Hermes default model. It takes only a few turns per task.

### Developer

- **FR-020** The developer runs
  `opencode run --dir <worktree> -m <developer model> --auto "<prompt>"`.
  The prompt starts with the marker `BACKROOM HEADLESS RUN`, names the spec,
  the plan and the task (in single mode, every task in the plan, in order),
  and tells opencode to end with exactly one line:
  `OUTCOME: DONE`, `OUTCOME: DEVIATION <reason>` or `OUTCOME: FAILED <reason>`.
- **FR-021** `~/.config/opencode/instructions.md` gains an exception: when a
  prompt starts with `BACKROOM HEADLESS RUN`, opencode skips the model
  question, skips brainstorming (the spec and plan are already approved), asks
  no questions, and implements the task with test-driven development.
- **FR-022** On `DONE` the developer requests review. On `DEVIATION` it blocks
  the task with the reason. On `FAILED`, or no outcome line, the run counts as
  a failure. The developer never merges.
- **FR-023** A task departs from the spec when it needs a change to scope, a
  public interface, the data model, a new dependency, or tasks added or
  dropped. In that case opencode stops, writes a record to
  `docs/superpowers/need-review/`, and reports `DEVIATION`.
- **FR-024** opencode's permission config explicitly denies `sudo`,
  `git push`, deleting paths outside the worktree, and reading `~/.ssh` and
  `~/.hermes/.env`. `--auto` does not override explicit denials.

### Reviewer

- **FR-030** The reviewer is started by the board's review dispatcher and
  follows the bundled Hermes `sdlc-review` skill. It never edits the work.
- **FR-031** Each review round leads with a different approach: round 1 reads
  the diff before the developer's summary, round 2 runs the work, round 3
  audits strictly against the spec and confirms that every earlier requested
  change landed.
- **FR-032** Before any verdict the reviewer runs the test command from
  `AGENTS.md` on the task branch and maps every acceptance scenario for the
  task to evidence. An approval names the checks that were run.
- **FR-033** A finding is reported only if it was introduced by this change,
  the reviewer has shown it can actually happen, and it affects correctness,
  security, data or the spec. Style and preference are not findings. Each
  claim in the developer's summary is checked against the code.
- **FR-034** Only findings that break behaviour or the spec lead to a
  rejection. Minor findings are recorded on the task and do not block.
- **FR-035** On approval the reviewer merges the task branch into `dev`, runs
  the tests again on `dev`, and marks the task done. If the merge conflicts or
  the tests fail, it undoes the merge and returns the task to the developer
  with the reason. *Superseded by `2026-11-16-feature-branch-flow-design.md`:
  the reviewer merges nothing; it approves each task on the feature branch,
  and a final review pushes the feature branch and opens a pull request to
  `dev`.*
- **FR-036** On rejection the task returns to the developer with each finding's
  location, how to reproduce it, and what would resolve it. On the third
  rejection of the same task the reviewer blocks it instead.
- **FR-037** If the work departs from the spec as defined in FR-023, the
  reviewer blocks the task with the reason. The reviewer never writes to the
  repo, so the PM writes the need-review record.

### Messages to the owner

- **FR-040** The PM messages the owner only in these cases: a design question,
  spec approval, the model question, a plan that cannot fit the spec, a
  blocked task (deviation, two failures, or three rejections), one summary
  when a whole plan has merged into `dev`, one line confirming that the tasks
  were created, and a short answer when the owner asks something. Hermes
  does not allow a silent reply to a message the owner sent, so silence is
  used only for turns the board starts.
- **FR-041** Automatic per-task notifications are turned off for `pm`. Board
  events wake the PM, which applies FR-040 before sending anything.
- **FR-042** Choices the agents make on their own (naming, structure, small
  trade-offs) are recorded one per file in `docs/superpowers/decisions/`.

### Repository

- **FR-050** The repo is `~/workspace/backroom` with branches `main` and
  `dev`. The local checkout stays on `dev`, and each feature's `feature/<slug>`
  branch starts from GitHub's `dev`. The repo has a private GitHub remote.
  Agents never push `dev` or `main` and never merge into them; the reviewer's
  only push is a feature branch in a final review, and promotion is a pull
  request from `dev` to `main` that the owner merges (see
  `2026-11-16-feature-branch-flow-design.md`, which supersedes the earlier
  text of this requirement and `2026-11-15-pm-promote-design.md`).
- **FR-051** Layout:

  ```
  backroom/
    AGENTS.md              test command, branch rules, conventions
    profiles/pm/SOUL.md
    profiles/developer/SOUL.md
    profiles/reviewer/SOUL.md
    install.sh
    docs/superpowers/      specs, plans, decisions, need-review
  ```

- **FR-052** `install.sh` creates or updates the three profiles from
  `profiles/`, applies their settings, copies the two superpowers skills for
  `pm`, creates the `backroom` board, and adds the FR-021 exception. It is safe
  to run again. It reads the Telegram bot token and owner user ID from the
  environment and never writes them into the repo. It installs from the
  `main` branch, so a change made by the agents reaches the live profiles only
  after the owner promotes it and runs `install.sh` again (or the PM does both on the owner's approval).
- **FR-054** Hermes's automatic self-improvement review is switched off for
  `pm`, `developer` and `reviewer`, so that their instructions and skills
  change only through `install.sh`. The PM's shell receives `BACKROOM_REPO`
  and `BACKROOM_OWNER_CHAT_ID` by name and never reads its `.env` file.
- **FR-053** The board runs at most 2 tasks at once and blocks a task after 2
  failed runs. Hermes has one dispatcher for every board on the machine, run
  by the `default` profile's gateway, so these limits and "no automatic
  decomposition" are set on `default` and apply to all boards.

## Failure handling

| Failure | Result |
|---|---|
| opencode exits with an error or no outcome line | Counts as a failed run; retried once, then blocked. |
| opencode hangs | Killed at the 1-hour cap; counts as a failed run. |
| Three rejections of one task | Blocked; owner is messaged. |
| Merge conflict or failing tests on `dev` | Merge undone; task returns to the developer. *Superseded by `2026-11-16-feature-branch-flow-design.md`: a conflict with `dev` blocks the final review.* |
| Mac asleep or restarted | Work pauses and resumes when the gateway is back. |
| Owner wants to stop everything | `hermes pause` in a terminal. |

## Known risks

- **No sandbox.** opencode runs with permissions auto-approved because nobody
  is present to approve them. An agent can run any command on the Mac and is
  kept to its worktree only by instructions. The reviewer also runs tests and
  the work itself unattended. The owner accepted this for version 1 with three
  guardrails: the deny rules in FR-024 (which stop accidents, not a determined
  workaround, and do not cover the reviewer), only the PM pushing, and only on
  the owner's approval (denied for opencode, by instruction only for the Hermes profiles),
  and a working backup of the Mac, which is the owner's to set up before the
  first unattended run. See
  `docs/superpowers/need-review/2026-11-14-auto-approve-without-sandbox.md`.
- **No spending cap.** The 2-task limit bounds the rate, not the total.
- **A global opencode file is edited.** FR-021 changes
  `~/.config/opencode/instructions.md`, which affects every opencode session,
  though only for prompts carrying the marker.

## To confirm before building

Each item was read from Hermes or opencode source or help text, not run. The
plan starts with a trial of each. The fallback applies if the trial fails.

| Assumption | Fallback |
|---|---|
| `opencode run -m ... --auto` with the marker runs a task to the end without stalling on a question. | Run opencode with a dedicated agent whose instructions omit the question and brainstorming rules. |
| The clarify tool's 180-second timeout returns control to the PM on Telegram. | The PM sends the question as a chat message and a 3-minute timer job applies the defaults. |
| Board events can wake the PM without sending the owner a message (a `wake` subscription, and a `[SILENT]` reply for routine events). | A job every 2 minutes has the PM read the board. |
| A board task can use a worktree at `<repo>/.worktrees/<branch>`, started from `dev`. | The PM creates the branch from `dev` itself before creating the task; the worktree goes wherever Hermes puts it. |
| The `default` profile's gateway serves `pm` and is the only dispatcher (read from Hermes source; a named profile gets no gateway of its own). | If `pm` is not served, or a task runs twice at once, read the gateway log and `hermes kanban diag`, record what they show, and stop for the owner. Do not force a second gateway. |
| The Telegram bot works from the Mac without a public address. | Use Discord. |
| opencode's config accepts the deny rules in FR-024 and `--auto` respects them. | The rules are stated in the prompt only, and the risk record is updated to say so. |
| Hermes can run the `reviewer` profile on `gpt-6.1-sol` (listed in the Hermes config, not yet called). | The reviewer runs in opencode with the same rules and reports through a `VERDICT:` line. |
| The PM can change the `reviewer` profile's model by command. | The reviewer model is fixed at install; only the developer model is asked. |

## Testing

1. Trial runs for every row in the table above.
2. After `install.sh`: three profiles exist, only `pm` has Telegram, the board
   exists, and running `install.sh` again changes nothing.
3. End-to-end run of a tiny feature in single mode: spec, plan, one developer
   run, one review, merged into `dev`, with only the messages FR-040 allows.
   Then the same with the owner switching the mode to split at the model
   question, to confirm one board task per plan task.
4. Failure runs: a task built to fail (one message), an unanswered model
   question (defaults after 3 minutes), a task that must depart from the spec
   (one message and a need-review record), a merge conflict (task returns
   to the developer, no message), and a task with a planted bug that passes
   its tests (rejected with the bug named, approved after the fix, no
   message).

## Success criteria

- **SC-001** The tiny feature reaches `dev` with no owner input after the
  model question.
- **SC-002** Between the model question and the summary, the owner receives
  one message (the line confirming the tasks were created) and nothing else,
  on a run with no blocked task.
- **SC-003** Every blocked task produces exactly one message.
- **SC-004** No agent commit appears on `main` except through a promotion the owner approved.

## Out of scope for version 1

- More than one project or board.
- Roles beyond PM, developer and reviewer.
- A container sandbox for opencode.
- The web dashboard reachable from a phone.
- A spending cap.
- Triggering `hermes pause` from Telegram.

## Credits

The spec format and the question rules are adapted from GitHub's spec-kit
(MIT). The task-count target is from ccpm (MIT). The PM process is superpowers
(MIT). The review procedure is Hermes Agent's bundled `sdlc-review` skill
(MIT). The bar for a finding is adapted from the OpenAI Codex review rubric
(Apache-2.0). Two review rules (prove a finding can happen; check the
developer's claims against the code) follow ideas in BMAD-METHOD's code
review and are restated here, not copied, because that repo's licence could
not be determined.
