import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_keyboard/src/data/services/text_input.dart';
import 'package:klaku_keyboard/src/domain/emoji.dart';
import 'package:klaku_keyboard/src/domain/field.dart';
import 'package:klaku_keyboard/src/domain/words.dart';
import 'package:klaku_keyboard/src/ui/demo/demo_page.dart';
import 'package:klaku_keyboard/src/ui/keyboard/keyboard_view_model.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// A few words to suggest from.
final testWords = Words({'hello': 120, 'help': 130, 'the': 222, 'they': 180, 'world': 110}, shortcuts: {'im': "I'm"});

/// Unicode's emoji, all of them.
final testEmoji = parseEmoji(File('assets/emoji/emoji.txt').readAsStringSync());

/// The keyboard typing into a field in the page, as on the desktop, on a
/// phone's screen.
class Fixture {
  Fixture({Field field = Field.prose}) : input = ControllerTextInput(TextEditingController(), field: field) {
    viewModel = KeyboardViewModel(input: input, words: Future.value(testWords), emoji: Future.value(testEmoji));
  }

  final ControllerTextInput input;
  late final KeyboardViewModel viewModel;

  String get text => input.controller.text;

  Future<void> pump(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(KlakuApp(id: 'test', density: KDensity.comfortable, home: DemoPage(viewModel: viewModel, controller: input.controller)));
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
    await press(tester, letter == ' ' ? 'key.space' : 'key.$letter');
  }
}
