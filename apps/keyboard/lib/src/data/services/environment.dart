import 'package:file/file.dart';
import 'package:file/memory.dart';

import 'keyboard_setup.dart';

/// Everything the keyboard runs over that differs by platform: where the
/// words it learns are kept, and how it is set up with the system. Each
/// platform makes its own in one place: Android's and the desktop's in
/// `native_environment.dart`, the web demo's [KeyboardEnvironment.memory].
/// A service added here is one every platform has to say how it gives.
///
/// What it types into is not here: that is which window it is drawn in,
/// Android's keyboard window or a field above it, not where it runs.
class KeyboardEnvironment {
  const KeyboardEnvironment({required this.personalWords, this.setup});

  /// The words learned kept in memory, gone with the page: the web demo.
  KeyboardEnvironment.memory() : this(personalWords: MemoryFileSystem().file('/keyboard/words.json'));

  /// Where the words learned from the person typing are kept.
  final File personalWords;

  /// Setting the keyboard up with the system, where there is that to do:
  /// on Android. Without it the app is the keyboard to try.
  final KeyboardSetup? setup;
}
