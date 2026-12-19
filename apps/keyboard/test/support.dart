import 'dart:io';

import 'package:file/memory.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_keyboard/src/data/repositories/personal_words_store.dart';
import 'package:klaku_keyboard/src/data/repositories/settings_store.dart';
import 'package:klaku_keyboard/src/data/services/json_file.dart';
import 'package:klaku_keyboard/src/data/services/keyboard_setup.dart';
import 'package:klaku_keyboard/src/data/services/text_input.dart';
import 'package:klaku_keyboard/src/domain/field.dart';
import 'package:klaku_keyboard/src/domain/personal_words.dart';
import 'package:klaku_keyboard/src/domain/words.dart';
import 'package:klaku_keyboard/src/ui/app/app_view_model.dart';
import 'package:klaku_keyboard/src/ui/demo/demo_page.dart';
import 'package:klaku_keyboard/src/ui/keyboard/keyboard_view_model.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// A few words to suggest from.
final testWords = Words({'hello': 120, 'help': 130, 'the': 222, 'they': 180, 'world': 110}, shortcuts: {'im': "I'm"});

/// Unicode's emoji, all of them.
final testEmoji = KEmojiGroup.parse(File('../../packages/klaku_ui/assets/emoji/emoji.txt').readAsStringSync());

/// The keyboard typing into a field in the page, as on the desktop, on a
/// phone's screen.
class Fixture {
  Fixture({Field field = Field.prose}) : input = ControllerTextInput(TextEditingController(), field: field) {
    viewModel = KeyboardViewModel(
      input: input,
      words: Future.value(testWords),
      emoji: Future.value(testEmoji),
      personal: personal,
      settings: settings,
    );
  }

  /// The words learned, in a file kept in memory.
  late final wordsFile = JsonFile(_files.file('/keyboard/words.json'));
  late final personal = PersonalWordsStore(wordsFile);

  /// The settings, in a file kept in memory.
  late final settings = SettingsStore(JsonFile(_files.file('/keyboard/settings.json')));
  final _files = MemoryFileSystem();

  final ControllerTextInput input;
  late final KeyboardViewModel viewModel;

  String get text => input.controller.text;

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      KlakuApp(
        id: 'test',
        density: KDensity.comfortable,
        home: DemoPage(viewModel: viewModel, controller: input.controller),
      ),
    );
    input.start();
    await tester.pump();
  }
}

/// Presses the key named [id] (`key.q`, `key.space`) as a finger would.
Future<void> press(WidgetTester tester, String id) async {
  await tester.tap(find.byWidgetPredicate((w) => w is Semantics && w.properties.identifier == id));
  await tester.pump();
}

Future<void> typeOut(WidgetTester tester, String letters) async {
  for (final letter in letters.split('')) {
    if (letter == '-') {
      // On the symbols, and back, as a finger would.
      await press(tester, 'key.symbols');
      await press(tester, 'key.-');
      await press(tester, 'key.letters');
    } else {
      await press(tester, letter == ' ' ? 'key.space' : 'key.$letter');
    }
  }
}

/// The words in [file], as the store would read them.
Future<PersonalWords> wordsIn(JsonFile file) async => PersonalWords.fromJson(await file.read());

/// The app over [setup], with two words learned.
AppViewModel appOver(KeyboardSetup setup) {
  final f = Fixture();
  f.personal
    ..add('Klaku')
    ..add('Atlanta');
  return AppViewModel(setup, f.personal, f.settings);
}
