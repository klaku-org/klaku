/// Whether the app starts when its user logs in, where the platform has a
/// way to: on Linux, [DesktopEntryAutostart].
abstract interface class Autostart {
  /// What a start at login passes: reopen the notes left open, and nothing
  /// more.
  static const argument = '--restore';

  bool get isEnabled;

  /// Turns it on or off. Where that cannot be done, nothing changes, and
  /// [isEnabled] says so.
  Future<void> setEnabled(bool enabled);
}
