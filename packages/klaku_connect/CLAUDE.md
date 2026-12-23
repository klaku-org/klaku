# klaku_connect

**Klaku Connect's client**, in plain Dart (`dart:io`): what an app uses
to reach the devices paired with this one. `KlakuConnect.connect(app:)`
opens a control connection to the service's socket
(`$XDG_RUNTIME_DIR/klaku/connect` on the desktop, the abstract socket
`klaku-connect` on Android), or returns null when no service answers, so
an app leaves out what needs it. Then `device`, `setName`, `devices` (a
stream), `invite`, `pair`, `ping`, `forget`, `forgotten` (a stream of the
devices that forgot this one), and streams to the same app on a
paired device: `open(device, protocol)` and `accept(protocol)`, each a
`Link` on a socket connection of its own. The wire format it speaks is
in `connectd/core/src/socket.rs`.

`test/klaku_connect_test.dart` runs against two real `klaku-connect`
daemons with no relays, building the daemon with cargo first, so it
needs the flake's shell.
