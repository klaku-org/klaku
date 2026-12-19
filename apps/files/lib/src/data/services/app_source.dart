import '../../domain/app.dart';
import 'opener.dart';

/// The source of installed apps and how to launch them: the phone's apps on
/// Android. None elsewhere, where apps are `.desktop` files launched by their
/// `Exec=`.
abstract interface class AppSource {
  /// All launchable apps, unordered.
  Future<List<InstalledApp>> apps();

  /// Emits whenever apps change: installed, removed or updated.
  Stream<void> get changes;

  /// Launches the app with [id]; fails if it isn't installed.
  Future<void> launch(String id);
}

/// No apps: for the desktop, the web demo, and tests that don't need any.
class NoApps implements AppSource {
  const NoApps();

  @override
  Future<List<InstalledApp>> apps() async => const [];

  @override
  Stream<void> get changes => const Stream.empty();

  @override
  Future<void> launch(String id) async => throw OpenFailure('No app here is $id.');
}
