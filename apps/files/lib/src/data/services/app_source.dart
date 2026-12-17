import '../../domain/app.dart';
import 'opener.dart';

/// Where the apps installed come from, and how one is started: the phone's
/// own on Android; none elsewhere, where an app is a `.desktop` file and
/// its `Exec=` starts it.
abstract interface class AppSource {
  /// Every app there is to start, in no order.
  Future<List<InstalledApp>> apps();

  /// An event each time the apps change: one installed, removed or updated.
  Stream<void> get changes;

  /// Starts the app [id] names; fails where it is not installed.
  Future<void> launch(String id);
}

/// No apps: the desktop and the web demo, and tests that need none.
class NoApps implements AppSource {
  const NoApps();

  @override
  Future<List<InstalledApp>> apps() async => const [];

  @override
  Stream<void> get changes => const Stream.empty();

  @override
  Future<void> launch(String id) async => throw OpenFailure('No app here is $id.');
}
