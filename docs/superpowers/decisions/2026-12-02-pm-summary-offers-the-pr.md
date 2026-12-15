# The PM's final summary asks to open the PR instead of telling the owner to run it

- **Decision** — In `claude-plugin/pm.md` step 6, the summary's last lines changed from
  "Run `backroom-claude --open-pr <slug>` from the repo to push the branch and open the PR to dev. Merge it on GitHub, then say `promote`."
  to "Shall I push the branch and open the PR to dev? Once it is merged on GitHub, say `promote`."
  The plan's replacement paragraph (ask, run `--open-pr` on yes, hook asks for the push) is used word for word.
  `docs/usage.md` and `docs/setup.md` also say the installer's marketplace folder replaces the old `plugin/` folder
  and that the installer still writes nothing into `~/.claude` itself.
- **Context** — Task 6 Step 3 replaces only the paragraph after the summary. The summary's quoted last lines
  still told the owner to run the command, which contradicts the new paragraph (the PM asks, then runs it).
- **Options considered** — Leave the quote as is (the PM would tell the owner to run the command and then offer to
  run it). Or reword the quote to match the new flow.
- **Reasoning** — One message should not give two instructions. The reworded line is the smallest change that
  keeps the summary and the new paragraph consistent. No test checks the old quote.
- **Impact** — Prompt text only. The owner sees one question after the final review.
- **Next steps** — None. The final review may revert the wording if the owner prefers the old quote.
