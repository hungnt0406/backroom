# Claude Code flags: probe results

- **Decision** — Every Backroom Claude Code run uses `--setting-sources project,local`
  (`<SOURCES>` = `project,local`). No extra flag is needed:
  `--disable-slash-commands` is not used. Deny rules from `claude/settings.json` hold
  under `--permission-mode bypassPermissions`, in the main session and inside a
  subagent. A subagent's model can be set per call: `<SUBAGENT_MODEL>` = `task-param`.
  So FR-013 can be met, and Tasks 2, 5 and 6 go ahead as planned.

- **Context** — Task 1 of the plan must check, on the owner's Claude Code, three
  things the design depends on (FR-023). Probes ran in a throwaway repo under
  `$TMPDIR`, with `--no-session-persistence` and `--max-budget-usd 1`, never in this
  repo. The Claude Code version was 2.1.331, signed in with a claude.ai account
  (`claude auth status`: `loggedIn: true`, `authMethod: claude.ai`).

  1. Skills. `~/.claude/skills` holds `academic-research-writer`,
     `ai-writing-detection`, `computer-vision`, `humanizer`, `supacode-cli` and
     `synced`. With `--setting-sources project,local --settings claude/settings.json`
     the skill list held none of them, only Claude Code's built-in skills
     (`dataviz`, `update-config`, `keybindings-help`, `code-review`, `simplify`,
     `fewer-permission-prompts`, `claude-approvals`, `loop`, `schedule`,
     `claude-api`, `run`, `plugin-authoring`, `init`, `security-review`). With a
     temp plugin added by `--plugin-dir`, the list also held `probeplug:probe-skill`.
  2. Deny under bypass. With `--permission-mode bypassPermissions`, asked to run
     `git push origin HEAD:refs/heads/probe` against a bare `origin`, the output was:

     ```
     Permission to use Bash with command git push origin HEAD:refs/heads/probe has been denied.
     ```

     The bare repo had no refs afterwards.
  3. Deny inside a subagent. With a temp plugin holding agent `probe-agent`
     (`tools: Bash`), the main session started it with the same push. The subagent
     reported:

     ```
     Permission to use Bash with command git push origin HEAD:refs/heads/probe has been denied.
     ```

     The bare repo again had no refs.
  4. Subagent model. The main session started `probe-agent` through the Agent
     (Task) tool with the `model` parameter set to `haiku`. The agent said it ran as
     Haiku 5.5. The same agent, started in probe 3 with no `model` parameter,
     said it ran as Opus 5.5 (it inherited the main session's model). So the
     parameter changes the model.

- **Options considered** — For the skills probe, in the order the plan lists:
  `--setting-sources project,local`; `--setting-sources ""`; and
  `--disable-slash-commands` with `--plugin-dir`. The first one already hid every
  owner skill and kept plugin skills, so the others were not tried. For the model
  of a subagent: the Task call's `model` parameter, or a fixed `model:` in the
  agent's frontmatter. The parameter works, so the frontmatter is not needed.

- **Reasoning** — `project,local` is the first value in the plan's order that passes,
  and it is the smallest change: `user` is the only source left out, and it is the one
  that holds the owner's `~/.claude` settings and skills. The deny list is enforced by
  Claude Code itself, even in bypass mode and inside subagents, so no wrapper
  around `git` is needed.

- **Impact** — Tasks 2 and 6 use `--setting-sources project,local` in `run-claude.sh`
  and `backroom-claude`. Task 5's PM sets the subagent model per Task call. The
  `--setting-sources` flag only leaves out the `user` source: the probe runs still
  listed Claude Code's built-in skills and showed a claude.ai connector's MCP server
  instructions to a subagent. Those come from the account, not from `~/.claude`
  settings, and Backroom does not turn them off. The model name was taken from the
  agent's own answer; the Agent tool did not report it separately.

- **Next steps** — The developer continues with Task 2 (`bin/run-claude.sh`), using
  `project,local`. If a later Claude Code version changes how setting sources or
  deny rules work, the owner re-runs the probes in this record.
