---
name: golden-review
description: Writes Klaku's golden images again after a change in look and looks at every one that changed, light and dark, before it is kept. Use after any change to klaku_ui, klaku_window, an app's views or theme, or when a golden test fails.
---

# Goldens after a change in look

The goldens are pictures of what things look like: `klaku_ui`'s sheets in
`packages/klaku_ui/test/goldens/` (every component in every state, light,
dark, touch and right to left), and each app's screens in
`apps/<app>/test/screens/` (`test/screens_test.dart`, light and dark). A
golden written again is only kept once it has been looked at.

1. Which goldens a change reaches: `klaku_ui` or `klaku_window` reach
   every app's and `klaku_ui`'s own; an app's views or theme, that app's.
2. Run them as they are first, so the failures show what moved: `flutter
   test` in `packages/klaku_ui`,
   `flutter test test/screens_test.dart` in an app. A failing golden leaves
   its master, test image and diffs in `test/failures/` (not kept in git).
   None failing where a change was meant to show: the change did not reach
   them, or no golden covers it; say which.
3. `flutter test --update-goldens` on the same files.
4. Look at every changed image: `git status --short '*.png'`, then Read
   each one, and its old self (`git show HEAD:<path>` into the
   scratchpad) beside it. Check what was meant to
   change did, and nothing else did: spacing, colour in both brightnesses,
   text cut off, right to left mirrored.
5. Name for the user each image that changed and what changed in it, and
   anything that changed unasked. Do not keep a golden that shows a
   regression; fix the cause and go again from 2.
