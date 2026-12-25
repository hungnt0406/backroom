# pr-wait: how gh failures and empty check lists are read

- **Decision** — (1) `gh pr checks` with empty stdout and `no checks reported` on stderr, or with exit 0 and empty stdout, means "no checks". Exit 1 or 8 with empty stdout, and any other exit code, is a `gh` failure. (2) A failure of the previous-head `check-runs` call is a `gh` failure (retried, then `BLOCKER query`), not "no earlier pass". (3) The thread query reads the first 100 threads and 100 comments per thread, and the commit list is `gh`'s first 100; the script notes this as a `shortcut:`.
- **Context** — The plan says exit 0, 1 and 8 are normal "when stdout is not empty", and says "confirm the codes with `gh pr checks --help`". The installed `gh` documents exit 8 for pending checks and 1 for failures, so the case list needed no change.
- **Options considered** — Treating a failed `check-runs` call as `earlier_pass: false`; paginating threads and commits.
- **Reasoning** — A silent `false` could send a flaky check to the builder as a real failure. Pagination adds code for PRs the kit does not produce.
- **Impact** — A PR with more than 100 commits can get a wrong `earlier_pass`; more than 100 threads are not all seen. Both are rare for a feature branch.
- **Next steps** — Add pagination if a real PR hits either limit. Developer.
