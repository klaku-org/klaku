import 'package:file/file.dart';
import 'package:file/memory.dart';

import 'keyboard_setup.dart';

/// Everything the keyboard depends on that differs by platform: where it stores
/// learned words and settings, and how it's set up with the system. Each
/// platform builds its environment in one place: Android's and the desktop's in
/// `native_environment.dart`, the web demo's with [KeyboardEnvironment.memory].
/// Adding a service here means every platform must provide it.
///
/// The text field it types into isn't part of the environment: that depends on
/// which window the keyboard is drawn in (Android's keyboard window, or a demo
/// field above it), not on the platform.
class KeyboardEnvironment {
  const KeyboardEnvironment({required this.folder, this.setup});

  /// Stored in memory and lost when the page closes, for the web demo.
  KeyboardEnvironment.memory() : this(folder: MemoryFileSystem().directory('/keyboard'));

  /// The folder where the keyboard stores its files.
  final Directory folder;

  /// The file of words learned from the user's typing.
  File get personalWords => folder.childFile('words.json');

  File get settings => folder.childFile('settings.json');

  /// Setup with the system, where it's needed (Android). Without it, the app
  /// runs as a demo.
  final KeyboardSetup? setup;
}
