#!/usr/bin/env bash
# Tests for the plugin's backroom-project script and push guard hook.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }
git_as() { git -c user.name=t -c user.email=t@example.invalid "$@"; }
for r in proj other hproj; do
  git init -q -b main "$tmp/$r"; echo x > "$tmp/$r/f"; git -C "$tmp/$r" add -A; git_as -C "$tmp/$r" commit -qm i
  git -C "$tmp/$r" branch dev; git -C "$tmp/$r" checkout -q -b feature/x
done
printf 'proj %s\nhproj %s\n' "$tmp/proj" "$tmp/hproj" > "$tmp/projects"
printf 'proj claude\nhproj hermes\n' > "$tmp/targets"
export BACKROOM_REGISTRY="$tmp/projects" BACKROOM_TARGETS="$tmp/targets" BACKROOM_HOME="$tmp/bh"
bp=claude-plugin/bin/backroom-project; g=claude-plugin/hooks/push-guard

out=$(bash "$bp" "$tmp/proj"); rc=$?
if [ "$rc" -eq 0 ] && printf '%s\n' "$out" | grep -Fxq 'project: proj' && printf '%s\n' "$out" | grep -Fxq "backroom_home: $tmp/bh"; then ok "a claude project is found"; else bad "a claude project is found: $out"; fi
mkdir -p "$tmp/proj/sub"; bash "$bp" "$tmp/proj/sub" >/dev/null && ok "a subfolder is found" || bad "a subfolder is found"
git -C "$tmp/proj" worktree add -q "$tmp/proj/.worktrees/feature/w" -b feature/w dev
bash "$bp" "$tmp/proj/.worktrees/feature/w" >/dev/null && ok "a worktree is found" || bad "a worktree is found"
out=$(bash "$bp" "$tmp/other"); rc=$?
[ "$rc" -eq 1 ] && printf '%s' "$out" | grep -q '^not a Backroom project' && ok "an unregistered repo is not a project" || bad "an unregistered repo is not a project"
bash "$bp" "$tmp/hproj" >/dev/null && bad "a hermes-only project is not a claude project" || ok "a hermes-only project is not a claude project"

guard() { # guard <cwd> <command>: the guard's decision, or "none"
  local o
  o=$(printf '{"hook_event_name":"PreToolUse","tool_name":"Bash","cwd":"%s","tool_input":{"command":"%s"}}' "$1" "$2" | bash "$g")
  case "$o" in *'"deny"'*) echo deny ;; *'"ask"'*) echo ask ;; '') echo none ;; *) echo "bad:$o" ;; esac
}
expect() { # expect <decision> <cwd> <command>
  local d; d=$(guard "$2" "$3")
  [ "$d" = "$1" ] && ok "$1: $3" || bad "$1: $3 (got $d)"
}
expect ask  "$tmp/proj" "git push -u origin feature/x"
expect ask  "$tmp/proj" "git push"
expect ask  "$tmp/proj" "cd sub && git push origin feature/x"
expect none "$tmp/proj" "git status"
expect none "$tmp/other" "git push --force origin main"
expect none "$tmp/hproj" "git push origin main"
for c in "git push --force origin feature/x" "git push -f origin feature/x" "git push -fu origin feature/x" \
  "git push --force-with-lease origin feature/x" "git push --force-if-includes origin feature/x" \
  "git push --mirror origin" "git push --all origin" "git push --delete origin feature/x" "git push -d origin feature/x" \
  "git push origin +feature/x" "git push origin :feature/x" "git push origin main" "git push origin dev" \
  "git push origin feature/x:main" "git push origin HEAD:refs/heads/dev" "git push origin refs/heads/main"; do
  expect deny "$tmp/proj" "$c"
done
expect deny "$tmp/proj" "git -C sub push --force origin feature/x"
expect deny "$tmp/proj" "git status && git push -f origin feature/x"
expect deny "$tmp/proj" "git push origin 'main'"
expect ask  "$tmp/proj" "git push origin feature/domain 2>&1"
expect ask  "$tmp/proj" "git commit -m \\\"fix\\\" && git push origin HEAD"
# a later "git push" in the same part (a comment, a substitution) must not hide an earlier real push
for c in "git push origin main # git push origin feature/x" "git push origin dev # git push origin feature/x" \
  "git push --force origin feature/x # git push origin feature/x" "git push -f origin feature/x # git push origin feature/x" \
  "git push --delete origin feature/x # git push origin feature/x" "git push -d origin feature/x # git push origin feature/x" \
  "git push origin :feature/x # git push origin feature/x" "git push origin +feature/x # git push origin feature/x" \
  "git push --mirror origin # git push origin feature/x" "git push origin feature/x # git push origin main" \
  "git push origin feature/x # git push --force origin feature/x" 'git push origin main $(git push origin feature/x)' \
  "git push origin main git push origin feature/x"; do
  expect deny "$tmp/proj" "$c"
done
expect ask "$tmp/proj" "git push origin feature/x # git push origin feature/y"
expect ask "$tmp/proj" "git push origin feature/x # not a push"
# the remote can be given with --repo; then the first word is a refspec
for c in "git push --repo=origin main" "git push --repo origin main" "git push --repo=origin dev" "git push --repo origin dev" \
  "git push --repo=origin refs/heads/main" "git push --repo=origin feature/x:main" "git push --repo=origin HEAD:dev" \
  "git push --repo=origin :feature/x" "git push --repo origin :feature/x" "git push --repo=origin +feature/x" "git push --repo origin +feature/x" \
  "git push --repo=origin --force feature/x" "git push --repo origin --force feature/x" \
  "git push --repo=origin --delete feature/x" "git push --repo origin -d feature/x" "git push --repo=origin -fu feature/x" \
  "git push --repo=origin feature/x main" "git push -u --repo origin main"; do
  expect deny "$tmp/proj" "$c"
done
expect ask "$tmp/proj" "git push --repo=origin feature/x"
expect ask "$tmp/proj" "git push --repo origin feature/x"
expect ask "$tmp/proj" "git push --repo=origin"
expect ask "$tmp/proj" "git push --repo origin"
# A shell line continuation (backslash, newline) is removed before the command is read.
# In the JSON the pair arrives as \\ then \n, written here with single quotes: '\\\n'.
for c in 'git push origin \\\nmain' 'git push origin \\\ndev' 'git push origin \\\nrefs/heads/main' \
  'git push origin feature/x:\\\nmain' 'git push origin ma\\\nin' 'gi\\\nt push origin main' 'git \\\npush origin main' \
  'git push \\\n--force origin feature/x' 'git push -f \\\norigin feature/x' 'git push origin feature/x \\\n--force' \
  'git push \\\n--delete origin feature/x' 'git push origin \\\n:feature/x' 'git push origin \\\n+feature/x' \
  'git push --mirror \\\norigin' 'git push \\\n--all origin' 'git push origin \\\n\\\nmain'; do
  expect deny "$tmp/proj" "$c"
done
expect ask "$tmp/proj" 'git push origin \\\nfeature/x'
expect ask "$tmp/proj" 'git push \\\norigin \\\nfeature/x'
expect ask "$tmp/proj" 'git push origin feature/\\\nx'
# a literal backslash then n is not a newline; two backslashes then a newline is a separator, not a continuation
expect ask "$tmp/proj" 'git push origin \\nmain'
expect ask "$tmp/proj" 'git push origin feature/x \\\\\nmain'
expect ask "$tmp/proj" 'git push origin feature/x\nmain'
# `backroom-claude --open-pr <slug>` pushes inside the launcher, where no hook sees the git push:
# the invocation itself asks the owner (a decline stops the whole command: no push, no PR).
for c in "backroom-claude --open-pr backroom-claude-auto-repo" "bin/backroom-claude --open-pr x" "/usr/local/bin/backroom-claude --open-pr x" \
  "cd sub && backroom-claude --open-pr x" "FOO=1 backroom-claude --open-pr x" "BACKROOM_CLAUDE_HOME=/tmp/c backroom-claude --open-pr x" \
  "bash bin/backroom-claude --open-pr x" "backroom-claude --open-pr x 2>&1" "backroom-claude --open-pr 'x'"; do
  expect ask "$tmp/proj" "$c"
done
expect none "$tmp/other" "backroom-claude --open-pr x"
expect none "$tmp/hproj" "backroom-claude --open-pr x"
expect none "$tmp/proj" "backroom-claude"
expect none "$tmp/proj" "backroom-claude $tmp/proj"
expect none "$tmp/proj" "echo --open-pr x"
expect none "$tmp/proj" "my-backroom-claude --open-pr x"
# the protected-push rules still apply next to it, and a launch the guard cannot place is denied
for c in "backroom-claude --open-pr x && git push origin main" "backroom-claude --open-pr x; git push --force origin feature/x" \
  "git push -d origin feature/x && backroom-claude --open-pr x" 'echo $(backroom-claude --open-pr x)' 'echo `backroom-claude --open-pr x`' \
  'bash -c \"backroom-claude --open-pr x\"' 'eval \"backroom-claude --open-pr x\"' "echo x | xargs backroom-claude --open-pr" \
  "GIT_DIR=.git backroom-claude --open-pr x" "cd /tmp && backroom-claude --open-pr x"; do
  expect deny "$tmp/proj" "$c"
done
out=$(printf '{"cwd":"%s","tool_input":{"command":"backroom-claude --open-pr x"}}' "$tmp/proj" | bash "$g")
case "$out" in *'"permissionDecision":"ask"'*'--open-pr'*) ok "the open-pr ask says what runs" ;; *) bad "the open-pr ask says what runs: $out" ;; esac
git -C "$tmp/proj" checkout -q main
expect deny "$tmp/proj" "git push"
expect deny "$tmp/proj" "git push origin"
expect deny "$tmp/proj" "git push origin HEAD"
expect deny "$tmp/proj" "git push --repo=origin"
expect deny "$tmp/proj" "git push --repo origin"
expect deny "$tmp/proj" "git push --repo origin HEAD"
git -C "$tmp/proj" checkout -q feature/x
# A push the guard cannot place is denied, and the reason names the plain form.
unsure() { # unsure <cwd> <command>
  local o
  o=$(printf '{"hook_event_name":"PreToolUse","tool_name":"Bash","cwd":"%s","tool_input":{"command":"%s"}}' "$1" "$2" | bash "$g")
  case "$o" in *'"deny"'*'plain git push'*) ok "deny, plain git push: $2" ;; *) bad "deny, plain git push: $2 (got $o)" ;; esac
}
git -C "$tmp/proj" worktree add -q "$tmp/proj/.worktrees/feature/m" main
unsure "$tmp/proj" "git -C $tmp/proj/.worktrees/feature/m push origin"
unsure "$tmp/proj" "git -C . push -u origin feature/x"
unsure "$tmp/proj" "git --git-dir=.git push origin feature/x"
unsure "$tmp/proj" "git --git-dir .git push origin feature/x"
unsure "$tmp/proj" "git --work-tree=. push origin feature/x"
unsure "$tmp/proj" "git --work-tree . push origin feature/x"
unsure "$tmp/proj" "git -c core.worktree=. push origin feature/x"
unsure "$tmp/proj" 'git -C \"a b\" push origin feature/x'
unsure "$tmp/proj" 'git \"-C\" . push origin feature/x'
unsure "$tmp/proj" "git --no-pager -C . push origin feature/x"
unsure "$tmp/proj" "GIT_DIR=.git git push origin feature/x"
unsure "$tmp/proj" "env GIT_WORK_TREE=. git push origin feature/x"
unsure "$tmp/proj" "export GIT_DIR=.git && git push origin feature/x"
unsure "$tmp/proj" 'git push origin $(git branch --show-current)'
unsure "$tmp/proj" 'git push origin `echo main`'
unsure "$tmp/proj" 'eval \"git push origin feature/x\"'
unsure "$tmp/proj" 'bash -c \"git push origin feature/x\"'
unsure "$tmp/proj" "sh -c 'git push origin feature/x'"
unsure "$tmp/proj" "echo feature/x | xargs git push origin"
# a cd that leaves the session's repo checkout
unsure "$tmp/proj" "cd .worktrees/feature/m && git push origin"
unsure "$tmp/proj" "cd $tmp/proj/.worktrees/feature/m && git push origin"
unsure "$tmp/proj" "cd /tmp && git push origin feature/x"
unsure "$tmp/proj" 'cd $HOME && git push origin feature/x'
unsure "$tmp/proj" "cd nowhere && git push origin feature/x"
unsure "$tmp/proj" "cd && git push origin feature/x"
expect ask  "$tmp/proj" "git push"
expect ask  "$tmp/proj" "git push -u origin feature/x"
expect ask  "$tmp/proj" "git push origin HEAD"
expect ask  "$tmp/proj" "cd sub && git push origin feature/x"
expect ask  "$tmp/proj" "cd sub && cd .. && git push origin feature/x"
expect ask  "$tmp/proj" 'git push origin \\\nfeature/x'
expect none "$tmp/proj" "git -C . status"
expect none "$tmp/proj" "git -C sub commit -m wip"
expect none "$tmp/proj" 'echo $(date)'
expect none "$tmp/proj" 'git commit -m \"push it\"'
out=$(printf 'not json' | bash "$g"); [ -z "$out" ] && ok "unreadable input without git push: nothing" || bad "unreadable input without git push: nothing"
out=$(printf 'garbage git push garbage' | bash "$g"); case "$out" in *'"ask"'*) ok "unreadable input with git push: ask" ;; *) bad "unreadable input with git push: ask" ;; esac
if grep -q '"PreToolUse"' claude-plugin/hooks/hooks.json && grep -Fq '${CLAUDE_PLUGIN_ROOT}/hooks/push-guard' claude-plugin/hooks/hooks.json; then ok "hooks.json registers the guard"; else bad "hooks.json registers the guard"; fi
if [ "$fail" -eq 0 ]; then echo "push guard tests passed"; else exit 1; fi
