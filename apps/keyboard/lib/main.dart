import 'package:file/file.dart';
import 'package:file/local.dart';
import 'package:file/memory.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'src/data/repositories/personal_words_store.dart';
import 'src/data/services/emoji_list.dart';
import 'src/data/services/keyboard_dir.dart';
import 'src/data/services/keyboard_setup.dart';
import 'src/data/services/personal_words_file.dart';
import 'src/data/services/text_input.dart';
import 'src/data/services/word_list.dart';
import 'src/ui/demo/demo_page.dart';
import 'src/ui/keyboard/keyboard_view.dart';
import 'src/ui/keyboard/keyboard_view_model.dart';
import 'src/ui/setup/setup_page.dart';
import 'src/ui/setup/setup_view_model.dart';

bool get _android => !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

/// The words learned from the person typing, in the keyboard's folder; in
/// the web demo, kept in memory, and gone with the page.
Future<PersonalWordsStore> _personalWords() async {
  final File file;
  if (kIsWeb) {
    file = MemoryFileSystem().file('/keyboard/words.json');
  } else {
    file = const LocalFileSystem().file('${await keyboardDir(android: _android)}/words.json');
  }
  return PersonalWordsStore(PersonalWordsFile(file))..load();
}

/// The app as opened: on the phone, setting the keyboard up and the words
/// it has learned; anywhere else, the keyboard to try, typing into a field
/// above it.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final personal = await _personalWords();
  if (_android) {
    personal.watch();
    runApp(KlakuApp(id: 'keyboard', title: 'Klaku Keyboard', home: SetupPage(viewModel: SetupViewModel(AndroidKeyboardSetup(), personal))));
    return;
  }
  final controller = TextEditingController();
  final input = ControllerTextInput(controller);
  final viewModel = KeyboardViewModel(input: input, words: loadWords(), emoji: loadEmoji(), personal: personal);
  input.start();
  runApp(KlakuApp(id: 'keyboard', title: 'Klaku Keyboard', density: KDensity.comfortable, home: DemoPage(viewModel: viewModel, controller: controller)));
}

/// The keyboard itself, run by Android's `KeyboardService` in an engine of
/// its own and drawn in the keyboard's window.
@pragma('vm:entry-point')
Future<void> keyboardMain() async {
  WidgetsFlutterBinding.ensureInitialized();
  final viewModel = KeyboardViewModel(input: AndroidTextInput(), words: loadWords(), emoji: loadEmoji(), personal: await _personalWords());
  runApp(KlakuApp(id: 'keyboard', title: 'Klaku Keyboard', home: KeyboardView(viewModel: viewModel)));
}
