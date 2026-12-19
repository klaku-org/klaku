import 'package:file/memory.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_files/src/data/services/desktop_file.dart';
import 'package:klaku_files/src/data/services/folder_files.dart';
import 'package:klaku_files/src/data/services/sample_home.dart';
import 'package:klaku_files/src/domain/app.dart';
import 'package:klaku_files/src/domain/entry.dart';

void main() {
  late MemoryFileSystem fs;
  late FolderFiles files;
  const home = '/home/you';

  setUp(() async {
    fs = MemoryFileSystem();
    await writeSampleHome(fs, home);
    files = FolderFiles(fs);
  });

  test('a folder is read as what each thing in it is, hidden things left out', () async {
    await fs.file('$home/Desktop/.layout.json').writeAsString('{}');
    final entries = {for (final e in await files.list('$home/Desktop')) e.name: e};
    expect(entries.keys, unorderedEquals(['Groceries.md', 'Trips', 'Lease 2026.pdf', 'Notes.desktop']));

    final groceries = entries['Groceries.md'] as TextEntry;
    expect(groceries.title, 'Groceries');
    expect(groceries.excerpt, 'oat milk lemons rice something for Friday');

    final trips = entries['Trips'] as FolderEntry;
    expect(trips.count, 4);
    expect(trips.contents, [EntryMark.text, EntryMark.folder, EntryMark.text, EntryMark.document]);

    expect((entries['Lease 2026.pdf'] as DocumentEntry).detail, '9 bytes');
    expect((entries['Notes.desktop'] as AppEntry).label, 'Notes');
  });

  test('a folder gone reads as empty', () async {
    expect(await files.list('$home/Nowhere'), isEmpty);
  });

  test('a text with no heading has no title, and a long one is cut', () {
    expect(FolderFiles.peekText('Just a line\n\n> quoted\n- [x] done').excerpt, 'Just a line quoted done');
    expect(FolderFiles.peekText('Just a line').title, isNull);
    expect(FolderFiles.peekText('a' * 300).excerpt, endsWith('…'));
  });

  test('sizes are said as people say them', () {
    expect(FolderFiles.sizeInWords(1), '1 byte');
    expect(FolderFiles.sizeInWords(24500), '25 KB');
    expect(FolderFiles.sizeInWords(3100000), '3.1 MB');
  });

  test('a new folder or note takes the next free name', () async {
    expect(await files.newFolder('$home/Desktop', 'Trips'), 'Trips 2');
    expect(await files.newNote('$home/Desktop'), 'Untitled.md');
    expect(await files.newNote('$home/Desktop'), 'Untitled 2.md');
  });

  test('renaming will not take a name in use, nor one no file can have', () async {
    await files.rename('$home/Desktop', 'Groceries.md', 'Shopping.md');
    expect(await fs.file('$home/Desktop/Shopping.md').exists(), isTrue);
    expect(() => files.rename('$home/Desktop', 'Shopping.md', 'Trips'), throwsA(isA<FolderFilesException>()));
    expect(() => files.rename('$home/Desktop', 'Shopping.md', 'a/b'), throwsA(isA<FolderFilesException>()));
  });

  test('moving into a folder keeps both where names meet, and never into itself', () async {
    await fs.file('$home/Desktop/Trips/Groceries.md').writeAsString('other');
    await files.move('$home/Desktop', ['Groceries.md'], '$home/Desktop/Trips');
    expect(await fs.file('$home/Desktop/Trips/Groceries 2.md').exists(), isTrue);
    expect(
      () => files.move('$home/Desktop', ['Trips'], '$home/Desktop/Trips/Lisbon'),
      throwsA(isA<FolderFilesException>()),
    );
  });

  test('a desktop file names its app and how it is started', () {
    final app = DesktopFile.parse(
      '[Desktop Entry]\nName=Text Editor\nName[de]=Texteditor\nExec="/opt/my editor/run" --new %U\nIcon=editor\n[Desktop Action new]\nName=New\n',
    )!;
    expect(app.name, 'Text Editor');
    expect(app.icon, 'editor');
    expect(app.command, ['/opt/my editor/run', '--new']);
    expect(DesktopFile.parse('[Desktop Entry]\nName=Hidden\nNoDisplay=true\n')!.hidden, isTrue);
    expect(DesktopFile.parse('[Other]\nName=No\n'), isNull);
  });

  test('an Android app is a desktop file too, and pinning one writes it', () async {
    const maps = 'com.example.maps/.MapsActivity';
    final name = await files.newApp('$home/Desktop', const DesktopFile.forAndroid(name: 'Maps', component: maps));
    expect(name, 'Maps.desktop');
    expect(DesktopFile.parse(await fs.file('$home/Desktop/Maps.desktop').readAsString())!.android, maps);
    expect(
      await files.newApp('$home/Desktop', const DesktopFile.forAndroid(name: 'Maps', component: maps)),
      'Maps 2.desktop',
    );

    final icon = MemoryImage(Uint8List(1));
    final onPhone = FolderFiles(
      fs,
      androidAppOf: (id) => id == maps ? InstalledApp(id: id, label: 'Maps', image: icon) : null,
    );
    final app = await onPhone.read(fs.file('$home/Desktop/Maps.desktop')) as AppEntry;
    expect((app.label, app.android, app.image, app.tinted), ('Maps', maps, icon, false));
    final gone = await files.read(fs.file('$home/Desktop/Maps.desktop')) as AppEntry;
    expect(gone.image, isNull, reason: 'not installed here: the mark of an app');
    expect(gone.icon, isNotNull);
  });
}
