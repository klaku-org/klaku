/// What opens a file in the app made for it, or starts an app a `.desktop`
/// file names: the system's, on the desktop; nothing, in the web demo.
abstract interface class Opener {
  /// Opens [path]; fails where nothing could.
  Future<void> open(String path);
}

/// Opens nothing: the web demo, where there is no other app.
class NoOpener implements Opener {
  const NoOpener();

  @override
  Future<void> open(String path) async {}
}

/// Something that could not be opened or started, in words to show.
class OpenFailure implements Exception {
  const OpenFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
