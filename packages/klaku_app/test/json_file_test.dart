import 'package:file/file.dart' show FileSystemException;
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';

void main() {
  late MemoryFileSystem fs;
  setUp(() => fs = MemoryFileSystem());

  test('a file missing, broken or not an object reads as nothing', () async {
    final file = JsonFile(fs.file('/config/settings.json'));
    expect(await file.read(), isNull);
    expect(await file.readMap(), isEmpty);

    await fs.file('/config/settings.json').create(recursive: true);
    await fs.file('/config/settings.json').writeAsString('{not json');
    expect(await file.read(), isNull);

    await fs.file('/config/settings.json').writeAsString('[1, 2]');
    expect(await file.read(), [1, 2]);
    expect(await file.readMap(), isEmpty);
  });

  test('a write makes its folder, and leaves no file of its own beside it', () async {
    final file = JsonFile(fs.file('/config/klaku/settings.json'));
    await file.write({'a': 1});
    expect(await file.readMap(), {'a': 1});
    expect(fs.directory('/config/klaku').listSync().map((e) => e.basename), ['settings.json']);
  });

  test('a merge keeps the keys it does not name', () async {
    final file = JsonFile(fs.file('/settings.json'));
    await file.write({'theirs': true, 'ours': 1});
    await file.merge({'ours': 2});
    expect(await file.readMap(), {'theirs': true, 'ours': 2});
  });

  test('a file that does not make its folder fails once the folder is gone', () async {
    final file = JsonFile(fs.file('/Desktop/.layout.json'), makesFolder: false);
    await expectLater(file.write({'a': 1}), throwsA(isA<FileSystemException>()));
    expect(fs.directory('/Desktop').existsSync(), isFalse);
  });

  test('the config folder is XDG_CONFIG_HOME, or ~/.config', () {
    expect(configHome({'XDG_CONFIG_HOME': '/xdg', 'HOME': '/home/a'}), '/xdg');
    expect(configHome({'HOME': '/home/a'}), '/home/a/.config');
  });
}
