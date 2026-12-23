import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Defines the test every package with words passes, run from its folder: the
/// Dart its `l10n.yaml` has `flutter gen-l10n` generate is what is checked
/// in, and every message is in every language. It generates them again in
/// place, so a stale file is left current, to check in.
void testStrings() {
  test('the words are generated from lib/l10n as checked in, each in every language', () async {
    final config = File('l10n.yaml').readAsStringSync();
    String option(String name) => RegExp('^$name: (.+)\$', multiLine: true).firstMatch(config)![1]!.trim();
    final generated = Directory(option('output-dir'));
    Map<String, String> files() => {
      for (final file in generated.listSync().whereType<File>()) file.path: file.readAsStringSync(),
    };
    final before = files();
    // The generator writes its list of what is untranslated, but makes no
    // folder for it, as a fresh checkout has none.
    File(option('untranslated-messages-file')).parent.createSync(recursive: true);
    final run = await Process.run('flutter', ['gen-l10n']);
    expect(run.exitCode, 0, reason: '${run.stdout}${run.stderr}');
    expect(files(), before, reason: 'the generated words were stale; they are now current, to check in');
    final untranslated = jsonDecode(File(option('untranslated-messages-file')).readAsStringSync());
    expect(untranslated, isEmpty, reason: 'a message with no translation');
  });
}
