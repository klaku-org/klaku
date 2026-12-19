/// Safely removes a device by unmounting what's mounted at a path, so a USB
/// stick or card can be pulled out. Not available in the web demo.
abstract interface class Ejector {
  /// Unmounts what's mounted at [path]. Fails with a reason if it's busy or
  /// can't be unmounted.
  Future<void> eject(String path);
}

/// Ejects nothing, for where nothing is mounted.
class NoEjector implements Ejector {
  const NoEjector();

  @override
  Future<void> eject(String path) async {}
}
