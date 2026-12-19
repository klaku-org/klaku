/// Whether the app starts when the user logs in, where the platform supports
/// it: on Linux, [DesktopEntryAutostart].
abstract interface class Autostart {
  /// The argument passed when starting at login: reopen the notes left open,
  /// and nothing else.
  static const argument = '--restore';

  bool get isEnabled;

  /// Enables or disables starting at login. If that isn't possible, nothing
  /// changes, and [isEnabled] reflects it.
  Future<void> setEnabled(bool enabled);
}
