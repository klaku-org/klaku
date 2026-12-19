import 'package:file/local.dart';

import 'environment.dart';
import 'keyboard_dir.dart';
import 'keyboard_setup.dart';

/// The phone's environment: files in the app's private folder, and setup
/// through Android's settings.
Future<KeyboardEnvironment> androidEnvironment() async => KeyboardEnvironment(
  folder: const LocalFileSystem().directory(await keyboardDir(android: true)),
  setup: AndroidKeyboardSetup(),
);

/// The desktop's environment: files in `~/.config/klaku/keyboard`, and no
/// setup.
Future<KeyboardEnvironment> desktopEnvironment() async =>
    KeyboardEnvironment(folder: const LocalFileSystem().directory(await keyboardDir(android: false)));
