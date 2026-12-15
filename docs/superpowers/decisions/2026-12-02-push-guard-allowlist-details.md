# Push guard allowlist: details the plan left open

- **Decision** — In `claude-plugin/hooks/push-guard` (plan Task 7):
  1. The `ask` for `backroom-claude --open-pr <slug>` keeps its own reason (`... pushes the feature branch and opens a pull request; needs your OK`); the other asks use `Backroom: push needs your OK`.
  2. Plain `git push` also needs `remote.origin.push` unset, as `git push origin <branch>` does.
  3. `main`, `dev`, `HEAD` and the `refs/` prefix are compared case-insensitively.
  4. The guard sets `LC_ALL=C` so the character classes do not depend on the owner's locale.
  5. A command that holds the word `git` and the word `push` without being a push (`git commit -m "push it"`) is denied, as the plan's definition of a push says; the test that expected nothing now expects deny.
  6. `tests/test_push_guard.sh` sets `GIT_CONFIG_GLOBAL=/dev/null` and `GIT_CONFIG_NOSYSTEM=1`, so the owner's own `push.default` cannot change the results.
- **Context** — Plan Task 7 and the allowlist decision fix the forms but not these edges.
- **Options considered** — (1) the plan's one reason for every ask; (2) check `remote.origin.push` only for the named-branch form; (3) exact-case compare of `main`, `dev`, `HEAD`; (5) count a push only when `git` is the command word.
- **Reasoning** — (1) The open-pr prompt is the only one the owner sees with no push text in the command, so the reason keeps saying what runs (the earlier decision `2026-12-02-push-guard-asks-for-open-pr.md`). (2) `remote.origin.push = HEAD:main` makes a plain `git push` go to `main`, so leaving it out defeats the allowlist. (3) macOS refs can resolve `head` to `HEAD`; denying more is the safe side of an allowlist. (5) Reading the command word needs shell parsing, which is what the allowlist avoids.
- **Impact** — Slightly more denies (rare names like `Main`, commit messages with the word push). No change to the asks the plan lists. A push hidden by assembling the word `git` from variables is not seen as a push, the same limit as before.
- **Next steps** — Reviewer checks Task 7. If commit messages with "push" prove annoying, the owner can ask for a narrower definition of a push.
