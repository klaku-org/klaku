import 'package:file/local.dart';

import 'environment.dart';
import 'keyboard_dir.dart';
import 'keyboard_setup.dart';

/// The phone's: what it keeps in the app's private files, set up in
/// Android's settings.
Future<KeyboardEnvironment> androidEnvironment() async => KeyboardEnvironment(
      folder: const LocalFileSystem().directory(await keyboardDir(android: true)),
      setup: AndroidKeyboardSetup(),
    );

/// The desktop's: what it keeps in `~/.config/klaku/keyboard`, and nothing
/// to set up.
Future<KeyboardEnvironment> desktopEnvironment() async =>
    KeyboardEnvironment(folder: const LocalFileSystem().directory(await keyboardDir(android: false)));
