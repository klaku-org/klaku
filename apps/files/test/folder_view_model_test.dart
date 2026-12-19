import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_files/src/data/services/ejector.dart';
import 'package:klaku_files/src/data/services/environment.dart';
import 'package:klaku_files/src/data/services/opener.dart';
import 'package:klaku_files/src/domain/entry.dart';
import 'package:klaku_files/src/domain/place.dart';
import 'package:klaku_files/src/ui/folder/entries.dart';
import 'package:klaku_files/src/ui/folder/folder_state.dart';
import 'package:klaku_files/src/ui/folder/folder_view_model.dart';
import 'package:klaku_ui/klaku_ui.dart' show KTileSize;

/// A fake ejector that ejects nothing and records what it was asked to eject.
class _Ejector implements Ejector {
  final ejected = <String>[];

  @override
  Future<void> eject(String path) async => ejected.add(path);
}

/// A fake opener that opens nothing and records what it was asked to open.
class _Opener implements Opener {
  final opened = <String>[];

  @override
  Future<void> open(String path) async => opened.add(path);
}

void main() {
  late FilesEnvironment environment;
  late _Opener opener;
  late _Ejector ejector;
  late FolderViewModel vm;
  const home = '/home/you';

  setUp(() async {
    final sample = await FilesEnvironment.sample();
    opener = _Opener();
    ejector = _Ejector();
    environment = FilesEnvironment(
      home: sample.home,
      files: sample.files,
      trash: sample.trash,
      places: sample.places,
      settings: sample.settings,
      opener: opener,
      ejector: ejector,
    );
    vm = FolderViewModel(environment);
    await vm.start();
  });

  tearDown(() => vm.dispose());

  test('it opens at the home, with the places down the side', () {
    expect(vm.state.name, 'Home');
    expect(vm.state.entries.map((e) => e.name), ['Desktop', 'Documents', 'Downloads', 'Music', 'Pictures']);
    expect(vm.places.map((p) => p.name), contains('Trash'));
  });

  test('a folder opens in place, a file in its app, and back returns', () async {
    await vm.open(vm.state.entries.firstWhere((e) => e.name == 'Desktop'));
    expect(vm.state.name, 'Desktop');
    expect(vm.state.trail.map((c) => c.name), ['Home']);
    await vm.open(vm.state.entries.firstWhere((e) => e.name == 'Groceries.md'));
    expect(opener.opened, ['$home/Desktop/Groceries.md']);
    await vm.back();
    expect(vm.state.name, 'Home');
    await vm.go('$home/Desktop/Trips');
    await vm.up();
    expect(vm.state.name, 'Desktop');
  });

  test('folders come first, and the rest in the order asked', () async {
    await vm.go('$home/Desktop');
    expect(vm.state.entries.map((e) => e.name), ['Trips', 'Groceries.md', 'Lease 2026.pdf', 'Notes.desktop']);
    vm.sort(EntrySort.name, false);
    expect(vm.state.entries.map((e) => e.name), ['Trips', 'Notes.desktop', 'Lease 2026.pdf', 'Groceries.md']);
  });

  test('a search narrows the folder by name, a note\'s title or an app\'s', () async {
    await vm.go('$home/Desktop');
    vm.search('notes');
    expect(vm.state.entries.map((e) => e.name), ['Notes.desktop']);
    expect(vm.state.total, 4);
    await vm.go('$home/Documents');
    expect(vm.state.query, isEmpty);
  });

  test('things moved to the trash can be put back', () async {
    await vm.go('$home/Desktop');
    final notices = <FilesNotice>[];
    vm.notices.listen(notices.add);
    await vm.trash({'Groceries.md', 'Lease 2026.pdf'});
    await pumpEventQueue();
    expect(vm.state.entries.map((e) => e.name), isNot(contains('Groceries.md')));
    expect(notices.single.message, '2 items moved to the trash');
    notices.single.onAction!();
    await pumpEventQueue();
    await vm.store.reload();
    expect(vm.state.entries.map((e) => e.name), containsAll(['Groceries.md', 'Lease 2026.pdf']));
  });

  test('a new folder takes the next free name', () async {
    await vm.go('$home/Desktop');
    await vm.newFolder('Trips');
    expect(vm.state.entries.whereType<FolderEntry>().map((e) => e.name), ['Trips', 'Trips 2']);
  });

  test('things moved into a folder or a place can be moved back, and to the trash is thrown away', () async {
    await vm.go('$home/Desktop');
    final notices = <FilesNotice>[];
    vm.notices.listen(notices.add);
    await vm.moveInto({'Groceries.md', 'Lease 2026.pdf'}, 'Trips');
    await pumpEventQueue();
    expect(vm.state.entries.map((e) => e.name), ['Trips', 'Notes.desktop']);
    expect(notices.last.message, '2 items moved to Trips');
    notices.last.onAction!();
    await pumpEventQueue();
    expect(vm.state.entries.map((e) => e.name), containsAll(['Groceries.md', 'Lease 2026.pdf']));

    await vm.moveTo({'Notes.desktop'}, '$home/.local/share/Trash/files');
    await pumpEventQueue();
    expect(notices.last.message, 'Notes.desktop moved to the trash');
  });

  test('a folder never goes into itself, and the reason is told', () async {
    await vm.go('$home/Desktop');
    final notices = <FilesNotice>[];
    vm.notices.listen(notices.add);
    await vm.moveTo({'Trips'}, '$home/Desktop/Trips/Lisbon');
    await pumpEventQueue();
    expect(notices.single.message, '“Trips” cannot go inside itself.');
  });

  test('things can be moved up the trail, into the folders here, or to a place', () async {
    await vm.go('$home/Desktop/Trips');
    expect(vm.destinationsFor({'Packing.md'}).map((d) => d.name), [
      'Desktop',
      'Home',
      'Lisbon',
      'Documents',
      'Pictures',
      'Music',
      'Downloads',
    ]);
    expect(vm.destinationsFor({'Lisbon'}).map((d) => d.name), isNot(contains('Lisbon')));
  });

  test('a folder kept in the sidebar stays there, and so does how folders show', () async {
    await vm.go('$home/Desktop');
    await vm.keep(vm.state.entries.firstWhere((e) => e.name == 'Trips'));
    vm.showAs(FolderLook.tiles);
    await pumpEventQueue();
    expect(vm.places.where((p) => p.isKept).map((p) => p.name), ['Trips']);

    final again = FolderViewModel(environment);
    addTearDown(again.dispose);
    await again.start();
    expect(again.places.where((p) => p.isKept).map((p) => p.path), ['$home/Desktop/Trips']);
    expect(again.state.look, FolderLook.tiles);
    await again.unkeep(again.places.firstWhere((p) => p.isKept));
    expect(again.places.where((p) => p.isKept), isEmpty);
  });

  test('a device ejected from inside it opens the home first', () async {
    await environment.files.fs.directory('/run/media/you/Stick/Photos').create(recursive: true);
    await vm.go('/run/media/you/Stick/Photos');
    await vm.eject(const Place(name: 'Stick', path: '/run/media/you/Stick', kind: PlaceKind.device, removable: true));
    expect(ejector.ejected, ['/run/media/you/Stick']);
    expect(vm.state.name, 'Home');
  });

  group('a note edited in its tile', () {
    setUp(() => vm.go('$home/Desktop'));

    Entry named(String name) => vm.state.entries.firstWhere((e) => e.name == name);

    test('opens there, drawn large without being kept so, and closes back to its tile', () async {
      await vm.edit(named('Groceries.md'));
      expect(vm.editing, isNotNull);
      expect(vm.state.editing, 'Groceries.md');
      expect(vm.state.layout(4).places['Groceries.md']!.size, KTileSize.large);
      expect(opener.opened, isEmpty);

      vm.stopEditing();
      expect(vm.editing, isNull);
      expect(vm.state.layout(4).places['Groceries.md']!.size, KTileSize.medium);
    });

    test('what is not a note opens in its app', () async {
      await vm.edit(named('Lease 2026.pdf'));
      expect(vm.editing, isNull);
      expect(opener.opened, ['$home/Desktop/Lease 2026.pdf']);
    });

    test('a new note has a tile of its own, last, and nothing is written for it', () async {
      final before = vm.state.entries.map((e) => e.name).toList();
      await vm.newNote();
      expect(vm.state.editing, FolderState.unwritten);
      expect(vm.state.entries.map((e) => e.name), [...before, FolderState.unwritten]);
      expect(vm.state.layout(4).places[FolderState.unwritten]!.size, KTileSize.large);
      vm.stopEditing();
      await vm.store.reload();
      expect(vm.state.entries.map((e) => e.name), before);
      expect(opener.opened, isEmpty);
    });

    test('opened to be shown over the folder, it has no tile', () async {
      await vm.edit(named('Groceries.md'), inTile: false);
      expect(vm.editing, isNotNull);
      expect(vm.state.editing, isNull);
      await vm.newNote(inTile: false);
      expect(vm.state.entries.map((e) => e.name), isNot(contains(FolderState.unwritten)));
    });

    test('another folder opened, it is closed', () async {
      await vm.edit(named('Groceries.md'));
      await vm.go(home);
      expect(vm.editing, isNull);
      expect(vm.state.editing, isNull);
    });
  });
}
