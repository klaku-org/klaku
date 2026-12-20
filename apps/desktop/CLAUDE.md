# Klaku Desktop

**Klaku Desktop**, the shell the compositor
(`compositor/`) draws: the desk with its windows, a title bar and caption
buttons over each that does not draw its own, grips to resize by, popups
placed against their parents, and the panel along the foot with the
windows and the time. `lib/src/domain` has what the compositor reports
(`Client`, `Popup`) and the window manager as plain state (`Desk`);
`lib/src/data/services` where windows come from (`WindowSource`): the
compositor's API (`CompositorSource`, over `lib/src/rust/`, generated
from `compositor/src/api.rs`) when `KLAKU_COMPOSITOR=1`, or
invented windows (`InventedSource`), chosen in `native_environment.dart`;
or, in a web page, Klaku's apps hosted as widgets in the shell's own tree
(`HostedSource`, opened in `main_web.dart` through `runWebDesktop`), each
app's root (`KlakuCalculatorApp`, `KlakuFilesApp`) given an `AppWindow`
that hands its moves, resizes and closing to the desk, or, for an app that
opens windows of its own (Notes, a window a note), a `WindowPlatform`
(`HostedSource.platform`), its root built out of sight (`run`, `host`)
and each of its windows one of the desk's. Both web entries open Files and
Notes over one in-memory home (`openFilesAndNotes`, `src/web_apps.dart`),
Files opening notes in Notes: `main_web.dart` with the Calculator too,
`main_web_notes.dart` on `~/Notes`, Notes' demo on klaku.org;
`lib/src/ui/desktop` the page, the view and the view model, which holds a
window being moved or resized. The view shows where each content was
painted (`onContent`), which the compositor routes input by.

Run in the compositor with `klaku-desktop-run` (hot reload attached), on
its own over invented windows with `flutter run -d linux` here, or in a
browser with `klaku-desktop-web` (`lib/main_web.dart` served at
localhost:8090, or on `KLAKU_WEB_PORT`; `npm run demo:desktop` in `site`
builds it into the site). The plan for the MVP is `plan.md`; open work in
`todo.md`, where the next work is the path to using the desktop day to
day, scaling first. Other desktops to compare against are in
`prior-art.md`.

A basic a desktop is expected to have (a cursor, keys, menus, resizing
from a window's own edge) is a bug when it is missing, not a feature to
propose. Check a change in the running nested desktop, driving it through
the input socket (`$XDG_RUNTIME_DIR/klaku/input`) and looking at it with
the klaku MCP's screenshots, not with tests alone.
