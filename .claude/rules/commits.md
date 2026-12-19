# Commits

One concern per commit: a feature, a fix and a refactor are separate
commits, even when made in one session. Mechanical changes (formatting,
renames, a regenerated file) go in their own commit, so the meaningful
diffs stay reviewable; a whole-repo reformat is also listed in
`.git-blame-ignore-revs`.

Keep commits small enough to review. A feature that runs to thousands of
lines is split into steps that each build and pass the tests.

This is about how work is split once committing. When to commit is
unchanged: while iterating, wait until asked.

## Messages

Messages are conventional commits: `type(scope): subject`, and
`.githooks/commit-msg` rejects any other.

- The type is `feat`, `fix`, `refactor`, `perf`, `docs`, `test`,
  `build`, `ci`, `style`, `chore` or `revert`.
- The scope is the part changed, named as its folder: an app
  (`notes`), a package (`klaku_ui`), `compositor`, `widgetbook` or
  `site`. A change across several parts takes no scope. The list is
  `scopes` in `cog.toml`; a new app or package is added there.
- A change that breaks what depends on it has a `!` after the scope.
  Before 1.0 that bumps the minor version, so breaking changes are
  expected and cheap.
- A message is also the changelog entry: `cog bump` builds each
  package's `CHANGELOG.md` from the subjects of the commits that touched
  it, so write the subject for someone reading that.
- Git's own revert message does not pass; write it as
  `revert(scope): subject`.
