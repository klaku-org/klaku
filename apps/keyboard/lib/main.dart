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

/// The store of words learned from the user's typing, in [environment]'s file.
PersonalWordsStore _personalWords(KeyboardEnvironment environment) =>
    PersonalWordsStore(JsonFile(environment.personalWords))..load();

/// The settings store, in [environment]'s file.
Prefs _settings(KeyboardEnvironment environment) => Prefs(JsonFile(environment.settings), KeyboardPrefs.all)..load();

/// The app's entry point. Where the keyboard must be set up with the system (on
/// a phone), it shows setup, then the settings and the learned words. Elsewhere
/// it shows a demo: a field with the keyboard below it.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final platform = await KlakuPlatform.current('keyboard');
  final environment = keyboardEnvironment(platform);
  final personal = _personalWords(environment);
  final settings = _settings(environment);
  if (environment.setup case final setup?) {
    personal.watch();
    runApp(
      KlakuApp(
        id: 'keyboard',
        title: 'Klaku Keyboard',
        platform: platform,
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
      platform: platform,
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
  final platform = await KlakuPlatform.current('keyboard');
  final environment = keyboardEnvironment(platform);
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
      platform: platform,
      home: KeyboardPage(viewModel: viewModel),
    ),
  );
}
