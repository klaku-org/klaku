---
name: phone-deploy
description: Builds Klaku's Android apps (Calculator, Connect, Files, Keyboard) as release builds and installs them on the phone on USB, keeping their data. Use when asked to put, load or install builds on the phone.
---

# The apps on the phone

The phone keeps what the apps learned: Files' home and its tiles, the
keyboard's words and its choice as the input method, Files' storage
permission. An install that uninstalls first loses all of it.

**Never `flutter install`, or `adb uninstall`**: they wipe the app's data.
Always `adb install -r`, which replaces the app and keeps it.

1. `adb devices -l`: a phone listed as `device`. None, or `unauthorized`:
   ask the user to plug it in and allow USB debugging; stop.
2. Which apps: those asked for, or else every app whose build is older
   than the last change to it or to what it uses
   (`ls -l apps/*/build/app/outputs/flutter-apk/app-release.apk` against
   `git log -1 --format=%ci -- apps/<app> packages pubspec.lock`). A change
   to `packages/` reaches every app, and one to `connectd/` reaches
   Connect. Unsure: build all four.
3. Build each, from `apps/<app>`: `flutter build apk --release`.
4. Install each: `adb install -r
   apps/<app>/build/app/outputs/flutter-apk/app-release.apk`. A signature
   mismatch (`INSTALL_FAILED_UPDATE_INCOMPATIBLE`) means the phone's copy
   was signed by another key: stop and ask; do not uninstall to get past it.
5. Say which apps were built from which commit, and that they installed.
6. To see or check them there: `adb shell setprop debug.klaku.agent 1`,
   then start the app again; `klaku tree`, `klaku shot` and `klaku act`
   reach it as `<app>@<serial>` (see `packages/klaku_agent`).

If an app's data was ever lost, it is put back so:

- Keyboard: `adb shell ime enable org.klaku.keyboard/.KeyboardService`,
  then `adb shell ime set org.klaku.keyboard/.KeyboardService`.
- Files as home: `adb shell cmd package set-home-activity
  org.klaku.files/.HomeActivity`.
- Files' storage: all-files access, given from the app on first
  start (`adb shell appops set org.klaku.files MANAGE_EXTERNAL_STORAGE
  allow` on Android 11 and later; `adb shell pm grant org.klaku.files
  android.permission.READ_EXTERNAL_STORAGE` and `WRITE_EXTERNAL_STORAGE`
  before).
