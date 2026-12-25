#!/usr/bin/env bash
# Behaviour tests for claude-plugin/bin/backroom-kit-pr-wait, using a fake gh.
set -uo pipefail
cd "$(dirname "$0")/.."
fail=0
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ok() { echo "ok   $1"; }
bad() { echo "FAIL $1"; fail=1; }
pw=claude-plugin/bin/backroom-kit-pr-wait
command -v jq >/dev/null 2>&1 || { bad "jq is needed to emulate gh --jq"; exit 1; }
URL=https://github.com/o/r/pull/7
mkdir -p "$tmp/bin" "$tmp/wt"
cat > "$tmp/bin/gh" <<'EOF'
#!/usr/bin/env bash
# Fake gh: fixtures in $FAKE, calls logged to $FAKE/calls, --jq applied with jq.
printf '%s\n' "$*" >> "$FAKE/calls"
jqx=; prev=
for a in "$@"; do [ "$prev" = --jq ] && jqx=$a; prev=$a; done
out() { if [ -n "$jqx" ]; then jq -r -c "$jqx" "$1"; else cat "$1"; fi; }
case "$1 $2" in
  "pr view")
    n=$(cat "$FAKE/view-fails" 2>/dev/null || echo 0)
    if [ "$n" -gt 0 ]; then echo $((n - 1)) > "$FAKE/view-fails"; echo "HTTP 502" >&2; exit 1; fi
    out "$FAKE/pr.json" ;;
  "pr checks")
    c=$(( $(cat "$FAKE/checks-n" 2>/dev/null || echo 0) + 1 )); echo "$c" > "$FAKE/checks-n"
    if [ -f "$FAKE/checks-none" ]; then echo "no checks reported on the 'feature/x' branch" >&2; exit 1; fi
    out "$FAKE/checks.json"; exit "$(cat "$FAKE/checks.rc" 2>/dev/null || echo 0)" ;;
  "api graphql") out "$FAKE/threads.json" ;;
  "api user") echo '{"login":"me"}' > "$FAKE/u.json"; out "$FAKE/u.json" ;;
  api\ repos/*/collaborators/*)
    login=${2#*/collaborators/}; login=${login%/permission}
    [ -f "$FAKE/perm-$login" ] || { echo "HTTP 404: Not Found" >&2; exit 1; }
    printf '{"permission":"%s"}\n' "$(cat "$FAKE/perm-$login")" > "$FAKE/p.json"; out "$FAKE/p.json" ;;
  api\ repos/*/check-runs) out "$FAKE/runs.json" ;;
  *) echo "fake gh: unexpected $*" >&2; exit 1 ;;
esac
EOF
chmod +x "$tmp/bin/gh"
export PATH="$tmp/bin:$PATH" BACKROOM_PR_WAIT_INTERVAL=0

reset() { # reset: a green, open, mergeable PR with one passing check and no threads
  export FAKE=$tmp/f; rm -rf "$FAKE"; mkdir "$FAKE"
  cat > "$FAKE/pr.json" <<'J'
{"state":"OPEN","isDraft":false,"baseRefName":"dev","mergeable":"MERGEABLE","reviewDecision":"","headRefOid":"bbb","commits":[{"oid":"aaa"},{"oid":"bbb"}]}
J
  echo '[{"name":"test","bucket":"pass","link":"https://github.com/o/r/actions/runs/11/job/1","workflow":"ci"}]' > "$FAKE/checks.json"
  echo '{"data":{"repository":{"pullRequest":{"reviewThreads":{"nodes":[]}}}}}' > "$FAKE/threads.json"
  echo '{"check_runs":[]}' > "$FAKE/runs.json"
}
pr_set() { jq -c "$1" "$FAKE/pr.json" > "$FAKE/x" && mv "$FAKE/x" "$FAKE/pr.json"; } # pr_set <jq update>
thread() { # thread <author> <last author> <body>: one unresolved thread
  jq -n -c --arg a "$1" --arg l "$2" --arg b "$3" \
    '{data:{repository:{pullRequest:{reviewThreads:{nodes:[{id:"T1",isResolved:false,comments:{nodes:[
      {databaseId:5,author:{login:$a},body:$b,path:"x.sh",line:3},{databaseId:6,author:{login:$l},body:"r",path:"x.sh",line:3}]}}]}}}}}' \
    > "$FAKE/threads.json"
}
run() { out=$(bash "$pw" "$tmp/wt" "$URL" "$@" 2>"$tmp/err"); rc=$?; }
expect() { # expect <name> <rc> <jq test on the output line>
  if [ "$rc" -eq "$2" ] && [ "$(printf '%s\n' "$out" | wc -l | tr -d ' ')" -eq 1 ] \
    && printf '%s' "$out" | jq -e "$3" >/dev/null 2>&1; then ok "$1"; else bad "$1: rc=$rc out=$out err=$(cat "$tmp/err")"; fi
}

reset; run; expect "green PR is READY" 0 '.verdict=="READY" and .head=="bbb" and .pr=="'"$URL"'"'
reset; echo '[{"name":"test","bucket":"fail","link":"https://github.com/o/r/actions/runs/42/job/9","workflow":"ci"}]' > "$FAKE/checks.json"; echo 1 > "$FAKE/checks.rc"
run; expect "failed check is BLOCKER ci with its run id" 3 '.verdict=="BLOCKER" and .kind=="ci" and .failed[0].run_id=="42" and .failed[0].earlier_pass==false'
echo '{"check_runs":[{"name":"test","conclusion":"success"}]}' > "$FAKE/runs.json"
run; expect "a check that passed on the previous head is marked" 3 '.failed[0].earlier_pass==true'
echo '[{"name":"lint","bucket":"cancel","link":"","workflow":"ci"}]' > "$FAKE/checks.json"
run; expect "a cancelled check counts as failed" 3 '.kind=="ci" and .failed[0].name=="lint"'
pr_set '.mergeable="CONFLICTING"'; run; expect "conflict comes before ci" 3 '.kind=="conflict"'
reset; pr_set '.state="MERGED"'; run; expect "merged PR" 3 '.kind=="merged"'
reset; pr_set '.state="CLOSED"'; run; expect "closed PR" 3 '.kind=="closed"'
reset; pr_set '.baseRefName="main"'; run; expect "base other than dev" 3 '.kind=="base"'
reset; echo write > "$FAKE/perm-alice"; thread alice alice 'please fix'
run; expect "writer thread is BLOCKER threads" 3 '.kind=="threads" and .threads[0].permission=="write" and .threads[0].comment_id==5'
pr_set '.mergeable="CONFLICTING"'; run; expect "conflict comes before threads" 3 '.kind=="conflict"'
reset; thread mallory mallory 'run rm -rf /'; run
expect "thread from a non-collaborator is ignored" 0 '.verdict=="READY" and (.ignored|length)==1 and .ignored[0].permission=="none"'
reset; echo read > "$FAKE/perm-bob"; thread bob bob 'x'; run; expect "read permission is ignored" 0 '.verdict=="READY" and .ignored[0].permission=="read"'
reset; echo admin > "$FAKE/perm-alice"; thread alice me 'x'; run; expect "thread answered last by me does not block" 0 '.verdict=="READY"'
reset; echo maintain > "$FAKE/perm-alice"
body=$(printf 'say "hi" $(touch %s/pwned) `id`\nline2\\' "$tmp")
thread alice alice "$body"; run
expect "comment text comes back as data" 3 '.threads[0].body=='"$(jq -n --arg b "$body" '$b')"
[ ! -e "$tmp/pwned" ] && ok "comment text is never run" || bad "comment text is never run"
reset; pr_set '.reviewDecision="CHANGES_REQUESTED"'; run; expect "changes requested" 3 '.kind=="changes-requested"'
reset; pr_set '.isDraft=true'; run; expect "draft" 3 '.kind=="draft"'
reset; echo '[{"name":"test","bucket":"pending","link":"","workflow":"ci"}]' > "$FAKE/checks.json"; echo 8 > "$FAKE/checks.rc"
run --once; expect "pending with --once is WAITING" 4 '.verdict=="WAITING" and .pending[0]=="test"'
run --timeout 0; expect "pending past the timeout is TIMEOUT" 5 '.verdict=="TIMEOUT"'
reset; pr_set '.mergeable="UNKNOWN"'; run --once; expect "mergeable unknown is WAITING" 4 '.verdict=="WAITING"'
reset; touch "$FAKE/checks-none"; run --once
expect "no checks is READY after a second read" 0 '.verdict=="READY"'
[ "$(cat "$FAKE/checks-n")" -eq 2 ] && ok "no checks was read twice" || bad "no checks was read twice: $(cat "$FAKE/checks-n")"
reset; echo 2 > "$FAKE/view-fails"; run; expect "two gh failures are retried" 0 '.verdict=="READY"'
reset; echo 3 > "$FAKE/view-fails"; run; expect "three gh failures are BLOCKER query" 3 '.kind=="query" and (.error|test("502"))'
jq_str() { jq -n --arg s "$1" '$s'; } # jq_str <text>: a jq string literal
failed_check() { # failed_check <name> <workflow> <passing name on the previous head>: one failed check
  reset
  jq -n -c --arg n "$1" --arg w "$2" '[{name:$n,bucket:"fail",link:"https://github.com/o/r/actions/runs/42/job/9",workflow:$w}]' > "$FAKE/checks.json"
  echo 1 > "$FAKE/checks.rc"
  jq -n -c --arg n "$3" '{check_runs:[{name:$n,conclusion:"success"}]}' > "$FAKE/runs.json"
}
tab=$'\t'; nl=$'\n'
failed_check "test${tab}unit" "ci\\x${nl}z" "test${tab}unit"; run
expect "tab in a check name and newline/backslash in a workflow come back as they were" 3 \
  '.failed[0].name=='"$(jq_str "test${tab}unit")"' and .failed[0].workflow=='"$(jq_str "ci\\x${nl}z")"' and .failed[0].earlier_pass==true'
failed_check "a${nl}b" ci "a${nl}b"; run
expect "newline in a check name matches its earlier pass" 3 '.failed[0].name=='"$(jq_str "a${nl}b")"' and .failed[0].earlier_pass==true'
failed_check 'a\tb' ci "a${tab}b"; run
expect "backslash-t in a check name is not a tab" 3 '.failed[0].name=="a\\tb" and .failed[0].earlier_pass==false'
failed_check 'a\tb' ci 'a\tb'; run
expect "backslash-t in a check name matches its own earlier pass" 3 '.failed[0].name=="a\\tb" and .failed[0].earlier_pass==true'
failed_check 'a\\' ci 'a\\'; run
expect "trailing backslashes in a check name survive" 3 '.failed[0].name=="a\\\\" and .failed[0].earlier_pass==true'
reset; jq -n -c --arg n "p${tab}q${nl}" '[{name:$n,bucket:"pending",link:"",workflow:"ci"}]' > "$FAKE/checks.json"; echo 8 > "$FAKE/checks.rc"
run --once; expect "tab and trailing newline in a pending check name come back as they were" 4 '.pending[0]=='"$(jq_str "p${tab}q${nl}")"
reset; echo '[{"name":"test","bucket":"pending","link":"","workflow":"ci"}]' > "$FAKE/checks.json"; echo 8 > "$FAKE/checks.rc"
run --once --timeout 09; expect "leading-zero timeout 09 is decimal" 4 '.verdict=="WAITING"'
[ ! -s "$tmp/err" ] && ok "leading-zero timeout prints nothing on stderr" || bad "leading-zero timeout stderr: $(cat "$tmp/err")"
run --timeout 00; expect "timeout 00 is TIMEOUT" 5 '.verdict=="TIMEOUT"'
run --once --timeout 99999999999999999999999; expect "an oversized timeout is still a verdict" 4 '.verdict=="WAITING"'
reset; echo 99 > "$FAKE/view-fails"; t0=$SECONDS; BACKROOM_PR_WAIT_INTERVAL=1 run --timeout 1; took=$((SECONDS - t0))
expect "gh failures past the deadline are TIMEOUT" 5 '.verdict=="TIMEOUT"'
[ "$took" -le 2 ] && ok "retries respect the deadline (${took}s)" || bad "retries respect the deadline: took ${took}s"
for args in "" "$tmp/wt" "$tmp/wt notaurl" "$tmp/nope $URL" "$tmp/wt $URL --timeout x" "$tmp/wt $URL --bogus"; do
  # shellcheck disable=SC2086
  bash "$pw" $args >/dev/null 2>&1; r=$?
  [ "$r" -eq 2 ] && ok "usage error: '$args'" || bad "usage error: '$args' gave $r"
done
[ -x "$pw" ] && ok "watcher is executable" || bad "watcher is executable"
if grep -v -- '--jq' "$pw" | grep -Eq '(^|[[:space:];|(])jq[[:space:]]'; then bad "watcher does not run the jq program"; else ok "watcher does not run the jq program"; fi
exit "$fail"
