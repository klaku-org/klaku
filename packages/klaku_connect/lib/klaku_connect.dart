/// Klaku Connect's client: the devices paired with this one, and streams to
/// apps on them, through the service's socket.
///
/// The service runs once per device (Klaku Connect on a phone, the
/// `klaku-connect` daemon on the desktop) and every app shares it. Without
/// one, [KlakuConnect.connect] returns null and an app leaves out what
/// needs it.
library;

export 'src/klaku_connect.dart';
