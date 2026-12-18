# Klaku Desktop

**Klaku Desktop**, the shell the compositor
(`compositor/`) draws: the desk with its windows, a title bar and caption
buttons over each that does not draw its own, grips to resize by, popups
placed against their parents, and the panel along the foot with the
windows and the time. `lib/src/domain` has what the compositor reports
(`Client`, `Popup`) and the window manager as plain state (`Desk`);
`lib/src/data/services` where windows come from (`WindowSource`): the
compositor's channels (`CompositorSource`) when `KLAKU_COMPOSITOR=1`, or
invented windows (`InventedSource`), chosen in `native_environment.dart`;
`lib/src/ui/desktop` the page, the view and the view model, which holds
a window being moved or resized. The view shows where each content was
painted (`onContent`), which the compositor routes input by.

Run in the compositor with `klaku-desktop-run` (hot reload attached), or on
its own over invented windows with `flutter run -d linux` here. The plan
for the MVP is `plan.md`; open work in `todo.md`.
