import 'dart:convert';
import 'dart:io' as io;

import 'package:file/local.dart';
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';

enum Look { list, tiles }

const tidy = BoolPref('tidy', true, description: 'Whether things are tidied.');
const name = StringPref('name', 'you', description: 'What to call you.');
const kept = StringsPref('kept', description: 'Folders kept at hand.');
const look = ChoicePref('look', Look.values, Look.list, description: 'How a folder is shown.');
const keys = [tidy, name, kept, look];

void main() {
  late MemoryFileSystem fs;
  setUp(() => fs = MemoryFileSystem());

  Future<Object?> onDisk(String path) async => jsonDecode(await fs.file(path).readAsString());

  test('each key takes its default where the file holds nothing it can read', () async {
    await fs
        .file('/p.json')
        .writeAsString(
          jsonEncode({
            'tidy': 'yes',
            'kept': ['/a', '', 3],
            'look': 'grid',
          }),
        );
    final prefs = Prefs(JsonFile(fs.file('/p.json')), keys);
    await prefs.load();
    expect(prefs.get(tidy), isTrue);
    expect(prefs.get(name), 'you');
    expect(prefs.get(kept), ['/a']);
    expect(prefs.get(look), Look.list);
  });

  test('a write sets its key alone, keeping what the file has that this version does not know', () async {
    await fs.file('/p.json').writeAsString(jsonEncode({'name': 'Ada', 'future': 1}));
    final prefs = Prefs(JsonFile(fs.file('/p.json')), keys);
    await prefs.load();
    prefs.set(look, Look.tiles);
    await prefs.saved;
    expect(await onDisk('/p.json'), {'name': 'Ada', 'future': 1, 'look': 'tiles'});
  });

  test('a write never overwrites another writer\'s change to another key', () async {
    final ours = Prefs(JsonFile(fs.file('/p.json')), keys);
    await ours.load();
    // Another process, unseen by this one, names the user.
    await fs.file('/p.json').writeAsString(jsonEncode({'name': 'Ada'}));
    ours.set(tidy, false);
    await ours.saved;
    expect(await onDisk('/p.json'), {'name': 'Ada', 'tidy': false});
  });

  test('writes land in order, and a value just set never flickers back', () async {
    final prefs = Prefs(JsonFile(fs.file('/p.json')), keys);
    await prefs.load();
    final seen = <String>[];
    prefs.watch(name).addListener(() => seen.add(prefs.get(name)));
    prefs
      ..set(name, 'a')
      ..set(name, 'b')
      ..set(name, 'c');
    await prefs.saved;
    await pumpEventQueue();
    expect(seen, ['a', 'b', 'c']);
    expect(await onDisk('/p.json'), {'name': 'c'});
  });

  test('two over one file see each other\'s writes, even in memory', () async {
    final files = Prefs(JsonFile(fs.file('/p.json')), keys);
    final home = Prefs(JsonFile(fs.file('/p.json')), keys);
    await files.load();
    await home.load();
    files.set(kept, ['/music']);
    await files.saved;
    await pumpEventQueue();
    expect(home.get(kept), ['/music']);
  });

  test('a write that fails is told, and the value holds', () async {
    await fs.file('/locked').writeAsString('');
    final prefs = Prefs(JsonFile(fs.file('/locked/p.json')), keys);
    final failed = prefs.failures.first;
    prefs.set(tidy, false);
    expect(await failed, isA<Exception>());
    expect(prefs.get(tidy), isFalse);
  });

  test('a key it was not made with is refused', () {
    final prefs = Prefs(JsonFile(fs.file('/p.json')), [tidy]);
    expect(() => prefs.get(name), throwsArgumentError);
  });

  test('another process\'s write is seen by watching the folder', () async {
    final dir = await io.Directory.systemTemp.createTemp('prefs');
    addTearDown(() => dir.delete(recursive: true));
    const disk = LocalFileSystem();
    final prefs = Prefs(JsonFile(disk.file('${dir.path}/p.json')), keys);
    await prefs.load();
    final changed = prefs.watch(tidy);
    final seen = <bool>[];
    changed.addListener(() => seen.add(changed.value));
    // Written as another process would: a file renamed over this one.
    final temp = io.File('${dir.path}/.p.json.tmp');
    await temp.writeAsString(jsonEncode({'tidy': false}));
    await temp.rename('${dir.path}/p.json');
    for (var i = 0; i < 50 && seen.isEmpty; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(seen, [false]);
    await prefs.close();
  });
}
