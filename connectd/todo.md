# connectd: open decisions

- **How a paired device is found again.** n0's name servers, for now
  (`plan.md`, "Decisions"), which tells n0 where every Klaku device is.
  The alternatives: remember each device's home relay and dial through
  it, with mDNS on the local network, which tells nobody new anything
  but misses a device whose relay changed; or a name server Klaku hosts.
  Without relays, two devices that both restart no longer find each other,
  since each binds a new port (`core/tests/presence.feature`, `@todo`).
  Binding the port a device last used would fix that on a network whose
  addresses have not changed.
- **Whether a Klaku ticket is Iroh's ticket.** Klaku's is postcard in
  upper-case base32, readable aloud and fitting a QR code's alphanumeric
  mode. Iroh's `EndpointTicket` is lower case with a kind prefix, so any
  Iroh tool reads it, but a change in Klaku's shape then breaks silently
  instead of failing to parse.
- **What removing a device promises.** Refusing its connections holds
  only while every device honours it; rotating whatever it was given
  (later, a share's namespace) is enforced by the data but costs sending
  everything again. A person should be told which one they got.
- **How often an unreachable device is dialled.** Each paired device is
  dialled again after a pause that doubles up to a minute
  (`core/src/presence.rs`). That is a cost in battery on a phone with
  many devices away; whether to dial at all while the screen is off, or
  only wait to be dialled, is untried.
- **How long a ticket is.** A ticket from a device with hosted relays
  runs to about 270 characters, because it carries every address the
  device has and its relay's URL. That fits a QR code, but it is too
  long to read aloud. Carrying only the id, the relay and the secret,
  and leaving the rest to the name servers, would shorten it to around
  100.
- **A direct path between the phone and the desktop.** Tried on the
  phone (an LG G7 on Android 10), pairing, presence across restarts of
  either side, pings both ways and answering in forced Doze all worked,
  but every ping went through a relay, since the phone was on a VPN.
  Whether two devices on one network reach each other directly is still
  to see on a phone.
