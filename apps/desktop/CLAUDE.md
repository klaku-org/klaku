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
app built from its spec (`HostedApp.fromSpec`, on the desktop's platform
made its own) and given an `AppWindow` that hands its moves, resizes and
closing to the desk. `main_web.dart` opens Files, over an in-memory home,
and the Calculator; the spec is `lib/desktop.dart`, whose environment is
`native_environment.dart`, or `web_environment.dart` on the web;
`lib/src/ui/desktop` the page, the view and the view model, which holds a
window being moved or resized. The view shows where each content was
painted (`onContent`), which the compositor routes input by.

Run in the compositor with `klaku dev desktop` (hot reload attached), on
its own over invented windows with `flutter run -d linux` here, or in a
browser with `klaku dev web` (`lib/main_web.dart` served at
localhost:8090, or on `KLAKU_WEB_PORT`; `npm run demo:desktop` in `site`
builds it into the site). The same web build is web.klaku.org, which
Netlify builds from `netlify.toml` here, as a site of its own. The plan for the MVP is `plan.md`; open work in
`todo.md`, where the next work is the path to using the desktop day to
day, scaling first. Other desktops to compare against are in
`prior-art.md`.

A basic a desktop is expected to have (a cursor, keys, menus, resizing
from a window's own edge) is a bug when it is missing, not a feature to
propose. Check a change in the running nested desktop, driving it through
the input socket (`$XDG_RUNTIME_DIR/klaku/input`) and looking at it with
the klaku MCP's screenshots, not with tests alone.
