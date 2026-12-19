# Docs

Docs describe the code as it is now. When a change makes a README, a
`CLAUDE.md`, a `todo.md` or a doc comment wrong, fix it in the same
commit.

- A plan is deleted once it is done. Decisions from it that still hold
  move into the package's README; what is left to do moves into its
  `todo.md`.
- Each app's and package's `CHANGELOG.md` is written by `cog bump` from
  the commit messages (`cog.toml`), never by hand. A change that belongs
  in it is described in its commit message.
- A reference must resolve. A path in backticks exists, and a pointer
  like "tracked in X" points at a file that actually tracks it.
- The root README is for people, not agents: what the repo is, what each
  part is, and how to build, run and test it. Keep it current when an
  app or package is added or removed.
