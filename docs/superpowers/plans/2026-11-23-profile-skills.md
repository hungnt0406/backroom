Mode: single
Developer model: cliproxy/claude-sonnet-5-5
Reviewer model: gpt-6.1-sol

# Profile Skills Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Install skills from `profiles/shared/skills/` and `profiles/<role>/skills/` into every project's Hermes profiles and into opencode, ship jgraph's draw.io skill as the first shared skill, and give specs an `## Architecture` section with draw.io diagrams.

**Architecture:** `install.sh` gets two helpers, `skill_dirs` (list the skill folders under a tree on `$REF`) and `put_skill` (copy one skill folder from `$REF` to a target with the `.installed-by-backroom` marking rule). Step 5 uses them for the three profiles; step 8 uses them for opencode. A preflight check stops before any change if the drawio skill is missing or two skills would get the same opencode name. The rest is repo files: the vendored skill, the spec template, the PM's SOUL, tests and docs.

**Tech Stack:** bash 3.2 (macOS), git (`ls-tree`, `cat-file`, `archive`), tar, Markdown.

**Spec:** `docs/superpowers/specs/2026-11-23-profile-skills-design.md`

## Global Constraints

- Test command: `bash tests/run.sh` from the repo root must print `ALL PASSED`.
- Shell: bash, `set -u` and `pipefail`, must run on macOS bash 3.2 (no associative arrays, no `mapfile`, no `${x,,}`).
- No new dependencies.
- Do not run `install.sh` for real. Do not write under `~/.hermes` or `~/.config/opencode`. Tests use the sandbox in `tests/test_install.sh` and `tests/test_check_install.sh` only.
- The mark file is exactly `.installed-by-backroom`, empty, written after the copy.
- The left-alone message is exactly `skill <path>: left alone, <dir> is not Backroom's`, where `<path>` is the source path without the leading `profiles/`.
- `profiles/shared` is not a role: never create a `shared-<project>` profile.
- The drawio skill comes from `https://github.com/jgraph/drawio-mcp` at commit `a7d1ead5397200659239269a6fe9ae431cbfe27d`. If it cannot be cloned, end with `OUTCOME: FAILED could not clone jgraph/drawio-mcp`. Never write the skill files by hand.
- Already committed on this branch, do not redo: the spec, its two diagrams in `docs/superpowers/specs/images/`, and `templates/diagrams/sequence.drawio`.

## File Structure

```
profiles/shared/skills/creative/drawio/SKILL.md                  vendored, 3 links changed (Task 1)
profiles/shared/skills/creative/drawio/scripts/*.js              vendored (Task 1)
profiles/shared/skills/creative/drawio/references/*.md           vendored from shared/ (Task 1)
profiles/shared/skills/creative/drawio/LICENSE, SOURCE           (Task 1)
install.sh                                                       helpers, preflight, steps 5 and 8 (Tasks 2, 3)
tests/test_repo.sh                                               static checks (Tasks 1, 4)
tests/test_install.sh                                            install behaviour (Tasks 2, 3)
templates/spec-template.md                                       ## Architecture (Task 4)
profiles/pm/SOUL.md                                              step 2 diagrams (Task 4)
tests/test_docs.sh                                               spec diagram links (Task 4)
tests/check_install.sh, tests/test_check_install.sh              live checks (Task 5)
docs/setup.md, CHANGELOG.md                                      docs (Task 5)
```

Tasks run in order. Task 3 needs Task 2's helpers. Tasks 4 and 5 are independent of each other.

---

### Task 1: Vendor the draw.io skill

**Files:**
- Create: `profiles/shared/skills/creative/drawio/` (SKILL.md, scripts/, references/, LICENSE, SOURCE)
- Modify: `tests/test_repo.sh` (append a block)

**Interfaces:**
- Produces: `profiles/shared/skills/creative/drawio/SKILL.md`, which Tasks 2, 3 and 5 check for.

- [ ] **Step 1: Write the failing checks.** Append to `tests/test_repo.sh`, before its final pass/fail lines:

```bash
# profile-skills: the vendored draw.io skill
dw=profiles/shared/skills/creative/drawio
has "$dw/SKILL.md" 'name: drawio'
for r in xml-essentials xml-reference mermaid-reference; do
  has "$dw/SKILL.md" "references/$r.md"
  has "$dw/references/$r.md" '#'
done
for s in mermaid-to-drawio find-shapes; do has "$dw/scripts/$s.js" 'require'; done
has "$dw/LICENSE" 'Apache License'
has "$dw/SOURCE" 'https://github.com/jgraph/drawio-mcp'
has "$dw/SOURCE" 'a7d1ead5397200659239269a6fe9ae431cbfe27d'
if grep -rqF 'raw.githubusercontent.com/jgraph/drawio-mcp' "$dw"; then
  echo "FAIL $dw: still downloads from jgraph/drawio-mcp"; fail=1
else
  echo "ok   $dw: no download from jgraph/drawio-mcp"
fi
```

- [ ] **Step 2: Run** `bash tests/test_repo.sh`. Expected: these lines FAIL.

- [ ] **Step 3: Copy the files.**

```bash
src=$(mktemp -d)
git clone -q https://github.com/jgraph/drawio-mcp "$src/dm"
git -C "$src/dm" -c advice.detachedHead=false checkout -q a7d1ead5397200659239269a6fe9ae431cbfe27d
dw=profiles/shared/skills/creative/drawio
mkdir -p "$dw/references"
cp -R "$src/dm/plugins/claude-code/skills/drawio/." "$dw/"
for r in xml-essentials xml-reference mermaid-reference; do cp "$src/dm/shared/$r.md" "$dw/references/"; done
cp "$src/dm/LICENSE" "$dw/LICENSE"
rm -rf "$src"
```

- [ ] **Step 4: Point the three links at the local files.** In `$dw/SKILL.md`, replace each whole URL `https://raw.githubusercontent.com/jgraph/drawio-mcp/main/shared/<file>.md` with `references/<file>.md` (three lines: mermaid-reference, xml-essentials, xml-reference). Change nothing else. Check with `git diff --stat`: SKILL.md differs from upstream in exactly 3 lines (`diff <(git -C ... show a7d1ead:plugins/claude-code/skills/drawio/SKILL.md) $dw/SKILL.md` if you kept the clone).

- [ ] **Step 5: Write `$dw/SOURCE`:**

```
Copied from https://github.com/jgraph/drawio-mcp
Commit: a7d1ead5397200659239269a6fe9ae431cbfe27d
Copied on: 2026-11-23
Files: plugins/claude-code/skills/drawio/ (SKILL.md, scripts/), and
shared/xml-essentials.md, shared/xml-reference.md, shared/mermaid-reference.md
into references/.
License: Apache-2.0 (LICENSE, copied from the repo root).
Change: in SKILL.md, the three links to
https://raw.githubusercontent.com/jgraph/drawio-mcp/main/shared/<file>.md
now point to references/<file>.md. Nothing else is changed.
To update: copy the same files from a newer commit, redo that change, and
update this file.
```

- [ ] **Step 6: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 7: Commit** `git add profiles/shared tests/test_repo.sh && git commit -m "feat: vendor jgraph's draw.io skill as a shared skill"`

---

### Task 2: install.sh installs shared and role skills into the profiles

**Files:**
- Modify: `install.sh` (source check list near line 168; new helpers after `from_ref`; step 5 near line 293)
- Modify: `tests/test_install.sh` (new block at the end, before the final summary)

**Interfaces:**
- Produces in `install.sh`: `skill_dirs <tree path>` prints `<name>` or `<category>/<name>`, one per line; `put_skill <tree path> <target dir>`; `has_skill <tree path>` returns 0 if `$REF:<tree path>/SKILL.md` exists. Task 3 uses all three.
- Produces in `tests/test_install.sh`: `skill_ref <ref> <path to SKILL.md>...`. Task 3 uses it.

- [ ] **Step 1: Write the failing tests.** Append to `tests/test_install.sh` before the final summary:

```bash
# profile-skills: shared and role skills go into the profiles.
dw=creative/drawio
skill_ref() { # skill_ref <ref> <path to a SKILL.md>...: a ref from main that adds each skill
  local f r=$1; shift
  git -C "$tmp/repo" checkout -q -b "$r" main
  for f in "$@"; do mkdir -p "$tmp/repo/$(dirname "$f")"; echo "# $f" > "$tmp/repo/$f"; done
  git -C "$tmp/repo" add -A; git_as -C "$tmp/repo" commit -qm "$r"
  git -C "$tmp/repo" checkout -q main
}
same_skill() { # same_skill <repo folder> <installed folder>: same files, plus the mark
  diff -r -x .installed-by-backroom "$1" "$2" >/dev/null 2>&1 && [ -f "$2/.installed-by-backroom" ]
}
out=$(install_out HERMES_HOME="$tmp/h20" OPENCODE_HOME="$tmp/oc20"); rc=$?
for r in pm developer reviewer; do
  if [ "$rc" -eq 0 ] && same_skill "profiles/shared/skills/$dw" "$tmp/h20/profiles/$r-backroom/skills/$dw"; then
    ok "$r gets the shared drawio skill, marked"
  else
    bad "$r gets the shared drawio skill, marked (got $rc)"
  fi
done
if [ ! -e "$tmp/h20/profiles/shared-backroom" ]; then ok "no shared profile is made"; else bad "no shared profile is made"; fi
snap() { find "$1" -path '*/skills/*' -type f -exec shasum {} + 2>/dev/null | sort; }
before=$(snap "$tmp/h20/profiles")
out=$(install_out HERMES_HOME="$tmp/h20" OPENCODE_HOME="$tmp/oc20"); rc=$?
if [ "$rc" -eq 0 ] && [ "$before" = "$(snap "$tmp/h20/profiles")" ]; then
  ok "a second install changes no skill file"
else
  bad "a second install changes no skill file (got $rc)"
fi

skill_ref roleskills profiles/reviewer/skills/x/SKILL.md profiles/developer/skills/creative/drawio/SKILL.md
out=$(install_out HERMES_HOME="$tmp/h21" OPENCODE_HOME="$tmp/oc21" BACKROOM_REF=roleskills); rc=$?
p21=$tmp/h21/profiles
if [ "$rc" -eq 0 ] && [ -f "$p21/reviewer-backroom/skills/x/SKILL.md" ] \
  && [ ! -e "$p21/pm-backroom/skills/x" ] && [ ! -e "$p21/developer-backroom/skills/x" ]; then
  ok "a reviewer skill goes only to the reviewer"
else
  bad "a reviewer skill goes only to the reviewer (got $rc)"
fi
if [ "$(cat "$p21/developer-backroom/skills/$dw/SKILL.md" 2>/dev/null)" = "# profiles/developer/skills/creative/drawio/SKILL.md" ] \
  && [ ! -e "$p21/developer-backroom/skills/$dw/scripts" ] \
  && same_skill "profiles/shared/skills/$dw" "$p21/pm-backroom/skills/$dw"; then
  ok "a role skill at a shared path wins for that role only"
else
  bad "a role skill at a shared path wins for that role only"
fi

mkdir -p "$tmp/h23/profiles/reviewer-backroom/skills/$dw"; echo "# mine" > "$tmp/h23/profiles/reviewer-backroom/skills/$dw/SKILL.md"
mkdir -p "$tmp/h23/profiles/pm-backroom/skills/$dw"; echo "# old" > "$tmp/h23/profiles/pm-backroom/skills/$dw/SKILL.md"
echo stale > "$tmp/h23/profiles/pm-backroom/skills/$dw/stale.md"; : > "$tmp/h23/profiles/pm-backroom/skills/$dw/.installed-by-backroom"
out=$(install_out HERMES_HOME="$tmp/h23" OPENCODE_HOME="$tmp/oc23"); rc=$?
if [ "$rc" -eq 0 ] && [ "$(cat "$tmp/h23/profiles/reviewer-backroom/skills/$dw/SKILL.md")" = "# mine" ] \
  && [ ! -e "$tmp/h23/profiles/reviewer-backroom/skills/$dw/.installed-by-backroom" ] \
  && printf '%s\n' "$out" | grep -qF "skill shared/skills/$dw: left alone, $tmp/h23/profiles/reviewer-backroom/skills/$dw is not Backroom's"; then
  ok "an unmarked profile skill is left alone, and the install says so"
else
  bad "an unmarked profile skill is left alone, and the install says so (got $rc)"
fi
if same_skill "profiles/shared/skills/$dw" "$tmp/h23/profiles/pm-backroom/skills/$dw"; then
  ok "an older marked profile skill is replaced, extra files gone"
else
  bad "an older marked profile skill is replaced, extra files gone"
fi

git -C "$tmp/repo" checkout -q -b nodrawio main
git -C "$tmp/repo" rm -rq "profiles/shared/skills/$dw"; git_as -C "$tmp/repo" commit -qm nodrawio
git -C "$tmp/repo" checkout -q main
out=$(install_out HERMES_HOME="$tmp/h24" OPENCODE_HOME="$tmp/oc24" BACKROOM_REF=nodrawio); rc=$?
if [ "$rc" -ne 0 ] && [ "$(last "$out")" = "install.sh: nodrawio has no profiles/shared/skills/$dw/SKILL.md" ] && [ ! -e "$tmp/h24/profiles" ]; then
  ok "a ref without the drawio skill stops before any change"
else
  bad "a ref without the drawio skill stops before any change (got $rc)"
fi
```

- [ ] **Step 2: Run** `bash tests/test_install.sh`. Expected: the new lines FAIL.

- [ ] **Step 3: Add the preflight file.** In `install.sh`, add `profiles/shared/skills/creative/drawio/SKILL.md` to the `for f in ...` list of files checked with `git cat-file -e "$REF:$f"` (the list that holds `opencode/skills/constraint-driven-development/SKILL.md`).

- [ ] **Step 4: Add the helpers** right after `from_ref() { ... }`:

```bash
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
# without the mark is someone else's and is left alone. The mark is written last,
# so a half-done copy is replaced next time.
put_skill() {
  local src=$1 dst=$2
  if [ -e "$dst" ] && [ ! -f "$dst/.installed-by-backroom" ]; then
    did "skill ${src#profiles/}: left alone, $dst is not Backroom's"; return 0
  fi
  rm -rf "$dst"; mkdir -p "$dst"
  git -C "$HOME_REPO" archive "$REF:$src" | tar -x -C "$dst"
  : > "$dst/.installed-by-backroom"
  did "skill ${src#profiles/}"
}
```

- [ ] **Step 5: Extend step 5.** Rename `step "5/9 pm skills"` to `step "5/9 skills"`. Keep the brainstorming/writing-plans loop as it is. After it, add:

```bash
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
```

Add `s` to the `local` list of `install_project`. If any existing test greps for `5/9 pm skills`, update it to `5/9 skills`.

- [ ] **Step 6: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 7: Commit** `git add install.sh tests/test_install.sh && git commit -m "feat: install shared and role skills into the profiles"`

---

### Task 3: install.sh puts shared and developer skills into opencode

**Files:**
- Modify: `install.sh` (preflight, after the Task 2 preflight file; step 8 after the `opencode/skills` loop)
- Modify: `tests/test_install.sh` (append to the Task 2 block)

**Interfaces:**
- Consumes: `skill_dirs`, `has_skill`, `put_skill`, `skill_ref`, `same_skill` from Task 2.

- [ ] **Step 1: Write the failing tests.** Append after the Task 2 block:

```bash
# profile-skills: shared and developer skills go into opencode, by folder name.
if same_skill "profiles/shared/skills/$dw" "$tmp/oc20/skills/drawio"; then
  ok "opencode gets the shared drawio skill as skills/drawio, marked"
else
  bad "opencode gets the shared drawio skill as skills/drawio, marked"
fi
if [ "$(cat "$tmp/oc21/skills/drawio/SKILL.md" 2>/dev/null)" = "# profiles/developer/skills/creative/drawio/SKILL.md" ] \
  && [ ! -e "$tmp/oc21/skills/x" ]; then
  ok "opencode gets the developer copy, and no reviewer skill"
else
  bad "opencode gets the developer copy, and no reviewer skill"
fi
mkdir -p "$tmp/oc25/skills/drawio"; echo "# mine" > "$tmp/oc25/skills/drawio/SKILL.md"
out=$(install_out HERMES_HOME="$tmp/h25" OPENCODE_HOME="$tmp/oc25"); rc=$?
if [ "$rc" -eq 0 ] && [ "$(cat "$tmp/oc25/skills/drawio/SKILL.md")" = "# mine" ] && [ ! -e "$tmp/oc25/skills/drawio/.installed-by-backroom" ]; then
  ok "an unmarked opencode skill is left alone"
else
  bad "an unmarked opencode skill is left alone (got $rc)"
fi
skill_ref clash profiles/developer/skills/other/drawio/SKILL.md
out=$(install_out HERMES_HOME="$tmp/h26" OPENCODE_HOME="$tmp/oc26" BACKROOM_REF=clash); rc=$?
if [ "$rc" -ne 0 ] && last "$out" | grep -qF "profiles/shared/skills/$dw" && last "$out" | grep -qF profiles/developer/skills/other/drawio \
  && [ ! -e "$tmp/h26/profiles" ] && [ ! -e "$tmp/oc26/skills" ]; then
  ok "two skills with one opencode name stop before any change, naming both"
else
  bad "two skills with one opencode name stop before any change, naming both (got $rc)"
fi
skill_ref clash2 profiles/shared/skills/constraint-driven-development/SKILL.md
out=$(install_out HERMES_HOME="$tmp/h27" OPENCODE_HOME="$tmp/oc27" BACKROOM_REF=clash2); rc=$?
if [ "$rc" -ne 0 ] && last "$out" | grep -qF opencode/skills/constraint-driven-development; then
  ok "a shared skill named like an opencode/skills folder stops"
else
  bad "a shared skill named like an opencode/skills folder stops (got $rc)"
fi
```

- [ ] **Step 2: Run** `bash tests/test_install.sh`. Expected: the new lines FAIL.

- [ ] **Step 3: Add the clash check** in `install.sh`, after the source-file check loop and before the superpowers clone (so nothing has changed yet):

```bash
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
```

`oc_skills` uses `skill_dirs` and `has_skill`, so the helpers from Task 2 must be defined above this check (they are, right after `from_ref`).

- [ ] **Step 4: Extend step 8.** After the `opencode/skills` loop (before `step "9/9 gateway"`):

```bash
for s in $(skill_dirs profiles/shared/skills); do
  has_skill "profiles/developer/skills/$s" && continue # the developer's copy wins
  put_skill "profiles/shared/skills/$s" "$OC/skills/${s##*/}"
done
for s in $(skill_dirs profiles/developer/skills); do
  put_skill "profiles/developer/skills/$s" "$OC/skills/${s##*/}"
done
```

- [ ] **Step 5: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 6: Commit** `git add install.sh tests/test_install.sh && git commit -m "feat: install shared and developer skills into opencode"`

---

### Task 4: Architecture section in the spec template and the PM's SOUL

**Files:**
- Modify: `templates/spec-template.md` (new section between `## User stories` and `## Requirements`)
- Modify: `profiles/pm/SOUL.md` (`### 2. Spec`)
- Modify: `tests/test_repo.sh`, `tests/test_docs.sh`

- [ ] **Step 1: Write the failing checks.** Append to `tests/test_repo.sh`:

```bash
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
has templates/diagrams/sequence.drawio '<mxfile'
has templates/diagrams/sequence.drawio 'umlLifeline'
```

Append to `tests/test_docs.sh`, before its final pass/fail lines:

```bash
# Every draw.io image a spec shows exists, has its source next to it, and embeds its diagram.
for f in docs/superpowers/specs/*.md; do
  for l in $(grep -oE '\]\(images/[^)]+\.drawio\.svg\)' "$f" | sed -E 's/^\]\(//; s/\)$//'); do
    svg="docs/superpowers/specs/$l"; src="${svg%.svg}"
    if [ -s "$src" ] && grep -q '<mxfile' "$src"; then echo "ok   $src is a draw.io file"; else echo "FAIL $src is a draw.io file"; fail=1; fi
    if [ -s "$svg" ] && grep -qE 'content="[^"]*mxfile' "$svg"; then echo "ok   $svg embeds its diagram"; else echo "FAIL $svg embeds its diagram"; fail=1; fi
  done
done
```

- [ ] **Step 2: Run** `bash tests/run.sh`. Expected: the new `test_repo` lines FAIL. The `test_docs` lines pass already for this spec's two diagrams.

- [ ] **Step 3: Add to `templates/spec-template.md`**, between the User stories section and `## Requirements`:

```markdown
## Architecture

<If the feature adds or changes components, or the connections between them,
show it as a draw.io diagram:
![Architecture](images/<this file's name without .md>-architecture.drawio.svg)
then say in a few lines what is new and what is unchanged. Otherwise write
"No change to the architecture." and add no image.

Add other diagrams where a picture explains the design better than text (a
flow, a decision, a lifecycle), named
images/<this file's name without .md>-<topic>.drawio.svg.

If the project builds a web app, a mobile or desktop app, or an API that
clients call: add a sequence diagram for each user flow the feature adds or
changes, named images/<this file's name without .md>-sequence-<flow>.drawio.svg.
Show the user, each component, the messages in order (solid arrows for calls,
dashed for replies), and an alt frame for each failure path in Failure
handling. Start from templates/diagrams/sequence.drawio.

Every diagram: greyscale, the style in docs/images/README.md, a .drawio source
and its export, made with
drawio -x -f svg -e -b 10 -o <name>.drawio.svg <name>.drawio
Both files go in docs/superpowers/specs/images/ and are committed with the spec.>
```

- [ ] **Step 4: Edit `profiles/pm/SOUL.md` `### 2. Spec`.** After the paragraph that ends "...before asking for approval. Write it in the feature worktree and commit it there:" and before the git commands, insert:

```markdown
Fill in the Architecture section as the template says. Draw each diagram with
the drawio skill: greyscale, top to bottom, the style in Backroom's
`docs/images/README.md`. For a sequence diagram, start from
`$BACKROOM_HOME/templates/diagrams/sequence.drawio`. Put each `.drawio` and its
`.drawio.svg` in `docs/superpowers/specs/images/` and commit them with the
spec (the `git add docs/superpowers/specs` below includes them). Look at each
export before sending it. If `drawio` is not installed, tell the owner the
diagram could not be drawn, and wait.
```

- [ ] **Step 5: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 6: Commit** `git add templates/spec-template.md profiles/pm/SOUL.md tests/test_repo.sh tests/test_docs.sh && git commit -m "docs: architecture and sequence diagrams in specs"`

---

### Task 5: Live checks, setup docs and changelog

**Files:**
- Modify: `tests/check_install.sh` (per-project loop; shared checks; `--rerun` snapshot)
- Modify: `tests/test_check_install.sh`
- Modify: `docs/setup.md` (steps 5 and 8, and a short "Adding a skill" part)
- Modify: `CHANGELOG.md` (Unreleased)

- [ ] **Step 1: Write the failing tests.** In `tests/test_check_install.sh`, next to the constraint-driven-development case (around line 100), add:

```bash
expect FAIL "shop: reviewer has the drawio skill from HEAD"
expect FAIL "opencode has the drawio skill from HEAD"
for r in pm developer reviewer; do
  mkdir -p "$H/profiles/$r-shop/skills/creative"
  cp -R profiles/shared/skills/creative/drawio "$H/profiles/$r-shop/skills/creative/"
done
cp -R profiles/shared/skills/creative/drawio "$tmp/oc/skills/"
out=$(run_check)
expect ok   "shop: pm has the drawio skill from HEAD"
expect ok   "shop: developer has the drawio skill from HEAD"
expect ok   "shop: reviewer has the drawio skill from HEAD"
expect ok   "opencode has the drawio skill from HEAD"
```

Place the two `expect FAIL` lines right after an existing `out=$(run_check)` that runs before the copies. Make sure `mkdir -p "$tmp/oc/skills"` has run first.

- [ ] **Step 2: Run** `bash tests/test_check_install.sh`. Expected: the new lines FAIL.

- [ ] **Step 3: Edit `tests/check_install.sh`.** In the per-project loop, after the pm superpowers skill checks:

```bash
  for r in pm developer reviewer; do
    check "$n: $r has the drawio skill from $REF" \
      same_as_ref profiles/shared/skills/creative/drawio/SKILL.md "$H/profiles/$r-$n/skills/creative/drawio/SKILL.md"
  done
```

After the constraint-driven-development opencode check:

```bash
check "opencode has the drawio skill from $REF" \
  same_as_ref profiles/shared/skills/creative/drawio/SKILL.md "$OC/skills/drawio/SKILL.md"
```

In `snapshot()`, replace the `find` of the pm's brainstorming and writing-plans with one over the three profiles' whole `skills` folders, and add opencode's once after the loop:

```bash
      find "$H/profiles/pm-$n/skills" "$H/profiles/developer-$n/skills" "$H/profiles/reviewer-$n/skills" \
        -type f -exec shasum {} + 2>/dev/null | sort
    done 3< "$REG"
    find "$OC/skills" -type f -exec shasum {} + 2>/dev/null | sort
```

- [ ] **Step 4: Edit `docs/setup.md`.**
  - Step 5 becomes: `5. **Skills.** Copies the brainstorming and writing-plans skills into the PM profile. Then copies each skill in profiles/shared/skills/ into all three profiles, and each skill in profiles/<role>/skills/ into that role's profile, at the same path (for example skills/creative/drawio). If the same path is in both, the role's copy is used. Each copy is marked with an empty .installed-by-backroom file; a folder there without the mark is left alone. Today the only shared skill is drawio, from jgraph/drawio-mcp at commit a7d1ead (Apache-2.0).`
  - Step 8: after the constraint-driven-development sentence, add: `It also copies each skill in profiles/shared/skills/ and profiles/developer/skills/ to ~/.config/opencode/skills/<name>, by the skill's folder name without its category, with the same mark rule. The installer stops before changing anything if two skills would get the same name there.`
  - After the step list, add a short part `### Adding a skill`: put the folder (holding a `SKILL.md`) under `profiles/shared/skills/<category>/<name>/` for every role, or `profiles/<role>/skills/<category>/<name>/` for one role; merge to `main`; run `install.sh`. A skill removed from the repo is not removed from the profiles; delete it by hand.

- [ ] **Step 5: Edit `CHANGELOG.md`.** Under `## [Unreleased]`, add an `### Added` section (above `### Changed`) with:

```markdown
- Shared and per-role skills: `profiles/shared/skills/` goes to every role of every project, `profiles/<role>/skills/` to one role, and the shared and developer skills also go to opencode. The first shared skill is jgraph's draw.io skill, pinned at `a7d1ead` with its reference guides.
- Specs have an `## Architecture` section with draw.io diagrams, and a sequence diagram per user flow for web, app and API projects. Example: `templates/diagrams/sequence.drawio`.
```

- [ ] **Step 6: Run** `bash tests/run.sh`. Expected: `ALL PASSED`.

- [ ] **Step 7: Commit** `git add tests/check_install.sh tests/test_check_install.sh docs/setup.md CHANGELOG.md && git commit -m "docs: live checks and setup docs for profile skills"`
