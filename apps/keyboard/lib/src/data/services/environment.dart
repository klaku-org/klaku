import 'package:file/file.dart';
import 'package:klaku_app/klaku_app.dart';

import '../repositories/keyboard_prefs.dart';

import 'keyboard_setup.dart';

/// Everything the keyboard depends on that differs by platform: where it stores
/// learned words and settings, and how it's set up with the system. Made from
/// the platform in one place, `keyboardEnvironment` in
/// `native_environment.dart`. Adding a service here means every platform must
/// provide it.
///
/// The text field it types into isn't part of the environment: that depends on
/// which window the keyboard is drawn in (Android's keyboard window, or a demo
/// field above it), not on the platform.
class KeyboardEnvironment {
  KeyboardEnvironment({required this.folder, this.setup})
    : settings = Prefs(JsonFile(folder.childFile('settings.json')), KeyboardPrefs.all)..load();

  /// The folder where the keyboard stores its files.
  final Directory folder;

  /// The file of words learned from the user's typing.
  File get personalWords => folder.childFile('words.json');

  /// The settings, in `settings.json`, keyed by [KeyboardPrefs]: the app
  /// changes them, and the keyboard reads them again for each new field.
  final Prefs settings;

  /// Setup with the system, where it's needed (Android). Without it, the app
  /// runs as a demo.
  final KeyboardSetup? setup;
}
