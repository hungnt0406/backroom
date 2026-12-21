# Ship accepts the review report's own commit after the Reviewed commit

- **Decision** — `/backroom:ship` passes the "nothing committed after the
  review" check when `git diff --name-only <Reviewed>..HEAD` lists nothing or
  only `docs/tasks/<slug>/review.md`.
- **Context** — Review records the reviewed commit on a `Reviewed:` line and
  then commits the report, so `HEAD` is always one commit past the
  `Reviewed:` commit. Spec story 7 asks that the `Reviewed:` commit be `HEAD`,
  which a literal reading could never satisfy.
- **Options considered** — compare `Reviewed:` with `HEAD` literally (ship
  always fails); compare with `HEAD~1` (breaks if the report is amended or
  committed twice); allow only the report file to change since `Reviewed:`.
- **Reasoning** — The intent (ship-rules: "nothing was committed after it")
  is that no code changed after review. Checking the changed paths expresses
  exactly that and survives a re-committed report.
- **Impact** — Ship works after a normal review. Any other file changed after
  review still stops the ship.
- **Next steps** — None; the owner's e2e run exercises it.
