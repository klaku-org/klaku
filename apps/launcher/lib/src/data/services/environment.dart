import 'package:file/memory.dart';

import '../../domain/start.dart';
import 'app_source.dart';
import 'home_button.dart';
import 'sample_app_source.dart';
import 'start_file.dart';

/// Everything the launcher runs over that differs by platform: where the
/// apps come from, the Home button, and where start is kept. Each platform
/// makes its own in one place: Android's and the desktop's in
/// `native_environment.dart`, the web demo's [LauncherEnvironment.sample].
/// A service added here is one every platform has to say how it gives.
class LauncherEnvironment {
  const LauncherEnvironment({required this.apps, required this.start, this.home = const NoHomeButton()});

  /// The sample apps, start kept in memory as [start] has it, or as a new
  /// start is made; nothing kept anywhere: the web demo.
  static Future<LauncherEnvironment> sample({Start? start}) async {
    final file = StartFile(MemoryFileSystem().file('/launcher/start.json'));
    if (start != null) await file.write(start);
    return LauncherEnvironment(apps: SampleAppSource(), start: file);
  }

  final AppSource apps;
  final StartFile start;
  final HomeButton home;
}
