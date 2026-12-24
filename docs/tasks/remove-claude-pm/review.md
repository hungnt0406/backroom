# Review: remove-claude-pm

Reviewed: 419911c1ca0cc562fc151634677a59f99a316c4a
Full review: 419911c1ca0cc562fc151634677a59f99a316c4a
Diff: origin/dev...419911c1ca0cc562fc151634677a59f99a316c4a

The spec is `docs/superpowers/specs/2026-12-24-remove-claude-pm-design.md`.

## Spec

Model: opus. `AGENTS.md` names cliproxy/gpt-6.1-sol, but both runs on it
stopped without a verdict because the account's usage limit was reached. The
owner chose to run this axis on opus instead.

No blocking findings. All 14 requirements are met. The reviewer upgraded a
sandbox from the `origin/dev` installer to this one: the result equals a fresh
install, and a second run changes nothing.

Minor:

1. `claude-plugin/.claude-plugin/plugin.json:3`: spec scenario 3.1 calls the two
   lost subagents the "only difference" in the developer's profile. The manifest's
   description changes too, as FR-010 asks. Reproduce: install a `hermes` project
   from `origin/dev`, then from HEAD, and `diff -r` the homes. Resolve: say so in the spec.
2. `install.sh:530`: a dangling `~/.local/bin/backroom-claude` link is left with no
   message, because `[ -e ]` is false for it. Harmless; traced, not run. Reproduce:
   link it to a missing file in a sandbox HOME and run `install.sh --global`.
   Resolve: test `[ -e "$l" ] || [ -L "$l" ]`.

Reviewer verdict: VERDICT: PASS

## Standards

Model: opus. No blocking findings.

Minor:

1. `tests/check_install.sh`, `claude_shared`: "the old Claude Code PM is gone" looks
   only for the two `pm.md` files, so another leftover still prints `ok`. Reproduce:
   create `backroom/claude/session-settings.json` in the test sandbox and run the
   check. Resolve: narrow the label or test the other files.
2. `docs/architecture.md`, "Two harnesses": the new diagram keeps the old alt text,
   "Claude Code support architecture". Reproduce: read the image line. Resolve: change it.
3. `tests/test_install.sh`, the claude target: the exact command and subagent lists
   repeat names in the "plugin has kit file" loop. Reproduce: compare the two.
   Resolve: build both from one list, or leave it.

Reviewer verdict: VERDICT: PASS

## Break-it

Model: cliproxy/gpt-6.1-sol. No blocking findings. Clean-up probes behaved as
specified: missing files, paths with spaces, Backroom's own and foreign launchers,
the marker not at the start of a line, a 16 MiB foreign file, a symlink, and a
folder that cannot be written (exit 1).

Dropped, because it is not in the diff: `tests/test_kit_files.sh` is flaky. It failed
4 of 10 repeated runs, and once made the whole suite fail. The test and the files it
reads are the same on `origin/dev`. Likely cause: `cat ... | grep -qF` under
`pipefail`, where `grep` exits at the first match and `cat` gets a broken pipe.

Reviewer verdict: VERDICT: PASS

## Tests

`bash tests/run.sh`: exit 0, 980 `ok` lines, no `FAIL`, last line `ALL PASSED`.

e2e: not set up (run /backroom:e2e)

## Acceptance scenarios

| Scenario | Evidence |
|---|---|
| 1.1 A fresh `--global` has only the kit | `tests/test_install.sh`: "the plugin has exactly the seven kit commands", "... two kit subagents", "the plugin has no hooks / bin/backroom-project / backroom.conf" |
| 1.2 No launcher | `tests/test_install.sh`: "no launcher is installed" |
| 1.3 The summary points to `/backroom:init` | `tests/test_install.sh`: "the summary says how to start a session" |
| 2.1 An upgrade cleans up | `tests/test_install.sh`: "a global upgrade clears the old PM", "a claude project's upgrade clears the old PM"; the Spec reviewer's sandbox upgrade of a `both` project |
| 2.2 A foreign launcher is kept | `tests/test_install.sh`: "a backroom-claude that is not Backroom's is left alone" |
| 2.3 A second run changes nothing more | `tests/test_install.sh`: "a second run has nothing left to clear"; equal checksums in the reviewer's sandbox |
| 3.1 A `hermes` project is the same | The Hermes install tests pass; `diff -r` in the reviewer's sandbox (see Spec, minor 1) |
| 3.2 `claude-code/<model>` works and cannot push | `tests/test_run_claude.sh` passes; `bin/run-claude.sh` and `claude/settings.json` are unchanged |

VERDICT: PASS
