# connectd

Klaku Connect's service: one Iroh endpoint per device, which every Klaku
app on it shares through a local socket. It holds the device's key, the
devices it has paired with and which of them are online, and carries
pings and streams between apps on paired devices. It runs as the
`klaku-connect` daemon on the desktop and inside Klaku Connect
(`apps/connect`) on a phone. Its parts and how to run it are in
`CLAUDE.md`; open decisions are in `todo.md`.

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
  caller's UID (`SO_PEERCRED`) and asks Kotlin whether that UID's app
  is signed with the same key as Klaku Connect (`checkSignatures`, by
  UID; Android answers only for apps named in the manifest's
  `<queries>`), closing the connection if not.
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
  in `todo.md` as open, with the alternatives (a remembered home
  relay with mDNS, or a self-hosted name server). Changing it touches
  only the endpoint's configuration, never a stored pairing.
- **`connectedDevice` as the Android foreground service type.** It is
  for staying connected to other devices over a network, which is this
  service's whole job, and it has no daily limit, where `dataSync` is
  stopped after about six hours a day from Android 15. Its prerequisite
  is met by `CHANGE_NETWORK_STATE`, a normal permission.
- **A ticket carries a one-time secret.** `invite` makes a random
  secret, keeps it in memory for ten minutes, and puts it in the ticket
  beside the address. The dialling device sends the secret first; the
  handler pairs only if it matches one it holds, and forgets it once
  used. With no invitation open, a pairing is refused before anything is
  read. A device's id, which n0's name servers publish, pairs nobody.
- **A ticket is Klaku's own format**, postcard in upper-case base32
  without padding, which fits a QR code's alphanumeric mode. Whether it
  should be Iroh's own format is open in `todo.md`.
- **Forgetting keeps nothing of the device.** It is deleted, so it is a
  stranger again, and pairing with it afresh takes a new invitation as for
  any device; there is no list of devices refused. Its connections are
  closed saying "not paired", and a device told that by one it is paired
  with takes it as being forgotten and forgets that one in turn, at once
  if it is online and when it next dials if not. So neither keeps a
  pairing the other has dropped, and nothing about forgetting needs a
  protocol of its own. A device that loses its pairings but keeps its key
  is forgotten by its peers the same way, which costs only pairing again.
- **A pairing settles before either side keeps in touch.** The dialling
  device writes the other down before saying it is done, and the device
  that answered starts keeping in touch only once it hears that, so
  neither dials a device that has not yet written it down and is refused
  as a stranger.
