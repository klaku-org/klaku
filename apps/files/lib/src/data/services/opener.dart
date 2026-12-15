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
