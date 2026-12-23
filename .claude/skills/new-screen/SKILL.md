---
name: new-screen
description: Adds a screen to a Klaku app, or a new state of one, split into a view drawn from values, a thin page, an export for the Widgetbook and a story there. Use when making or reshaping anything under an app's lib/src/ui, its lib/views.dart, or the Widgetbook's apps folder.
---

# A screen, or a state of one

Each screen is a view the Widgetbook can draw from values, and a page that
runs it (see the root `CLAUDE.md`). A new screen, or a new state of one:

1. `<screen>_view.dart`: draws from values and `on…` callbacks alone; a null
   callback leaves its command out. Many values go in an immutable
   `<screen>_state.dart`, which the view model gives as `state`. What is
   the view's own (focus, a menu open, a field's controller where nothing
   else edits it) stays in the view. It draws with `klaku_ui` alone; a
   piece the design system lacks is added there, not made in the app. Its
   words are messages in the app's `lib/l10n` ARB files, English and
   German both, read through `stringsOf(context)` (`flutter gen-l10n`
   after changing them); a view model hands it values (a sealed notice, a
   reason), never sentences.
2. `<screen>_page.dart`: thin. A `ViewModelScope` (`klaku_app`) over the
   view model, a `KViewModel`, handing the view its state and callbacks:
   `ViewModelScope(create: …)` where the page owns the view model (it is
   made, started and disposed with the page), `.value` where `main`, a
   host or the page beneath owns it. Its notices, a sealed type of the
   app's own, become toasts through `toast:`, the notice's type written on
   its parameter. Work in progress is the view model's `run` and
   `running`, not flags of its own. The platform (clipboard, dialogs over
   services, the window) is wired here, not in the view.
3. Export the view, its state and the domain types a story needs from the
   app's `lib/views.dart`. `test/layering_test.dart` fails a view that
   reaches a view model, a page, `data/` or the platform.
4. A story in `packages/klaku_ui/widgetbook/lib/apps/<app>.dart`, a
   `WidgetbookComponent` named for the view with a use case per state,
   framed at the window's or phone's size (`framed`, `ignore` from
   `frame.dart`); its paths in `widgetbook/test/widgetbook_test.dart`.
   `widgetbook/test/apps_test.dart` fails a view with no story.
5. What the screen can do, by name, as its view model's `commands`
   (`AppCommand`: an id, a description for agents, typed arguments, the
   schema of its answer, what it does to the world, keys), and each row
   that shows one of the app's things tagged `<kind>:<id>` as its
   semantic identifier, the id a command takes (`EntityArg`).
6. The screen in the app's `test/screens_test.dart`, light and dark, and
   in its `test/agent_test.dart` (`expectAgentReady`: everything pressable
   labelled, every field focusable, no name twice; `expectCommands`: each
   command called once, its answer what it says).
7. A change in look: the `golden-review` skill.

A service that differs by platform is a field on the app's `Environment`
(`lib/src/data/services/environment.dart`), given by each platform's
factory, never chosen inside a view model or view.

Then, from the app and from `packages/klaku_ui/widgetbook`: `flutter
analyze` and `flutter test`.
