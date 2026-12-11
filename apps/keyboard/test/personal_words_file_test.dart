import 'dart:async';
import 'dart:io' as io;

import 'package:file/local.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_keyboard/src/data/repositories/personal_words_store.dart';
import 'package:klaku_keyboard/src/data/services/personal_words_file.dart';

void main() {
  // The keyboard and the app are two engines over one file: the app's list
  // follows what the keyboard learns while it is open.
  test('a store watching its file reads what another writes', () async {
    final dir = await io.Directory.systemTemp.createTemp('klaku_keyboard_test');
    addTearDown(() => dir.delete(recursive: true));
    final file = const LocalFileSystem().file('${dir.path}/words.json');
    final app = PersonalWordsStore(PersonalWordsFile(file))..watch();
    addTearDown(app.dispose);
    final keyboard = PersonalWordsStore(PersonalWordsFile(file));

    final changed = Completer<void>();
    app.addListener(() {
      if (app.words.knows('klaku') && !changed.isCompleted) changed.complete();
    });
    // The watch starts once the folder is made.
    await Future<void>.delayed(const Duration(milliseconds: 200));
    keyboard
      ..typed('klaku')
      ..typed('klaku');
    await keyboard.saved;
    await changed.future.timeout(const Duration(seconds: 5));
    expect(app.words.learned, ['klaku']);
  });
}
