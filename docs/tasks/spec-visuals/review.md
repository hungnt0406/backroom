# Review: spec-visuals

Reviewed: 46cd945580f0c85af2722c608f68331219b7b7f6
Full review: 46cd945580f0c85af2722c608f68331219b7b7f6
Diff: origin/dev...46cd945580f0c85af2722c608f68331219b7b7f6

There is no `spec.md` for this branch: the change was agreed with the owner in
chat. The reviewers checked it against those agreed points, listed as R1 to R6
under Acceptance scenarios.

`AGENTS.md` on this branch names `cliproxy/gpt-6.1-sol` for Spec and Break-it.
They ran on `cliproxy/gpt-6.2-sol`, from the owner's uncommitted edit of
`AGENTS.md` in the main checkout.

No finding was dropped. The 11 blocking findings are 7 distinct problems: the
`/backroom:pm` conflict was found by all three reviewers, and the sequence
trigger and the test gap by two each.

## Spec

Model: cliproxy/gpt-6.2-sol.

Blocking:

1. **R1: the kit can go on without the concept picture.**
   `claude-plugin/skills/backroom-kit-design/diagrams.md:54-56`. If `drawio` is
   missing and the owner says to continue, there are no pictures, and step 6
   then expects a source that was never made. Resolve: wait for an export, or
   give a fallback that still produces the files.
2. **R2: sequence diagrams are required for flows that do not qualify.**
   `diagrams.md:16`, `templates/spec-template.md:42-47`. A changed two-step
   form that runs only in the browser needs one, though three parts never
   talk. Resolve: use the three-part trigger in both files.
3. **R4: the play-back gives a path instead of showing the picture.**
   `claude-plugin/skills/backroom-kit-design/SKILL.md:18-24`. "Is that right?"
   can reach the owner before they open the image. Resolve: render, attach or
   open the PNG before asking.
4. **R5: the test misses the rule to commit the images with the spec.**
   `tests/test_kit_files.sh:53-61`. With both image-commit instructions removed
   in memory, the test still exits 0. Resolve: add a check that fails when the
   rule is gone.
5. **R6: `/backroom:pm` gets contradictory colour instructions.**
   `claude-plugin/pm.md:78-85` says greyscale; `templates/spec-template.md:49-52`
   says one accent colour. Resolve: point `pm.md` at the guide, or land its
   removal first.

Reviewer verdict: VERDICT: BLOCKING 5

## Standards

Model: opus.

Blocking:

1. **`/backroom:pm` still gives the old, conflicting diagram rules (R6).**
   `claude-plugin/pm.md:83-85` against `templates/spec-template.md:49-50`.
   Reproduce: `sed -n 76,91p claude-plugin/pm.md`. `feature/remove-claude-pm` is
   not in `origin/dev`, so `pm.md` still ships from this branch. Resolve: merge
   that branch first (`git merge-tree` shows no conflicts today), or make the
   same edit in `pm.md` as in `profiles/pm/SOUL.md` (a small modify/delete
   conflict later).

Minor:

2. `templates/diagrams/sequence.drawio`, the starting point named by
   `profiles/pm/SOUL.md:117-119` and `templates/spec-template.md:47`, breaks the
   guide: no title, labels such as "POST /login", no font size set. Resolve:
   update the example.
3. `tests/test_kit_files.sh:59-60` does not protect most R3 rules. With the "one
   question", "about nine boxes", "plain words" and look-and-fix rules deleted
   in a temporary copy, it reports no `FAIL`. Resolve: a check for each.
4. `docs/usage.md:146` describes `/backroom:design` without the concept picture
   or the `images/` folder. Resolve: add both.
5. `docs/superpowers/decisions/2026-12-24-spec-diagram-guide.md:15-17` holds an
   open point for the owner, which `AGENTS.md` sends to `need-review/`. Resolve:
   move it there with the three extra entries, or settle finding 1.
6. `templates/spec-template.md:38-52` repeats the guide's sequence rules, export
   command and rule summary. Resolve: keep names, locations and a pointer.

Reviewer verdict: VERDICT: BLOCKING 1

## Break-it

Model: cliproxy/gpt-6.2-sol.

Blocking:

1. **The Telegram PM can be installed with a guide path that does not exist
   (R6).** `profiles/pm/SOUL.md:115-119`. `install.sh` takes the PM prompt from
   `BACKROOM_REF`, but the prompt reads the guide from the checkout at
   `$BACKROOM_HOME`. Reproduced with `install.sh`'s `from_ref`, this commit as
   the ref and an `origin/dev` checkout:
   `PM diagram guide missing: claude-plugin/skills/backroom-kit-design/diagrams.md`.
   Resolve: install the guide, example and template from the same ref as the
   prompt, and point the prompt at those copies.
2. **The shipped `/backroom:pm` gives conflicting colour instructions
   (R3, R6).** The generated `commands/pm.md:101` says greyscale;
   `templates/spec-template.md:50` says one accent colour. Resolve: defer to the
   guide, or land the removal first.
3. **Sequence diagrams are required below the agreed threshold (R2).**
   `diagrams.md:16`. A desktop app that calls one local service needs one,
   though only two parts talk. Resolve: drop the app and API exception in the
   guide and the PM template.
4. **The picture and its caption render in one paragraph (R3).**
   `claude-plugin/skills/backroom-kit-design/SKILL.md:80-83`. `pandoc -f gfm`
   puts the summary, image and caption in one `<p>`, so the caption may sit
   beside the picture. Resolve: blank lines before and after the image.
5. **The kit test passes when the skill forbids showing and committing the
   picture (R5).** `tests/test_kit_files.sh:53-61`. In a temporary copy with
   both instructions reversed, it printed `ok   the play-back shows the concept
   picture` and exited 0. Resolve: check the required action in its section, its
   order before the question, and the images in the commit step.

Reviewer verdict: VERDICT: BLOCKING 5

## Tests

`bash tests/run.sh`: exit 0, 1279 `ok` lines, no `FAIL`, last line `ALL PASSED`.

e2e: not set up (run /backroom:e2e)

No live `/backroom:design` or Telegram session was run.

## Acceptance scenarios

| Scenario | Evidence |
|---|---|
| R1: concept picture under Summary in every spec | `SKILL.md:80-83`, `templates/spec-template.md:10-13`; open: Spec 1 |
| R2: other diagrams only when needed | `diagrams.md:11-19`; open: Spec 2, Break-it 3 |
| R3: readability rules, and the export is checked | `diagrams.md:26-51`; open: Break-it 2 and 4 |
| R4: concept picture shown at play-back, before the questions | `SKILL.md:16-24`; open: Spec 3 |
| R5: files in `docs/tasks/<slug>/images/`, committed, kept by a test | `SKILL.md:67-72` and `118-120`, path check in `tests/test_kit_files.sh`; open: Spec 4, Break-it 5 |
| R6: same rules in `/backroom:design` and the PM flows | `SKILL.md:69`, `profiles/pm/SOUL.md:115-119`; open: Spec 5, Standards 1, Break-it 1 and 2 |

VERDICT: BLOCKING 11
