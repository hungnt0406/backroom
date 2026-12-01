# Board limits count only projects with a Hermes part

- **Decision** — `apply_limits` counts the registered projects whose saved target
  is `hermes` or `both` when it sets `kanban.max_in_progress` (2 per project),
  not every line of the registry.

- **Context** — A `claude` project is in `$H/backroom/projects` but has no board
  and no developer or reviewer profile. Counting it would raise the number of
  tasks the dispatcher may run for boards that do not exist. The plan did not
  mention `apply_limits`.

- **Options considered** — (a) Leave it: every registry line counts. (b) Count
  only Hermes-part projects. (c) Skip the setting when no Hermes project exists
  (already the case: `apply_limits` runs only when a Hermes part is installed).

- **Reasoning** — (b) keeps the limit equal to what it was before this feature
  for every Hermes-only install (SC-004), and a project with no line is `hermes`,
  so `--migrate` and old installs count as before.

- **Impact** — With only `hermes` projects the value is unchanged. With a mix, the
  limit follows the boards.

- **Next steps** — None.
