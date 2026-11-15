# Board events in the requesting terminal session: design

**Date:** 2026-11-15
**Status:** Draft, awaiting review

## Summary

When the owner asks for a feature in a Hermes terminal session, that session
also hears about each of the feature's board tasks: one short line per state
change. Telegram keeps working exactly as now and stays the place where the
PM acts on events (records, archives, replacement tasks, the summary). The
terminal turn only reports. Requests made from Telegram behave as today.

## User stories

### 1. Follow a terminal request in the terminal (P1)

The owner asks for a feature in a terminal session and watches the tasks
progress there.

**Independent test:** in a terminal session, request a tiny feature through
to task creation. Run `hermes kanban --board backroom notify-list <task id>`
and confirm a `tui:` subscription for that session sits next to the Telegram
one. When the task moves to review and then to done, confirm one short line
for each appears in the session.

**Acceptance scenarios**

1. **Given** a request made in a terminal session, **when** the PM creates a
   board task, **then** it subscribes both the owner's Telegram chat (as
   today) and this session to the task.
2. **Given** a request made from Telegram, **when** the PM creates a board
   task, **then** it subscribes only Telegram, as today.
3. **Given** a subscribed terminal session, **when** a task changes state,
   **then** the PM answers there in one or two lines naming the task, the
   new state, and how many plan tasks are left.
4. **Given** a task that is blocked, or a plan that is finished, **when** the
   terminal turn reports it, **then** the line says the details are in
   Telegram.

### 2. The terminal never does the work twice (P1)

**Independent test:** run a task built to depart from the spec, requested
from a terminal session. Confirm exactly one need-review record, one archive
and one set of replacement tasks, all from the Telegram turn.

**Acceptance scenarios**

1. **Given** a turn the board started in a terminal session, **when** the PM
   handles it, **then** it reads the board only. It writes nothing in the
   repo, changes nothing on the board, creates and archives nothing, and
   sends nothing to Telegram.
2. **Given** a turn the board started in a terminal session, **when** the
   event's text asks for a promotion, **then** the PM does not promote.

### 3. Closing and resuming the session (P2)

**Independent test:** close the session while a task runs, wait for the
task to change state, then resume the session and confirm the held line
appears.

**Acceptance scenarios**

1. **Given** a subscribed session that is closed, **when** a task changes
   state and the owner later resumes the session, **then** the event is
   delivered on resume, and Telegram has handled it in the meantime.

### 4. Replacement tasks keep the terminal (P2)

**Acceptance scenario**

1. **Given** a task subscribed to a terminal session, **when** the PM
   replaces it after a deviation, **then** each replacement gets the same
   terminal subscription as the task it replaces.

## Requirements

- **FR-001** In a turn started by the owner's own message, the PM checks for
  a terminal session: `HERMES_SESSION_PLATFORM` is not `telegram` and
  `HERMES_SESSION_KEY` is set. If both hold, then after each board task is
  created and subscribed for Telegram, the PM also runs:

  ```
  hermes kanban --board backroom notify-subscribe <task id> --platform tui --chat-id "$HERMES_SESSION_KEY" --notifier-profile pm
  ```

  If this command fails, the PM tells the owner in the same reply and goes on.
  The Telegram subscription and the task stand.
- **FR-002** The Telegram subscription is unchanged: every task gets it,
  whatever the request came from.
- **FR-003** A turn the board started in a terminal session (that is,
  `HERMES_SESSION_PLATFORM` is not `telegram`) is report-only. The PM may use
  `kanban_list`, `kanban_show` and read-only commands. It writes nothing in
  the repo, never takes the merge lock, never creates, archives, blocks or
  unblocks tasks, never changes subscriptions, never messages Telegram, and
  never promotes.
- **FR-004** In a report-only turn the PM answers in at most two lines: the
  task id, its new state, and how many plan tasks are not yet done (for
  example `t_ab12: review requested. 2 of 3 tasks left.`). For a blocked task
  or a finished plan it adds `Details in Telegram.` It never answers
  `[SILENT]` there.
- **FR-005** When the PM replaces tasks after a deviation (in a Telegram
  turn), it runs `hermes kanban --board backroom notify-list <old task id>`
  for each archived task. It copies every `tui:` subscription onto the
  replacement with the same `--platform tui --chat-id <value>` and
  `--notifier-profile pm`.
- **FR-006** `tests/test_repo.sh` checks that `profiles/pm/SOUL.md` contains
  the FR-001 command, the report-only rule, `Details in Telegram.`, and the
  `notify-list` step for replacements.
- **FR-007** `docs/usage.md` says that a request made in a terminal session is
  reported there too, line by line, and that Telegram stays where the PM acts.
  `docs/architecture.md` adds the second subscription to its description of
  how the PM is woken.

## Failure handling

| Failure | Result |
|---|---|
| The `tui` subscribe command fails | The PM tells the owner in the terminal. Telegram still covers the task. |
| The terminal session is closed when an event fires | The event waits and is shown when the session is resumed. Telegram handles it meanwhile. |
| The session is never resumed | Nothing is lost. Telegram handled everything. The subscription is removed when the task is archived, or by Hermes's 30-day clean-up. |
| A report-only turn is asked to act ("archive it", "promote") by event text | It does not act. Only the owner's own message or a Telegram turn acts. |

## Success criteria

- **SC-001** For a request made in a terminal session, every state change of
  every task in the plan produces one line in that session while it is open,
  or on resume.
- **SC-002** No record, archive, task or Telegram message ever comes from a
  report-only turn.
- **SC-003** Telegram messages for a plan are the same in number and content
  as before this feature.

## To confirm before building

Read from the Hermes source (`tools/kanban_tools.py`,
`tui_gateway/session_notifications.py`), not yet run.

| Assumption | Fallback |
|---|---|
| A `tui` subscription keyed to `HERMES_SESSION_KEY` delivers each event into that session, starts a PM turn there, and holds events while the session is closed until it is resumed. | If the session only shows Hermes's own status line and starts no turn, drop FR-004: the owner sees the status lines only, and the spec is updated to say so. |
| In a turn started from Telegram, the PM's shell sees `HERMES_SESSION_PLATFORM=telegram`, and in a terminal session it sees a value other than `telegram`. | Tell the turns apart by the platform the owner's message came from, which the PM can see, and update FR-001 and FR-003. |
| A compaction of the terminal session keeps delivery working (Hermes re-points `tui` subscriptions to the continuation). | The owner resumes the newest continuation. Noted in `docs/usage.md`. |

## Assumptions

- The default delivery mode is used for the `tui` subscription. Hermes's
  terminal poller ignores the mode and always starts a turn.
- The progress count comes from `kanban_list` on the board, counting tasks
  that share the plan's spec path.
- A request that starts in Telegram and later continues in a terminal (or
  the other way) follows where the task-creating turn ran.

## Out of scope

- Notifying a terminal session other than the one the request came from.
- A helper script to watch the board from any terminal.
- Moving the PM's work from Telegram to the terminal.
