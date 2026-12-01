# --open-pr reads an empty PR list as "no PR"

- **Decision** — In `bin/backroom-claude`, the `gh pr list` query uses the jq filter `.[0].url // empty` instead of the plan's `.[0].url`.
- **Context** — Task 7 looks for an open PR from `feature/<slug>` to `dev` before creating one. When none is open the list is `[]`, so `.[0].url` is `null`. Whether `gh` prints nothing or the text `null` for that is not something the test stub can show, because the stub prints an empty line.
- **Options considered** — Keep `.[0].url` as in the plan and trust `gh` to print nothing for `null`. Or add `// empty`, which makes jq print nothing. Or compare the result to the string `null` afterwards.
- **Reasoning** — `// empty` is a few characters, works the same on every `gh` version, and avoids the worst case: treating the word `null` as a PR link and never creating the PR.
- **Impact** — Same behaviour as the plan when `gh` already prints nothing. No interface change.
- **Next steps** — None.
