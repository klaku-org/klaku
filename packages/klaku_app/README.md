# klaku_app

Every Klaku app's root, `KlakuApp`: the design system's `KApp`, with what a
Klaku app has that the design system does not do itself.

- **Open to agents** by its `id` (`calculator`): `KlakuAgent.listen`, when
  the app is started with `KLAKU_AGENT=1`.
- **In the system's accent**: the XDG desktop portal's `accent-color` on
  Linux, read over the session bus and followed as it changes; Android 12's
  palette, read by this package's plugin each time the app comes to the
  front. Klaku blue where the system has none, and an app's own `accent`
  over either. The design system holds any accent to its contrast.
- **At the system's contrast**: the portal's `contrast` on Linux; Flutter
  tells the rest.
- **What an app keeps**: `JsonFile`, a settings or layout file read
  leniently and written atomically (`writeAtomically`), and `configHome`,
  the XDG config folder; `FolderLayout`, what a folder keeps about its
  files in its hidden `.layout.json` (each tile's size, colour and place),
  shared by every app that shows them and written by `FolderLayoutFile` as
  a change to the file as it is then; `AskForAccess`, a screen asking for an access
  until the system gives it, checked again as the app resumes.

Nothing is read under `flutter test`; a test gives `KlakuApp` an
`AppearanceSource` of its own. `test/app_test.dart` reads a portal over a
real bus, in process.

The plugin still applies the Kotlin Gradle plugin, as the apps do
(`android.builtInKotlin=false`, from Flutter's template): Flutter warns that
a future release will want built-in Kotlin, which means the apps and this
plugin moving together, the plugin dropping `kotlin-android`.
