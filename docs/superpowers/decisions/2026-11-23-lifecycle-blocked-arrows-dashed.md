# The two arrows into `blocked` are dashed in the task lifecycle diagram

- **Decision** — In `task-lifecycle.drawio`, `running → blocked` and
  `review → blocked` use `dashed=1`. All other transitions, including the
  `rejected` loop from review back to running, are solid.
- **Context** — FR-004 says main flow is solid and side paths (blocked,
  decision needed) are dashed. The plan's Task 3 says "same style rules as
  Task 2" but does not say which lifecycle arrows are side paths.
- **Options considered** — (a) All solid. (b) Dashed for the arrows into
  `blocked` only. (c) Dashed for those and the `rejected` loop.
- **Reasoning** — "blocked" is named as a side path in FR-004, so the arrows
  into it are dashed, which matches the `blocked` arrow in "How it works". The
  reject loop is part of the normal review cycle, so it stays solid.
- **Impact** — Both diagrams use the same visual rule. Labels are unchanged.
- **Next steps** — None.
