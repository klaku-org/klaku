# Klaku Connect

Each device has one identity, set up once, that every Klaku app on it
shares. The service owns it: one Iroh endpoint per device, holding
the device's key, the devices it is paired with, and a router that hands
each incoming connection to whoever handles its protocol. Apps never
link Iroh. They reach the service over a local socket, through
`klaku_connect`.

This plan covers only the foundation: two devices pair once, each sees
the other online, and either can open a stream to the other. File sync,
shared key-value documents and app protocols (a phone as the desktop's
keyboard, say) are later protocols on the same service and are not part
of it.

It is done when:

- a phone and a desktop pair once, from a ticket shown on one and
  pasted on the other;
- each lists the other as online, and still does after either restarts;
- a ping from either reaches the other and reports its round trip, and
  whether it went directly or through a relay, both on one network and
  from different networks;
- the phone still answers a ping with its screen off and Doze forced
  (`adb shell dumpsys deviceidle force-idle`).

## Parts

- `connectd/`: the Rust, in a Cargo workspace of its own, as `compositor/`
  is.
  - `connectd/core`, the `klaku_connectd` library: identity, endpoint,
    pairing, the device store, the router, ping, streams between apps,
    and the local socket that clients talk to. It knows nothing of
    Android or Flutter.
  - `connectd/daemon`, the `klaku-connect` binary: the core as a systemd user
    service on the desktop (`klaku-connect serve`), and the POC's desktop
    interface (`klaku-connect invite | pair <ticket> | devices | ping
    <device>`), which talks to a running service over the socket like
    any other client.
  - `connectd/android`, a `cdylib` with three JNI functions: `start(dataDir)`,
    `stop()`, and a callback into Kotlin, `isKlakuApp(uid)`.
- `apps/connect`, **Klaku Connect**: the Android app. A foreground service
  starts the core through JNI. Its screens are pairing (show a ticket as
  a QR code and text, paste one; scanning is in
  `apps/connect/todo.md`) and devices (each with its name,
  whether it is online, and a ping on pressing it).
- `packages/klaku_connect`: the Dart client. `KlakuConnect.connect(app:)`,
  `devices`, `invite`, `pair`, `open(device, protocol)`,
  `accept(protocol)`. Returns null from `connect` when no service is
  running, so an app without Klaku Connect installed leaves its
  sync commands out. Klaku Connect's own screens use it too.

`cog.toml` gains the scopes `connectd`, `connect` and `klaku_connect`,
and the root README and `CLAUDE.md` list the three parts.

## Decisions

Each with its reason; changing one is a decision too, recorded here.

- **One endpoint per device, in a service, not one per app.** One
  identity set up once cannot be held by several processes: they would
  either share a key and fight over its connections, or each need a key
  of its own and be paired separately. Iroh's router serves many
  protocols from one endpoint, by ALPN.
- **A separate app on Android, not part of Files.** "You need Klaku Connect
  to reach your other devices" is a dependency a person understands;
  needing the file manager for that is not. It owns the key, the
  foreground notification and, later, the storage permission, so nothing
  has to be elected or handed over between apps. The desktop's daemon is
  the same component.
- **Every client uses the socket, Klaku Connect's own screens included.**
  The service has to run with no Flutter engine running, after a reboot
  for instance, so on Android Kotlin starts the core through JNI, not
  Dart. Then the app's screens are a client like any other, and a fault
  in the client shows up in Klaku Connect before it reaches another app.
  There is no `flutter_rust_bridge` and no Dart FFI.
- **The socket.** On the desktop, `$XDG_RUNTIME_DIR/klaku/connect`, which
  only its user can open. On Android, an abstract socket, `klaku-connect`.
  Any app can connect to an abstract socket, so the core reads the
  caller's UID (`SO_PEERCRED`) and asks Kotlin whether that UID's package
  is signed with Klaku's key (`getPackagesForUid`, `checkSignatures`),
  closing the connection if not.
- **One socket connection per stream.** A control connection carries
  requests and events as JSON lines, as `klaku_agent`'s socket does. An
  opened or accepted stream gets a connection of its own, whose first
  line names it, and which carries only that stream's bytes after that.
  There is no multiplexing to write.
- **Protocol names are Klaku's, not Iroh's.** An app names a protocol
  (`remote/1`). Every app's streams share one Iroh protocol,
  `klaku/stream/1`, and each begins with a header naming the app and its
  protocol, because Iroh's router fixes the protocols it answers when it
  starts, while apps come and go. Devices are `Device`s with an id and a
  name, never Iroh's types, so apps stay put as Iroh's API moves.
- **Discovery through n0's name servers, for now.** It is Iroh's `N0`
  preset, which the earlier engine already used for its hosted relays,
  and it finds a paired device again after its address changes, from
  any network. It tells n0 where every Klaku device is; that is recorded
  in `connectd/todo.md` as open, with the alternatives (a remembered home
  relay with mDNS, or a self-hosted name server). Changing it touches
  only the endpoint's configuration, never a stored pairing.
- **A ticket carries a one-time secret.** See "Pairing" below.
- **`connectedDevice` as the Android foreground service type.** It is
  for staying connected to other devices over a network, which is this
  service's whole job, and it has no daily limit, where `dataSync` is
  stopped after about six hours a day from Android 15. Its prerequisite
  is met by `CHANGE_NETWORK_STATE`, a normal permission.

## Pairing

The earlier engine's pairing had a hole to close in the port. Its ticket
was only the device's address, and its pairing handler accepted every
connection on `klaku/pair/0`: anyone who knew a device's id, which n0's
name servers publish, could pair with it at any time, without anyone on
that device agreeing.

Here, `invite` makes a random secret, keeps it in memory for ten
minutes, and puts it in the ticket beside the address. The dialling
device sends the secret first. The handler pairs only if the secret
matches one it is holding, and forgets the secret once it is used. With
no invitation open, a pairing is refused before anything is read.

A ticket stays the earlier engine's format, postcard in upper-case
base32 without padding, because that survives being read aloud and fits
a QR code's alphanumeric mode. Whether it should be Iroh's own ticket
format is recorded in `connectd/todo.md`.

## From the earlier engine

The earlier Klaku repository's `packages/klaku_engine` had identity,
pairing and a device store working and specified. They come over, cut
down to what this needs:

- `identity.rs` as it is: the device key in the state folder, made
  owner-only as it is created, and an unreadable key an error rather
  than a reason to make a new one.
- `pairing.rs`, with the secret above added to the ticket and the
  handshake. The introduction (name and address) and the identity taken
  from the connection, never from what the device says, stay.
- `relays.rs`: `Relays::Hosted` (the `N0` preset) for devices, and
  `Relays::None` (`Minimal`) for tests, which pair two services on one
  machine and should reach nobody else.
- `store.rs`, its devices only, with the migrations
  `2026-09-14-000000_devices` and `2026-09-14-000002_device_addresses`,
  on Diesel and bundled SQLite.
- The parts of `engine.rs` that open the endpoint and the router and
  stream the device list, and `handlers.rs`'s `Pairings`.
- `tests/pairing.feature`, `tests/identity.feature`,
  `tests/endpoint.feature` and the Cucumber harness, with scenarios
  added for the secret: a pairing without a ticket, with a used ticket
  and with an expired one is refused.

Shares, documents, blobs, gossip, watching, browsing and the store's
share tables stay behind until file sync is planned.

## Steps

Each builds and passes its tests on its own.

1. The core: identity, endpoint, the device store, pairing with the
   secret, the device list with online state, and `ping/1`, with their
   features passing between two services on one machine.
2. The socket: the control protocol, `open` and `accept` as connections
   of their own, and the caller check behind a trait the daemon answers
   from file permissions and Android from Kotlin.
3. The daemon: `klaku-connect serve` and the commands, a systemd user unit,
   and the flake's package and shell. Two daemons in two state folders
   pair and ping each other.
4. `klaku_connect`: the Dart client over the socket, tested against a real
   daemon.
5. The Android build: Rust targets for Android in the flake (nixpkgs'
   `rustc` has no Android standard library, so a toolchain from
   `rust-overlay` or `fenix`), `cargo-ndk` against the flake's NDK, and
   `connectd/android` built into `apps/connect` by Gradle.
6. Klaku Connect: the foreground service, the caller check in Kotlin, and
   the pairing and devices screens, each a view and a page as every app's
   are, with stories in the Widgetbook. Added to the `phone-deploy`
   skill.
7. The criteria at the top, on the phone and the desktop.
