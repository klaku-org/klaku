# connectd: open decisions

- **How a paired device is found again.** n0's name servers, for now
  (`README.md`, "Decisions"), which tells n0 where every Klaku device is.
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
- **What forgetting promises once there is data to share.** Forgetting
  refuses the device's connections (`README.md`, "Decisions"), which holds
  only while every device honours it. Once there are shares, rotating
  whatever it was given (a share's namespace) is enforced by the data but
  costs sending everything again. A person should be told which one they
  got.
- **Whether a new pairing settles over a relay.** The device that answers
  a pairing keeps in touch only once the other has written it down, since
  a dial any sooner would be refused and read as being forgotten. On one
  machine the gap is too short for that to happen, so
  `core/tests/forgetting.feature` cannot show the guard is needed; it is
  still to try between two networks.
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
- **Why a phone with old state could not pair.** On the phone (an LG G7
  on Android 10), still paired with a desktop identity that no longer
  ran, every pairing with the desktop's new identity failed: the desktop
  refused each handshake with "authentication failed", on LTE and on the
  same Wi-Fi alike, and the phone reported the desktop as unreachable.
  The same refusals kept arriving with no pairing under way. Clearing
  the app's data fixed it, which also lost whatever caused it; nothing
  could remove a paired device then, so clearing data was the only way
  to drop the stale one. On one network the two then reached each other
  directly, at 12 to 40 ms.
