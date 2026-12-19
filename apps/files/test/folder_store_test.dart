import 'dart:async';
import 'dart:io' show Directory;

import 'package:file/local.dart';
import 'package:file/memory.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_files/src/data/repositories/folder_store.dart';
import 'package:klaku_files/src/data/services/folder_files.dart';
import 'package:klaku_files/src/data/services/places.dart';
import 'package:klaku_files/src/data/services/sample_home.dart';
import 'package:klaku_files/src/domain/place.dart';
import 'package:klaku_ui/klaku_ui.dart';

void main() {
  const home = '/home/you';
  late MemoryFileSystem fs;
  late FolderStore store;

  setUp(() async {
    fs = MemoryFileSystem();
    await writeSampleHome(fs, home);
    store = FolderStore(files: FolderFiles(fs), home: home, named: {'$home/.local/share/Trash/files': 'Trash'});
  });

  tearDown(() => store.dispose());

  test('a folder opens with what is in it and the folders above it', () async {
    await store.open('$home/Desktop/Trips');
    expect(store.name, 'Trips');
    expect(store.loading, isFalse);
    expect(store.entries.map((e) => e.name), unorderedEquals(['Packing.md', 'Itinerary.md', 'Tickets.pdf', 'Lisbon']));
    expect([for (final c in store.trail) (c.name, c.path)], [('Home', home), ('Desktop', '$home/Desktop')]);
    expect(store.trail.last.folders, ['Trips']);
    expect(store.trail.first.folders, containsAll(['Desktop', 'Documents']));
  });

  test('the home has no trail; outside it the trail starts at the root; a named place has none', () async {
    await store.open(home);
    expect(store.name, 'Home');
    expect(store.trail, isEmpty);
    await fs.directory('/media/stick').create(recursive: true);
    await store.open('/media/stick');
    expect(store.trail.map((c) => c.name), ['Computer', 'media']);
    await store.open('$home/.local/share/Trash/files');
    expect(store.name, 'Trash');
    expect(store.trail, isEmpty);
  });

  test('a change made through it shows at once', () async {
    await store.open('$home/Desktop');
    final name = await store.newFolder();
    expect(store.entries.map((e) => e.name), contains(name));
    await store.rename('Groceries.md', 'Shopping.md');
    expect(store.entries.map((e) => e.name), containsAll(['Shopping.md', 'New folder']));
  });

  test('an arrangement is kept in the folder, and read back with it', () async {
    await store.open('$home/Desktop');
    final shown = [for (final e in store.entries) (e.name, KTileSize.small)];
    await store.arrange(KTileLayout.packed(4, [for (final (name, size) in shown.reversed) (name, size)]));
    await store.recolour('Trips', KSwatchName.rose);
    expect(await fs.file('$home/Desktop/.layout.json').exists(), isTrue);

    final again = FolderStore(files: FolderFiles(fs), home: home);
    addTearDown(again.dispose);
    await again.open('$home/Desktop');
    expect(again.layoutFor(4, shown).readingOrder, [for (final (name, _) in shown.reversed) name]);
    expect(again.entries.firstWhere((e) => e.name == 'Trips').swatch, KSwatchName.rose);

    await again.rename('Trips', 'Travel');
    expect(again.layout.swatches, {'Travel': KSwatchName.rose});
  });

  test('the places are the home\'s own folders, the trash and what is mounted', () async {
    await fs.directory('/run/media/you/Sandisk').create(recursive: true);
    final places = await XdgPlaces(
      fs: fs,
      home: home,
      trash: '$home/.local/share/Trash/files',
      media: '/run/media/you',
    ).read();
    expect(
      [for (final p in places) (p.name, p.kind)],
      [
        ('Desktop', PlaceKind.desktop),
        ('Documents', PlaceKind.documents),
        ('Pictures', PlaceKind.pictures),
        ('Music', PlaceKind.music),
        ('Downloads', PlaceKind.downloads),
        ('Trash', PlaceKind.trash),
        ('Sandisk', PlaceKind.device),
      ],
    );
  });

  test('a change made by anything else shows a moment after', () async {
    final dir = await Directory.systemTemp.createTemp('klaku_files_');
    addTearDown(() => dir.delete(recursive: true));
    const fs = LocalFileSystem();
    final local = FolderStore(files: FolderFiles(fs), home: dir.path, settle: Duration.zero);
    addTearDown(local.dispose);
    await local.open(dir.path);
    expect(local.entries, isEmpty);

    final changed = Completer<void>();
    local.addListener(() {
      if (local.entries.isNotEmpty && !changed.isCompleted) changed.complete();
    });
    await fs.file('${dir.path}/Made elsewhere.md').writeAsString('hello');
    await changed.future.timeout(const Duration(seconds: 5));
    expect(local.entries.single.name, 'Made elsewhere.md');
  });
}
