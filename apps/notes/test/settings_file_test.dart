import 'dart:io';

import 'package:file/local.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/data/repositories/settings_store.dart';
import 'package:klaku_notes/src/data/services/desktop_entry_autostart.dart';
import 'package:klaku_notes/src/data/services/settings_file.dart';
import 'package:klaku_notes/src/domain/note_color.dart';
import 'package:klaku_notes/src/domain/settings.dart';

void main() {
  late Directory root;
  setUp(() async => root = await Directory.systemTemp.createTemp('klaku_settings_test'));
  tearDown(() => root.delete(recursive: true));

  test('no settings is the defaults', () async {
    expect(await SettingsFile(const LocalFileSystem().file('${root.path}/settings.json')).read(), const Settings());
  });

  test('settings are kept, and read back as they were', () async {
    final file = SettingsFile(const LocalFileSystem().file('${root.path}/config/settings.json'));
    const settings = Settings(notesDir: '/somewhere/Notes', defaultColor: NoteColor.blue, textSize: TextSize.large);
    await file.write(settings);
    expect(await SettingsFile(file.file).read(), settings);
  });

  test('a broken file, or a value this version cannot read, is the default', () async {
    final file = File('${root.path}/settings.json')..writeAsStringSync('{not json');
    expect(await SettingsFile(const LocalFileSystem().file(file.path)).read(), const Settings());
    file.writeAsStringSync('{"defaultColor": "ultraviolet", "textSize": 7, "notesDir": ""}');
    expect(await SettingsFile(const LocalFileSystem().file(file.path)).read(), const Settings());
  });

  test('keys this version does not know are kept for the one that does', () async {
    final file = File('${root.path}/settings.json')..writeAsStringSync('{"fromTheFuture": true}');
    await SettingsFile(const LocalFileSystem().file(file.path)).write(const Settings(textSize: TextSize.small));
    expect(file.readAsStringSync(), contains('"fromTheFuture": true'));
  });

  test('the store writes a change straight away, and says so', () async {
    final file = SettingsFile(const LocalFileSystem().file('${root.path}/settings.json'));
    final store = await SettingsStore.open(file);
    var heard = 0;
    store.addListener(() => heard++);
    await store.setTextSize(TextSize.larger);
    await store.setTextSize(TextSize.larger);
    expect(heard, 1, reason: 'no change, no news');
    expect((await file.read()).textSize, TextSize.larger);
  });

  group('starting at login', () {
    test('is an autostart entry that starts this program to restore its notes', () async {
      final autostart = DesktopEntryAutostart(
        File('${root.path}/autostart/org.klaku.Notes.desktop'),
        executable: '/opt/klaku notes/klaku_notes',
      );
      expect(autostart.isEnabled, isFalse);
      await autostart.setEnabled(true);
      expect(autostart.isEnabled, isTrue);
      expect(autostart.entry.readAsStringSync(), contains('Exec="/opt/klaku notes/klaku_notes" --restore'));
      await autostart.setEnabled(false);
      expect(autostart.isEnabled, isFalse);
    });

    test('an entry under the old app id counts, and goes when the switch is next used', () async {
      final autostart = DesktopEntryAutostart(
        File('${root.path}/autostart/org.klaku.Notes.desktop'),
        executable: '/bin/klaku-notes',
      );
      final old = File('${root.path}/autostart/org.klaku.notes.desktop')..createSync(recursive: true);
      expect(autostart.isEnabled, isTrue);
      await autostart.setEnabled(true);
      expect(old.existsSync(), isFalse);
      expect(autostart.isEnabled, isTrue);
    });
  });
}
