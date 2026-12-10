# Todo

## First version

- **Keep the tape.** It is lost on quit. Keep it as a file beside Notes'
  settings (`klaku/calculator`), and say on the tape how long ago each sum
  was (`KTimeAgo`).
- **A tape row's menu.** Copy the answer, copy the sum, remove the row.
- **Up and Down** in the field to step back through the tape's sums.
- **Copy with nothing selected.** Ctrl C in the field copies the answer
  when no text is selected.
- **The operator keys** (`÷ × −`) look thin at the title weight; try them a
  weight heavier.
- **The keypad in the dark**: digits and the other functions are nearly one
  shade, the dark sunken surface and canvas being close; a design system
  answer (a lighter dark `canvas`), not one here.
- **Dark and touch** not yet looked at on a device; add goldens once the
  look settles.
- **Packaging, the icon, a page on klaku.org.**

## Later

- **Scientific:** powers, roots, trig, logs, π and e. Irrational results
  need a precision rule; `Exact` holds only rationals.
- **Locales:** a comma for the decimal point, other groupings.

## Window

- **KDE and COSMIC** answer `set_decorated(false)` with a title bar of their
  own, as Notes' `todo.md` says. The runner makes the window, so it can put
  in an empty GTK title bar before the window is realized, which Notes
  cannot; try it there, and on GNOME check it draws nothing.
