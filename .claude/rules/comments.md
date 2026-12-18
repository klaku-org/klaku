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
