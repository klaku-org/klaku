import 'package:file/file.dart';
import 'package:file/memory.dart';

import 'keyboard_setup.dart';

/// Everything the keyboard runs over that differs by platform: where it
/// keeps the words it learns and its settings, and how it is set up with
/// the system. Each platform makes its own in one place: Android's and the
/// desktop's in `native_environment.dart`, the web demo's
/// [KeyboardEnvironment.memory]. A service added here is one every
/// platform has to say how it gives.
///
/// What it types into is not here: that is which window it is drawn in,
/// Android's keyboard window or a field above it, not where it runs.
class KeyboardEnvironment {
  const KeyboardEnvironment({required this.folder, this.setup});

  /// Kept in memory, gone with the page: the web demo.
  KeyboardEnvironment.memory() : this(folder: MemoryFileSystem().directory('/keyboard'));

  /// The folder the keyboard keeps its files in.
  final Directory folder;

  /// Where the words learned from the person typing are kept.
  File get personalWords => folder.childFile('words.json');

  /// Where its settings are kept.
  File get settings => folder.childFile('settings.json');

  /// Setting the keyboard up with the system, where there is that to do:
  /// on Android. Without it the app is the keyboard to try.
  final KeyboardSetup? setup;
}
