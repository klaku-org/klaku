# connectd

**Klaku Connect**'s service, in Rust: one Iroh endpoint per device,
which every Klaku app on the device shares. It holds the device's key,
the devices it has paired with and which of them are online, and hands
each incoming connection to whatever handles its protocol. Apps never
link Iroh; they reach the service over a local socket. Why it is
built as it is, in `README.md`; open decisions in `todo.md`.

A Cargo workspace of its own. `core` is the `klaku_connectd` library,
which knows nothing of Android or Flutter. Its interface is `Service`
(`src/service.rs`), and `socket` (`src/socket.rs`), which serves it to
apps: JSON lines on a control connection, and a connection of its own
for each stream, its wire format in the module's doc comment.

- `identity.rs`: the device key in the state folder, owner-only.
- `store.rs`: the paired devices and settings, in SQLite (Diesel, with
  `migrations/`).
- `pairing.rs`: invitations, each a ticket with a one-time secret that
  expires, on `klaku/pair/1`.
- `presence.rs`: a connection held open to each paired device, on
  `klaku/presence/1`, which is what "online" means, and how a
  device learns it has been forgotten: told "not paired" by one it is
  paired with.
- `ping.rs`: a timed echo to a paired device, on `klaku/ping/1`.
- `streams.rs`: streams between apps on paired devices, all on
  `klaku/stream/1`, each opening with a header naming its app and
  protocol.
- `relays.rs`: n0's relays and name servers, or none for tests.

`daemon` is the `klaku-connect` binary: `serve` runs the service on the
desktop, its socket in `$XDG_RUNTIME_DIR/klaku/connect` and its state in
`$XDG_DATA_HOME/klaku/connect`, and `whoami`, `name`, `invite`, `pair`,
`devices`, `ping` and `forget` use a running one through its socket, as an app
would. `daemon/klaku-connect.service` is its systemd user unit. Two on
one machine, for trying pairing by hand: `cargo run -- --socket a.sock
serve --state a`, and the same with `b`, then the commands with the
same `--socket`.

`android` is the `klaku_connectd_android` library Klaku Connect's
foreground service loads (`apps/connect`): `Native.start` and
`Native.stop` over JNI, the socket abstract (`@klaku-connect`), and each
caller checked by asking Kotlin whether its app is signed with Klaku's
key. Built by Gradle through `cargo ndk`; by hand, `cargo ndk -t
arm64-v8a build -p klaku_connectd_android`.

Tests are Cucumber features in `core/tests/`, one runner each, between
services on one machine with no relays. A scenario tagged `@todo`
records a case not built yet and is skipped. Run `cargo test` and
`cargo clippy --all-targets` here, in the flake's shell; the pre-commit
hook runs both when `connectd/` is touched.
