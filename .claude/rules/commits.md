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
