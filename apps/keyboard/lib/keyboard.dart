/// Klaku Keyboard, described once.
library;

import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'src/data/repositories/keyboard_prefs.dart';
import 'src/data/repositories/personal_words_store.dart';
import 'src/data/services/environment.dart';
import 'src/data/services/native_environment.dart';
import 'src/data/services/text_input.dart';
import 'src/data/services/word_list.dart';
import 'src/ui/app/app_page.dart';
import 'src/ui/app/app_view_model.dart';
import 'src/ui/demo/demo_page.dart';
import 'src/ui/keyboard/keyboard_page.dart';
import 'src/ui/keyboard/keyboard_view_model.dart';

/// Klaku Keyboard. Where it must be set up with the system (on a phone), the
/// app shows setup, then the settings and the learned words; elsewhere it
/// shows a demo, a field with the keyboard below it. On a phone, Android's
/// `KeyboardService` runs the keyboard itself at `keyboardMain`, in its own
/// engine, drawn in the system's keyboard window.
final keyboardApp = KlakuAppSpec<KeyboardEnvironment>(
  id: 'keyboard',
  appId: 'org.klaku.Keyboard',
  title: 'Klaku Keyboard',
  uses: const {Capability.textInput},
  // Keys are sized for a finger, on a phone and in the demo alike.
  density: KDensity.comfortable,
  environment: (platform) async => keyboardEnvironment(platform),
  entries: {'main': _app, 'keyboardMain': _keyboard},
);

/// The store of words learned from the user's typing, in [environment]'s file.
PersonalWordsStore _personalWords(KeyboardEnvironment environment) =>
    PersonalWordsStore(JsonFile(environment.personalWords))..load();

/// The settings, in [environment]'s file.
Prefs _settings(KeyboardEnvironment environment) => Prefs(JsonFile(environment.settings), KeyboardPrefs.all)..load();

AppRoot _app(AppStart<KeyboardEnvironment> start) {
  final environment = start.environment;
  final personal = _personalWords(environment);
  final settings = _settings(environment);
  if (environment.setup case final setup?) {
    personal.watch();
    return AppRoot.home(AppPage(viewModel: AppViewModel(setup, personal, settings)));
  }
  final controller = TextEditingController();
  final input = ControllerTextInput(controller);
  final viewModel = KeyboardViewModel(
    input: input,
    words: loadWords(),
    emoji: KEmoji.load(),
    personal: personal,
    settings: settings,
  );
  input.start();
  return AppRoot.home(DemoPage(viewModel: viewModel, controller: controller));
}

AppRoot _keyboard(AppStart<KeyboardEnvironment> start) => AppRoot.home(
  KeyboardPage(
    viewModel: KeyboardViewModel(
      input: AndroidTextInput(),
      words: loadWords(),
      emoji: KEmoji.load(),
      personal: _personalWords(start.environment),
      settings: _settings(start.environment),
    ),
  ),
);
