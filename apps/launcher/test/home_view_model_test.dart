import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_launcher/src/data/repositories/start_store.dart';
import 'package:klaku_launcher/src/domain/app.dart';
import 'package:klaku_launcher/src/domain/start.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'support.dart';

LaunchableApp app(String label) => LaunchableApp(id: 'x/$label', label: label, icon: const GlyphIcon(KIcons.circle));

void main() {
  test('a new start screen pins the apps a phone is opened for, found by name', () {
    final tiles = firstTiles([app('Clock'), app('Google Messages'), app('Chrome'), app('Phone'), app('Camera'), app('Files')]);
    expect(tiles.map((t) => t.appId), ['x/Phone', 'x/Google Messages', 'x/Camera', 'x/Chrome']);
    expect(tiles.map((t) => t.size), [KTileSize.medium, KTileSize.medium, KTileSize.small, KTileSize.small]);
    // With none of those, the first few.
    expect(firstTiles([app('Alpha'), app('Beta')]).map((t) => t.appId), ['x/Alpha', 'x/Beta']);
  });

  test('an app keeps its colour', () {
    expect(swatchFor('x/Phone'), swatchFor('x/Phone'));
  });

  test('apps are by name; search narrows them; pinning, resizing and unpinning change start', () async {
    final f = Fixture();
    final vm = f.viewModel;
    await vm.load();
    expect(vm.apps.first.label, 'Browser');
    vm.search('ca');
    expect(vm.found.map((a) => a.label), ['Calculator', 'Calendar', 'Camera']);

    final terminal = vm.apps.firstWhere((a) => a.label == 'Terminal');
    expect(vm.isPinned(terminal), isFalse);
    await vm.pin(terminal);
    expect(vm.tiles.last.$2, terminal);
    await vm.resize(terminal.id, KTileSize.wide);
    expect(vm.tiles.last.$1.size, KTileSize.wide);
    await vm.unpin(terminal.id);
    expect(vm.isPinned(terminal), isFalse);

    await vm.launch(terminal);
    expect(f.source.opened, [terminal]);
  });

  test('start is kept: a launcher started again comes back as it was left', () async {
    final f = Fixture();
    await f.viewModel.load();
    final terminal = f.viewModel.apps.firstWhere((a) => a.label == 'Terminal');
    await f.viewModel.pin(terminal);
    await f.viewModel.recolour(terminal.id, KSwatchName.graphite);

    final again = StartStore(f.startFile);
    await again.load(f.viewModel.apps);
    expect(again.tiles.last, StartTile(appId: terminal.id, size: KTileSize.small, swatch: KSwatchName.graphite));
    expect(again.tiles, f.viewModel.tiles.map((t) => t.$1).toList());
  });

  test('a broken file is as good as none: start begins again', () async {
    final f = Fixture();
    await f.startFile.file.create(recursive: true);
    await f.startFile.file.writeAsString('{not json');
    await f.viewModel.load();
    expect(f.viewModel.tiles, isNotEmpty);
  });

  test('the apps are read again when they change, not otherwise', () async {
    final f = Fixture();
    await f.viewModel.load();
    final before = f.viewModel.apps.length;
    f.source.install(app('Zither'));
    await pumpEventQueue();
    expect(f.viewModel.apps.length, before + 1);
    expect(f.viewModel.apps.last.label, 'Zither');
  });

  test('Home pressed asks for start and clears the search', () async {
    final f = Fixture();
    await f.viewModel.load();
    f.viewModel.search('ca');
    var asked = 0;
    f.viewModel.toStart.listen((_) => asked++);
    f.home.press();
    await pumpEventQueue();
    expect(asked, 1);
    expect(f.viewModel.query, '');
  });
}
