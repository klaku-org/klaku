import 'package:file/local.dart';

import 'android_app_source.dart';
import 'environment.dart';
import 'home_button.dart';
import 'launcher_dir.dart';
import 'sample_app_source.dart';
import 'start_file.dart';

/// The phone's: its apps and Home button, start kept in the app's files.
Future<LauncherEnvironment> androidEnvironment() async => LauncherEnvironment(
      apps: AndroidAppSource(),
      home: AndroidHomeButton(),
      start: StartFile(const LocalFileSystem().file('${await launcherDir(android: true)}/start.json')),
    );

/// The desktop's: the sample apps to work against, start kept in
/// `~/.config/klaku/launcher`.
Future<LauncherEnvironment> desktopEnvironment() async => LauncherEnvironment(
      apps: SampleAppSource(),
      start: StartFile(const LocalFileSystem().file('${await launcherDir(android: false)}/start.json')),
    );
