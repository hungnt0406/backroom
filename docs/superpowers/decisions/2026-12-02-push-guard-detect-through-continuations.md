# Push guard finds pushes through line continuations, allowlist reads the command as typed

- **Decision** — `jstr` in `claude-plugin/hooks/push-guard` takes an optional second argument. With it, a shell line continuation (an odd run of backslashes, then a newline) is removed, giving `det`. `det` alone decides whether the command holds a push (`push` with `git`, or `--open-pr`). The allowlist still matches `n`, built from the original `cmd` where a continuation stays as `\;`, so a continued feature push is denied too.
- **Context** — The allowlist rewrite dropped continuation decoding, so `gi\<nl>t push origin main` and `git pu\<nl>sh origin main` were not seen as pushes and printed nothing. Bash runs both as `git push origin main`.
- **Options considered** — (a) Two decodings of the same JSON field, one for detection and one for the allowlist. (b) Restore the old single decoding for everything, so continued feature pushes would ask. (c) Deny any command that holds a continuation.
- **Reasoning** — (a) meets story 4 scenarios 2 and 2c: protected pushes stay seen, and the allowlist still denies a continuation. (b) would let a continued push ask, which the spec forbids. (c) would block harmless non-push commands that use continuations.
- **Impact** — One extra `sed` pass per run. Tests cover a split `git` and a split `push`, for `main`, `dev` and a feature branch, plus `--open\<nl>-pr`. Single-quote context is not modelled: joining there only makes detection stricter.
- **Next steps** — Reviewer re-checks story 4 scenarios 2 and 2c. No owner action.
