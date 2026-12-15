import 'package:file/local.dart';

import 'environment.dart';
import 'keyboard_dir.dart';
import 'keyboard_setup.dart';

/// The phone's: the words in the app's private files, set up in Android's
/// settings.
Future<KeyboardEnvironment> androidEnvironment() async => KeyboardEnvironment(
      personalWords: const LocalFileSystem().file('${await keyboardDir(android: true)}/words.json'),
      setup: AndroidKeyboardSetup(),
    );

/// The desktop's: the words in `~/.config/klaku/keyboard`, and nothing to
/// set up.
Future<KeyboardEnvironment> desktopEnvironment() async =>
    KeyboardEnvironment(personalWords: const LocalFileSystem().file('${await keyboardDir(android: false)}/words.json'));
