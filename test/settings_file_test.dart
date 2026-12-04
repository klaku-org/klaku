import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/data/services/settings_file.dart';

void main() {
  late Directory root;
  setUp(() async => root = await Directory.systemTemp.createTemp('klaku_settings_test'));
  tearDown(() => root.delete(recursive: true));

  test('no settings is the default folder', () async {
    expect(await SettingsFile(File('${root.path}/settings.json')).notesDir(), isNull);
  });

  test('a chosen folder is kept, as an absolute path', () async {
    final settings = SettingsFile(File('${root.path}/config/settings.json'));
    await settings.setNotesDir(Directory('${root.path}/Elsewhere'));
    expect((await SettingsFile(settings.file).notesDir())!.path, '${root.path}/Elsewhere');
  });

  test('a broken file is no settings', () async {
    final file = File('${root.path}/settings.json')..writeAsStringSync('{not json');
    expect(await SettingsFile(file).notesDir(), isNull);
  });
}
