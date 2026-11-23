# Profile skills and architecture diagrams: design

**Date:** 2026-11-23
**Status:** Draft, awaiting review

## Summary

Backroom can only install skills into the PM profile (brainstorming and
writing-plans, from the superpowers fork) and into opencode
(`opencode/skills/`). Add `profiles/shared/skills/`, for skills every role
gets, and `profiles/<role>/skills/`, for skills one role gets. `install.sh`
copies them into each project's Hermes profiles, and the shared and developer
skills into opencode. The first shared skill is jgraph's draw.io skill, pinned
in the repo. Specs then get an `## Architecture` section that holds a draw.io
diagram whenever a feature changes the architecture.

## User stories

### 1. One shared skill reaches every role of every project (P1)

The owner adds a skill folder under `profiles/shared/skills/` and merges it to
`main`. The next `install.sh` run puts it into the pm, developer and reviewer
profile of every registered project, and into opencode.

**Independent test:** run `install.sh` against a test Hermes home and a test
opencode home. `drawio` is in all three profiles and in opencode.

**Acceptance scenarios**

1. **Given** `profiles/shared/skills/creative/drawio/` on the install ref,
   **when** `install.sh` runs, **then** each of `pm-<project>`,
   `developer-<project>` and `reviewer-<project>` has
   `skills/creative/drawio/` identical to the repo folder, plus an empty
   `.installed-by-backroom` file.
2. **Given** the same, **when** `install.sh` runs, **then**
   `~/.config/opencode/skills/drawio/` is identical to the repo folder, plus
   the mark.
3. **Given** `install.sh` already ran, **when** it runs again, **then** no
   installed skill file changes.

### 2. A role gets its own skills (P1)

The owner adds a skill under `profiles/reviewer/skills/`. Only the reviewer
profiles get it.

**Independent test:** put a test skill in `profiles/reviewer/skills/` on a
test ref and install. Only `reviewer-<project>` has it.

**Acceptance scenarios**

1. **Given** a skill `x` in `profiles/reviewer/skills/`, **when** `install.sh`
   runs, **then** `reviewer-<project>/skills/x` exists, and `pm-<project>` and
   `developer-<project>` have no `x`, and neither does opencode.
2. **Given** a skill `x` in `profiles/developer/skills/`, **when**
   `install.sh` runs, **then** both `developer-<project>/skills/x` and
   opencode's `skills/x` exist.
3. **Given** a skill at the same path in `shared/skills/` and in
   `developer/skills/`, **when** `install.sh` runs, **then** the developer
   profile and opencode get the developer copy.

### 3. Skills the owner wrote by hand are safe (P1)

**Independent test:** create an unmarked folder where `install.sh` would copy
a skill, then install.

**Acceptance scenarios**

1. **Given** an unmarked folder at a target path, **when** `install.sh` runs,
   **then** the folder is unchanged and the install says the skill was left
   alone.
2. **Given** a marked older copy with an extra file, **when** `install.sh`
   runs, **then** it is replaced by the repo copy and the extra file is gone.

### 4. A spec shows the architecture as a draw.io diagram (P2)

When a feature adds or changes components or the connections between them,
its spec has an `## Architecture` section with a greyscale draw.io diagram.

**Independent test:** read `templates/spec-template.md` and
`profiles/pm/SOUL.md`. Then open this spec on GitHub: its Architecture
section shows its diagram.

**Acceptance scenarios**

1. **Given** the template, **when** the PM fills it in for a feature that
   changes the architecture, **then** the spec embeds
   `images/<spec name>-architecture.drawio.svg`, and the `.drawio` and the
   `.drawio.svg` are committed with the spec.
2. **Given** a feature that does not change the architecture, **when** the PM
   fills in the template, **then** the section reads "No change to the
   architecture." and no image is added.

## Architecture

![Architecture](images/2026-11-23-profile-skills-architecture.drawio.svg)

New: the `profiles/shared/skills/` and `profiles/<role>/skills/` folders, the
skill copies in install steps 5 and 8, and the Architecture section in specs.
Unchanged: the PM's superpowers skills and `opencode/skills/`.

How `install.sh` installs one skill into one target (a profile, or opencode),
in steps 5 and 8:

![Installing one skill](images/2026-11-23-profile-skills-install-skill.drawio.svg)

## Requirements

**Skills in the repo**

- **FR-001** Add `profiles/shared/skills/creative/drawio/` with `SKILL.md`,
  `scripts/mermaid-to-drawio.js` and `scripts/find-shapes.js`, copied from
  `plugins/claude-code/skills/drawio/` in `github.com/jgraph/drawio-mcp` at
  commit `a7d1ead`. Also add `references/xml-essentials.md`,
  `references/xml-reference.md` and `references/mermaid-reference.md`, copied
  from that repo's `shared/` folder at the same commit.
- **FR-002** In that `SKILL.md`, the three
  `https://raw.githubusercontent.com/jgraph/drawio-mcp/main/shared/...` links
  point to the local `references/` files instead. No other change to
  `SKILL.md`. No `raw.githubusercontent.com` link to that repo remains in the
  folder.
- **FR-003** The folder also holds the repo's Apache 2.0 `LICENSE`, and a
  `SOURCE` file with the repo URL, the commit, the date it was copied, and the
  one change made (FR-002).
- **FR-004** A skill is a folder holding a `SKILL.md`, at
  `<skills folder>/<name>/` or `<skills folder>/<category>/<name>/`. Role
  folders `profiles/pm/skills/`, `profiles/developer/skills/` and
  `profiles/reviewer/skills/` are optional. None is added by this feature.

**install.sh**

- **FR-005** Before changing anything, `install.sh` checks the ref for
  `profiles/shared/skills/creative/drawio/SKILL.md`. It also stops if two
  skills that go to opencode (`opencode/skills/`, `profiles/shared/skills/`,
  `profiles/developer/skills/`) would land on the same name, unless the clash
  is the same path in shared and developer (FR-007). The stop message names
  both paths.
- **FR-006** Step 5 becomes "5/9 skills". It still copies brainstorming and
  writing-plans into the pm profile as today. Then, for each role, it copies
  each skill in `profiles/shared/skills/` and in `profiles/<role>/skills/` to
  `<profile>/skills/<same relative path>`, reading the files from the ref
  (as step 8 does with `git archive`).
- **FR-007** If the same relative path is in shared and in the role's folder,
  only the role's copy is installed.
- **FR-008** The marking rule is the same as for opencode skills: a target
  folder is replaced (removed, then copied) only if it is missing or holds
  `.installed-by-backroom`; each copy gets that mark; an unmarked folder is
  left alone and the step prints `skill <path>: left alone, <dir> is not
  Backroom's`.
- **FR-009** Step 8 also copies each skill in `profiles/shared/skills/` and
  `profiles/developer/skills/` to `$OC/skills/<name>`, where `<name>` is the
  skill's own folder name (no category), with the same marking rule.
  `opencode/skills/` is copied as today.
- **FR-010** A second run with nothing changed in the repo changes no
  installed skill file.

**Specs**

- **FR-011** `templates/spec-template.md` gets an `## Architecture` section
  between User stories and Requirements. Its guidance says: if the feature adds
  or changes components, or the connections between them, embed
  `![Architecture](images/<spec file name without .md>-architecture.drawio.svg)`
  and add a few lines on what is new and what is unchanged. Otherwise write
  "No change to the architecture." The section may add other diagrams where a
  picture explains the design better than text (a flow, a decision, a
  lifecycle), each named
  `images/<spec file name without .md>-<topic>.drawio.svg`. In a project that
  builds a web app, a mobile or desktop app, or an API that clients call, the
  section also has a sequence diagram for each user flow the feature adds or
  changes (for example login, checkout, sync), named
  `<spec file name without .md>-sequence-<flow>.drawio.svg`. It shows the
  user, each component, the messages in order (solid arrows for calls,
  dashed for replies), and an `alt` frame for each failure path the Failure
  handling table lists. Every diagram follows the style in
  `docs/images/README.md` and is exported with
  `drawio -x -f svg -e -b 10 -o <name>.drawio.svg <name>.drawio`.
- **FR-011a** Add `templates/diagrams/sequence.drawio`, a greyscale example
  sequence diagram (a login with a right and a wrong password) that the PM
  copies and edits to start a sequence diagram. The template's Architecture
  guidance names it.
- **FR-012** `profiles/pm/SOUL.md` step 2 says the same: draw the diagrams
  with the drawio skill, put each `.drawio` and `.drawio.svg` in
  `docs/superpowers/specs/images/`, and commit them with the spec.

**Checks, docs and tests**

- **FR-013** `tests/check_install.sh` checks, for each project, that all three
  profiles have `skills/creative/drawio/SKILL.md` identical to the ref, and
  that opencode has `skills/drawio/SKILL.md` identical to the ref. Its
  `--rerun` snapshot includes the installed shared and role skills.
- **FR-014** `tests/test_install.sh` covers the acceptance scenarios of user
  stories 1 to 3, and the clash stop of FR-005, using test refs. No network.
- **FR-015** `tests/test_repo.sh` checks FR-001 to FR-003, FR-011, FR-011a
  and FR-012.
  `tests/test_docs.sh` checks that every `.drawio.svg` a spec links to exists,
  has a `.drawio` next to it, and embeds its diagram (`content=` holds
  `mxfile`).
- **FR-016** `docs/setup.md` describes steps 5 and 8 as changed, and says how
  to add a shared or a role skill. The CHANGELOG gets an entry under
  Unreleased.

## Failure handling

| Failure | Result |
|---|---|
| The ref has no `profiles/shared/skills/creative/drawio/SKILL.md` | `install.sh` stops before changing anything: `install.sh: <ref> has no profiles/shared/skills/creative/drawio/SKILL.md`. |
| Two skills would land on the same opencode name | `install.sh` stops before changing anything, naming both paths. |
| An unmarked folder is where a skill would go | It is left alone, the step says so, and the install goes on. |
| A copy fails midway | `install.sh` stops with the step, as any other failed command does today. A rerun replaces the half-copied folder, because the mark is written last. |
| `drawio` is not installed when the PM writes a spec | The PM tells the owner that the diagram could not be drawn, and waits. |

## Success criteria

- **SC-001** After one install, every role of every registered project, and
  opencode, has the draw.io skill, and a second install changes nothing.
- **SC-002** Adding a shared skill takes one folder in the repo and no change
  to `install.sh`.
- **SC-003** The draw.io skill draws with no network access to jgraph's
  repo.
- **SC-004** `bash tests/run.sh` prints `ALL PASSED`.

## Assumptions

- `profiles/shared/` is not a role. No `shared-<project>` profile is created.
- The drawio copies made by hand on 2026-11-23 in the three backroom profiles
  and in `~/.config/opencode/skills/drawio` have no mark, so `install.sh`
  would leave them alone. The PM removes those four folders just before the
  first install after this reaches `main`.
- A skill removed from the repo is not removed from installed profiles.
- Role skills win over shared skills at the same path. A role cannot opt out
  of a shared skill.
- opencode's skills folder is shared by all projects. That is fine because
  every project installs from the same Backroom repo.
- The draw.io skill is updated by copying a newer commit, and `SOURCE` is
  updated to match.
- Whether a project builds a web app, an app or an API is the PM's call from
  the repo and the request. Backroom itself does not, so this spec has no
  sequence diagram.
- A user flow that a feature does not touch gets no sequence diagram.

## Out of scope

- Moving `opencode/skills/` or the PM's superpowers skills into the new
  folders.
- Removing skills that left the repo.
- Per-project skills.
- Diagrams in old specs.
- A check that a `.drawio.svg` matches its `.drawio`.
