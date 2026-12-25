# Merge origin/dev: keep flow's wording, count nine commands

- **Decision** — In the merge of `origin/dev` (kit-flow landed), the README
  kit sentence lists the original eight commands in order, then keeps both
  sides' added sentences (tend's "Ship runs tend, ..." and flow's
  "`/backroom:flow` runs the steps ..."). `tests/test_install.sh` expects the
  sorted union `build design e2e flow init plan review ship tend` and its
  message now says "nine kit commands". Flow's own "next step is
  `/backroom:ship <slug>`" lines stay as they are.
- **Context** — Task 6 says to keep both sides and make the message count
  correctly. The plan does not say where flow's sentence goes in the README or
  whether flow.md needs changes for ship now running tend.
- **Options considered** — (a) Put `/backroom:flow` in the command list.
  (b) Keep it as a separate sentence. (c) Edit flow.md to mention tend.
- **Reasoning** — (b) keeps flow's wording exactly, as dev wrote it. flow.md
  only names ship as the owner's next step after a PASS, which is still true:
  ship now runs tend after it. `docs/usage.md`'s flow text agrees. No drift, so
  no edit (c).
- **Impact** — No behaviour change. Wording only.
- **Next steps** — Reviewer checks the merge in the final review.
