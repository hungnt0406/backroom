#!/usr/bin/env bash
# Tests for tests/check_install.sh, in a sandbox: a temporary Hermes home with a
# project registry and a stub `hermes`. The real install is never touched.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }

H=$tmp/h
mkdir -p "$tmp/stub" "$tmp/cfg" "$tmp/oc" "$H/backroom"
# `hermes -p <profile> config get <key>` prints the file $STUB_CFG/<profile>/<key>.
cat > "$tmp/stub/hermes" <<'EOF'
#!/bin/sh
if [ "$1" = -p ] && [ "$3 $4" = "config get" ]; then cat "$STUB_CFG/$2/$5" 2>/dev/null; fi
exit 0
EOF
chmod +x "$tmp/stub/hermes"

cfg() { mkdir -p "$tmp/cfg/$1"; printf '%s\n' "$3" > "$tmp/cfg/$1/$2"; } # cfg <profile> <key> <value>
mkrepo_on_dev() { # a project repo whose checkout is on dev
  git init -q -b dev "$1"; echo x > "$1/f"; git -C "$1" add -A
  git -C "$1" -c user.name=t -c user.email=t@t commit -qm init
}
# project <name> <pm's reviewer model> <reviewer's model.default>: a project's
# pm .env and reviewer model; its path is the registry's second column.
project() {
  mkdir -p "$H/profiles/pm-$1"
  printf 'BACKROOM_PROJECT=%s\nBACKROOM_DEVELOPER_MODEL=d/m\nBACKROOM_REVIEWER_MODEL=%s\n' "$1" "$2" > "$H/profiles/pm-$1/.env"
  cfg "reviewer-$1" model.default "$3"
  printf '%s %s\n' "$1" "$tmp/$1" >> "$H/backroom/projects"
}
run_check() { # run_check [args]: the live check against the sandbox
  HOME="$tmp/home" HERMES_HOME="$H" OPENCODE_HOME="$tmp/oc" BACKROOM_REF=HEAD PATH="$tmp/stub:$PATH" STUB_CFG="$tmp/cfg" \
    bash tests/check_install.sh "$@" 2>&1
}
line() { grep -F -- "$1" <<<"$out" | head -n 1; } # the output line holding a label
expect() { # expect <ok|FAIL> <label> [why]
  local l
  l=$(line "$2")
  case "$l" in
    "$1 "*) ok "$2 is $1" ;;
    *) bad "$2 should be $1, got: ${l:-no such line}" ;;
  esac
}

# The reviewer model is compared whole, literally and case-sensitively.
rev_case() { # rev_case <ok|FAIL> <pm model> <reviewer model>
  : > "$H/backroom/projects"
  project shop "$2" "$3"
  out=$(run_check)
  case "$(line 'shop: reviewer model is the pm')" in
    "$1 "*) ok "reviewer '$3' vs pm '$2' is $1" ;;
    *) bad "reviewer '$3' vs pm '$2' should be $1" ;;
  esac
}
rev_case ok   gpt-6.1-sol gpt-6.1-sol
rev_case FAIL gpt-6.1-sol gpt-6X1-sol-other
rev_case FAIL gpt-6.1-sol gpt-6.1-sol-other
rev_case FAIL gpt-6.1-sol GPT-6.1-SOL
rev_case ok   'provider/model[fast]' 'provider/model[fast]'
rev_case FAIL 'provider/model[fast]' 'provider/modelf'

# An empty registry is a broken install.
: > "$H/backroom/projects"
out=$(run_check)
expect FAIL "a project is registered"

# Two projects: every line names its project, and one project's fault does not
# hide the other's good lines. shop is complete; blog has no runner and no
# BACKROOM_PROJECT in its pm .env.
rm -rf "$H/profiles" "$tmp/cfg"; : > "$H/backroom/projects"
mkrepo_on_dev "$tmp/shop"; mkdir "$tmp/blog"
project shop gpt-6.1-sol gpt-6.1-sol
project blog gpt-6.1-sol gpt-6.1-sol
mkdir -p "$H/profiles/developer-shop/bin"
cp bin/run-opencode.sh "$H/profiles/developer-shop/bin/run-opencode.sh"
chmod +x "$H/profiles/developer-shop/bin/run-opencode.sh"
sed -i.bak '/^BACKROOM_PROJECT=/d' "$H/profiles/pm-blog/.env"; rm -f "$H/profiles/pm-blog/.env.bak"
printf 'BACKROOM_REPO=%s\nHERMES_KANBAN_BOARD=shop\n' "$tmp/shop" >> "$H/profiles/pm-shop/.env"
cfg default kanban.max_in_progress 4
cfg default kanban.max_in_progress_per_profile 1
cp bin/run-claude.sh "$H/profiles/developer-shop/bin/run-claude.sh"
# cs is a claude-target project: no Hermes profiles, only the Claude Code files.
mkrepo_on_dev "$tmp/cs"
printf 'cs %s\n' "$tmp/cs" >> "$H/backroom/projects"
echo 'cs claude' >> "$H/backroom/targets"
mkdir -p "$H/backroom/claude/plugin/.claude-plugin" "$tmp/home/.local/bin"
cp claude/settings.json "$H/backroom/claude/settings.json"
cp claude-plugin/pm.md "$H/backroom/claude/pm.md"
cp claude-plugin/.claude-plugin/plugin.json "$H/backroom/claude/plugin/.claude-plugin/plugin.json"
echo "$tmp/sp" > "$H/backroom/claude/superpowers-dir"
echo "$PWD" > "$H/backroom/claude/backroom-home"
cp bin/backroom-claude "$tmp/home/.local/bin/backroom-claude"
out=$(run_check)
expect ok   "shop: claude runner matches HEAD"
expect ok   "cs: claude pm.md matches HEAD"
expect ok   "cs: claude settings match HEAD"
expect ok   "cs: backroom-claude matches HEAD"
expect ok   "cs: dev branch exists"
if grep -Fq 'cs: pm has a Telegram token' <<<"$out"; then bad "a claude project has no Hermes checks"; else ok "a claude project has no Hermes checks"; fi
if grep -Fq 'shop: claude pm.md' <<<"$out"; then bad "a hermes project has no Claude Code checks"; else ok "a hermes project has no Claude Code checks"; fi
echo '# edited' >> "$H/backroom/claude/pm.md"
out=$(run_check)
expect FAIL "cs: claude pm.md matches HEAD"
cp claude-plugin/pm.md "$H/backroom/claude/pm.md"
out=$(run_check)
expect ok   "shop: developer runner matches HEAD"
expect ok   "shop: developer runner is executable"
expect FAIL "blog: developer runner is executable"
expect ok   "shop: pm knows its project"
expect FAIL "blog: pm knows its project"
expect ok   "shop: pm knows the repo"
expect FAIL "blog: pm knows the repo"
expect ok   "shop: pm uses the shop board"
expect FAIL "blog: pm uses the blog board"
expect ok   "shop: checkout is on dev"
expect FAIL "blog: checkout is on dev"
expect ok   "default runs 4 tasks at once"
expect ok   "default runs 1 task per profile"
case "$out" in *"INSTALL BROKEN"*) ok "a broken project makes the install broken" ;; *) bad "a broken project makes the install broken" ;; esac

expect FAIL "opencode has the constraint-driven-development skill from HEAD"
expect FAIL "shop: reviewer has the drawio skill from HEAD"
expect FAIL "opencode has the drawio skill from HEAD"
mkdir -p "$tmp/oc/skills"; cp -R opencode/skills/constraint-driven-development "$tmp/oc/skills/"
for r in pm developer reviewer; do
  mkdir -p "$H/profiles/$r-shop/skills/creative"
  cp -R profiles/shared/skills/creative/drawio "$H/profiles/$r-shop/skills/creative/"
done
cp -R profiles/shared/skills/creative/drawio "$tmp/oc/skills/"
out=$(run_check)
expect ok   "opencode has the constraint-driven-development skill from HEAD"
expect ok   "shop: pm has the drawio skill from HEAD"
expect ok   "shop: developer has the drawio skill from HEAD"
expect ok   "shop: reviewer has the drawio skill from HEAD"
expect ok   "opencode has the drawio skill from HEAD"

# The limit follows the number of registered projects: two projects, not 2.
cfg default kanban.max_in_progress 2
out=$(run_check)
expect FAIL "default runs 4 tasks at once"

# A claude-code/ developer model needs claude, not an opencode listing.
sed -i.bak 's|^BACKROOM_DEVELOPER_MODEL=.*|BACKROOM_DEVELOPER_MODEL=claude-code/opus|' "$H/profiles/pm-shop/.env"; rm -f "$H/profiles/pm-shop/.env.bak"
out=$(run_check)
if grep -Fq 'shop: claude is installed' <<<"$out" && ! grep -Fq 'shop: opencode lists the developer model' <<<"$out"; then
  ok "a claude-code/ model checks claude, not opencode"; else bad "a claude-code/ model checks claude, not opencode"; fi

# Only claude projects registered: no Hermes shared checks.
printf 'cs %s\n' "$tmp/cs" > "$H/backroom/projects"
out=$(run_check)
if grep -Fq 'default runs' <<<"$out" || grep -Fq 'headless exception' <<<"$out" || grep -Fq 'opencode has the' <<<"$out"; then
  bad "claude-only installs skip the Hermes and opencode checks"; else ok "claude-only installs skip the Hermes and opencode checks"; fi

# A claude project needs the plugin enabled at local scope in its repo, unless
# there is a global install: then one user-scope check, in lines starting global:.
# The fake claude prints STUB_PLUGIN_LIST for `plugin list`, in the real block format.
cat > "$tmp/stub/claude" <<'EOS'
#!/bin/sh
if [ "$1 $2" = "plugin list" ]; then pwd >> "$STUB_PWD_LOG"; printf '%s\n' "$STUB_PLUGIN_LIST"; fi
exit 0
EOS
chmod +x "$tmp/stub/claude"
export STUB_PWD_LOG="$tmp/plugin-pwd"
pblock() { printf '  ❯ backroom@backroom-local\n    Version: 1.0.0+abc\n    Read from: /x\n    Scope: %s\n    Status: %s\n' "$1" "$2"; }
mkrepo_on_dev "$tmp/cp1"; mkrepo_on_dev "$tmp/cp2"
printf 'cp1 %s\ncp2 %s\n' "$tmp/cp1" "$tmp/cp2" > "$H/backroom/projects"
printf 'cp1 claude\ncp2 claude\n' > "$H/backroom/targets"
# No global install: each repo is checked at local scope, from the repo.
export STUB_PLUGIN_LIST=''
out=$(run_check)
expect FAIL "cp1: Claude Code plugin is installed (repo)"
expect FAIL "cp2: Claude Code plugin is installed (repo)"
export STUB_PLUGIN_LIST="$(pblock user '✔ enabled')"
out=$(run_check)
expect FAIL "cp2: Claude Code plugin is installed (repo)"
: > "$tmp/plugin-pwd"
export STUB_PLUGIN_LIST="$(pblock local '✔ enabled')"
out=$(run_check)
expect ok   "cp1: Claude Code plugin is installed (repo)"
expect ok   "cp2: Claude Code plugin is installed (repo)"
if grep -Fxq "$(cd "$tmp/cp2" && pwd)" "$tmp/plugin-pwd" && ! grep -Fxq "$tmp/home" "$tmp/plugin-pwd"; then
  ok "a repo install is checked in the repo"; else bad "a repo install is checked in the repo"; fi
if grep -Fq 'global:' <<<"$out"; then bad "no global: lines without a global install"; else ok "no global: lines without a global install"; fi
# A global install: one user-scope check from the home folder, none per project.
echo user > "$H/backroom/claude-global"
: > "$tmp/plugin-pwd"
export STUB_PLUGIN_LIST="$(pblock user '✔ enabled')"
out=$(run_check)
expect ok   "global: Claude Code plugin is installed (user)"
expect ok   "global: claude pm.md matches HEAD"
expect ok   "global: claude settings match HEAD"
expect ok   "global: backroom-claude matches HEAD"
if grep -Fq 'cp1: Claude Code plugin' <<<"$out"; then bad "a global install has no per-repo plugin check"; else ok "a global install has no per-repo plugin check"; fi
if [ "$(sort -u "$tmp/plugin-pwd")" = "$tmp/home" ]; then ok "the global plugin is checked in the home folder"; else bad "the global plugin is checked in the home folder"; fi
export STUB_PLUGIN_LIST="$(pblock local '✔ enabled')"
out=$(run_check)
expect FAIL "global: Claude Code plugin is installed (user)"
export STUB_PLUGIN_LIST="$(pblock user '✘ disabled')"
out=$(run_check)
expect FAIL "global: Claude Code plugin is installed (user)"
# A global install with no project, empty or missing registry, is a good install.
export STUB_PLUGIN_LIST="$(pblock user '✔ enabled')"
: > "$H/backroom/projects"
out=$(run_check)
expect ok "global: Claude Code plugin is installed (user)"
case "$out" in *"INSTALL OK"*) ok "a global install with an empty registry is OK" ;; *) bad "a global install with an empty registry is OK: $out" ;; esac
rm -f "$H/backroom/projects"
out=$(run_check)
case "$out" in *"INSTALL OK"*) ok "a global install with no registry is OK" ;; *) bad "a global install with no registry is OK: $out" ;; esac
if grep -Fq 'No such file' <<<"$out"; then bad "a missing registry prints no error"; else ok "a missing registry prints no error"; fi
echo 'claude-plugin edited' >> "$H/backroom/claude/settings.json"
out=$(run_check)
expect FAIL "global: claude settings match HEAD"
cp claude/settings.json "$H/backroom/claude/settings.json"

if [ "$fail" -eq 0 ]; then echo "check_install tests passed"; else exit 1; fi
