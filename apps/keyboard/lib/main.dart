import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'src/data/services/emoji_list.dart';
import 'src/data/services/keyboard_setup.dart';
import 'src/data/services/text_input.dart';
import 'src/data/services/word_list.dart';
import 'src/ui/demo/demo_page.dart';
import 'src/ui/keyboard/keyboard_view.dart';
import 'src/ui/keyboard/keyboard_view_model.dart';
import 'src/ui/setup/setup_page.dart';
import 'src/ui/setup/setup_view_model.dart';

/// The app as opened: on the phone, setting the keyboard up; anywhere else,
/// the keyboard to try, typing into a field above it.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    runApp(KlakuApp(id: 'keyboard', title: 'Klaku Keyboard', home: SetupPage(viewModel: SetupViewModel(AndroidKeyboardSetup()))));
    return;
  }
  final controller = TextEditingController();
  final input = ControllerTextInput(controller);
  final viewModel = KeyboardViewModel(input: input, words: loadWords(), emoji: loadEmoji());
  input.start();
  runApp(KlakuApp(id: 'keyboard', title: 'Klaku Keyboard', density: KDensity.comfortable, home: DemoPage(viewModel: viewModel, controller: controller)));
}

/// The keyboard itself, run by Android's `KeyboardService` in an engine of
/// its own and drawn in the keyboard's window.
@pragma('vm:entry-point')
void keyboardMain() {
  WidgetsFlutterBinding.ensureInitialized();
  final viewModel = KeyboardViewModel(input: AndroidTextInput(), words: loadWords(), emoji: loadEmoji());
  runApp(KlakuApp(id: 'keyboard', title: 'Klaku Keyboard', home: KeyboardView(viewModel: viewModel)));
}
