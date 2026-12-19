# klaku_window

The frame a **frameless window** draws for itself,
for every app: `AppScreen`, a screen given its parts once and laid out by
input (a finger: the title's line and search and make at the foot; a
pointer: one bar) and by width (under 600, 600 to 1024, over), which
draws Notes' list and settings, Files' folders on a phone and in a
window, and the keyboard app's settings and words; `WindowTitle`
(a header the window moves by, its close last), `WindowBar`,
`ResizeFrame` and `WindowEdge`, and `AppWindow`, the
one window of an app that has one (frameless on Linux, where its runner
opens it undecorated), and `WindowPlatform`, where an app that
opens many windows, Notes one a note, gets them (`PlatformWindow`), in
`klaku_window.dart`, which runs anywhere; and
`gtk.dart`, the GTK calls behind them over `dart:ffi`, for the desktop
alone. On Linux it is an FFI plugin too: `linux/see_through.cc` makes a
window see-through where the compositor blurs behind it (Wayland's
ext-background-effect-v1, its client code `wayland-scanner`'s), for
`KlakuApp(seeThrough: true)`, a sidebar frosted over the desktop.
