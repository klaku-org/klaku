import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'src/data/repositories/personal_words_store.dart';
import 'src/data/repositories/settings_store.dart';
import 'src/data/services/environment.dart';
import 'src/data/services/json_file.dart';
import 'src/data/services/native_environment.dart';
import 'src/data/services/text_input.dart';
import 'src/data/services/word_list.dart';
import 'src/ui/app/app_page.dart';
import 'src/ui/app/app_view_model.dart';
import 'src/ui/demo/demo_page.dart';
import 'src/ui/keyboard/keyboard_page.dart';
import 'src/ui/keyboard/keyboard_view_model.dart';

/// Where the keyboard runs: the phone, the desktop, or the web demo.
Future<KeyboardEnvironment> _environment() async {
  if (kIsWeb) return KeyboardEnvironment.memory();
  if (defaultTargetPlatform == TargetPlatform.android) return androidEnvironment();
  return desktopEnvironment();
}

/// The words learned from the person typing, as [environment] keeps them.
PersonalWordsStore _personalWords(KeyboardEnvironment environment) =>
    PersonalWordsStore(JsonFile(environment.personalWords))..load();

/// The settings, as [environment] keeps them.
SettingsStore _settings(KeyboardEnvironment environment) => SettingsStore(JsonFile(environment.settings))..load();

/// The app as opened: where the system has the keyboard set up, as on the
/// phone, setting it up, then its settings and the words it has learned;
/// anywhere else, the keyboard to try, typing into a field above it.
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

/// The keyboard itself, run by Android's `KeyboardService` in an engine of
/// its own and drawn in the keyboard's window.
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
