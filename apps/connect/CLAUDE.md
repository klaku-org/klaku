# Klaku Connect

**Klaku Connect**, the app that runs Klaku Connect's service on a phone
and shows it: this device's name, the devices paired with it and which
are online, a ping on pressing one, and pairing another (this device's
invitation as a QR code and as text, and a field for another's).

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
model (`lib/src/ui/connect_view_model.dart`) serves both screens. Tests
use `test/fake_connect.dart`, a service in memory. Run with
`klaku-connect-run` (with a daemon running), or on the phone through the
`phone-deploy` skill. Open work in `apps/connect/todo.md`.
