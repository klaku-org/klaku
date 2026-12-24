# Klaku Connect

**Klaku Connect**, the app that runs Klaku Connect's service on a phone
and shows it: this device's name, the devices paired with it and which
are online, a page for each (its last ping, and forgetting it, which
forgets this device there too), and pairing another (this device's
invitation as a QR code and as text, and a field for another's, or its
code scanned with the camera).

On Android, `ConnectService` (Kotlin) is a foreground service of the
connected-device type that loads the service from `connectd/android`
through `Native` and starts it; `StartAtBoot` starts it when the phone
does. Gradle builds the Rust with `cargo ndk` before each build (the
flake's shell has it), for arm64, armv7 and x86_64. `Native.isKlakuApp`
is how the service checks an app connecting to its socket: signed with
the same key, and named in the manifest's `<queries>`. On the desktop the
app shows the `klaku-connect` daemon, started on its own.

The screens talk to the service through `packages/klaku_connect`, made
per platform in `lib/src/data/services/native_environment.dart`; one view
model (`lib/src/ui/connect_view_model.dart`) serves every screen, and
raises notices, such as a device that forgot this one (`ConnectNotice`,
sealed), which the devices page words and shows as toasts. Its words are
`lib/l10n`'s ARB files, English and German, generated into
`lib/src/l10n/generated` by `flutter gen-l10n` (`l10n.yaml`) and read
through `stringsOf`; what the screens show is values (`lib/src/domain`:
a ping's result, how the service runs, why the camera cannot scan),
worded by the views. The
camera is the environment's `scanner`: on Android
`lib/src/data/services/camera_scanner.dart`, on `mobile_scanner`; the
desktop has none, which leaves scanning out. Tests use
`test/fake_connect.dart`, a service in memory and a camera that reads
the codes it is given. Run with
`klaku dev run connect` (with `klaku connect serve` running), or on the phone through the
`phone-deploy` skill. Open work in `apps/connect/todo.md`.
