---
name: new-app
description: Makes a new Klaku app in the workspace, from its id and title, with its spec, environment, a first screen, its words in English and German, its tests, a Widgetbook story and its runners, then says what is left. Use when asked to start, add or create a new Klaku app.
---

# A new app

1. From the repository's root:
   `dart tool/new_app.dart <id> "<Title>" [--android] [--web]`. `<id>` is
   lowercase (`notes`), the title the app's name (`"Klaku Notes"`). It
   writes `apps/<id>`, a story in the Widgetbook, and the app in the root
   `pubspec.yaml` and `cog.toml`, then makes the runners with `flutter
   create` (Linux always).
2. From `apps/<id>`: `flutter test --update-goldens`, then look at
   `test/screens/` with the `golden-review` skill, and `flutter test`.
   From the root, `flutter analyze`; from `packages/klaku_ui/widgetbook`,
   `flutter test`.
3. Add the app to the root `CLAUDE.md`'s list of apps and to the root
   `README.md`, each a line saying what it is.
4. Tell the person what is left that is theirs to choose: its icon, what it
   does beyond the generated screen (`apps/<id>/todo.md`), and, with an
   Android runner, its signing.

The generated app is the shape every app has; the `new-screen` skill adds
its next screens. `packages/klaku_app/test/new_app_test.dart` checks the
generator (`flutter test --tags slow` there makes a whole app and tests it).
