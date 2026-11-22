# PM restart log keeps the name backroom-restart.log

- **Decision** — Pending owner decision. Recommended: keep the file name `backroom-restart.log` and correct the plan line.
- **Context** — Task 5 (t_1a9e22af), commit a9c2415. The plan said "Restart log path uses `pm-$BACKROOM_PROJECT`". The developer kept `${TMPDIR:-/tmp}/backroom-restart.log` (`decisions/2026-11-22-pm-restart-log-name-unchanged.md`). The reviewer blocked for the departure. Tests pass. The PM's `TMPDIR` is already the profile's own scratch folder, so after migration the file is `~/.hermes/profiles/pm-backroom/cache/scratch/backroom-restart.log`; the plan line was meant for that path, which Task 7 documents.
- **Options considered** — (a) Keep the name; Task 7 documents the path under `pm-backroom`. (b) Rename the file to `pm-backroom-restart.log`.
- **Reasoning** — Only `pm-backroom` restarts the gateway, so there is one log and one writer; the folder already names the profile.
- **Impact** — (a) No rework; the troubleshooting doc changes only the folder. (b) A one-line change in the PM file, the test and the doc.
- **Next steps** — Owner decides. PM updates the plan, archives t_1a9e22af and its dependents, and recreates them; the new Task 5 goes straight to review if nothing changes.
- **Why this needs review** — Departs from a line in the approved plan.
- **Trade-off** — The plan's literal wording versus keeping a documented file name.
- **Alternatives — pros & cons** — (a) Pros: no change, name already documented. Cons: the file name itself doesn't say which profile. (b) Pros: matches the plan wording. Cons: churn for no behaviour change.
