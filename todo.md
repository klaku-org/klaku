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
- **Dies under X11 here.** With `GDK_BACKEND=x11`, the app exits within
  seconds with `GLXBadDrawable` or `BadAccess` (X errors from GTK/GLX).
  Seen as far back as 0c4f743, so not from the markdown or single-instance
  work; native Wayland runs fine. Find out whether it is this machine or the
  windowing API's X11 path.
- **macOS and Windows** still use system frames and system placement. Need
  their own `WindowPlatform`: frameless, `setFrame`/`SetWindowPos`, window
  level / `HWND_TOPMOST`; on macOS decide Spaces and Dock vs menu bar.

## Notes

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
    in `NoteBook` that survives renames.
  - Reference links (`[a][1]`), setext headings and indented code are read
    as plain text.
- **Undo after delete** rather than (or as well as) the confirm dialog.

## Riding on an experimental API

Flutter's windowing API is `@internal` and enabled by setting
`isWindowingEnabled` in `main()`. It can change in any release, patch versions
included; check it whenever the flake's Flutter moves.
