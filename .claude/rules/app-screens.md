---
paths:
  - "apps/*/lib/src/ui/**"
  - "apps/*/lib/views.dart"
  - "packages/klaku_ui/widgetbook/lib/apps/**"
---

# An app's screens

Each screen is a view the Widgetbook can draw from values, and a page that
runs it (see `CLAUDE.md`). A new screen, or a new state of one:

1. `<screen>_view.dart`: draws from values and `on…` callbacks alone; a null
   callback leaves its command out. Many values go in an immutable
   `<screen>_state.dart`, which the view model gives as `state`. What is
   the view's own (focus, a menu open, a field's controller where nothing
   else edits it) stays in the view.
2. `<screen>_page.dart`: thin. A `ListenableBuilder` over the view model,
   handing the view its state and callbacks; the platform (clipboard,
   dialogs over services, the window) is wired here, not in the view.
3. Export the view, its state and the domain types a story needs from the
   app's `lib/views.dart`. `test/layering_test.dart` fails a view that
   reaches a view model, a page, `data/` or the platform.
4. A story in `packages/klaku_ui/widgetbook/lib/apps/<app>.dart`, a
   `WidgetbookComponent` named for the view with a use case per state,
   framed at the window's or phone's size (`framed`, `ignore` from
   `frame.dart`); its paths in `widgetbook/test/widgetbook_test.dart`.
   `widgetbook/test/apps_test.dart` fails a view with no story.
5. A change in look: `flutter test --update-goldens` in the app and look
   at `test/screens/`.

A service that differs by platform is a field on the app's `Environment`
(`lib/src/data/services/environment.dart`), given by each platform's
factory, never chosen inside a view model or view.
