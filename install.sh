#!/usr/bin/env bash
# Installs or updates the three Backroom profiles in Hermes. Safe to run again.
# Reads repo files from the `main` branch (override with BACKROOM_REF), so a
# change the agents make on `dev` goes live only after the owner promotes it.
set -euo pipefail

HOME_REPO="$(cd "$(dirname "$0")" && pwd)"
REF="${BACKROOM_REF:-main}"
H="${HERMES_HOME:-$HOME/.hermes}"
SUPERPOWERS="${SUPERPOWERS_DIR:-$HOME/superpowers-fork}"
# The headless section goes in one file: OPENCODE_INSTRUCTIONS, else the
# instructions.md that already has it, else opencode's global AGENTS.md.
OC="${OPENCODE_HOME:-$HOME/.config/opencode}"
if [ -n "${OPENCODE_INSTRUCTIONS:-}" ]; then INSTR=$OPENCODE_INSTRUCTIONS
elif grep -qs 'BACKROOM_HEADLESS_START' "$OC/instructions.md"; then INSTR="$OC/instructions.md"
else INSTR="$OC/AGENTS.md"
fi
# Output. Colour only on a terminal, and never when NO_COLOR is set.
if [ -t 1 ] && [ -z "${NO_COLOR+x}" ]; then
  bold=$(printf '\033[1m'); dim=$(printf '\033[2m'); green=$(printf '\033[32m')
  red=$(printf '\033[31m'); cyan=$(printf '\033[36m'); off=$(printf '\033[0m')
else
  bold=''; dim=''; green=''; red=''; cyan=''; off=''
fi
current=''
finished=0
step() { current="$1"; printf '\n%s%s%s\n' "$bold$cyan" "$1" "$off"; } # step "<n>/9 <title>"
did() { printf '  %s✓%s %s\n' "$green" "$off" "$1"; }
quiet() { # quiet <command...>: show the command's output only if it fails
  local out rc
  out=$("$@" 2>&1) || { rc=$?; printf '%s\n' "$out" >&2; return "$rc"; }
}
on_exit() {
  [ "$finished" -eq 1 ] && return
  if [ -z "$current" ]; then
    printf '\n%s✗ Not installed.%s Nothing was changed.\n' "$red$bold" "$off" >&2
  else
    printf '\n%s✗ Stopped at: %s%s\n' "$red$bold" "$current" "$off" >&2
    echo "  Earlier steps are done. Fix the error above and run install.sh again." >&2
  fi
}
trap on_exit EXIT

printf '%sBackroom installer%s\n' "$bold" "$off"
printf '  %srepo%s    %s (%s)\n' "$dim" "$off" "$HOME_REPO" "$REF"
printf '  %shermes%s  %s\n' "$dim" "$off" "$H"

# Every stop ends with this one line, so a person or an agent reads one cause
# and one action. Phases 1 and 2 stop before any Backroom setting changes.
stop() { on_exit; finished=1; printf 'install.sh: %s. %s.\n' "$1" "$2" >&2; exit 1; }

# Which projects to work on. --project and --name go together; neither updates
# every registered project; --migrate is the one-time move from the old install.
MODE=''; P_NAME=''; P_PATH=''; TARGET=''; CSCOPE=''; migrate=0; global=0
while [ $# -gt 0 ]; do
  case "$1" in
    --global) global=1; shift ;;
    --claude-scope)
      [ $# -ge 2 ] || stop "--claude-scope needs a value" "Run install.sh --project <path> --name <name> --target claude --claude-scope none|user|repo"
      CSCOPE=$2; shift 2 ;;
    --project|--name)
      [ $# -ge 2 ] || stop "$1 needs a value" "Run install.sh --project <path> --name <name> [--target hermes|claude|both]"
      if [ "$1" = --project ]; then P_PATH=$2; else P_NAME=$2; fi
      shift 2 ;;
    --target)
      [ $# -ge 2 ] || stop "--target needs a value" "Run install.sh --project <path> --name <name> --target hermes|claude|both"
      TARGET=$2; shift 2 ;;
    --migrate) migrate=1; shift ;;
    *) stop "unknown option $1" "Run install.sh --project <path> --name <name> [--target hermes|claude|both]" ;;
  esac
done
if [ "$global" -eq 1 ]; then
  [ -z "$P_PATH$P_NAME$TARGET$CSCOPE" ] && [ "$migrate" -eq 0 ] || stop "--global takes no other option" "Run install.sh --global alone"
  MODE=global
elif [ "$migrate" -eq 1 ]; then
  [ -z "$P_PATH$P_NAME$TARGET$CSCOPE" ] || stop "--migrate takes no other option" "Run install.sh --migrate alone"
  MODE=migrate
elif [ -n "$P_PATH" ] && [ -n "$P_NAME" ]; then MODE=one
elif [ -z "$P_PATH$P_NAME" ]; then MODE=all
else stop "--project and --name go together" "Give both, or neither to update every project"
fi
[ -z "$TARGET" ] || [ "$MODE" = one ] || stop "--target goes with --project and --name" "Run install.sh --project <path> --name <name> --target hermes|claude|both"
case "$TARGET" in ''|hermes|claude|both) ;; *) stop "invalid target $TARGET" "Use --target hermes, claude or both" ;; esac
[ -z "$CSCOPE" ] || [ "$MODE" = one ] || stop "--claude-scope goes with --project and --name" "Run install.sh --project <path> --name <name> --target claude --claude-scope none|user|repo"
case "$CSCOPE" in ''|none|user|repo) ;; *) stop "invalid claude scope $CSCOPE" "Use --claude-scope none, user or repo" ;; esac

# The registry: one line per project, "<name> <absolute repo path>". No secrets,
# and never inside a repo.
REGISTRY="$H/backroom/projects"
reg_names() { cut -d' ' -f1 "$REGISTRY" 2>/dev/null || true; }
reg_path() { sed -n "/^$1 /{s/^$1 //;p;q;}" "$REGISTRY" 2>/dev/null || true; }
reg_add() { # reg_add <name> <abs path>: add the project, or replace its line
  local tmp
  mkdir -p "$(dirname "$REGISTRY")"; touch "$REGISTRY"
  tmp=$(mktemp)
  grep -v "^$1 " "$REGISTRY" > "$tmp" || true
  printf '%s %s\n' "$1" "$2" >> "$tmp"
  cat "$tmp" > "$REGISTRY"
  rm -f "$tmp"
}

# The targets: one line per project, "<name> <hermes|claude|both>". No line means hermes.
TARGETS="$H/backroom/targets"
tgt_get() { local t; t=$(sed -n "s/^$1 //p" "$TARGETS" 2>/dev/null | head -n 1); echo "${t:-hermes}"; }
tgt_set() { # tgt_set <name> <target>
  local tmp
  mkdir -p "$(dirname "$TARGETS")"; touch "$TARGETS"
  tmp=$(mktemp)
  grep -v "^$1 " "$TARGETS" > "$tmp" || true
  printf '%s %s\n' "$1" "$2" >> "$tmp"
  cat "$tmp" > "$TARGETS"; rm -f "$tmp"
}
# The Claude Code plugin scope: one line per project, "<name> <none|user|repo>". No line means none.
CSCOPES="$H/backroom/claude-scopes"
cs_get() { local s; s=$(sed -n "s/^$1 //p" "$CSCOPES" 2>/dev/null | head -n 1); echo "${s:-none}"; }
cs_set() { # cs_set <name> <scope>
  local tmp
  mkdir -p "$(dirname "$CSCOPES")"; touch "$CSCOPES"
  tmp=$(mktemp)
  grep -v "^$1 " "$CSCOPES" > "$tmp" || true
  printf '%s %s\n' "$1" "$2" >> "$tmp"
  cat "$tmp" > "$CSCOPES"; rm -f "$tmp"
}
# The global install: this file (content "user") means the plugin is in Claude Code for every repo.
GLOBAL="$H/backroom/claude-global"
has_hermes() { case "$1" in hermes|both) return 0 ;; esac; return 1; }
has_claude() { case "$1" in claude|both) return 0 ;; esac; return 1; }

# Every check on a project, before anything changes. Sets P_PATH to the absolute
# path. It sets rather than prints because stop must run in this shell: in a
# subshell the failure would be reported twice.
check_project() { # check_project <name> <path>
  local name=$1 p=$2 n t other
  [ -d "$p" ] && git -C "$p" rev-parse --git-dir >/dev/null 2>&1 \
    || stop "$p is not a git repo" "Give --project the path of a git repo, then run install.sh again"
  p=$(cd "$p" && pwd)
  git -C "$p" remote get-url origin 2>/dev/null | grep -Eq '(^git@github\.com:|^https://github\.com/|^ssh://git@github\.com/)' \
    || stop "$p has no github.com origin" "Add one with git remote add origin <github url>, then run install.sh again"
  git -C "$p" show-ref --verify --quiet refs/heads/main || git -C "$p" show-ref --verify --quiet refs/remotes/origin/main \
    || stop "$p has no main branch" "Create or fetch main in that repo, then run install.sh again"
  other=$(reg_path "$name")
  if [ -n "$other" ] && [ "$other" != "$p" ]; then
    stop "project name $name is already used by $other" "Choose another --name, then run install.sh again"
  fi
  # Compare tokens without printing them.
  for n in $(reg_names); do
    [ "$n" = "$name" ] && continue
    t=$(grep '^TELEGRAM_BOT_TOKEN=' "$H/profiles/pm-$n/.env" 2>/dev/null | tail -n 1 | cut -d= -f2-) || true
    if [ -n "$t" ] && [ "$t" = "${TELEGRAM_BOT_TOKEN:-}" ]; then
      stop "this bot token is already used by project $n" "Create another bot with @BotFather, set TELEGRAM_BOT_TOKEN to its token, then run install.sh again"
    fi
  done
  P_PATH=$p
}

check_dev_ready() { # check_dev_ready <repo>: the install puts the repo on dev; refuse before any change if it cannot
  if [ "$(git -C "$1" rev-parse --abbrev-ref HEAD)" != dev ] && [ -n "$(git -C "$1" status --porcelain)" ]; then
    stop "$1 has uncommitted changes and is not on dev" "Commit or stash them, then run install.sh again"
  fi
}

# Phase 1: programs. The official installers put their commands here.
PATH="$PATH:$HOME/.local/bin:$HOME/.opencode/bin:$HOME/.hermes/bin"; export PATH
for c in git curl; do
  command -v "$c" >/dev/null 2>&1 || stop "$c is not installed" "Install $c with your system's package manager, then run install.sh again"
done

# Check the request before anything is installed or changed.
# A bot token and owner id are needed for a new project. For an installed one,
# keep the bot token the pm already has, so the PM can reinstall after a
# promotion without reading its .env. Never printed.
kept() { # kept <name> <KEY>: the value in that project's pm .env
  local f="$H/profiles/pm-$1/.env"
  [ -f "$f" ] && grep "^$2=" "$f" | tail -n 1 | cut -d= -f2- || true
}
creds() { # creds <name>: the bot token and owner id given now, else the project's own
  TELEGRAM_BOT_TOKEN=${TELEGRAM_BOT_TOKEN:-$(kept "$1" TELEGRAM_BOT_TOKEN)}
  TELEGRAM_OWNER_ID=${TELEGRAM_OWNER_ID:-$(kept "$1" BACKROOM_OWNER_CHAT_ID)}
  [ -n "$TELEGRAM_BOT_TOKEN" ] || stop "no bot token" "Create a bot with @BotFather, set TELEGRAM_BOT_TOKEN to its token, then run install.sh again"
  [ -n "$TELEGRAM_OWNER_ID" ] || stop "no owner id" "Find your numeric Telegram user ID, set TELEGRAM_OWNER_ID to it, then run install.sh again"
}
# Which parts this run sets up: Hermes (profiles, board, opencode, gateway) and
# Claude Code (the session launcher). Each is 1 if any project being worked on has it.
NEED_HERMES=0; NEED_CLAUDE=0
need() { # need <target>
  if has_hermes "$1"; then NEED_HERMES=1; fi
  if has_claude "$1"; then NEED_CLAUDE=1; fi
}
case "$MODE" in
  # bin/migrate.sh only defines functions. Its first check needs no Hermes command, so a
  # migrated install answers at once.
  migrate) . "$HOME_REPO/bin/migrate.sh"; migrate_check; NEED_HERMES=1 ;;
  global) NEED_CLAUDE=1 ;;
  all)
    [ -n "$(reg_names)" ] || [ -f "$GLOBAL" ] \
      || stop "no projects installed" "Install one with install.sh --project <path> --name <name>, or the Claude Code plugin for every repo with install.sh --global"
    if [ -f "$GLOBAL" ]; then NEED_CLAUDE=1; fi
    for n in $(reg_names); do need "$(tgt_get "$n")"; done ;;
  one)
    [[ "$P_NAME" =~ ^[a-z][a-z0-9-]{0,19}$ ]] \
      || stop "invalid project name $P_NAME" "Use 1 to 20 lowercase letters, digits and -, starting with a letter"
    case "$P_NAME" in
      pm|developer|reviewer|default) stop "project name $P_NAME is reserved" "Choose another --name" ;;
    esac
    P_TARGET=${TARGET:-$(tgt_get "$P_NAME")}
    [ -z "$CSCOPE" ] || has_claude "$P_TARGET" || stop "--claude-scope needs --target claude or both" "Add --target claude or --target both, then run install.sh again"
    ! has_hermes "$P_TARGET" || creds "$P_NAME"
    check_project "$P_NAME" "$P_PATH"
    # A hermes part checks this in install_project.
    ! has_claude "$P_TARGET" || has_hermes "$P_TARGET" || check_dev_ready "$P_PATH"
    need "$P_TARGET" ;;
esac
if [ "$NEED_CLAUDE" -eq 1 ]; then
  command -v "${CLAUDE_BIN:-claude}" >/dev/null 2>&1 \
    || stop "claude is not installed" "Install Claude Code (npm install -g @anthropic-ai/claude-code), then run install.sh again"
  # No grep -q here either: see the opencode models check below.
  "${CLAUDE_BIN:-claude}" auth status 2>/dev/null | grep -E '"loggedIn":[[:space:]]*true' >/dev/null \
    || stop "claude is not logged in" "Run claude auth login, then run install.sh again"
fi
get_program() { # get_program <name> <url> [installer args...]: install <name> if missing
  local name=$1 url=$2 script rc=0; shift 2
  command -v "$name" >/dev/null 2>&1 && return 0
  echo "  installing $name"
  script=$(mktemp)
  curl -fsSL "$url" -o "$script" || { rm -f "$script"; stop "could not download the $name installer from $url" "Check the network, then run install.sh again"; }
  bash "$script" "$@" </dev/null || rc=$?
  rm -f "$script"
  [ "$rc" -eq 0 ] || stop "the $name installer failed with status $rc" "Fix the error above, then run install.sh again"
  hash -r
  command -v "$name" >/dev/null 2>&1 || stop "$name was installed but is not on the PATH" "Open a new shell, then run install.sh again"
}
if [ "$NEED_HERMES" -eq 1 ]; then
  get_program hermes https://hermes-agent.nousresearch.com/install.sh --skip-setup
  get_program opencode https://opencode.ai/install
fi

from_ref() { git -C "$HOME_REPO" show "$REF:$1"; }

has_skill() { git -C "$HOME_REPO" cat-file -e "$REF:$1/SKILL.md" 2>/dev/null; } # has_skill <tree path>
# skill_dirs <tree path>: each skill folder under it on $REF, as <name> or
# <category>/<name>, one per line. A folder with a SKILL.md is a skill; its
# subfolders are not searched. A missing tree prints nothing and succeeds
# (set -e and pipefail are on).
skill_dirs() {
  local base=$1 d
  git -C "$HOME_REPO" ls-tree -r --name-only "$REF" -- "$base" 2>/dev/null \
    | sed -n "s|^$base/||p" | { grep -E '^[^/]+(/[^/]+)?/SKILL\.md$' || true; } | sed 's|/SKILL\.md$||' \
    | while read -r d; do
        case "$d" in */*) ! has_skill "$base/${d%%/*}" || continue ;; esac
        echo "$d"
      done
}
# put_skill <tree path> <target dir>: copy one skill folder from $REF. A target
# without the mark is someone else's and is left alone. The copy and its mark
# are made in a staging folder next to the target and only then swapped in, so
# a failed copy never leaves an unmarked folder that the next run would take
# for the owner's. A staging folder left by a killed run is cleared first.
put_skill() {
  local src=$1 dst=$2 stage
  stage=$(dirname "$dst")/.${dst##*/}.backroom-new
  if [ -e "$dst" ] && [ ! -f "$dst/.installed-by-backroom" ]; then
    did "skill ${src#profiles/}: left alone, $dst is not Backroom's"; return 0
  fi
  rm -rf "$stage"; mkdir -p "$stage"
  { git -C "$HOME_REPO" archive "$REF:$src" | tar -x -C "$stage" && : > "$stage/.installed-by-backroom"; } \
    || { rm -rf "$stage"; return 1; }
  rm -rf "$dst"; mv "$stage" "$dst"
  did "skill ${src#profiles/}"
}
# assemble_plugin <dest>: Backroom's Claude Code plugin, the manifest and agents
# from $REF and every skill opencode gets, each marked as Backroom's.
assemble_plugin() {
  local dest=$1 n src
  mkdir -p "$dest/skills"
  rm -rf "$dest/.claude-plugin" "$dest/agents"
  git -C "$HOME_REPO" archive "$REF" claude-plugin/.claude-plugin | tar -x -C "$dest" --strip-components 1
  if git -C "$HOME_REPO" cat-file -e "$REF:claude-plugin/agents" 2>/dev/null; then
    git -C "$HOME_REPO" archive "$REF" claude-plugin/agents | tar -x -C "$dest" --strip-components 1
  fi
  oc_skills | while read -r n src; do put_skill "$src" "$dest/skills/$n"; done
}
# assemble_marketplace <dir>: the session plugin as a local marketplace,
# <dir>/backroom. It is assemble_plugin plus the /backroom:pm command, the push
# guard, backroom-project and two superpowers skills. The developer's headless
# plugin stays the smaller assemble_plugin: no command, no hook.
assemble_marketplace() {
  local m=$1 pl=$1/backroom d s v
  rm -rf "$m"; mkdir -p "$m/.claude-plugin"
  assemble_plugin "$pl"
  for d in hooks bin; do
    git -C "$HOME_REPO" archive "$REF" "claude-plugin/$d" | tar -x -C "$pl" --strip-components 1
  done
  chmod +x "$pl/hooks/push-guard" "$pl/bin/backroom-project"
  # The version changes with each install ref, so `claude plugin update` sees it.
  v=$(sed -n 's/.*"version": *"\([^"]*\)".*/\1/p' "$pl/.claude-plugin/plugin.json")+$(git -C "$HOME_REPO" rev-parse --short "$REF")
  sed "s/\(\"version\": *\"\)[^\"]*\"/\1$v\"/" "$pl/.claude-plugin/plugin.json" > "$pl/.claude-plugin/plugin.json.new"
  mv "$pl/.claude-plugin/plugin.json.new" "$pl/.claude-plugin/plugin.json"
  mkdir -p "$pl/commands"
  { from_ref claude-plugin/commands-header.md; from_ref claude-plugin/pm.md; } > "$pl/commands/pm.md"
  for s in brainstorming writing-plans; do
    cp -R "$SUPERPOWERS/skills/$s" "$pl/skills/$s"; : > "$pl/skills/$s/.installed-by-backroom"
  done
  # The /backroom kit: its commands beside pm.md, its skills beside the rest.
  # Name clashes were refused before any change; the check here is a backstop.
  if git -C "$HOME_REPO" cat-file -e "$REF:claude-plugin/commands" 2>/dev/null; then
    git -C "$HOME_REPO" archive "$REF" claude-plugin/commands | tar -x -C "$pl" --strip-components 1
  fi
  for s in $(skill_dirs claude-plugin/skills); do
    [ ! -e "$pl/skills/${s##*/}" ] || stop "two skills would get the same plugin name, ${s##*/}" "Rename one of them, then run install.sh again"
    put_skill "claude-plugin/skills/$s" "$pl/skills/${s##*/}"
  done
  chmod +x "$pl"/bin/backroom-kit-*
  printf 'registry=%s\ntargets=%s\nbackroom_home=%s\n' "$REGISTRY" "$TARGETS" "$HOME_REPO" > "$pl/backroom.conf"
  printf '%s\n' '{"name":"backroom-local","owner":{"name":"Backroom"},"plugins":[{"name":"backroom","source":"./backroom","description":"Backroom PM, developer and reviewer"}]}' \
    > "$m/.claude-plugin/marketplace.json"
}

# Check every source before changing anything, so that a wrong ref or a
# missing skills folder cannot leave a half-written install.
for f in profiles/pm/SOUL.md profiles/developer/SOUL.md profiles/reviewer/SOUL.md \
  bin/run-opencode.sh opencode/headless-exception.md superpowers.pin \
  bin/run-claude.sh claude/settings.json claude/session-settings.json claude-plugin/.claude-plugin/plugin.json \
  bin/backroom-claude claude-plugin/pm.md claude-plugin/agents/backroom-developer.md claude-plugin/agents/backroom-reviewer.md \
  claude-plugin/commands-header.md claude-plugin/hooks/hooks.json claude-plugin/hooks/push-guard claude-plugin/bin/backroom-project \
  claude-plugin/bin/backroom-kit-models claude-plugin/bin/backroom-kit-review \
  opencode/skills/constraint-driven-development/SKILL.md \
  profiles/shared/skills/creative/drawio/SKILL.md; do
  git -C "$HOME_REPO" cat-file -e "$REF:$f" || { echo "install.sh: $REF has no $f" >&2; exit 1; }
done
# oc_skills: each skill that goes into opencode's skills folder, as
# "<name> <source path>", one per line.
oc_skills() {
  local s
  for s in $(git -C "$HOME_REPO" ls-tree --name-only "$REF:opencode/skills" 2>/dev/null); do echo "$s opencode/skills/$s"; done
  for s in $(skill_dirs profiles/shared/skills); do
    has_skill "profiles/developer/skills/$s" && continue
    echo "${s##*/} profiles/shared/skills/$s"
  done
  for s in $(skill_dirs profiles/developer/skills); do echo "${s##*/} profiles/developer/skills/$s"; done
}
clash=$(oc_skills | sort | awk '$1 == prev { print $1 ": " prevsrc " and " $2; exit } { prev = $1; prevsrc = $2 }')
[ -z "$clash" ] || stop "two skills would get the same opencode name, $clash" "Rename one of them, then run install.sh again"
# The kit's skills share the session plugin with those skills and the two
# bundled superpowers ones; its commands share it with the generated pm.md.
clash=$( { oc_skills | awk '{ print $1 }'; echo brainstorming; echo writing-plans
  for s in $(skill_dirs claude-plugin/skills); do echo "${s##*/}"; done; } | sort | uniq -d | head -n 1)
[ -z "$clash" ] || stop "two skills would get the same plugin name, $clash" "Rename one of them, then run install.sh again"
! git -C "$HOME_REPO" cat-file -e "$REF:claude-plugin/commands/pm.md" 2>/dev/null \
  || stop "a kit command would replace /backroom:pm, claude-plugin/commands/pm.md" "Rename it, then run install.sh again"
# A fork folder that exists is used as it is. A missing one is cloned at the
# pinned commit; a failed clone is removed so the next run clones again. Any
# other existing path (a file, a dangling link) is never cloned over or removed.
if [ -e "$SUPERPOWERS" ] || [ -L "$SUPERPOWERS" ]; then
  [ -d "$SUPERPOWERS" ] || stop "$SUPERPOWERS exists and is not a folder" "Move it aside or point SUPERPOWERS_DIR at the superpowers fork, then run install.sh again"
else
  sp_url=$(from_ref superpowers.pin | sed -n 1p); sp_rev=$(from_ref superpowers.pin | sed -n 2p)
  echo "  cloning superpowers at ${sp_rev:0:7}"
  { git clone -q "$sp_url" "$SUPERPOWERS" && git -C "$SUPERPOWERS" -c advice.detachedHead=false checkout -q "$sp_rev"; } \
    || { rm -rf "$SUPERPOWERS"; stop "could not clone superpowers from $sp_url at $sp_rev" "Check the network and the URL in superpowers.pin, then run install.sh again"; }
  did "cloned superpowers"
fi
for s in brainstorming writing-plans; do
  [ -f "$SUPERPOWERS/skills/$s/SKILL.md" ] || stop "no $s skill in $SUPERPOWERS/skills" "Point SUPERPOWERS_DIR at the superpowers fork, then run install.sh again"
done
[ "$NEED_HERMES" -eq 0 ] || [ -f "$SUPERPOWERS/.opencode/plugins/superpowers.js" ] \
  || stop "no .opencode/plugins/superpowers.js in $SUPERPOWERS" "Point SUPERPOWERS_DIR at the superpowers fork, then run install.sh again"
[ "$NEED_CLAUDE" -eq 0 ] || [ -f "$SUPERPOWERS/.claude-plugin/plugin.json" ] \
  || stop "no .claude-plugin/plugin.json in $SUPERPOWERS" "Point SUPERPOWERS_DIR at the superpowers fork, then run install.sh again"

# Phase 2: Hermes must have a model before anything is changed.
# Hermes prints "not set" on stderr, so only stdout is read.
if [ "$NEED_HERMES" -eq 1 ]; then
  m=$(hermes -p default config get model.default 2>/dev/null | tr -d '[:space:]') || m=''
  [ -n "$m" ] || stop "Hermes has no model" "Run hermes setup, then run install.sh again"
fi

set_env() { # set_env <file> <KEY> <value>: replace or append KEY=value
  local file=$1 key=$2 value=$3 tmp
  touch "$file"
  chmod 600 "$file"
  tmp=$(mktemp)
  grep -v "^$key=" "$file" > "$tmp" || true
  printf '%s=%s\n' "$key" "$value" >> "$tmp"
  cat "$tmp" > "$file"
  rm -f "$tmp"
}

# Installs or updates one project's team: pm-, developer- and reviewer-<name>, the
# board <name>, the repo's dev branch and the registry line.
install_project() { # install_project <name> <abs repo>
  local name=$1 repo=$2 pm=pm-$1 dev=developer-$1 rev=reviewer-$1 role p s f tmp note dev_model rev_model
  # Models: a value given now wins, then the one this project's pm already has.
  dev_model=${BACKROOM_DEVELOPER_MODEL:-$(kept "$name" BACKROOM_DEVELOPER_MODEL)}; dev_model=${dev_model:-cliproxy/claude-sonnet-5-5}
  rev_model=${BACKROOM_REVIEWER_MODEL:-$(kept "$name" BACKROOM_REVIEWER_MODEL)}; rev_model=${rev_model:-gpt-6.1-sol}
  # No grep -q: it exits at the first match, the listing then dies of SIGPIPE
  # and pipefail reports that as a failure. Read it all; a real failure still counts.
  case "$dev_model" in
    claude-code/*)
      command -v "${CLAUDE_BIN:-claude}" >/dev/null 2>&1 \
        || stop "claude is not installed, and the developer model $dev_model needs it" "Install Claude Code (npm install -g @anthropic-ai/claude-code), or choose an opencode model, then run install.sh again" ;;
    *)
      opencode models 2>/dev/null | grep -Fx -- "$dev_model" >/dev/null \
        || stop "opencode does not list the developer model $dev_model" "Run opencode auth login, or set BACKROOM_DEVELOPER_MODEL to a model opencode models lists, then run install.sh again" ;;
  esac
  # The repo is put on dev in step 6.
  check_dev_ready "$repo"

  step "1/9 profiles"
  for role in pm developer reviewer; do
    p=$role-$name
    if [ -d "$H/profiles/$p" ]; then
      note=updated
    else
      quiet hermes profile create "$p" --clone-from default --no-alias
      note=created
    fi
    from_ref "profiles/$role/SOUL.md" > "$H/profiles/$p/SOUL.md"
    did "$p ($note)"
  done

  step "2/9 developer runner"
  mkdir -p "$H/profiles/$dev/bin"
  from_ref bin/run-opencode.sh > "$H/profiles/$dev/bin/run-opencode.sh"
  chmod +x "$H/profiles/$dev/bin/run-opencode.sh"
  did "bin/run-opencode.sh"
  from_ref bin/run-claude.sh > "$H/profiles/$dev/bin/run-claude.sh"
  chmod +x "$H/profiles/$dev/bin/run-claude.sh"
  from_ref claude/settings.json > "$H/profiles/$dev/bin/claude-settings.json"
  from_ref opencode/headless-exception.md > "$H/profiles/$dev/bin/claude-headless.md"
  printf '%s\n' "$SUPERPOWERS" > "$H/profiles/$dev/bin/superpowers-dir"
  assemble_plugin "$H/profiles/$dev/claude-plugin"
  did "bin/run-claude.sh and its Claude Code files"

  step "3/9 only pm may have Telegram"
  for p in "$dev" "$rev"; do
    f="$H/profiles/$p/.env"
    if [ -f "$f" ] && grep -q '^TELEGRAM_' "$f"; then
      tmp=$(mktemp)
      grep -v '^TELEGRAM_' "$f" > "$tmp" || true
      cat "$tmp" > "$f"
      rm -f "$tmp"
      did "$p: Telegram settings removed"
    else
      did "$p: none"
    fi
  done

  step "4/9 settings"
  quiet hermes -p "$rev" config set model.default "$rev_model"
  did "reviewer model $rev_model"
  quiet hermes -p "$pm" config set agent.clarify_timeout 180
  quiet hermes -p "$pm" config set kanban.auto_subscribe_on_create false
  quiet hermes -p "$pm" tools enable kanban --platform telegram
  did "pm question timeout and kanban tools"
  # The gateway serves several profiles, so a profile's .env never reaches its
  # shell. This forwards these names, and nothing else, from the pm's .env.
  quiet hermes -p "$pm" config set terminal.env_passthrough '[BACKROOM_PROJECT, BACKROOM_REPO, BACKROOM_HOME, BACKROOM_OWNER_CHAT_ID, BACKROOM_DEVELOPER_MODEL, BACKROOM_REVIEWER_MODEL]'
  did "pm shell gets the project, both repos, the owner chat id and both models"
  # Hermes would otherwise let each agent rewrite its own skills after a turn,
  # so the live profiles would drift from what main installs.
  for p in "$pm" "$dev" "$rev"; do
    quiet hermes -p "$p" config set auxiliary.background_review.enabled false
  done
  did "self-improvement off for pm, developer and reviewer"
  f="$H/profiles/$pm/.env"
  set_env "$f" TELEGRAM_BOT_TOKEN "$TELEGRAM_BOT_TOKEN"
  set_env "$f" TELEGRAM_ALLOWED_USERS "$TELEGRAM_OWNER_ID"
  # Hermes lets everyone in when this is true, whatever the list above says.
  set_env "$f" TELEGRAM_ALLOW_ALL_USERS false
  set_env "$f" HERMES_KANBAN_BOARD "$name"
  set_env "$f" BACKROOM_PROJECT "$name"
  set_env "$f" BACKROOM_REPO "$repo"
  set_env "$f" BACKROOM_HOME "$HOME_REPO"
  # Hermes hides TELEGRAM_* from commands the agent runs, so the PM gets the
  # owner's chat id under a name of our own.
  set_env "$f" BACKROOM_OWNER_CHAT_ID "$TELEGRAM_OWNER_ID"
  set_env "$f" BACKROOM_DEVELOPER_MODEL "$dev_model"
  set_env "$f" BACKROOM_REVIEWER_MODEL "$rev_model"
  did "pm Telegram bot, locked to user $TELEGRAM_OWNER_ID"

  step "5/9 skills"
  mkdir -p "$H/profiles/$pm/skills"
  for p in brainstorming writing-plans; do
    rm -rf "$H/profiles/$pm/skills/$p"
    cp -R "$SUPERPOWERS/skills/$p" "$H/profiles/$pm/skills/$p"
    did "$p"
  done
  for role in pm developer reviewer; do
    p=$role-$name
    for s in $(skill_dirs profiles/shared/skills); do
      has_skill "profiles/$role/skills/$s" && continue # the role's own copy wins
      put_skill "profiles/shared/skills/$s" "$H/profiles/$p/skills/$s"
    done
    for s in $(skill_dirs "profiles/$role/skills"); do
      put_skill "profiles/$role/skills/$s" "$H/profiles/$p/skills/$s"
    done
  done

  step "6/9 board and dev branch"
  # The slug is the first column; a board whose display name is $name must not match.
  hermes kanban boards list | grep -qE "^[^[:alnum:]]*$name([[:space:]]|\$)" \
    || quiet hermes kanban boards create "$name" --name "$name"
  did "board $name"
  quiet hermes kanban boards set-default-workdir "$name" "$repo"
  # A new dev starts from origin/dev, else from main (which may be only on origin). Never pushed.
  if ! git -C "$repo" show-ref --verify --quiet refs/heads/dev; then
    if git -C "$repo" show-ref --verify --quiet refs/remotes/origin/dev; then git -C "$repo" branch dev origin/dev
    elif git -C "$repo" show-ref --verify --quiet refs/heads/main; then git -C "$repo" branch dev main
    else git -C "$repo" branch dev origin/main
    fi
  fi
  [ "$(git -C "$repo" rev-parse --abbrev-ref HEAD)" = dev ] || quiet git -C "$repo" checkout dev
  did "repo checkout on dev"
  reg_add "$name" "$repo"
}

# Installs or updates one project for Claude Code: the repo's dev branch and
# its registry line, with the checkout put on dev. No profiles, board or bot.
install_claude_project() { # install_claude_project <name> <abs repo>
  local name=$1 repo=$2
  step "claude: project $name"
  if ! git -C "$repo" show-ref --verify --quiet refs/heads/dev; then
    if git -C "$repo" show-ref --verify --quiet refs/remotes/origin/dev; then git -C "$repo" branch dev origin/dev
    elif git -C "$repo" show-ref --verify --quiet refs/heads/main; then git -C "$repo" branch dev main
    else git -C "$repo" branch dev origin/main
    fi
  fi
  did "dev branch"
  [ "$(git -C "$repo" rev-parse --abbrev-ref HEAD)" = dev ] || quiet git -C "$repo" checkout dev
  did "repo checkout on dev"
  reg_add "$name" "$repo"
}
# The files every Claude Code project shares, and the launcher.
install_claude_shared() {
  local c="$H/backroom/claude"
  step "claude: session files and launcher"
  mkdir -p "$c" "$HOME/.local/bin"
  from_ref claude/settings.json > "$c/settings.json"
  from_ref claude/session-settings.json > "$c/session-settings.json"
  from_ref claude-plugin/pm.md > "$c/pm.md"
  printf '%s\n' "$SUPERPOWERS" > "$c/superpowers-dir"
  printf '%s\n' "$HOME_REPO" > "$c/backroom-home"
  rm -rf "$c/plugin" # the folder an older install used
  assemble_marketplace "$c/marketplace"
  did "$c"
  from_ref bin/backroom-claude > "$HOME/.local/bin/backroom-claude"
  chmod +x "$HOME/.local/bin/backroom-claude"
  did "$HOME/.local/bin/backroom-claude"
}

# Puts the plugin into Claude Code with `claude plugin` commands only (never by
# writing its settings), in each project's saved scope.
claude_plugin() { # claude_plugin <dir> <args...>: one claude plugin command, stop on failure; its output is left in PLUGIN_OUT
  local d=$1; shift
  PLUGIN_OUT=$(cd "$d" && "${CLAUDE_BIN:-claude}" plugin "$@" 2>&1) \
    || { printf '%s\n' "$PLUGIN_OUT" >&2; stop "claude plugin $* failed" "Fix the error above, then run install.sh again"; }
}
plugin_at() { # plugin_at <dir> <claude scope>: is the plugin installed at that scope? Pairs each id with its Scope line.
  claude_plugin "$1" list
  printf '%s\n' "$PLUGIN_OUT" | awk -v s="$2" '
    /❯ /{id=$2}
    /^[[:space:]]*Scope:/{if (id == "backroom@backroom-local" && $2 == s) f=1}
    END{exit !f}'
}
plugin_into() { # plugin_into <user|local> <dir to run in> [label]
  local s=$1 d=$2 m="$H/backroom/claude/marketplace"
  # `marketplace list` does not say which scope declared a marketplace: a known one is only updated.
  claude_plugin "$d" marketplace list
  case "$PLUGIN_OUT" in
    *backroom-local*) claude_plugin "$d" marketplace update backroom-local ;;
    *) claude_plugin "$d" marketplace add "$m" --scope "$s" ;;
  esac
  if plugin_at "$d" "$s"; then
    claude_plugin "$d" update backroom@backroom-local --scope "$s"
  else
    claude_plugin "$d" install backroom@backroom-local --scope "$s"
  fi
  did "Claude Code plugin backroom ($s scope${3:+, $3})"
}
# The plugin goes in once at user scope when there is a global install (it then
# serves every repo); without one, each claude project being worked on gets it
# at local scope in its repo.
install_claude_scopes() {
  local n r x names=''
  case "$MODE" in one) names=$P_NAME ;; all) names=$(reg_names) ;; esac
  step "claude: plugin in Claude Code"
  if [ -f "$GLOBAL" ]; then
    plugin_into user "$HOME"
    for n in $names; do
      if has_claude "$(tgt_get "$n")"; then did "plugin: global install covers $n"; fi
    done
    return 0
  fi
  for n in $names; do
    has_claude "$(tgt_get "$n")" || continue
    r=$(reg_path "$n")
    plugin_into local "$r" "$n"
    if ! git -C "$r" check-ignore -q .claude/settings.local.json; then
      x=$(git -C "$r" rev-parse --path-format=absolute --git-path info/exclude)
      mkdir -p "$(dirname "$x")"
      printf '.claude/settings.local.json\n' >> "$x"
      did "$r: .claude/settings.local.json is in .git/info/exclude"
    fi
  done
}

# The board limits go to the default profile: one dispatcher works every board on
# this machine, reading these from it. Each project runs one task at a time.
# Only projects with a Hermes part have a board.
apply_limits() {
  local n=0 p
  for p in $(reg_names); do
    if has_hermes "$(tgt_get "$p")"; then n=$((n + 1)); fi
  done
  quiet hermes -p default config set kanban.auto_decompose false
  quiet hermes -p default config set kanban.max_in_progress_per_profile 1
  quiet hermes -p default config set kanban.max_in_progress $((2 * n))
  quiet hermes -p default config set kanban.failure_limit 2
  did "default profile: board limits ($((2 * n)) running in all, 1 per profile, 2 failures, no auto-decompose)"
}

[ "$MODE" != migrate ] || migrate_run # ends the run

failed=''
if [ "$MODE" = one ]; then
  if has_hermes "$P_TARGET"; then install_project "$P_NAME" "$P_PATH"; fi
  if has_claude "$P_TARGET"; then install_claude_project "$P_NAME" "$P_PATH"; fi
  tgt_set "$P_NAME" "$P_TARGET"
elif [ "$MODE" = global ]; then
  mkdir -p "$(dirname "$GLOBAL")"; printf 'user\n' > "$GLOBAL"
else
  # Each project runs in its own background subshell, so that one failing project
  # (stop or a failed command) does not end the run. A subshell in an || list
  # ignores set -e, and a background one does not.
  for n in $(reg_names); do
    printf '\n%sProject %s%s\n' "$bold" "$n" "$off"
    (
      trap on_exit EXIT
      # A project keeps its own token, owner and models, never the caller's.
      unset BACKROOM_DEVELOPER_MODEL BACKROOM_REVIEWER_MODEL; TELEGRAM_BOT_TOKEN=''; TELEGRAM_OWNER_ID=''
      t=$(tgt_get "$n")
      ! has_hermes "$t" || creds "$n"
      check_project "$n" "$(reg_path "$n")"
      ! has_claude "$t" || has_hermes "$t" || check_dev_ready "$P_PATH"
      if has_hermes "$t"; then install_project "$n" "$P_PATH"; fi
      if has_claude "$t"; then install_claude_project "$n" "$P_PATH"; fi
    ) &
    wait $! || failed="$failed $n"
  done
fi
if [ "$NEED_CLAUDE" -eq 1 ]; then install_claude_shared; install_claude_scopes; fi
need_restart=0
if [ "$NEED_HERMES" -eq 1 ]; then
  apply_limits

  step "7/9 opencode headless exception"
  # shortcut: an existing block is left as it is; delete it by hand to refresh it.
  mkdir -p "$(dirname "$INSTR")"; touch "$INSTR"
  if grep -q 'BACKROOM_HEADLESS_START' "$INSTR"; then
    did "already in $INSTR"
  else
    printf '\n' >> "$INSTR"
    from_ref opencode/headless-exception.md >> "$INSTR"
    did "added to $INSTR"
  fi

  step "8/9 opencode superpowers plugin and skills"
  # opencode loads every file in plugins/ with no opencode.json, which is never edited.
  if [ -e "$OC/plugins/superpowers.js" ] || [ -L "$OC/plugins/superpowers.js" ] || grep -qs 'superpowers\.js' "$OC/opencode.json"; then
    did "already loaded by opencode"
  else
    mkdir -p "$OC/plugins"
    ln -s "$SUPERPOWERS/.opencode/plugins/superpowers.js" "$OC/plugins/superpowers.js"
    did "linked $OC/plugins/superpowers.js"
  fi
  # Each folder in opencode/skills/ is copied whole. A folder of the same name is
  # replaced only if it holds the marker this step writes, so a skill the owner
  # wrote stays.
  for s in $(git -C "$HOME_REPO" ls-tree --name-only "$REF:opencode/skills"); do
    dst="$OC/skills/$s"
    if [ -e "$dst" ] && [ ! -f "$dst/.installed-by-backroom" ]; then
      did "skill $s: left alone, $dst is not Backroom's"; continue
    fi
    rm -rf "$dst"; mkdir -p "$dst"
    git -C "$HOME_REPO" archive "$REF" "opencode/skills/$s" | tar -x -C "$dst" --strip-components 3
    : > "$dst/.installed-by-backroom"
    did "skill $s"
  done
  for s in $(skill_dirs profiles/shared/skills); do
    has_skill "profiles/developer/skills/$s" && continue # the developer's copy wins
    put_skill "profiles/shared/skills/$s" "$OC/skills/${s##*/}"
  done
  for s in $(skill_dirs profiles/developer/skills); do
    put_skill "profiles/developer/skills/$s" "$OC/skills/${s##*/}"
  done

  step "9/9 gateway"
  # Set up only when none is installed or running; a running one is never restarted.
  # The pattern is from docs/superpowers/decisions/2026-11-15-fresh-install-probes.md.
  gw=$(hermes -p default gateway status 2>&1) || true
  if printf '%s\n' "$gw" | grep -Eq 'Gateway is running|Gateway is supervised|Gateway service is (registered|not loaded)|[Gg]ateway service is (running|stopped)|Launchd plist:'; then
    did "already set up"
    need_restart=1
  else
    quiet hermes -p default gateway install
    quiet hermes -p default gateway start
    did "installed and started"
    need_restart=0
  fi
fi

finished=1
if [ -n "$failed" ]; then
  # Not stop: that would say nothing was changed, or blame the last shared step.
  printf '\n%s✗ Not every project was updated.%s The others are done.\n' "$red$bold" "$off" >&2
  for n in $failed; do printf 'install.sh: project %s failed. Fix it, then run install.sh again.\n' "$n" >&2; done
  exit 1
fi
if [ "$MODE" = global ]; then
  printf '\n%s✓ Installed.%s\n' "$green$bold" "$off"
elif [ "$NEED_HERMES" -eq 1 ]; then
  printf '\n%s✓ Installed.%s Projects, each Hermes project with its own bot and board:\n' "$green$bold" "$off"
else
  printf '\n%s✓ Installed.%s Projects:\n' "$green$bold" "$off"
fi
[ "$MODE" = global ] || for n in $(reg_names); do
  t=$(tgt_get "$n")
  if has_hermes "$t"; then printf '  %s  board %s  %s\n' "$n" "$n" "$(reg_path "$n")"; fi
  if has_claude "$t"; then printf '  %s  claude  %s  start it with: backroom-claude %s\n' "$n" "$(reg_path "$n")" "$(reg_path "$n")"; fi
done
if [ "$NEED_CLAUDE" -eq 1 ] && [ -f "$GLOBAL" ]; then echo "  Claude Code plugin installed for every repo (/backroom:init to start)"; fi
if [ "$NEED_HERMES" -eq 1 ] && [ "$need_restart" -eq 1 ]; then
  echo "The default gateway serves the Hermes projects. Restart it to load the settings:"
  echo "  hermes -p default gateway restart"
elif [ "$NEED_HERMES" -eq 1 ]; then
  echo "The default gateway is running and serves the Hermes projects."
fi
printf '%s  Check the install with: bash tests/check_install.sh%s\n' "$dim" "$off"
