# The launcher's off-dev message says `git checkout dev`

- **Decision** — `backroom-claude` refuses a checkout that is not on `dev` with
  "... run cd <repo> && git checkout dev, then start again", not with the
  plan's `git -C <repo> checkout dev`.
- **Context** — Task 11's test greps the output for `git checkout dev`, and the
  spec's failure table says the launcher "says to run `git checkout dev`". The
  plan's message text (`git -C $repo checkout dev`) does not contain that string,
  so the plan's test and message disagree.
- **Options considered** — Change the message to contain `git checkout dev`;
  change the test to match `checkout dev`.
- **Reasoning** — The spec names `git checkout dev` literally, so the message
  follows the spec and the test stays as the plan wrote it.
- **Impact** — A slightly longer message; same behaviour.
- **Next steps** — None.
