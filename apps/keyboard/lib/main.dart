import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'src/data/repositories/personal_words_store.dart';
import 'src/data/repositories/settings_store.dart';
import 'src/data/services/environment.dart';
import 'src/data/services/native_environment.dart';
import 'src/data/services/text_input.dart';
import 'src/data/services/word_list.dart';
import 'src/ui/app/app_page.dart';
import 'src/ui/app/app_view_model.dart';
import 'src/ui/demo/demo_page.dart';
import 'src/ui/keyboard/keyboard_page.dart';
import 'src/ui/keyboard/keyboard_view_model.dart';

/// The environment for where the keyboard runs: the phone, the desktop, or the
/// web demo.
Future<KeyboardEnvironment> _environment() async {
  if (kIsWeb) return KeyboardEnvironment.memory();
  if (defaultTargetPlatform == TargetPlatform.android) return androidEnvironment();
  return desktopEnvironment();
}

/// The store of words learned from the user's typing, in [environment]'s file.
PersonalWordsStore _personalWords(KeyboardEnvironment environment) =>
    PersonalWordsStore(JsonFile(environment.personalWords))..load();

/// The settings store, in [environment]'s file.
SettingsStore _settings(KeyboardEnvironment environment) => SettingsStore(JsonFile(environment.settings))..load();

/// The app's entry point. Where the keyboard must be set up with the system (on
/// a phone), it shows setup, then the settings and the learned words. Elsewhere
/// it shows a demo: a field with the keyboard below it.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final environment = await _environment();
  final personal = _personalWords(environment);
  final settings = _settings(environment);
  if (environment.setup case final setup?) {
    personal.watch();
    runApp(
      KlakuApp(
        id: 'keyboard',
        title: 'Klaku Keyboard',
        home: AppPage(viewModel: AppViewModel(setup, personal, settings)),
      ),
    );
    return;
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
  runApp(
    KlakuApp(
      id: 'keyboard',
      title: 'Klaku Keyboard',
      density: KDensity.comfortable,
      home: DemoPage(viewModel: viewModel, controller: controller),
    ),
  );
}

/// The keyboard itself, run by Android's `KeyboardService` in its own engine
/// and drawn in the system's keyboard window.
@pragma('vm:entry-point')
Future<void> keyboardMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  final environment = await androidEnvironment();
  final viewModel = KeyboardViewModel(
    input: AndroidTextInput(),
    words: loadWords(),
    emoji: KEmoji.load(),
    personal: _personalWords(environment),
    settings: _settings(environment),
  );
  runApp(
    KlakuApp(
      id: 'keyboard',
      title: 'Klaku Keyboard',
      home: KeyboardPage(viewModel: viewModel),
    ),
  );
}
