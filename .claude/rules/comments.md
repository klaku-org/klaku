# Comments and docs

Write doc comments and comments in plain, conventional English, the way
most engineers would expect to read them: full sentences with ordinary
word order, no riddle-like compression, and no em-dash asides.

A doc comment says what the name and type do not. A comment that only restates the declaration ("The panel's height." over `panelHeight`) is left out. Document a field once, where it is defined; a getter or a state class that mirrors it links to it instead of repeating it.


## Rust

Every Rust `unsafe` block or impl has a `// SAFETY:` comment that says
why it is sound, and every `unsafe fn` a `# Safety` section saying what
the caller must guarantee. Clippy checks that the comment exists, not
that it is true, so check the claim against the code: writing these down
is how this repo found a use-after-free.

## Context leakage

Sometimes, when a design is inspired by another product, a comment will say "like X" or "inspired by Y". This is context leakage: the comment is about the session that produced the code, not about the code itself. Avoid it: the code should stand on its own, and the session's context is not part of the repository.

Products worth comparing against as a whole, kept for later decisions, go
in a `prior-art.md` beside the part they are about (such as
`apps/desktop/prior-art.md`), and nowhere else in the repository.

A comment says what the code does and why, in its own terms: the reason
behind the design ("the window's top is one line, so the chrome takes no
room from the page"), not where the idea came from. If the reason only
exists as "another app does it", leave the comment out.
