#!/usr/bin/env bash
# Static checks: each required file exists and contains each required rule.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
has() { # has <file> <fixed string>
  if [ -f "$1" ] && grep -qF -- "$2" "$1"; then
    echo "ok   $1: $2"
  else
    echo "FAIL $1: missing '$2'"; fail=1
  fi
}
lacks() { # lacks <file> <fixed string>
  if [ -f "$1" ] && ! grep -qF -- "$2" "$1"; then
    echo "ok   $1: no '$2'"
  else
    echo "FAIL $1: still has '$2'"; fail=1
  fi
}

# Task 1
has .gitignore '.worktrees/'
has .gitignore '.credentials/'
has AGENTS.md 'bash tests/run.sh'
has AGENTS.md 'never commit to `main`'
has AGENTS.md 'never push'
has AGENTS.md 'Why this needs review'
has templates/spec-template.md 'NEEDS CLARIFICATION'
has templates/spec-template.md '**Given**'
has templates/spec-template.md 'Independent test'
has templates/spec-template.md 'Out of scope'

# Task 3
has opencode/headless-exception.md '<!-- BACKROOM_HEADLESS_START -->'
has opencode/headless-exception.md '<!-- BACKROOM_HEADLESS_END -->'
has opencode/headless-exception.md 'BACKROOM HEADLESS RUN'
has opencode/headless-exception.md 'Do not ask which models to use'
has opencode/headless-exception.md 'Do not brainstorm'
has opencode/headless-exception.md 'OUTCOME: DONE'
has opencode/headless-exception.md '`constraint-driven-development`'
has opencode/headless-exception.md 'Do not run that skill'"'"'s interview'
has opencode/headless-exception.md 'OUTCOME: DEVIATION <the failing check and why>'
has opencode/skills/constraint-driven-development/SKILL.md 'name: constraint-driven-development'
has opencode.json 'sudo *'
has opencode.json 'git push*'
has opencode.json '~/.ssh/*'
has opencode.json '~/.hermes/*'
if python3 -c 'import json,sys; json.load(open("opencode.json"))' 2>/dev/null; then
  echo "ok   opencode.json is valid JSON"
else
  echo "FAIL opencode.json is valid JSON"; fail=1
fi

# Task 4
has profiles/developer/SOUL.md 'bin/run-opencode.sh'
has profiles/developer/SOUL.md 'BACKROOM HEADLESS RUN'
has profiles/developer/SOUL.md 'developer_model:'
has profiles/developer/SOUL.md 'for example `feature/version-script`'
has profiles/developer/SOUL.md 'kanban_comment(body="base: <commit>")'
has profiles/developer/SOUL.md 'log <start>..HEAD --oneline'
lacks profiles/developer/SOUL.md 'log <base>..HEAD --oneline'
has profiles/developer/SOUL.md 'keep it as `<start>`'
has profiles/developer/SOUL.md 'background=true'
has profiles/developer/SOUL.md 'A previous attempt failed: '
has profiles/developer/SOUL.md 'backroom-prompt-<task id>.txt'
lacks profiles/developer/SOUL.md 'Give the command a timeout that long'
has profiles/developer/SOUL.md 'Never create a branch'
lacks profiles/developer/SOUL.md 'log dev..HEAD'
lacks profiles/developer/SOUL.md '-b <branch> dev'
has profiles/developer/SOUL.md 'deviation: '
has profiles/developer/SOUL.md 'failed twice: '
has profiles/developer/SOUL.md 'kanban_heartbeat'
has profiles/developer/SOUL.md 'You do not write code yourself'

# Task 5
has profiles/reviewer/SOUL.md 'sdlc-review'
has profiles/reviewer/SOUL.md 'git diff <base>..HEAD'
has profiles/reviewer/SOUL.md '## Final review'
has profiles/reviewer/SOUL.md 'git diff origin/dev...HEAD'
has profiles/reviewer/SOUL.md 'git -C "$HERMES_KANBAN_WORKSPACE" push -u origin <branch>'
has profiles/reviewer/SOUL.md 'gh pr create --base dev --head <branch>'
has profiles/reviewer/SOUL.md 'final review: '
has profiles/reviewer/SOUL.md '"pr_url"'
has profiles/reviewer/SOUL.md 'Never merge'
has profiles/reviewer/SOUL.md 'Never push `dev` or `main`'
lacks profiles/reviewer/SOUL.md 'merge --no-ff'
lacks profiles/reviewer/SOUL.md 'reset --hard'
lacks profiles/reviewer/SOUL.md 'Merged into dev'
has profiles/reviewer/SOUL.md 'introduced by this change'
has profiles/reviewer/SOUL.md 'shown it can happen'
has profiles/reviewer/SOUL.md 'A claim is not evidence'
has profiles/reviewer/SOUL.md 'rejected three times: '
has profiles/reviewer/SOUL.md 'deviation: '

# Task 6
has profiles/pm/SOUL.md '[SILENT]'
has profiles/pm/SOUL.md 'at most 10 questions'
has profiles/pm/SOUL.md 'templates/spec-template.md'
has profiles/pm/SOUL.md 'NEEDS CLARIFICATION'
has profiles/pm/SOUL.md '5 tasks or fewer'
has profiles/pm/SOUL.md '180'
has profiles/pm/SOUL.md '$BACKROOM_DEVELOPER_MODEL'
has profiles/pm/SOUL.md '$BACKROOM_REVIEWER_MODEL'
has INSTALL.md './install.sh'
has INSTALL.md 'hermes setup'
has INSTALL.md 'opencode auth login'
has INSTALL.md 'never type'
has INSTALL.md 'bash tests/check_install.sh'
has INSTALL.md 'one running gateway'
has AGENTS.md 'INSTALL.md'
has README.md 'INSTALL.md'
has docs/setup.md 'superpowers.pin'
has docs/setup.md 'BACKROOM_DEVELOPER_MODEL'
has profiles/pm/SOUL.md 'developer_model:'
has profiles/pm/SOUL.md '--delivery-mode wake'
has profiles/pm/SOUL.md 'deviation: '
has profiles/pm/SOUL.md 'Never ask for plan approval'
has profiles/pm/SOUL.md 'BACKROOM_REPO'
has profiles/pm/SOUL.md 'Do not unblock'
has profiles/pm/SOUL.md 'backroom-merge.lock'
has profiles/pm/SOUL.md 'kanban --board "$BACKROOM_PROJECT" create'
has profiles/pm/SOUL.md '--chat-id "$BACKROOM_OWNER_CHAT_ID"'
has profiles/pm/SOUL.md 'kanban --board "$BACKROOM_PROJECT" archive'
has profiles/pm/SOUL.md 'Started: '
has profiles/pm/SOUL.md 'only in a turn the board woke you for'
has profiles/pm/SOUL.md 'Never read or source your `.env`'
has profiles/pm/SOUL.md 'Go as proposed'
has profiles/pm/SOUL.md 'in one terminal command'
has profiles/pm/SOUL.md '## Promoting dev to main'
has profiles/pm/SOUL.md 'start_new_session=True'
has profiles/pm/SOUL.md 'sleep 60; hermes -p default gateway restart'
has profiles/pm/SOUL.md 'backroom-restart.log'
has profiles/pm/SOUL.md 'A turn the board woke you for is never approval'
has profiles/pm/SOUL.md 'One approval allows one promotion'
has profiles/pm/SOUL.md 'Never force push'
has profiles/developer/SOUL.md 'Never push'
has profiles/reviewer/SOUL.md 'Never touch `main`'
has profiles/pm/SOUL.md 'worktree add "$BACKROOM_REPO/.worktrees/feature/<slug>" -b feature/<slug> origin/dev'
has profiles/pm/SOUL.md '--branch feature/<slug>'
has profiles/pm/SOUL.md 'plan_task: final'
has profiles/pm/SOUL.md 'final review: '
has profiles/pm/SOUL.md 'gh pr create --base main --head dev'
has profiles/pm/SOUL.md 'gh pr view'
has profiles/pm/SOUL.md 'merge --ff-only origin/dev'
has profiles/pm/SOUL.md 'fetch origin main:main'
has profiles/pm/SOUL.md 'reply `merged`'
has profiles/pm/SOUL.md 'Never push.'
lacks profiles/pm/SOUL.md 'push origin'
lacks profiles/pm/SOUL.md 'fetch . dev:main'
lacks profiles/pm/SOUL.md 'task/<slug>'
lacks profiles/pm/SOUL.md 'Never commit to `main` and never push.'

# multi-project: pm
has profiles/pm/SOUL.md '`BACKROOM_PROJECT`'
has profiles/pm/SOUL.md '--board "$BACKROOM_PROJECT"'
has profiles/pm/SOUL.md '--assignee "developer-$BACKROOM_PROJECT"'
has profiles/pm/SOUL.md 'assignee `reviewer-<project>`'
has profiles/pm/SOUL.md 'hermes -p "reviewer-$BACKROOM_PROJECT" config set model.default'
has profiles/pm/SOUL.md '--notifier-profile "pm-$BACKROOM_PROJECT"'
has profiles/pm/SOUL.md '$BACKROOM_HOME/templates/spec-template.md'
has profiles/pm/SOUL.md 'project: <value of BACKROOM_PROJECT>'
has profiles/pm/SOUL.md 'eight lines'
has profiles/pm/SOUL.md 'no `AGENTS.md` with a test command'
has profiles/pm/SOUL.md 'Only when `BACKROOM_PROJECT` is `backroom`'
has profiles/pm/SOUL.md 'bash "$BACKROOM_HOME/install.sh"'
has profiles/pm/SOUL.md 'running on any board in'
lacks profiles/pm/SOUL.md '--board backroom'
lacks profiles/pm/SOUL.md '--assignee developer '
lacks profiles/pm/SOUL.md 'hermes -p reviewer config'
lacks profiles/pm/SOUL.md '--notifier-profile pm '
lacks profiles/pm/SOUL.md 'bash "$BACKROOM_REPO/install.sh"'

# multi-project: workers
has profiles/developer/SOUL.md 'project: <name>'
has profiles/developer/SOUL.md 'reviewer="reviewer-<project>"'
has profiles/developer/SOUL.md 'bash ~/.hermes/profiles/developer-<project>/bin/run-opencode.sh'
has profiles/developer/SOUL.md 'task body has no project: line'
lacks profiles/developer/SOUL.md 'reviewer="reviewer")'
lacks profiles/developer/SOUL.md '~/.hermes/profiles/developer/bin'
lacks profiles/developer/SOUL.md 'the Backroom board'
has profiles/reviewer/SOUL.md 'project: <name>'
has profiles/reviewer/SOUL.md 'developer-<project>'
has profiles/reviewer/SOUL.md 'task body has no project: line'
lacks profiles/reviewer/SOUL.md 'assignee developer '
lacks profiles/reviewer/SOUL.md 'the Backroom board'

# Task 7
has install.sh 'keep the bot token the pm already has'
has install.sh 'set TELEGRAM_OWNER_ID to it'
has install.sh 'BACKROOM_REF:-main'
has install.sh 'BACKROOM_HEADLESS_START'
has install.sh 'BACKROOM_OWNER_CHAT_ID'
has tests/check_install.sh 'BACKROOM_OWNER_CHAT_ID'
has install.sh 'terminal.env_passthrough'
has install.sh 'auxiliary.background_review.enabled false'
has install.sh 'BACKROOM_DEVELOPER_MODEL'
has install.sh 'hermes setup'
has superpowers.pin 'https://github.com/hungnt0406/superpowers'
has superpowers.pin '80bcfc94e2f8458340dcecd8998b25f236b8109f'
has tests/check_install.sh 'terminal.env_passthrough'
has tests/check_install.sh 'auxiliary.background_review.enabled'
if bash -n install.sh 2>/dev/null; then echo "ok   install.sh parses"; else echo "FAIL install.sh parses"; fail=1; fi
if bash -n tests/check_install.sh 2>/dev/null; then echo "ok   check_install.sh parses"; else echo "FAIL check_install.sh parses"; fail=1; fi
# Tracked and untracked files, but not ignored ones (.credentials/, .worktrees/).
if git grep -IqE --untracked '[0-9]{8,10}:[A-Za-z0-9_-]{35}'; then
  echo "FAIL a Telegram bot token is in the repo"; fail=1
else
  echo "ok   no Telegram bot token in the repo"
fi

# pm-promote
has AGENTS.md 'Running `install.sh` is the only time an agent writes under `~/.hermes`'
has docs/troubleshooting.md 'backroom-restart.log'
has docs/superpowers/need-review/2026-11-15-pm-may-push.md 'approved verbally, logged for re-review'
has docs/superpowers/need-review/2026-11-15-pm-may-push.md '**Alternatives — pros & cons**'


# feature-branch-flow
has AGENTS.md 'feature/<slug>'
has AGENTS.md 'Agents never push `dev` or `main` and never merge into them'
has AGENTS.md 'the reviewer pushes the feature branch and opens a pull request to `dev`'
lacks AGENTS.md 'The reviewer merges approved task branches into `dev`'
has README.md 'feature/<slug>'
lacks README.md 'pushes and reinstalls'
has docs/architecture.md 'feature/<slug>'
lacks docs/architecture.md 'task/<slug>'
has docs/usage.md 'reply `merged`'
lacks docs/usage.md 'push origin main dev'
has docs/setup.md 'gh auth status'
has docs/troubleshooting.md 'final review: '
has docs/superpowers/specs/2026-11-14-backroom-design.md '2026-11-16-feature-branch-flow-design.md'
has docs/superpowers/specs/2026-11-15-pm-promote-design.md '2026-11-16-feature-branch-flow-design.md'
has docs/superpowers/need-review/2026-11-16-feature-branches-and-prs.md 'approved verbally, logged for re-review'
has docs/superpowers/need-review/2026-11-16-feature-branches-and-prs.md '**Alternatives — pros & cons**'
has CHANGELOG.md 'feature/<slug>'

# profile-skills: the vendored draw.io skill
dw=profiles/shared/skills/creative/drawio
has "$dw/SKILL.md" 'name: drawio'
for r in xml-essentials xml-reference mermaid-reference; do
  has "$dw/SKILL.md" "references/$r.md"
done
has "$dw/references/xml-essentials.md" 'XML rules'
has "$dw/references/xml-reference.md" 'mxCell'
has "$dw/references/mermaid-reference.md" 'ermaid'
has "$dw/scripts/mermaid-to-drawio.js" 'require'
has "$dw/scripts/find-shapes.js" 'node find-shapes.js'
has "$dw/LICENSE" 'Apache License'
has "$dw/SOURCE" 'https://github.com/jgraph/drawio-mcp'
has "$dw/SOURCE" 'a7d1ead5397200659239269a6fe9ae431cbfe27d'
if grep -rqF 'raw.githubusercontent.com/jgraph/drawio-mcp' "$dw"; then
  echo "FAIL $dw: still downloads from jgraph/drawio-mcp"; fail=1
else
  echo "ok   $dw: no download from jgraph/drawio-mcp"
fi

# profile-skills: diagrams in specs
has templates/spec-template.md '## Architecture'
has templates/spec-template.md 'No change to the architecture.'
has templates/spec-template.md '-architecture.drawio.svg'
has templates/spec-template.md '-sequence-<flow>.drawio.svg'
has templates/spec-template.md 'templates/diagrams/sequence.drawio'
has templates/spec-template.md 'drawio -x -f svg -e -b 10'
has profiles/pm/SOUL.md 'drawio skill'
has profiles/pm/SOUL.md 'docs/superpowers/specs/images/'
has profiles/pm/SOUL.md 'templates/diagrams/sequence.drawio'
has templates/spec-template.md '-concept.drawio.svg'
has templates/spec-template.md 'three or more parts talk'
lacks templates/spec-template.md 'a mobile or desktop app'
for f in templates/spec-template.md profiles/pm/SOUL.md claude-plugin/pm.md claude-plugin/skills/backroom-kit-design/SKILL.md; do
  has "$f" 'spec-diagrams'
  lacks "$f" 'greyscale'
done
sd=profiles/shared/skills/creative/spec-diagrams
has "$sd/SKILL.md" 'name: spec-diagrams'
has "$sd/SKILL.md" '| Three or more parts talk to each other | `-sequence-<flow>` |'
has "$sd/SKILL.md" 'on without the concept picture.'
for t in Concept 'User flow' Architecture State 'Screen sketch' 'Data model' '#dbeafe' 'concept-example.drawio' \
  'One question per diagram' 'nine boxes' 'Plain words' 'look at it' 'drawio -x -f svg -e -b 10' 'what to notice'; do has "$sd/SKILL.md" "$t"; done
has "$sd/concept-example.drawio" '<mxfile'
has templates/diagrams/sequence.drawio '<mxfile'
has templates/diagrams/sequence.drawio 'umlLifeline'

# claude-code-support: Claude Code denies everything opencode denies
has claude/settings.json '"deny"'
if python3 - <<'PYEOF'
import json, sys
oc = json.load(open("opencode.json"))["permission"]
cc = json.load(open("claude/settings.json"))["permissions"]["deny"]
need = []
for pat, v in oc["bash"].items():
    if v == "deny":
        need.append("Bash(%s)" % pat)
for pat, v in oc["external_directory"].items():
    if v == "deny":
        base = pat[:-2] if pat.endswith("/*") else pat
        need += ["Read(%s/**)" % base, "Edit(%s/**)" % base]
missing = [n for n in need if n not in cc]
if missing:
    print("missing: " + ", ".join(missing)); sys.exit(1)
PYEOF
then echo "ok   claude/settings.json denies all opencode.json denies"
else echo "FAIL claude/settings.json denies all opencode.json denies"; fail=1
fi
has docs/superpowers/decisions/2026-11-29-claude-code-flags.md '**Decision**'

# backroom-claude-auto-repo: session settings are the deny list minus git push
if python3 - <<'EOF' 2>/dev/null
import json
a = json.load(open("claude/settings.json"))["permissions"]["deny"]
b = json.load(open("claude/session-settings.json"))["permissions"]["deny"]
assert "Bash(git push*)" not in b and sorted(b) == sorted(x for x in a if x != "Bash(git push*)")
EOF
then echo "ok   claude/session-settings.json is the deny list without git push"
else echo "FAIL claude/session-settings.json is the deny list without git push"; fail=1; fi

# backroom-claude-auto-repo: the /backroom:pm header
h=claude-plugin/commands-header.md
has $h 'backroom-project'
has $h '$ARGUMENTS'
has $h 'allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/bin/backroom-project:*)'
# The one command allowed without a prompt (owner decision): no other allowed-tools entry.
if [ -f $h ] && [ "$(grep -c 'allowed-tools' $h)" = 1 ] && [ "$(grep -c 'Bash(' $h)" = 1 ]; then
  echo "ok   $h: no other allowed-tools entry"
else
  echo "FAIL $h: another allowed-tools entry"; fail=1
fi
# Every skill the PM or a subagent names as "`<name>` skill" is one the plugin carries:
# a Backroom skill, a kit skill in claude-plugin/skills, or one of the superpowers skills install.sh bundles.
for f in claude-plugin/pm.md claude-plugin/agents/*.md; do
  for s in $(grep -o '`[a-z][a-z-]*` skill' "$f" | sed 's/^`\(.*\)` skill$/\1/'); do
    case "$s" in
      brainstorming|writing-plans) found=1 ;;
       *) found=; [ -d "opencode/skills/$s" ] && found=1
          [ -d "claude-plugin/skills/$s" ] && found=1
         [ -n "$(find profiles/*/skills -type d -name "$s" 2>/dev/null)" ] && found=1 ;;
    esac
    if [ -n "$found" ]; then echo "ok   $f: skill $s is bundled"; else echo "FAIL $f: skill $s is not bundled"; fail=1; fi
  done
done

# claude-code-support: the developer picks its runner by the model prefix
has profiles/developer/SOUL.md 'claude-code/'
has profiles/developer/SOUL.md 'bash ~/.hermes/profiles/developer-<project>/bin/run-claude.sh'
has profiles/developer/SOUL.md 'Never start `claude` yourself'

# claude-code-support: session subagents
a=claude-plugin/agents
has $a/backroom-developer.md 'name: backroom-developer'
has $a/backroom-developer.md 'BACKROOM SESSION TASK'
has $a/backroom-developer.md 'constraint-driven-development'
has $a/backroom-developer.md 'test-driven development'
has $a/backroom-developer.md 'docs/superpowers/decisions/'
has $a/backroom-developer.md 'docs/superpowers/need-review/'
has $a/backroom-developer.md 'Never push'
has $a/backroom-developer.md 'OUTCOME: DONE'
has $a/backroom-developer.md 'OUTCOME: DEVIATION'
has $a/backroom-developer.md 'OUTCOME: FAILED'
has $a/backroom-reviewer.md 'name: backroom-reviewer'
has $a/backroom-reviewer.md 'BACKROOM SESSION TASK'
has $a/backroom-reviewer.md 'Round 1: read the diff before'
has $a/backroom-reviewer.md 'Round 2: run the work'
has $a/backroom-reviewer.md 'Round 3: audit strictly against the spec'
has $a/backroom-reviewer.md 'It was introduced by this change'
has $a/backroom-reviewer.md 'merge-tree --write-tree'
has $a/backroom-reviewer.md 'OUTCOME: APPROVED'
has $a/backroom-reviewer.md 'OUTCOME: CHANGES'
has $a/backroom-reviewer.md 'OUTCOME: DEVIATION'
has $a/backroom-reviewer.md 'Never edit the work under review'
has $a/backroom-reviewer.md 'You change no remote.'
lacks $a/backroom-reviewer.md 'git push'
lacks $a/backroom-reviewer.md 'gh pr create'
lacks $a/backroom-developer.md 'kanban_'
lacks $a/backroom-reviewer.md 'kanban_'

# claude-code-support: the session PM
p=claude-plugin/pm.md
has $p '# Backroom PM (Claude Code session)'
has $p 'You never write code'
has $p 'at most 10 questions per feature'
has $p 'git -C "$repo" worktree add "$repo/.worktrees/feature/<slug>" -b feature/<slug> origin/dev'
has $p 'templates/spec-template.md'
has $p 'writing-plans'
has $p 'Mode:'
has $p 'Developer model:'
has $p 'Reviewer model:'
has $p 'backroom-developer'
has $p 'backroom-reviewer'
has $p 'BACKROOM SESSION TASK'
has $p 'base: '
has $p '`start: ` followed by'
has $p 'Before every developer run, including a retry after FAILED or CHANGES'
has $p 'log <start>..HEAD'
lacks $p 'log <base>..HEAD'
has $p 'A reviewer rejected the previous attempt'
has $p 'A previous attempt failed'
has $p 'docs/superpowers/need-review/'
has $p 'backroom-pr-<slug>.md'
has $p 'backroom-claude --open-pr <slug>'
has $p 'runs `backroom-claude --open-pr <slug>` itself'
lacks $p 'asks the owner to approve the push'
lacks $p 'when the owner says yes'
has $p 'as one plain command, by itself'
lacks $p 'You do not push and you do'
has $p 'Never push, except `backroom-claude --open-pr <slug>` after the final review approves.'
has $p 'gh pr create --base main --head dev'
has $p 'merge --ff-only origin/dev'
has $p 'backroom-merge.lock'
has $p 'Never push'
lacks $p 'kanban'
lacks $p 'Telegram'
lacks $p '[SILENT]'
lacks $p 'install.sh'
lacks $p 'gateway'

exit "$fail"
