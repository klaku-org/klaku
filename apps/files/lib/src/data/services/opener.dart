/// Opens a file in the app that handles it, or launches the app a `.desktop`
/// file names: the system's opener on the desktop; none in the web demo.
abstract interface class Opener {
  /// Opens [path]. Fails if nothing could open it.
  Future<void> open(String path);
}

/// Opens nothing, for the web demo, where there are no other apps.
class NoOpener implements Opener {
  const NoOpener();

  @override
  Future<void> open(String path) async {}
}

/// A file that couldn't be opened or an app that couldn't be launched, with a
/// message for display.
class OpenFailure implements Exception {
  const OpenFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
