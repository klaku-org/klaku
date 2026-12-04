# Klaku Notes

Desktop sticky notes (Flutter, one window per note) and a Chrome extension
that puts notes on web pages (the same note UI, drawn by
`flutter-remote-embedder`). Open work is in `todo.md`.

## Layout

- `lib/src/domain`: the immutable `Note`, `NoteColor`, `NoteEdge`, and the
  markdown parser (`markdown/`), whose nodes know their source offsets.
- `lib/src/data/services`: I/O with no rules: `NoteFiles` (disk),
  `ExtensionStorage` (service worker), `Gtk` and `WindowPlatform`.
- `lib/src/data/repositories`: `NoteStore` (desktop) and `ExtensionNoteBook`,
  both a `NoteBook`; they hold the rules about notes (settling writes, empty
  notes not kept).
- `lib/src/ui/<feature>`: a view and its `ChangeNotifier` view model. Window
  lifecycle is `NotesAppViewModel`; views take their view model in.

## Running

- Desktop: `klaku-notes-run` (`GDK_BACKEND=x11 klaku-notes-run` to keep window positions).
- Extension: `klaku-notes-extension` builds `build/extension`.
- Tests: `flutter test`; `flutter analyze`.
- remote_embedder is pinned to a commit of
  github.com/willmartian/flutter-remote-embedder. To change both at once,
  add a `pubspec_overrides.yaml` (gitignored) pointing `remote_embedder` at
  `../flutter-remote-embedder/packages/remote_embedder`, then move the pin.

## Driving the extension

The `klaku-chromium` MCP server (`.mcp.json`, config in
`tool/playwright-mcp.json`) opens a visible Chromium with `build/extension`
loaded and its own profile in `build/chromium-profile`.

- After `klaku-notes-extension`, reload rather than restart the browser:
  `browser_run_code_unsafe` with the service worker calling
  `chrome.runtime.reload()`, then reload the page.
- Content scripts only run on http(s) pages. Serve test pages with Node's
  `http` module; there is no Python on this machine.
- The service worker and the offscreen engine are not tabs. Reach them from
  `browser_run_code_unsafe`: `page.context().serviceWorkers()`, and a CDP
  session (`Target.getTargets`, `Target.attachToTarget` with `flatten: false`)
  for the offscreen document's console and `Runtime.evaluate`.
- Without the `tabs` permission the worker cannot see tab URLs; to add a note
  from code, send `{type: "sticky:add-here"}` to every tab.
