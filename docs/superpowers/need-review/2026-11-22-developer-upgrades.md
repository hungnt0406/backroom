# Developer upgrades that need the owner

- **Decision** — None made yet. Four items from the developer review are
  left for the owner: opencode 2, the superpowers pin, public Hermes skills,
  and the caveats still open.
- **Context** — Checked on 2026-11-22:
  1. *opencode 2.* The installed opencode is 1.18.31. opencode 2.0 is out
     (`brew install anomalyco/tap/opencode-v2`). Its permissions page says:
     "In V2, use `permissions`, `shell`, and `subagent` instead of
     `permission`, `bash`, and `task`", and rules are now an array of
     `{action, resource, effect}`. This repo's `opencode.json` uses the V1
     shape. If opencode is upgraded, the deny rules for `sudo`, `git push`
     and `~/.ssh` may no longer apply to `--auto` runs. Whether `--auto`
     exists in 2.x was not checked.
  2. *Superpowers pin.* `superpowers.pin` is `80bcfc9` on the owner's fork,
     6 commits ahead of and 6 behind `obra/superpowers` main (v7.0.2,
     2026-11-03). Upstream changes that matter here: v6.4.1 supports
     OpenCode 2.0.4+; its test-driven-development skill says the project's
     whole suite defines green; v7.0.1 keeps skills under 20,000 characters so
     they survive compaction; v7.0.2 fixes the OpenCode bootstrap. v7.0.0
     rebuilt brainstorming, which the PM uses. The fork's own commits
     (deepseek implementer routing, writing-plans file templates, the
     using-superpowers change) would need rebasing.
  3. *Public Hermes skills.* Hermes has an optional
     `autonomous-ai-agents/opencode` skill
     (`hermes skills install official/autonomous-ai-agents/opencode`) and
     bundled `software-development/test-driven-development`,
     `systematic-debugging`, `requesting-code-review` and `simplify-code`.
     None were installed: the developer never writes code, opencode already
     has the superpowers versions, and the opencode skill calls
     `opencode run` directly, without the runner or its outcome line. The
     skill's background-and-poll pattern was copied into the developer's
     instructions instead. Of the other public packs, the owner approved
     trying `constraint-driven-development`; see
     `2026-11-22-constraint-driven-development-skill.md`.
  4. *Open caveats.*
     - The runner has no time limit of its own; macOS ships no `timeout`.
       A hung run is stopped only by the board's 1- or 2-hour cap. Whether a
       backgrounded opencode outlives the killed worker and keeps editing
       the worktree is not known.
     - The outcome is read from text. `opencode run --format json` would let
       the runner read only the final message.
     - Why `$HERMES_KANBAN_TASK` was empty on `t_4b99f10f` is still not
       known.
     - The deny rules are patterns: `rm -fr` or `/usr/bin/sudo` are not
       covered (already noted in `2026-11-14-auto-approve-without-sandbox.md`).
     - The owner's global `~/.config/opencode/opencode.json` loads the npm
       plugin `@dietrichgebert/ponytail` with no version, and opencode
       caches it as `@latest`. Every headless run executes whatever that
       package's newest release is, with `--auto`. Backroom does not touch
       that file; pinning a version there is the owner's call.
  5. *Skills from `~/.claude`.* opencode also loads every skill under
     `~/.claude/skills`, deleted ones in `.trash` included. Fixed on this
     branch: the runner sets `OPENCODE_DISABLE_CLAUDE_CODE_SKILLS=1`. See
     `2026-11-22-constraint-driven-development-skill.md`.
- **Options considered** — For each item: act now; act after a trial; leave.
- **Reasoning** — Items 1 and 2 change the live coding tool or every role's
  skills and need a trial run like the one on 2026-11-14. Item 3 would
  change `install.sh`. Item 4 needs design.
- **Impact** — Until item 1 is settled, upgrading opencode on this Mac can
  silently drop the guardrails. Until item 2, the developer misses upstream
  fixes but nothing breaks on 1.18.
- **Next steps** — Owner: keep opencode on 1.x for now (do not install
  `opencode-v2`). Then choose which items become features; each would get its
  own branch and trial.
- **Why this needs review** — Security risk (item 1), and changes that
  affect every role and are costly to undo (item 2).
- **Trade-off** — Staying on known-good versions against picking up upstream
  fixes and OpenCode 2 support.
- **Alternatives — pros & cons**
  - *Stay on opencode 1.x and the current pin* — Pros: tested, no work.
    Cons: misses fixes; one upgrade can drop the deny rules.
  - *Move `opencode.json` to V2 and rebase the fork onto v7.0.2* — Pros:
    current and supported. Cons: re-trial of deny rules and headless runs;
    the PM's brainstorming changes too.
  - *Rebase the fork only, stay on opencode 1.x* — Pros: TDD and compaction
    fixes now. Cons: still a PM behaviour change; opencode 2 risk remains.
  - *Install the Hermes opencode skill on the developer* — Pros: maintained
    upstream. Cons: a second way to run opencode that skips the runner.
