# Todo

## First version

- **Draw start at once.** Measured on an LG G7 (Android 10, 2018), release
  build, 2026-12-09: a cold start shows in about 1.05 s (first frame 921 ms
  after the activity was made), and the 62 apps are ready some 2 s after
  that, every icon drawn to a PNG first; start shows no tiles till then.
  Keep the apps and their icons in a file, draw from it at once, and read
  them again behind it. Judge the warm start (Home pressed, the launcher
  already running) by hand; it is the usual one.
- **One-colour icons** come only from Android 13; the G7 has none (0 of 62),
  so every icon shows as it ships. Look at a tinted start on a newer phone.
- **The status bar and edge to edge** on a phone: the bar's icons on a dark
  theme, and drawing under the bars.
- **Arranging on the phone.** Start is arranged as Metro's was (hold, drag,
  holes kept); judge on the G7 by hand how long the hold is
  (`KTileBoard.hold`, 400 ms), the rest before others make way (`settle`,
  120 ms), the glide, and the scroll at the edges.
- **Work profile**: `LauncherApps` gives a work profile's apps too; a
  "work" pivot.
- **An icon** of its own, and a page on klaku.org.

## Later

- **Live tiles** where the launcher has the data itself: the calendar's next
  thing, what is playing (a media session), notification counts, Klaku's
  own apps.
- **Search across more than apps**: people, notes, settings, a sum.
- **People**, the third pivot.
