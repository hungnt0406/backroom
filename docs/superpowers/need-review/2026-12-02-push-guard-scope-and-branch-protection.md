# The push guard is a safety net; GitHub branch protection is the hard stop

- **Decision** — Option B, chosen by the owner on 2026-12-02. (1) The push
  guard removes quotes and backslashes before it looks for a push, so a
  quoted or escaped spelling of `git` or `push` counts as a push and is
  denied; any shell command that mentions `push` other than the exact
  unquoted allowed forms is denied. (2) The spec states the guard protects
  against agent mistakes and ordinary commands, not deliberate hiding. (3)
  The owner turns on GitHub branch protection for `main` and `dev` (needs
  GitHub Pro or a public repo, for private repos); `docs/setup.md` says how.
  Spec story 4 scenario 2d, SC-003, Assumptions; plan Task 9.
- **Context** — The final review (`t_eaf5e9e2`) found that
  `git pu""sh origin HEAD:main` got no decision from the guard, so it would
  run unasked in a launcher session. It was the sixth text trick found. A
  hook that reads shell text cannot see every way to write a push (a word can
  be built from variables), and the old `Bash(git push*)` deny rule has the
  same limit. GitHub branch protection is not on: the repos are private on a
  free plan, where GitHub refuses the protection API.
- **Options considered** — (A) harden the guard and state its scope; (B) A,
  plus GitHub branch protection; (C) keep closing tricks one by one.
- **Reasoning** — Only the server can refuse every push to `main` and `dev`,
  whatever command an agent runs. The hardened guard still stops ordinary
  and accidental pushes and asks for the allowed ones.
- **Impact** — The owner needs GitHub Pro (or public repos) and sets one rule
  per protected branch. Agents cannot use shell commands that mention `push`
  for searching; they use Grep and Read. One more developer and reviewer
  round, then a new final review.
- **Next steps** — Task 9, then a new final review replaces `t_eaf5e9e2`. The
  owner sets branch protection on GitHub; not checked by the tests.
- **Why this needs review** — Security: it sets what the guard promises and
  relies on a GitHub setting the agents cannot change.
- **Trade-off** — A guard that claims only what it can do plus a server rule,
  versus trying to make text matching complete.
- **Alternatives — pros & cons**
  - A: pros: no cost. Cons: a deliberate trick can still push `main` or `dev`.
  - B: pros: a real guarantee for `main` and `dev`. Cons: GitHub Pro or public
    repos; a manual setting per repo.
  - C: pros: none lasting. Cons: endless rounds.
