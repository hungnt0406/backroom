#!/usr/bin/env bash
# Checks the live Backroom install: every project in the registry, then the
# shared settings. Run by the owner, not by tests/run.sh.
# With --rerun, also runs install.sh again and checks that nothing changed.
set -uo pipefail
cd "$(dirname "$0")/.."
REPO=$(pwd)
REF="${BACKROOM_REF:-main}"
H="${HERMES_HOME:-$HOME/.hermes}"
# Same rule as install.sh: where the headless section lives.
OC="${OPENCODE_HOME:-$HOME/.config/opencode}"
if [ -n "${OPENCODE_INSTRUCTIONS:-}" ]; then INSTR=$OPENCODE_INSTRUCTIONS
elif grep -qs 'BACKROOM_HEADLESS_START' "$OC/instructions.md"; then INSTR="$OC/instructions.md"
else INSTR="$OC/AGENTS.md"
fi
fail=0
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }
check() { # check <description> <command...>
  local d=$1; shift
  if "$@" >/dev/null 2>&1; then ok "$d"; else bad "$d"; fi
}
same_as_ref() { # same_as_ref <repo path> <installed file>
  [ -f "$2" ] && [ "$(git -C "$REPO" show "$REF:$1")" = "$(cat "$2")" ]
}
cfg_is() { # cfg_is <profile> <key> <value>
  hermes -p "$1" config get "$2" 2>/dev/null | grep -qiw -- "$3"
}

REG="$H/backroom/projects"
# install.sh --global writes this: the plugin is in Claude Code for every repo, no project needed.
GLOBAL="$H/backroom/claude-global"
projects=$(grep -c . "$REG" 2>/dev/null)
[ -f "$GLOBAL" ] || check "a project is registered" test "${projects:-0}" -gt 0
# Model names are compared whole, literally and case-sensitively (cfg_is is a regex word match).
rev_matches() { # rev_matches <reviewer profile> <model>
  [ -n "$2" ] && [ "$(hermes -p "$1" config get model.default 2>/dev/null | tr -d '[:space:]')" = "$2" ]
}
envval() { grep "^$2=" "$1" 2>/dev/null | tail -n 1 | cut -d= -f2-; } # envval <file> <key>

# A project's target: one "<name> <target>" line in backroom/targets, none means hermes
# (the same rule as install.sh's tgt_get).
target_of() { local t; t=$(sed -n "s/^$1 //p" "$H/backroom/targets" 2>/dev/null | head -n 1); echo "${t:-hermes}"; }
has_hermes() { case "$1" in hermes|both) return 0 ;; esac; return 1; }
has_claude() { case "$1" in claude|both) return 0 ;; esac; return 1; }
hermes_projects=0
while read -r n _ <&3; do
  [ -n "$n" ] || continue
  if has_hermes "$(target_of "$n")"; then hermes_projects=$((hermes_projects + 1)); fi
done 3< <(cat "$REG" 2>/dev/null)

# One project's Hermes team. Its checks stay off the registry's stdin (the loop below reads fd 3).
hermes_project() { # hermes_project <name> <repo path>
  local n=$1 path=$2 pm dv rv env r p v dev rev run s
  pm="pm-$n"; dv="developer-$n"; rv="reviewer-$n"; env="$H/profiles/$pm/.env"
  for r in pm:$pm developer:$dv reviewer:$rv; do
    check "$n: ${r%%:*} SOUL.md matches $REF" same_as_ref "profiles/${r%%:*}/SOUL.md" "$H/profiles/${r#*:}/SOUL.md"
  done
  run="$H/profiles/$dv/bin/run-opencode.sh"
  check "$n: developer runner matches $REF" same_as_ref bin/run-opencode.sh "$run"
  check "$n: developer runner is executable" test -x "$run"
  check "$n: claude runner matches $REF" same_as_ref bin/run-claude.sh "$H/profiles/$dv/bin/run-claude.sh"

  check "$n: pm has a Telegram token" grep -q '^TELEGRAM_BOT_TOKEN=.' "$env"
  check "$n: pm is locked to one user" grep -qE '^TELEGRAM_ALLOWED_USERS=[0-9]+$' "$env"
  check "$n: pm knows the owner's chat id" grep -qE '^BACKROOM_OWNER_CHAT_ID=[0-9]+$' "$env"
  check "$n: pm knows its project" grep -Fxq "BACKROOM_PROJECT=$n" "$env"
  check "$n: pm uses the $n board" grep -Fxq "HERMES_KANBAN_BOARD=$n" "$env"
  check "$n: pm does not let everyone in" grep -Fxq 'TELEGRAM_ALLOW_ALL_USERS=false' "$env"
  check "$n: pm knows the repo" grep -Fxq -- "BACKROOM_REPO=$path" "$env"
  check "$n: pm knows where Backroom is" grep -Fxq -- "BACKROOM_HOME=$REPO" "$env"
  for p in $dv $rv; do
    if grep -q '^TELEGRAM_' "$H/profiles/$p/.env" 2>/dev/null; then
      bad "$n: $p has no Telegram settings"
    else
      ok "$n: $p has no Telegram settings"
    fi
  done

  check "$n: pm clarify timeout is 180" cfg_is "$pm" agent.clarify_timeout 180
  check "$n: pm auto-subscribe is off" cfg_is "$pm" kanban.auto_subscribe_on_create false
  for v in BACKROOM_PROJECT BACKROOM_REPO BACKROOM_HOME BACKROOM_OWNER_CHAT_ID BACKROOM_DEVELOPER_MODEL BACKROOM_REVIEWER_MODEL; do
    check "$n: pm shell is given $v" cfg_is "$pm" terminal.env_passthrough "$v"
  done
  for p in $pm $dv $rv; do
    check "$n: $p self-improvement is off" cfg_is "$p" auxiliary.background_review.enabled false
  done
  if hermes -p "$pm" config get gateway.standalone 2>/dev/null | grep -qiw true; then
    bad "$n: pm is served by the default gateway (gateway.standalone is true)"
  else
    ok "$n: pm is served by the default gateway"
  fi
  dev=$(envval "$env" BACKROOM_DEVELOPER_MODEL)
  rev=$(envval "$env" BACKROOM_REVIEWER_MODEL)
  check "$n: pm has the developer and reviewer models" test -n "$dev" -a -n "$rev"
  check "$n: reviewer model is the pm's reviewer model ($rev)" rev_matches "$rv" "$rev"
  case "$dev" in
    claude-code/*) check "$n: claude is installed" command -v "${CLAUDE_BIN:-claude}" ;;
    # No grep -q: it would end the listing early and pipefail would call that a failure.
    *) check "$n: opencode lists the developer model ($dev)" sh -c 'opencode models 2>/dev/null | grep -Fx -- "$1" >/dev/null' _ "$dev" ;;
  esac

  for s in brainstorming writing-plans; do
    check "$n: pm has the $s skill" test -f "$H/profiles/$pm/skills/$s/SKILL.md"
  done
  for r in pm developer reviewer; do
    check "$n: $r has the drawio skill from $REF" \
      same_as_ref profiles/shared/skills/creative/drawio/SKILL.md "$H/profiles/$r-$n/skills/creative/drawio/SKILL.md"
  done
  check "$n: $n board exists" sh -c 'hermes kanban boards list | grep -qE "^[^[:alnum:]]*$1([[:space:]]|\$)"' _ "$n"
  check "$n: dev branch exists" git -C "$path" show-ref --verify --quiet refs/heads/dev
  check "$n: checkout is on dev" test "$(git -C "$path" rev-parse --abbrev-ref HEAD 2>/dev/null)" = dev
}

# One project's Claude Code files. The files are shared; the dev branch is also
# checked here only when no Hermes part checks it.
claude_project() { # claude_project <name> <repo path> <target>
  local n=$1 path=$2
  check "$n: claude pm.md matches $REF" same_as_ref claude-plugin/pm.md "$H/backroom/claude/pm.md"
  check "$n: claude settings match $REF" same_as_ref claude/settings.json "$H/backroom/claude/settings.json"
  check "$n: backroom-claude matches $REF" same_as_ref bin/backroom-claude "$HOME/.local/bin/backroom-claude"
  if ! has_hermes "$3"; then check "$n: dev branch exists" git -C "$path" show-ref --verify --quiet refs/heads/dev; fi
  # Without a global install (install.sh's marker), the plugin is in the repo, enabled at local scope.
  [ -f "$GLOBAL" ] || check "$n: Claude Code plugin is installed (repo)" plugin_enabled "$path" local
}
# plugin_enabled <dir> <user|local>: `claude plugin list`, run in <dir>, has the plugin enabled at that scope.
# The id's block holds a Scope line and a Status line; a bare grep of the id would match another scope.
plugin_enabled() {
  (cd "$1" && "${CLAUDE_BIN:-claude}" plugin list 2>/dev/null) | awk -v s="$2" '
    /❯ /{id=$2; sc=""}
    /^[[:space:]]*Scope:/{sc=$2}
    /^[[:space:]]*Status:/{if (id == "backroom@backroom-local" && sc == s && $0 ~ /✔ enabled/) f=1}
    END{exit !f}'
}

# One team per registered project, for its target. fd 3 keeps the checks off the registry's stdin.
while read -r n path <&3; do
  [ -n "$n" ] || continue
  t=$(target_of "$n")
  if has_hermes "$t"; then hermes_project "$n" "$path"; fi
  if has_claude "$t"; then claude_project "$n" "$path" "$t"; fi
done 3< <(cat "$REG" 2>/dev/null)

# The global install: the shared Claude Code files and the plugin at user scope, run from the home folder.
if [ -f "$GLOBAL" ]; then
  check "global: claude pm.md matches $REF" same_as_ref claude-plugin/pm.md "$H/backroom/claude/pm.md"
  check "global: claude settings match $REF" same_as_ref claude/settings.json "$H/backroom/claude/settings.json"
  check "global: backroom-claude matches $REF" same_as_ref bin/backroom-claude "$HOME/.local/bin/backroom-claude"
  check "global: Claude Code plugin is installed (user)" plugin_enabled "$HOME" user
fi

# The Hermes and opencode checks apply only when some project has a Hermes part.
if [ "$hermes_projects" -gt 0 ]; then
# The dispatcher runs in the default profile's gateway and reads these there.
check "default auto-decompose is off" cfg_is default kanban.auto_decompose false
check "default runs $((2 * hermes_projects)) tasks at once" cfg_is default kanban.max_in_progress "$((2 * hermes_projects))"
check "default runs 1 task per profile" cfg_is default kanban.max_in_progress_per_profile 1
check "default failure limit is 2" cfg_is default kanban.failure_limit 2
check "headless exception is present once" test "$(grep -c BACKROOM_HEADLESS_START "$INSTR")" = 1
# Never in more than one of the two files opencode reads for it.
check "headless exception is in only one file" test "$(printf '%s\n' "$INSTR" "$OC/AGENTS.md" "$OC/instructions.md" | sort -u | while read -r f; do grep -qs BACKROOM_HEADLESS_START "$f" && echo "$f"; done | wc -l | tr -d ' ')" = 1
check "a superpowers plugin is loaded by opencode" sh -c '[ -e "$1/plugins/superpowers.js" ] || grep -qs "superpowers\.js" "$1/opencode.json"' _ "$OC"
check "opencode has the constraint-driven-development skill from $REF" \
  same_as_ref opencode/skills/constraint-driven-development/SKILL.md "$OC/skills/constraint-driven-development/SKILL.md"
check "opencode has the drawio skill from $REF" \
  same_as_ref profiles/shared/skills/creative/drawio/SKILL.md "$OC/skills/drawio/SKILL.md"
fi

if [ "${1:-}" = "--rerun" ]; then
  # install.sh with no flags updates every project and keeps each one's token.
  snapshot() {
    for f in "$INSTR" "$OC/AGENTS.md" "$OC/instructions.md" "$H/config.yaml" "$REG" "$H/backroom/targets" \
      "$H/backroom/claude"/{settings.json,pm.md,superpowers-dir,backroom-home} "$HOME/.local/bin/backroom-claude"; do
      [ -f "$f" ] && shasum "$f"
    done
    find "$H/backroom/claude/marketplace" -type f -exec shasum {} + 2>/dev/null | sort
    while read -r n _ <&3; do
      [ -n "$n" ] || continue
      for f in "$H/profiles/pm-$n"/{SOUL.md,.env,config.yaml} "$H/profiles/developer-$n"/{SOUL.md,.env,config.yaml} \
        "$H/profiles/reviewer-$n"/{SOUL.md,.env,config.yaml} "$H/profiles/developer-$n/bin/run-opencode.sh" \
        "$H/profiles/developer-$n/bin"/{run-claude.sh,claude-settings.json,claude-headless.md,superpowers-dir}; do
        [ -f "$f" ] && shasum "$f"
      done
      find "$H/profiles/developer-$n/claude-plugin" -type f -exec shasum {} + 2>/dev/null | sort
      find "$H/profiles/pm-$n/skills" "$H/profiles/developer-$n/skills" "$H/profiles/reviewer-$n/skills" \
        -type f -exec shasum {} + 2>/dev/null | sort
    done 3< <(cat "$REG" 2>/dev/null)
    find "$OC/skills" -type f -exec shasum {} + 2>/dev/null | sort
  }
  before=$(snapshot)
  bash install.sh >/dev/null 2>&1 || bad "second install.sh run exits 0"
  if [ "$before" = "$(snapshot)" ]; then
    ok "second install.sh run changes nothing"
  else
    bad "second install.sh run changes nothing"
  fi
fi

if [ "$fail" -eq 0 ]; then echo "INSTALL OK"; else echo "INSTALL BROKEN"; exit 1; fi
