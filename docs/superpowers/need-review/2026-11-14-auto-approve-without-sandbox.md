# Agents run unattended with no sandbox in version 1

- **Decision** — The developer starts opencode with `--auto`, so permission
  requests are approved without a person, and the reviewer runs tests and the
  work itself inside Hermes. Version 1 has no container or other sandbox.
  Three guardrails apply: explicit deny rules in opencode's config (`sudo`,
  `git push`, deleting outside the worktree, reading `~/.ssh` and
  `~/.hermes/.env`), agents never pushing to the private GitHub remote, and a
  working backup of the Mac.
- **Context** — Tasks run unattended. opencode normally stops to ask before
  running commands or editing files, and nobody is present to answer.
- **Options considered** — (1) `--auto` with no sandbox. (2) `--auto` with
  deny rules, no agent pushes and a backup. (3) `--auto` inside a container. (4) A
  fixed allow-list of permitted commands.
- **Reasoning** — Option 2 costs almost nothing and covers the realistic
  failure, an agent's mistake. A container is real work to build before it is
  known whether Backroom is useful, and the first project is Backroom's own
  repo, which holds nothing irreplaceable.
- **Impact** — An agent can still run most commands on the Mac as the owner's
  user. The deny rules stop accidents, not a determined workaround, and they
  do not cover the reviewer, which runs in Hermes. The backup is the main
  protection against loss; it does nothing against a leak.
- **Next steps** — Owner confirms a backup is running before the first
  unattended run. Confirm the deny-rule syntax during the trial runs. Add a
  sandbox before pointing Backroom at any repo or machine holding an
  employer's code, client data, or credentials that cannot be rotated.
- **Why this needs review** — Security and data risk. The owner accepted it
  in chat on 2026-11-14; logged for re-review. The owner was asked whether
  the Mac holds work or client material and did not say.
- **Trade-off** — Setup effort now against the damage an unattended agent
  could do.
- **Alternatives — pros & cons**
  - *`--auto`, no sandbox* — Pros: works today, nothing to maintain. Cons: no
    technical limit on what an agent can touch.
  - *`--auto` with guardrails* — Pros: nearly free, blocks the common
    accidents, loss is recoverable. Cons: pattern rules can be bypassed; no
    protection for the reviewer's commands or against leaks.
  - *`--auto` in a container* — Pros: damage limited to the mounted repo.
    Cons: needs Docker, credentials and tooling passed in, slower runs; not
    yet tested with Hermes worktrees.
  - *Command allow-list* — Pros: no container. Cons: tasks stall whenever they
    need a command not on the list, which then counts as a failed run.
