---
name: record-clip
description: Records a video clip of a Klaku app on the phone or the desktop while it is used, for the user to watch, and takes frames out of it to look at. Use when asked to record, film or show a video of an app, or to see something the app does over time that klaku shot cannot catch.
---

# A clip of an app

A clip is for the user: what an app did, to watch. To see it yourself,
take frames out of it; a video cannot be read. For what you check while
working, `klaku shot --every <ms> --for <ms>` (or `klaku act … --every
--for`, from the moment of an action) is cheaper: the app's own windows,
taken in the app, at the moments chosen. A clip shows what those do not:
the whole screen (the system's bars, a keyboard, another app), at its own
frame rate.

## On the phone

1. Record, in the background, while the app is used:
   `adb shell screenrecord --time-limit <seconds> /sdcard/klaku-clip.mp4`
   (180 seconds at most). Run it as its own command in the background
   and `wait` for it; started in a subshell, it ends with that shell.
2. Use the app: `klaku act <app>@<serial> …`, or the user's own hands.
3. `adb pull /sdcard/klaku-clip.mp4 <scratchpad>/clip.mp4`, then
   `adb shell rm /sdcard/klaku-clip.mp4`.

`scrcpy --record <file>.mp4 --no-window` records from the computer
instead, with no time limit, until stopped.

## On the desktop

`klaku record <file>.webm --for <ms>`, in the background while the app is
used (`klaku record … &`, then `kill -INT $!` to end it early); it stops
at `--for` or at Ctrl+C, and prints where the clip is. `--area x,y,w,h`
records a part of the screen, in logical pixels (the clip is in the
screen's own, larger where the display is scaled). It asks GNOME Shell,
the one program that may record the screen under Wayland, so it works on
GNOME alone; GNOME shows its recording dot meanwhile. It records
everything on the screen, the terminal too: say so before recording what
the user may not want kept. A frame is written only when the screen
changes, so pick frames by number (`select=not(mod(n\,20))`), not by time.

## Looking at it

Frames out, then one strip to read at once:

    ffmpeg -loglevel error -i clip.mp4 -vf "fps=2,scale=-2:800" f%02d.png
    ffmpeg -loglevel error -i f%02d.png -filter_complex "scale=-2:400,tile=8x1" strip.png

More frames a second for a quick transition (`fps=10`, over a part of
the clip with `-ss <start> -t <length>`); a strip of more than 8 grows too
small to read, so make two. Say to the user where the clip is.
