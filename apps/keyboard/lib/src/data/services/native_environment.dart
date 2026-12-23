import 'package:klaku_app/klaku_app.dart' show KlakuPlatform, PlatformKind;

import 'environment.dart';
import 'keyboard_setup.dart';

/// The keyboard's environment over [platform]: its files in the platform's
/// folder for the keyboard (`~/.config/klaku/keyboard` on Linux, the app's
/// private files on Android, memory on the web), and on a phone, setup
/// through Android's settings.
KeyboardEnvironment keyboardEnvironment(KlakuPlatform platform) => KeyboardEnvironment(
  folder: platform.folders.config,
  setup: platform.kind == PlatformKind.android ? AndroidKeyboardSetup() : null,
);
