import '../../domain/app.dart';

/// Where the launcher's apps come from, and how one is opened: the phone's
/// own on Android, a sample anywhere else.
abstract interface class AppSource {
  /// Every app there is to open, in no order.
  Future<List<LaunchableApp>> apps();

  /// An event each time the apps change: one installed, removed or updated.
  Stream<void> get changes;

  Future<void> launch(LaunchableApp app);

  /// Called once the first frame is drawn, so the platform can say how long
  /// the start took.
  void firstFrameDrawn();
}
