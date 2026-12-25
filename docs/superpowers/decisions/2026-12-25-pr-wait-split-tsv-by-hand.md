# pr-wait splits gh's TSV lines by hand

- **Decision** — `backroom-kit-pr-wait` splits the tab-separated lines from `gh pr view` and `gh pr checks` with parameter expansion (`${r%%$'\t'*}`), not with `IFS=$'\t' read`.
- **Context** — The plan says to read the `@tsv` output. Several fields can be empty (`reviewDecision`, the previous head, a check's `link`). Tab is IFS whitespace, so `read` collapses consecutive tabs and shifts every later field left. The "cancelled check" test, whose link is empty, would put the workflow name in `link`.
- **Options considered** — `read` with a placeholder such as `-` for empty values in the filter; `IFS=$'\t' read` as is; manual split.
- **Reasoning** — The manual split keeps empty fields in place, needs no change to the filters the plan gives, and works on bash 3.2.
- **Impact** — A few more lines of shell. No interface change; the JSON output is as the plan specifies.
- **Next steps** — None.
