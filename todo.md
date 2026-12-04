# Todo

## Placement

- **GNOME Wayland positions.** A client cannot read or set its position, so
  notes reopen at the right size but wherever GNOME puts them. Plan: a small
  GNOME Shell extension the app talks to over D-Bus (move, report position,
  keep on top), as another `WindowPlatform`.
- **KDE.** Same job through a KWin script loaded at runtime over D-Bus
  (`org.kde.kwin.Scripting`); nothing for the user to install.
- **COSMIC / wlroots.** Layer-shell via `gtk-layer-shell`, which has to be set
  up before the window is shown — same timing problem as the titlebar below.
  Sway, Hyprland and niri could use their IPC instead.
- **Saved positions on screens that are gone.** Clamp a note back onto a
  monitor that exists; handle mixed DPI.
- **Always on top**, per note, once a backend can do it.

## Windows

- **Frameless on KDE and COSMIC.** `set_decorated(false)` alone gets a
  server-side title bar there. The fix is an empty GTK title bar
  (`gtk_window_set_titlebar` with an empty `GtkFixed`), which must go in
  before the window is realized — and `RegularWindowControllerLinux` realizes
  in its constructor. Needs a different way of creating note windows.
- **GObject criticals.** Each window logs `invalid (NULL) pointer instance` /
  `g_signal_connect_object` assertion from inside Flutter's window setup.
  Harmless so far; find out where.
- **Raising an open note** on Wayland may only flag it as wanting attention
  rather than focus it, without an `xdg_activation_v1` token.
- **Single instance.** Launching the app a second time starts a second
  process over the same notes.
- **macOS and Windows** still use system frames and system placement. Need
  their own `WindowPlatform`: frameless, `setFrame`/`SetWindowPos`, window
  level / `HWND_TOPMOST`; on macOS decide Spaces and Dock vs menu bar.

## Notes

- **Watch `~/Notes`.** Edits made outside the app show up only after a
  restart. Watch the folder, settle events, and let unsaved keystrokes win
  over the disk.
- **Markdown, next steps.** Notes are markdown, drawn as Obsidian's live
  preview: markers are drawn at no size except around the caret
  (`lib/src/domain/markdown`, `ui/core/markdown_spans.dart`), so the `.txt`
  stays exactly what was typed. A `-` is drawn as a dot and `[ ]` as a
  checkbox you can tick, each a widget standing in for one character. Ctrl+B /
  Ctrl+I wrap the selection; Enter carries a list or quote on. Still to do:
  - Tab / Shift+Tab to indent and outdent a list item.
  - Draw blocks the caret is not in as widgets (tables as grids, images),
    the block holding the caret staying editable source, as Obsidian does.
  - `[[wiki links]]` and backlinks: an inline node, then an index of titles
    in `NoteBook` that survives renames; page notes are a separate set.
  - Monospace in page notes: CanvasKit cannot use system fonts, so code and
    tables may need a bundled mono font. Not checked in Chromium yet.
  - Reference links (`[a][1]`), setext headings and indented code are read
    as plain text.
- **Undo after delete** rather than (or as well as) the confirm dialog.

## Browser extension

- **Chrome only.** The engine lives in an offscreen document, which Firefox
  and Safari do not have; remote_embedder plans a background-page host for
  Firefox.
- **Page notes are their own set** (`chrome.storage.local`, `note:<id>` for
  place and `text:<id>` for words). The desktop list should show them later,
  through a native messaging host; ids already match the desktop's format.
- **No index of page notes.** A note is only found by going back to its page.
  A popup listing them, by page, is the obvious next surface.
- **Anchoring.** Notes sit at document coordinates on `origin + path`, so a
  responsive layout or a changed page can leave one beside the wrong thing,
  and pages differing only by query string share notes. Anchoring to an
  element would fix the first.
- **Notes can be dragged partly off the right or bottom of a page,** and a
  site's own top-most overlays can still cover them.
- **Commands show on hover only** on a page: a frame cannot tell the engine it
  has focus, so `PageNoteHost.isActive` is always false.
- **No IME composition and no screen reader** in page notes: each is a bitmap
  of the engine view (remote_embedder limits).
- **Checked in headless Chromium only.** Adding, typing, moving, resizing from
  every edge and reloading were driven end to end there; pointer routing in a
  real Chrome window has not been tried by hand.
- **Cost per note grows faster than the number of notes.** Measured in
  headless Chromium (software rendering, so absolute numbers run high; the
  trend is the point), CPU as % of one core across all of Chromium:

  | Notes | All shown | Idle | Typing in one |
  |---|---|---|---|
  | 1 | 0.8 s | 19% | 98% |
  | 5 | 1.0 s | 52% | 214% |
  | 15 | 1.8 s | 119% | 253% |
  | 30 | 3.8 s | 182% | 245% |

  The fixes are all in remote_embedder, in this order:
  1. **Stop polling when idle.** Every `<remote-flutter-view>` pulls a frame on
     every animation frame forever, which is the whole idle cost. The engine
     should say when a view has new pixels, and the element pull only then.
  2. **A channel per element.** Everything goes over one `BroadcastChannel`,
     so each message reaches every note's frame (about N² deliveries) and
     bitmaps are copied to every listener. Give each element its own
     `MessagePort` and transfer bitmaps to the one that asked.
  3. **Pause notes scrolled out of view.** Elements pause only when their tab
     is hidden; an `IntersectionObserver` should pause them off screen too.
  4. **Capture only the view that drew.** Any engine frame re-captures every
     view, and the 150 ms settle window is global, so typing in one note
     re-captures all of them. Needs per-view change tracking (watching each
     view's canvases rather than the shared frame counter); the hardest of the
     four, so do it once the first three are measured.

  Re-run the benchmark after each (the harness drove N notes on one page and
  summed Chromium's CPU from `/proc`).

## Riding on an experimental API

Flutter's windowing API is `@internal` and enabled by setting
`isWindowingEnabled` in `main()`. It can change in any release, patch versions
included; check it whenever the flake's Flutter moves.
