#!/usr/bin/env bash
# Tests for the plugin's backroom-project script and push guard hook.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }
# the guard reads push.default and remote settings: keep the owner's git config out of it
export GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1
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

# The guard gives no decision (no output, exit 0) for exact safe push forms and denies every
# other push. Claude Code's normal rules then decide the safe forms (Task 11).
guard() { # guard <cwd> <command>: the guard's decision, or "none" (no output, exit 0)
  local o rc
  o=$(printf '{"hook_event_name":"PreToolUse","tool_name":"Bash","cwd":"%s","tool_input":{"command":"%s"}}' "$1" "$2" | bash "$g"); rc=$?
  [ "$rc" -eq 0 ] || { echo "exit$rc"; return; }
  case "$o" in *'"deny"'*'git push -u origin <branch>'*) echo deny ;; *'"deny"'*) echo "deny-without-forms" ;; *'"ask"'*) echo ask ;; '') echo none ;; *) echo "bad:$o" ;; esac
}
expect() { # expect <deny|none> <cwd> <command>; a deny must list the safe forms
  local d; d=$(guard "$2" "$3")
  [ "$d" = "$1" ] && ok "$1: $3" || bad "$1: $3 (got $d)"
}
G=$tmp/proj

# none: the exact safe forms, on a feature branch with no upstream
for c in "git push -u origin feature/x" "git push --set-upstream origin feature/x" "git push origin feature/x" \
  "git push origin fix-1.2_b" "backroom-claude --open-pr my-feature" "  git   push  -u  origin   feature/x  "; do
  expect none "$G" "$c"
done
# none: not a push, or not a Backroom claude project
for c in "git stash push -m x" "git status" "ls" "echo hi" "git -C . status" "git -C sub commit -m wip" 'echo $(date)' "backroom-claude" "backroom-claude $G" \
  "echo --open-x" "git log"; do
  expect none "$G" "$c"
done
expect none "$tmp/other" "git push --force origin main"
expect none "$tmp/other" "backroom-claude --open-pr x"
expect none "$tmp/hproj" "git push origin main"
expect none "$tmp/hproj" "backroom-claude --open-pr x"

# deny: everything else that holds a push, each with the safe forms in the reason
for c in \
  'b=main; git push origin \"$b\"' 'b=dev; git push origin \"$b\"' 'git push origin $b' \
  "git checkout main && git push origin" "git switch dev && git push origin" \
  'git push origin \"feature/x\"' "git push origin 'feature/x'" "git push origin feature/x; echo hi" "git push origin feature/x && echo hi" \
  "echo hi && git push origin feature/x" "git push origin feature/x || echo hi" "git push origin feature/x | cat" "git push origin feature/x 2>&1" \
  "git push origin feature/x # note" "cd sub && git push origin feature/x" "git push origin feature/x &" \
  "git push origin main" "git push origin dev" "git push origin HEAD" "git push origin head" "git push origin Main" "git push origin DEV" \
  "git push origin refs/heads/feature/x" "git push origin refs/heads/main" "git push origin feature/x:main" "git push origin HEAD:refs/heads/dev" \
  "git push upstream feature/x" "git push -u upstream feature/x" "git push -f origin feature/x" "git push --no-verify origin feature/x" \
  "git push origin feature/x feature/y" "git push -u origin" "git push origin" "git push -u" "git push --repo=origin feature/x" \
  "git push" "  git   push  " \
  'git push origin \\\nfeature/x' 'git push \\\norigin feature/x' 'git push origin feature/\\\nx' \
  "git -c push.default=matching push" "git -C . push -u origin feature/x" "git -C sub push --force origin feature/x" \
  "git --git-dir=.git push origin feature/x" "git --git-dir .git push origin feature/x" "git --work-tree=. push origin feature/x" \
  "git -c core.worktree=. push origin feature/x" 'git -C \"a b\" push origin feature/x' "git --no-pager push origin feature/x" \
  "GIT_DIR=.git git push origin feature/x" "env GIT_WORK_TREE=. git push origin feature/x" "export GIT_DIR=.git && git push origin feature/x" \
  'git push origin $(git branch --show-current)' 'git push origin `echo main`' 'eval \"git push origin feature/x\"' \
  'bash -c \"git push origin feature/x\"' "sh -c 'git push origin feature/x'" "echo feature/x | xargs git push origin" \
  "cd /tmp && git push origin feature/x" 'git commit -m \"push it\"' "git push origin feature/x # git push origin main" \
  "git push origin main # git push origin feature/x" "git push --force origin feature/x # git push origin feature/x" \
  "git push -fu origin feature/x" "git push --force-with-lease origin feature/x" "git push --force-if-includes origin feature/x" \
  "git push --mirror origin" "git push --all origin" "git push --delete origin feature/x" "git push -d origin feature/x" \
  "git push origin +feature/x" "git push origin :feature/x" "git push --repo origin main" \
  "backroom-claude --open-pr main" "backroom-claude --open-pr dev" "backroom-claude --open-pr x; git push origin main" \
  "backroom-claude --open-pr x && echo hi" "bin/backroom-claude --open-pr x" "bash bin/backroom-claude --open-pr x" \
  "FOO=1 backroom-claude --open-pr x" "backroom-claude --open-pr 'x'" "backroom-claude --open-pr x 2>&1" "backroom-claude --open-pr X" \
  "backroom-claude --open-pr" "backroom-claude --open-pr x y" "cd sub && backroom-claude --open-pr x" \
  'echo $(backroom-claude --open-pr x)' "GIT_DIR=.git backroom-claude --open-pr x" "my-backroom-claude --open-pr x"; do
  expect deny "$G" "$c"
done
# a continuation arrives in the JSON as \\ then \n, a literal backslash and n as \\ then n
expect deny "$G" 'git push origin \\nfeature/x'
expect deny "$G" 'git push origin feature/x\nmain'
# a continuation can split the word git or push: the guard still sees the push, and since the
# allowlist reads the command as typed, even a continued feature push is denied
for c in 'gi\\\nt push origin main' 'git pu\\\nsh origin main' 'gi\\\nt push origin dev' 'git pu\\\nsh origin dev' \
  'gi\\\nt push origin feature/x' 'git pu\\\nsh origin feature/x' 'backroom-claude --open\\\n-pr x'; do
  expect deny "$G" "$c"
done
# a literal backslash then n is not a continuation: this is not a push
expect none "$G" 'echo gi\\nt pu\\nsh'

# a bare git push is denied in every state of the checkout: git settings can send it to
# another remote and branch, so the owner names the branch
git -C "$G" remote add origin "$tmp/bare"
git -C "$G" update-ref refs/remotes/origin/feature/x HEAD
git -C "$G" update-ref refs/remotes/origin/main HEAD
expect deny "$G" "git push"
for v in simple current matching upstream nothing; do
  git -C "$G" config push.default $v; expect deny "$G" "git push"
done
git -C "$G" config --unset push.default
git -C "$G" branch -q --set-upstream-to=origin/feature/x; expect deny "$G" "git push"
git -C "$G" branch -q --set-upstream-to=origin/main; expect deny "$G" "git push"
git -C "$G" branch -q --unset-upstream
git -C "$G" config remote.origin.push 'HEAD:main'; expect deny "$G" "git push"
expect deny "$G" "git push origin feature/x"
expect deny "$G" "git push -u origin feature/x"
git -C "$G" config --unset-all remote.origin.push
expect none "$G" "git push origin feature/x"
git -C "$G" config remote.origin.mirror true
expect deny "$G" "git push origin feature/x"; expect deny "$G" "git push -u origin feature/x"
git -C "$G" config --unset remote.origin.mirror
expect none "$G" "git push origin feature/x"
git -C "$G" checkout -q main; expect deny "$G" "git push"; expect deny "$G" "git push origin"
expect deny "$G" "git push origin feature/x:main"; expect deny "$G" "git push origin HEAD"
git -C "$G" checkout -q dev; expect deny "$G" "git push"
git -C "$G" checkout -q --detach; expect deny "$G" "git push"
git -C "$G" checkout -q feature/x
expect deny "$G" "git push"

# regression (final review t_201057b3): git settings can send a bare push to another remote
# and branch. Two local bare remotes; the bare push is denied (and never run), and an explicit
# `git push origin feature/x` still gets no decision and, when run, reaches only origin's feature/x.
git init -q --bare "$tmp/ob"; git init -q --bare "$tmp/ot"
git -C "$G" remote set-url origin "$tmp/ob"; git -C "$G" remote add other "$tmp/ot"
git -C "$G" config push.default current
git -C "$G" config branch.feature/x.pushRemote other
git -C "$G" config remote.pushDefault other
git -C "$G" config remote.other.push 'HEAD:main'
expect deny "$G" "git push"
expect none "$G" "git push origin feature/x"
if git -C "$G" push -q origin feature/x 2>/dev/null \
  && ! git -C "$tmp/ot" show-ref -q refs/heads/main \
  && [ "$(git -C "$tmp/ob" for-each-ref --format='%(refname)')" = "refs/heads/feature/x" ] \
  && [ -z "$(git -C "$tmp/ot" for-each-ref --format='%(refname)')" ]; then ok "an explicit origin push reaches only origin's feature/x"; else bad "an explicit origin push reaches only origin's feature/x"; fi

# quoted and backslashed spellings are pushes too: bash removes the quotes, so the guard does
# (Task 9). Raw commands, as typed; qguard escapes them into the hook JSON. Each one runs as a
# push in bash: a fake git on PATH logs its first argument, nothing reaches a real remote.
qguard() { guard "$1" "$(printf '%s' "$2" | sed 's/\\/\\\\/g; s/"/\\"/g')"; }
mkdir -p "$tmp/fakebin"
printf '#!/bin/sh\nprintf "%%s\\n" "$1" >> "%s/gitlog"\n' "$tmp" > "$tmp/fakebin/git"; chmod +x "$tmp/fakebin/git"
git init -q --bare "$tmp/qa"; git init -q --bare "$tmp/qb"
git -C "$G" remote set-url origin "$tmp/qa"; git -C "$G" remote set-url other "$tmp/qb"
for c in 'git pu""sh origin HEAD:main' "git p'u'sh origin HEAD:dev" 'git pu""sh origin feature/x' 'g""it push origin feature/x' \
  '"git" push origin feature/x' 'git "push" origin feature/x' 'g\it push origin main' 'git pu\sh origin main' \
  'GIT=git; $GIT push origin main' 'git $(echo push) origin main'; do
  d=$(qguard "$G" "$c")
  rm -f "$tmp/gitlog"; (cd "$G" && PATH="$tmp/fakebin:$PATH" bash -c "$c" >/dev/null 2>&1)
  if [ "$d" = deny ] && [ "$(cat "$tmp/gitlog" 2>/dev/null)" = push ]; then ok "deny, and bash runs it as a push: $c"; else bad "deny, and bash runs it as a push: $c (guard: $d)"; fi
done
if [ -z "$(git -C "$tmp/qa" for-each-ref)" ] && [ -z "$(git -C "$tmp/qb" for-each-ref)" ]; then ok "no remote got a branch"; else bad "no remote got a branch"; fi
# a command that only mentions push through the shell is denied too
for c in 'grep -n push README.md' 'echo push' 'git log --grep=push' 'git st""ash push -m x' 'git stash push; git pu""sh origin main'; do
  d=$(qguard "$G" "$c"); [ "$d" = deny ] && ok "deny: $c" || bad "deny: $c (got $d)"
done
# an unregistered repo gets no decision, quoted or not
for c in 'git pu""sh origin HEAD:main' "git p'u'sh origin HEAD:dev" 'g\it push origin main' 'echo push'; do
  d=$(qguard "$tmp/other" "$c"); [ "$d" = none ] && ok "none in an unregistered repo: $c" || bad "none in an unregistered repo: $c (got $d)"
done

# unreadable input
out=$(printf 'not json' | bash "$g"); [ -z "$out" ] && ok "unreadable input without push: nothing" || bad "unreadable input without push: nothing"
out=$(printf 'garbage git push garbage' | bash "$g"); case "$out" in *'"deny"'*'git push -u origin <branch>'*) ok "unreadable input with push: deny" ;; *) bad "unreadable input with push: deny ($out)" ;; esac
# --open-pr in an allowed form: no output, exit 0
out=$(printf '{"cwd":"%s","tool_input":{"command":"backroom-claude --open-pr x"}}' "$G" | bash "$g"); rc=$?
[ "$rc" -eq 0 ] && [ -z "$out" ] && ok "--open-pr: no output, exit 0" || bad "--open-pr: no output, exit 0 (rc $rc, $out)"
# the guard never asks: an allowed push gets no decision (Task 11)
if grep -Eq 'say ask|"ask"' "$g"; then bad "the guard source has no ask"; else ok "the guard source has no ask"; fi
# The hook command runs the way Claude Code runs it: ${CLAUDE_PLUGIN_ROOT} replaced as plain
# text, then /bin/sh -c. A plugin path with a space must still work (Task 10).
hook_cmds() { sed -n 's/.*"command": *"\(.*\)" *} *\].*/\1/p' "$1" | sed 's/\\"/"/g'; }
mkdir -p "$tmp/plug in"; cp -R claude-plugin "$tmp/plug in/claude-plugin"
pr="$tmp/plug in/claude-plugin"
hc=$(hook_cmds "$pr/hooks/hooks.json" | sed "s|\${CLAUDE_PLUGIN_ROOT}|$pr|g")
sh_guard() { # sh_guard <command>: run the hook command with /bin/sh; prints the decision, or "none", or "exit<N>"
  local o rc
  o=$(printf '{"hook_event_name":"PreToolUse","tool_name":"Bash","cwd":"%s","tool_input":{"command":"%s"}}' "$G" "$1" | /bin/sh -c "$hc" 2>/dev/null); rc=$?
  [ "$rc" -eq 0 ] || { echo "exit$rc"; return; }
  case "$o" in *'"deny"'*) echo deny ;; *'"ask"'*) echo ask ;; '') echo none ;; *) echo "bad:$o" ;; esac
}
[ -n "$hc" ] || bad "hooks.json has a hook command"
d=$(sh_guard "git push origin main"); [ "$d" = deny ] && ok "a plugin path with a space: deny through /bin/sh" || bad "a plugin path with a space: deny through /bin/sh (got $d)"
d=$(sh_guard "git push -u origin feature/x"); [ "$d" = none ] && ok "a plugin path with a space: no decision through /bin/sh" || bad "a plugin path with a space: no decision through /bin/sh (got $d)"
d=$(sh_guard "backroom-claude --open-pr my-feature"); [ "$d" = none ] && ok "a plugin path with a space: --open-pr gets no decision through /bin/sh" || bad "a plugin path with a space: --open-pr gets no decision through /bin/sh (got $d)"
# every hook command that uses ${CLAUDE_PLUGIN_ROOT} has it inside double quotes
unq=$(hook_cmds claude-plugin/hooks/hooks.json | grep -F '${CLAUDE_PLUGIN_ROOT}' | grep -vc '"[^"]*\${CLAUDE_PLUGIN_ROOT}[^"]*"')
[ "$unq" = 0 ] && ok "hooks.json quotes \${CLAUDE_PLUGIN_ROOT}" || bad "hooks.json quotes \${CLAUDE_PLUGIN_ROOT}"
if grep -q '"PreToolUse"' claude-plugin/hooks/hooks.json && grep -Fq '${CLAUDE_PLUGIN_ROOT}/hooks/push-guard' claude-plugin/hooks/hooks.json; then ok "hooks.json registers the guard"; else bad "hooks.json registers the guard"; fi
if [ "$fail" -eq 0 ]; then echo "push guard tests passed"; else exit 1; fi
