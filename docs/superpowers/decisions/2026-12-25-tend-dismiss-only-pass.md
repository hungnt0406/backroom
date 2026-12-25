# Tend: a pass that only dismisses threads

- **Decision** — In `tend.md`, a pass where every thread is dismissed or
  ignored and no builder ran sends the dismissal replies with no push and does
  not count as a fix round. Replies name the head SHA. Then tend waits again.
- **Context** — The spec says each reply follows a push and names the commit,
  and that a thread tend already answered is not triaged again. A dismissal
  changes no code, so there is nothing to push.
- **Options considered** — (1) Reply with no push, no round used (chosen).
  (2) Count it as a fix round. (3) Leave the thread unanswered.
- **Reasoning** — The watcher drops a thread whose last comment is the `gh`
  user's, so a reply is what stops the loop. Unanswered threads would block
  forever. A round is for fixes (FR-014: "fix rounds and merges").
- **Impact** — Dismissals cannot exhaust the 3 rounds. The 2 hour limit still
  bounds the loop.
- **Next steps** — Reviewer checks the wording of steps 5 and 6 of `tend.md`.
