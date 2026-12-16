/// What takes a device out safely: unmounts what is mounted at a path, so a
/// stick or a card can be pulled. Nothing to eject in the web demo.
abstract interface class Ejector {
  /// Unmounts what is mounted at [path]; fails, saying why, where it is in
  /// use or cannot be.
  Future<void> eject(String path);
}

/// Ejects nothing: where nothing is mounted.
class NoEjector implements Ejector {
  const NoEjector();

  @override
  Future<void> eject(String path) async {}
}
