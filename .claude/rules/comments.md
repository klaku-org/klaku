# Comments and docs

Prior art is context for working, not content for the repository. When a
conversation looks at another product to decide a layout or a behaviour,
that reference stays in the conversation. It does not go into code
comments, doc comments, READMEs, Widgetbook stories, tests, todo files or
commit messages. Naming another product in source as the origin of a
design is context leaking from the session into the code.

A comment says what the code does and why, in its own terms: the reason
behind the design ("the window's top is one line, so the chrome takes no
room from the page"), not where the idea came from. If the reason only
exists as "another app does it", leave the comment out.

The exception is when another product is an actual constraint the code
must meet, not an inspiration: interoperating with it, its file formats,
a spec, or a store's policy. Name it then, because the code is wrong
without it.

A design's source belongs in the design itself (a canvas, a board); a todo
can point to that instead of to the product.

Products worth comparing against as a whole, kept for later decisions, go
in a `prior-art.md` beside the part they are about (such as
`apps/desktop/prior-art.md`), and nowhere else in the repository.

## Voice

Write doc comments and comments in plain, conventional English, the way
most engineers would expect to read them: full sentences with ordinary
word order, no riddle-like compression, and no em-dash asides.

A doc comment says what the name and type do not: units, what null
means, ordering, ownership, side effects, and why the code is the way it
is. A comment that only restates the declaration ("The panel's height."
over `panelHeight`) is left out. Document a field once, where it is
defined; a getter or a state class that mirrors it links to it instead of
repeating it.

Every Rust `unsafe` block or impl has a `// SAFETY:` comment that says
why it is sound, and every `unsafe fn` a `# Safety` section saying what
the caller must guarantee. Clippy checks that the comment exists, not
that it is true, so check the claim against the code: writing these down
is how this repo found a use-after-free.
