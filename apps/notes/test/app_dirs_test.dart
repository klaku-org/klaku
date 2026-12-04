import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/data/services/app_dirs.dart';

void main() {
  late Directory root;
  late String config;
  late String state;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('klaku_app_dirs_test');
    config = '${root.path}/config';
    state = '${root.path}/state';
  });
  tearDown(() => root.delete(recursive: true));

  void write(String path, String text) => File(path)
    ..createSync(recursive: true)
    ..writeAsStringSync(text);

  test('settings and layout move into the suite folder, once', () async {
    write('$config/klaku-notes/settings.json', '{"textSize": "large"}');
    write('$state/klaku-notes/notes.json', '{"notes": {}}');
    write('$state/klaku-notes/notes-0a1b2c3d.json', '{"notes": {}}');

    await adoptOld(configHome: config, stateHome: state);

    expect(File('$config/klaku/notes/settings.json').readAsStringSync(), '{"textSize": "large"}');
    expect(File('$state/klaku/notes/notes.json').existsSync(), isTrue);
    expect(File('$state/klaku/notes/notes-0a1b2c3d.json').existsSync(), isTrue);
    expect(Directory('$config/klaku-notes').existsSync(), isFalse);
    expect(Directory('$state/klaku-notes').existsSync(), isFalse);
  });

  test('the layout kept as Sticky Notes moves too', () async {
    write('$state/sticky-notes/notes.json', 'old layout');
    await adoptOld(configHome: config, stateHome: state);
    expect(File('$state/klaku/notes/notes.json').readAsStringSync(), 'old layout');
  });

  test('what is already in the new place wins', () async {
    write('$config/klaku-notes/settings.json', 'old');
    write('$config/klaku/notes/settings.json', 'new');
    await adoptOld(configHome: config, stateHome: state);
    expect(File('$config/klaku/notes/settings.json').readAsStringSync(), 'new');
    expect(File('$config/klaku-notes/settings.json').readAsStringSync(), 'old', reason: 'left alone');
  });

  test('nothing to move is nothing done', () async {
    await adoptOld(configHome: config, stateHome: state);
    expect(Directory(config).existsSync(), isFalse);
  });
}
