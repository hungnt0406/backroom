# Worker role files take the project from the task body

- **Decision** — The developer and reviewer `SOUL.md` files read `project: <name>`
  from the task body and build `developer-<project>` and `reviewer-<project>`
  from it. A missing `project:` line blocks the task with
  `task body has no project: line`. In `tests/test_repo.sh` the Task 4 assertion
  `has ... 'reviewer="reviewer"'` is replaced by the plan's
  `has ... 'reviewer="reviewer-<project>"'` and `lacks ... 'reviewer="reviewer")'`.
  The opening line of each file now describes "your project's board" and names
  the profile `developer-<project>` or `reviewer-<project>`.
- **Context** — Plan task 6 (FR-013, FR-014). The developer file hard-coded
  `reviewer="reviewer"`, the runner path `developer/bin` and "the Backroom board".
  The old Task 4 assertion would contradict the new text.
- **Options considered** — (a) Keep the old assertion and the old literal beside
  the new one. (b) Read the project from the board name instead of the task
  body. (c) Replace the old assertion and use the task body's `project:` line.
- **Reasoning** — The plan and FR-013 say workers refer to profiles through the
  task's `project:` line. Keeping the old assertion would fail the test.
  The developer file lists `project: <name>` as a required field, so a missing
  line is reported by the same block step as the other fields, with the
  plan's reason string. The reviewer file also states that it never names
  another project's developer, to match story 2 scenario 2.
- **Impact** — Role files no longer name a fixed profile or board. Tasks created
  without a `project:` line (old tasks on the `backroom` board) block until the
  PM or owner adds the line; migration reassigns assignees but does not rewrite
  task bodies.
- **Next steps** — Task 7 (docs and install checks). Owner to decide, when
  running `--migrate`, whether open old tasks need a `project: backroom` line.
