/// How Klaku Connect's service runs where the app does, which says what to do
/// when it does not answer.
enum ServiceRun {
  /// The app starts it, in a foreground service of its own, as on a phone.
  byApp,

  /// It runs on its own, as the `klaku-connect` daemon on the desktop.
  daemon,
}
