# The PM creates board tasks with the `hermes kanban create` command

- **Decision** — In section 5 of the PM text, tasks are created from the
  terminal with `hermes kanban --board backroom create ... --workspace
  "worktree:<path>" --branch <branch> --max-runtime <1h|2h> --body-file
  <file> [--parent <id>]`, not with the `kanban_create` tool the plan names.
- **Context** — The plan has the PM call `kanban_create` with a worktree
  workspace "with that branch name". The review of Task 6 read the installed
  Hermes source (v0.23.1): the tool has no branch parameter
  (`tools/kanban_tools_schemas.py:386-460`) and its handler passes none
  (`tools/kanban_tools.py:1133-1149`), so Hermes would name the branch
  `wt/<task id>`. `hermes kanban create --help` lists `--branch`,
  `--workspace`, `--parent`, `--max-runtime` and `--body-file`.
- **Options considered** — The command; keeping the tool and accepting
  `wt/<task id>` branch names.
- **Reasoning** — The spec and the other two profiles expect `task/<slug>`
  branches, and replacement tasks need a chosen name (`-r2`). The plan's own
  Task 9 Step 4 already creates a task with this exact command.
- **Impact** — Branch names are as the spec describes. The PM writes each
  task body to a temporary file outside the repo and reads the new task id
  from the command's output, which is one more thing for the model to get
  right than a tool call that returns the id as a field.
- **Next steps** — Owner: Task 8 Step 5 shows the branch name and worktree
  path on a live run.
- **Why this needs review** — Made without asking, because the planned call
  cannot do what the plan says. It changes plan text and rests on reading
  source, not on a live run.
- **Trade-off** — Correct branch names against a slightly more error-prone
  way of creating tasks.
- **Alternatives — pros & cons**
  - *Command (chosen)* — Pros: sets the branch; already used in the plan.
    Cons: task id must be read from text output.
  - *Tool, accept `wt/<task id>`* — Pros: structured result. Cons: branch
    names differ from the spec, the task body's `branch:` line would be
    wrong, and replacement branches cannot be named.
