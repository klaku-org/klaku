import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_files/src/data/services/environment.dart';
import 'package:klaku_files/src/data/services/opener.dart';
import 'package:klaku_files/src/ui/folder/entries.dart';
import 'package:klaku_files/src/ui/folder/folder_view_model.dart';
import 'package:klaku_files/src/domain/entry.dart';

/// Opens nothing, and keeps what it was asked to open.
class _Opener implements Opener {
  final opened = <String>[];

  @override
  Future<void> open(String path) async => opened.add(path);
}

void main() {
  late FilesEnvironment environment;
  late _Opener opener;
  late FolderViewModel vm;
  const home = '/home/you';

  setUp(() async {
    final sample = await FilesEnvironment.sample();
    opener = _Opener();
    environment = FilesEnvironment(home: sample.home, files: sample.files, trash: sample.trash, places: sample.places, opener: opener);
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
    expect(notices.single.message, '2 things moved to the trash');
    notices.single.onAction!();
    await pumpEventQueue();
    await vm.store.reload();
    expect(vm.state.entries.map((e) => e.name), containsAll(['Groceries.md', 'Lease 2026.pdf']));
  });

  test('a new folder takes the next free name, and a new note opens', () async {
    await vm.go('$home/Desktop');
    await vm.newFolder('Trips');
    expect(vm.state.entries.whereType<FolderEntry>().map((e) => e.name), ['Trips', 'Trips 2']);
    await vm.newNote();
    expect(opener.opened, ['$home/Desktop/Untitled.md']);
  });
}
