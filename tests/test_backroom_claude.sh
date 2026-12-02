#!/usr/bin/env bash
# Behaviour tests for bin/backroom-claude, with a fake claude and gh.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }
git_as() { git -c user.name=t -c user.email=t@example.invalid "$@"; }

ch="$tmp/claude-home"; mkdir -p "$ch/marketplace/backroom/.claude-plugin" "$tmp/sp"
echo '{}' > "$ch/settings.json"; echo '{}' > "$ch/session-settings.json"; echo '# pm' > "$ch/pm.md"; printf '%s\n' "$tmp/sp" > "$ch/superpowers-dir"
cat > "$tmp/fake-claude" <<'EOF'
#!/usr/bin/env bash
printf '%s\n' "$@" > "$FAKE_ARGS"; pwd > "$FAKE_ARGS.cwd"; env > "$FAKE_ARGS.env"
EOF
chmod +x "$tmp/fake-claude"
export CLAUDE_BIN="$tmp/fake-claude" BACKROOM_CLAUDE_HOME="$ch" FAKE_ARGS="$tmp/args" HOME="$tmp/home"
mkdir -p "$tmp/home"

git init -q -b main "$tmp/proj"; echo x > "$tmp/proj/f"; git -C "$tmp/proj" add -A; git_as -C "$tmp/proj" commit -qm init
git -C "$tmp/proj" branch dev
git -C "$tmp/proj" checkout -q dev
before=$(git -C "$tmp/proj" status --porcelain; ls -A "$tmp/home")

bash bin/backroom-claude "$tmp/proj"; rc=$?
args=$(cat "$tmp/args" 2>/dev/null)
pair() { if printf '%s\n' "$args" | grep -A1 -Fx -- "$1" | tail -n 1 | grep -Fxq -- "$2"; then ok "$1 $2"; else bad "$1 $2"; fi; }
if [ "$rc" -eq 0 ]; then ok "starts claude"; else bad "starts claude (rc $rc)"; fi
pair --settings "$ch/session-settings.json"
pair --permission-mode bypassPermissions
pair --append-system-prompt-file "$ch/pm.md"
pair --setting-sources "project,local"
if printf '%s\n' "$args" | grep -Fxq -- "$ch/marketplace/backroom" && printf '%s\n' "$args" | grep -Fxq -- "$tmp/sp"; then ok "loads both plugins"; else bad "loads both plugins"; fi
if printf '%s\n' "$args" | grep -Fxq -- -p; then bad "session is interactive (no -p)"; else ok "session is interactive (no -p)"; fi
if [ "$(cat "$tmp/args.cwd")" = "$(cd "$tmp/proj" && pwd)" ]; then ok "runs in the repo"; else bad "runs in the repo"; fi
if grep -Fxq "BACKROOM_HOME=$(pwd)" "$tmp/args.env" || grep -q '^BACKROOM_HOME=/' "$tmp/args.env"; then ok "sets BACKROOM_HOME"; else bad "sets BACKROOM_HOME"; fi
if [ "$before" = "$(git -C "$tmp/proj" status --porcelain; ls -A "$tmp/home")" ]; then ok "writes nothing to the repo or home"; else bad "writes nothing to the repo or home"; fi

git -C "$tmp/proj" checkout -q main
rm -f "$tmp/args"
out=$(bash bin/backroom-claude "$tmp/proj" 2>&1); rc=$?
if [ "$rc" -ne 0 ] && [ ! -e "$tmp/args" ] && printf '%s' "$out" | grep -Fq 'git checkout dev'; then ok "a checkout off dev stops"; else bad "a checkout off dev stops"; fi
git -C "$tmp/proj" checkout -q dev
rm -f "$tmp/args"
out=$(bash bin/backroom-claude "$tmp/nope" 2>&1); rc=$?
if [ "$rc" -ne 0 ] && [ ! -e "$tmp/args" ] && printf '%s' "$out" | grep -q 'not a git repo'; then ok "a path that is not a repo stops"; else bad "a path that is not a repo stops"; fi
git init -q -b main "$tmp/nodev"; echo x > "$tmp/nodev/f"; git -C "$tmp/nodev" add -A; git_as -C "$tmp/nodev" commit -qm init
out=$(bash bin/backroom-claude "$tmp/nodev" 2>&1); rc=$?
if [ "$rc" -ne 0 ] && [ ! -e "$tmp/args" ] && printf '%s' "$out" | grep -q 'no dev branch'; then ok "a repo without dev stops"; else bad "a repo without dev stops"; fi
out=$(BACKROOM_CLAUDE_HOME="$tmp/none" bash bin/backroom-claude "$tmp/proj" 2>&1); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -q 'install.sh --project'; then ok "a missing install says to install"; else bad "a missing install says to install"; fi
rm -f "$tmp/args"; mkdir -p "$tmp/proj/sub"
(cd "$tmp/proj/sub" && bash "$OLDPWD/bin/backroom-claude"); rc=$?
if [ "$rc" -eq 0 ] && [ "$(cat "$tmp/args.cwd")" = "$(cd "$tmp/proj" && pwd -P)" ]; then ok "no path: the repo you are in"; else bad "no path: the repo you are in"; fi
git -C "$tmp/proj" worktree add -q "$tmp/proj/.worktrees/feature/w" -b feature/w dev
rm -f "$tmp/args"
(cd "$tmp/proj/.worktrees/feature/w" && bash "$OLDPWD/bin/backroom-claude"); rc=$?
if [ "$rc" -eq 0 ] && [ "$(cat "$tmp/args.cwd")" = "$(cd "$tmp/proj" && pwd -P)" ]; then ok "no path in a worktree: the main checkout"; else bad "no path in a worktree: the main checkout"; fi
git -C "$tmp/proj" worktree remove --force "$tmp/proj/.worktrees/feature/w"; git -C "$tmp/proj" branch -q -D feature/w
rm -f "$tmp/args"; mkdir -p "$tmp/norepo"
out=$(cd "$tmp/norepo" && GIT_CEILING_DIRECTORIES="$tmp" bash "$OLDPWD/bin/backroom-claude" 2>&1); rc=$?
if [ "$rc" -eq 1 ] && [ ! -e "$tmp/args" ] && printf '%s' "$out" | grep -Fq 'backroom-claude <repo>'; then ok "no path outside a repo stops"; else bad "no path outside a repo stops"; fi

# --open-pr: push only the feature branch, then open or reuse its PR to dev
git init -q --bare "$tmp/origin.git"
git -C "$tmp/proj" remote add origin "$tmp/origin.git"
git -C "$tmp/proj" push -q origin main dev
git -C "$tmp/proj" worktree add -q "$tmp/proj/.worktrees/feature/thing" -b feature/thing dev
echo y > "$tmp/proj/.worktrees/feature/thing/g"; git -C "$tmp/proj/.worktrees/feature/thing" add -A
git_as -C "$tmp/proj/.worktrees/feature/thing" commit -qm thing
export TMPDIR="$tmp/t"; mkdir -p "$TMPDIR"
printf 'Add the thing\n\nSpec: docs/x.md\nChecks: tests\n' > "$TMPDIR/backroom-pr-thing.md"
cat > "$tmp/stub-gh" <<'EOF'
#!/usr/bin/env bash
echo "gh $*" >> "$GH_LOG"
case "$1 $2" in
  "pr list") printf '%s\n' "${GH_EXISTING:-}" ;;
  "pr create") echo "https://github.com/me/proj/pull/7" ;;
esac
EOF
chmod +x "$tmp/stub-gh"
# A git wrapper that logs every push, so the test can check the exact command.
mkdir -p "$tmp/wrap"
cat > "$tmp/wrap/git" <<EOF
#!/usr/bin/env bash
[ "\$1" = push ] || [ "\$3" = push ] && echo "git \$*" >> "$tmp/pushlog"
exec "$(command -v git)" "\$@"
EOF
chmod +x "$tmp/wrap/git"
openpr() { (cd "$1" && PATH="$tmp/wrap:$PATH" GH_BIN="$tmp/stub-gh" GH_LOG="$tmp/ghlog" bash "$OLDPWD/bin/backroom-claude" --open-pr "$2"); }
here=$(pwd)

: > "$tmp/ghlog"; : > "$tmp/pushlog"
out=$(cd "$here" && openpr "$tmp/proj" thing 2>&1); rc=$?
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -Fq 'https://github.com/me/proj/pull/7'; then ok "--open-pr prints the PR link"; else bad "--open-pr prints the PR link: $out"; fi
if git --git-dir="$tmp/origin.git" show-ref --verify --quiet refs/heads/feature/thing; then ok "feature branch is pushed"; else bad "feature branch is pushed"; fi
if grep -Eq -- '--force|--force-with-lease|:' "$tmp/pushlog"; then bad "push has no force and no refspec"; else ok "push has no force and no refspec"; fi
if [ "$(git --git-dir="$tmp/origin.git" rev-parse dev)" = "$(git -C "$tmp/proj" rev-parse dev)" ]; then ok "dev on origin is unchanged"; else bad "dev on origin is unchanged"; fi
if grep -Fq 'gh pr create --base dev --head feature/thing --title Add the thing' "$tmp/ghlog"; then ok "opens the PR to dev with the file's title"; else bad "opens the PR to dev with the file's title"; fi
if grep -Fq -- '--body-file' "$tmp/ghlog"; then ok "passes the body from the file"; else bad "passes the body from the file"; fi

: > "$tmp/ghlog"
out=$(cd "$here" && GH_EXISTING=https://github.com/me/proj/pull/3 openpr "$tmp/proj/.worktrees/feature/thing" thing 2>&1); rc=$?
if [ "$rc" -eq 0 ] && printf '%s' "$out" | grep -Fq 'pull/3' && ! grep -q 'pr create' "$tmp/ghlog"; then ok "an open PR is reused"; else bad "an open PR is reused"; fi

for s in dev main 'a:b' 'a b' '-x' 'Up' ''; do
  : > "$tmp/pushlog"
  out=$(cd "$here" && openpr "$tmp/proj" "$s" 2>&1); rc=$?
  if [ "$rc" -ne 0 ] && [ ! -s "$tmp/pushlog" ]; then ok "slug '$s' is refused before pushing"; else bad "slug '$s' is refused before pushing"; fi
done
echo dirty > "$tmp/proj/.worktrees/feature/thing/h"
: > "$tmp/pushlog"
out=$(cd "$here" && openpr "$tmp/proj" thing 2>&1); rc=$?
if [ "$rc" -ne 0 ] && [ ! -s "$tmp/pushlog" ] && printf '%s' "$out" | grep -q 'uncommitted'; then ok "uncommitted files stop it"; else bad "uncommitted files stop it"; fi
rm -f "$tmp/proj/.worktrees/feature/thing/h"
git -C "$tmp/proj/.worktrees/feature/thing" checkout -q -b other
out=$(cd "$here" && openpr "$tmp/proj" thing 2>&1); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -q 'not on feature/thing'; then ok "wrong branch stops it"; else bad "wrong branch stops it"; fi
git -C "$tmp/proj/.worktrees/feature/thing" checkout -q feature/thing
rm -f "$TMPDIR/backroom-pr-thing.md"
out=$(cd "$here" && openpr "$tmp/proj" thing 2>&1); rc=$?
if [ "$rc" -ne 0 ] && printf '%s' "$out" | grep -q 'backroom-pr-thing.md'; then ok "a missing PR file stops it"; else bad "a missing PR file stops it"; fi

exit "$fail"
