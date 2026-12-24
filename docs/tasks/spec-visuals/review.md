# Review: spec-visuals

Reviewed: 414deb012a0bb08d9be6678caaf71f0824c068da
Full review: 414deb012a0bb08d9be6678caaf71f0824c068da
Diff: origin/dev...414deb012a0bb08d9be6678caaf71f0824c068da

This replaces the review of 46cd945 (`VERDICT: BLOCKING 11`; see fd0adb2). A
recheck was asked for, but the fixes add a shared skill that `install.sh` puts
in every profile, opencode and the plugin. That is a public interface change,
so this is a full review.

There is no `spec.md` for this branch: the change was agreed with the owner in
chat. The reviewers checked it against those agreed points, listed as R1 to R6
under Acceptance scenarios.

All three reviewers ran on `opus`. Spec and Break-it were started on
`cliproxy/gpt-6.2-sol`, which the owner reported as rate limited, and
`cliproxy/gpt-6.1-sol`, the model `AGENTS.md` names, did not answer a test
within 90 seconds. Three reviewers on one model are more likely to share a
blind spot.

**`dev` moved during the review.** It now holds `feature/remove-claude-pm`
(02c9fad). A trial merge has one conflict: `claude-plugin/pm.md`, deleted there
and changed here. The verdict below is for this branch before that merge.

No finding was dropped.

## Spec

Model: opus. No blocking findings.

Minor:

1. `templates/diagrams/sequence.drawio`, the starting point named by
   `profiles/pm/SOUL.md:117-118`, `claude-plugin/pm.md:85-86` and
   `templates/spec-template.md:46`, does not follow the guide: no title, labels
   such as "POST /login". Resolve: a question as title, and plain words.
2. `docs/usage.md:146` describes `/backroom:design` without the concept picture
   or the `images/` folder. Resolve: mention both.
3. `templates/spec-template.md:33-35` asks for "a few lines" under the
   architecture diagram, not the one sentence on what to notice. Resolve: add
   the caption there.
4. `templates/spec-template.md:12-13` defines "The guide" inside the Summary
   placeholder, which is gone once that section is filled in. Resolve: name the
   `spec-diagrams` skill in the Architecture section.

Reviewer verdict: VERDICT: PASS

## Standards

Model: opus. No blocking findings.

Minor:

1. `docs/setup.md:61` says "Today the only shared skill is `drawio`", which is
   now wrong. Resolve: name both.
2. `docs/usage.md:146` leaves out the concept picture, the `images/` folder and
   that draw.io is now needed. Resolve: add all three.
3. `templates/diagrams/sequence.drawio` has no title, no font size and technical
   labels. Resolve: update it to match the guide.
4. `templates/spec-template.md:42-51` repeats the guide's sequence trigger,
   alt-frame rule, export command and rule summary. Resolve: keep names, the
   location and a pointer.
5. `tests/check_install.sh:106-109` and `165-166` check only `drawio`, so an
   install without `spec-diagrams` passes. Resolve: check it the same way.
6. `claude-plugin/skills/backroom-kit-design/SKILL.md:72` is about 140
   characters long. Resolve: rewrap.

Reviewer verdict: VERDICT: PASS

## Break-it

Model: opus. No blocking findings.

Minor:

1. The merge advice in
   `docs/superpowers/decisions/2026-12-24-spec-diagram-guide.md:17-20` ("delete
   the file") leaves `tests/test_repo.sh` failing. Reproduced in a clone:
   `FAIL claude-plugin/pm.md: missing 'spec-diagrams'` and
   `FAIL claude-plugin/pm.md: still has 'greyscale'`. Resolve: also take
   `claude-plugin/pm.md` out of the loop at `tests/test_repo.sh:270`.
2. `tests/test_repo.sh:267-280` misses a reversed "always" rule. With "Always,
   under Summary" changed to "Rarely" in the guide, "Every spec has a concept
   picture." deleted from `profiles/pm/SOUL.md`, or "Always add" changed to "Do
   not add" in the template, the tests exit 0. The kit's own rule is protected.
   Resolve: check the full row and sentences.
3. `templates/diagrams/sequence.drawio` exports with 11 px and 12 px text, no
   title and technical labels. Resolve: update it.
4. `profiles/shared/skills/creative/drawio/SKILL.md:43` says to delete the
   source `.drawio` after an export; the guide says to commit it. Resolve: say
   in the guide to keep it, whatever the drawio skill says.

Reviewer verdict: VERDICT: PASS

## Tests

`bash tests/run.sh`: exit 0, 1299 `ok` lines, no `FAIL`, last line `ALL PASSED`
(two runs).

The Spec reviewer's first run ended `FAILED` and its second passed.
`tests/test_kit_files.sh` fails now and then: 1 of 30 runs here and 1 of 30 on
`origin/dev`, both on a `review.md` check this diff does not touch. The likely
cause is `has()` piping `cat` into `grep -q` under `pipefail`. It was there
before this change, so it is not counted.

e2e: not set up (run /backroom:e2e)

No live `/backroom:design` or Telegram session was run.

## Acceptance scenarios

| Scenario | Evidence |
|---|---|
| R1: concept picture under Summary in every spec | Design skill step 6, `templates/spec-template.md:10-13`; test "the concept picture stands on its own" |
| R2: other diagrams only when needed | The table in `spec-diagrams/SKILL.md`; `tests/test_repo.sh` checks the three-part sequence trigger |
| R3: readability rules, and the export is checked | "Rules" and "Draw, look, fix" in `spec-diagrams/SKILL.md`; `concept-example.drawio` exported and looked at |
| R4: concept picture shown at play-back, before the questions | Design skill step 1; test "the play-back opens the picture before it asks" |
| R5: files in `docs/tasks/<slug>/images/`, committed, kept by a test | Design skill steps 6 and 7; tests "design step 6" and "design step 7", which fail when either rule is removed |
| R6: same rules in `/backroom:design` and the PM flows | All flows name `spec-diagrams`; `tests/test_install.sh` checks the PM profile, the plugin and that shared skills come from the installed ref |

VERDICT: PASS
