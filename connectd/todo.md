# connectd: open decisions

- **How a paired device is found again.** n0's name servers, for now
  (`plan.md`, "Decisions"), which tells n0 where every Klaku device is.
  The alternatives: remember each device's home relay and dial through
  it, with mDNS on the local network, which tells nobody new anything
  but misses a device whose relay changed; or a name server Klaku hosts.
- **Whether a Klaku ticket is Iroh's ticket.** Klaku's is postcard in
  upper-case base32, readable aloud and fitting a QR code's alphanumeric
  mode. Iroh's `EndpointTicket` is lower case with a kind prefix, so any
  Iroh tool reads it, but a change in Klaku's shape then breaks silently
  instead of failing to parse.
- **What removing a device promises.** Refusing its connections holds
  only while every device honours it; rotating whatever it was given
  (later, a share's namespace) is enforced by the data but costs sending
  everything again. A person should be told which one they got.
