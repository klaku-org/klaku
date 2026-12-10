import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_launcher/src/data/services/sample_app_source.dart';
import 'package:klaku_launcher/src/domain/app.dart';
import 'package:klaku_launcher/src/domain/start.dart';
import 'package:klaku_launcher/src/ui/home/home_view_model.dart';
import 'package:klaku_ui/klaku_ui.dart';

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
    final source = SampleAppSource();
    final vm = HomeViewModel(source: source);
    await vm.load();
    expect(vm.apps.first.label, 'Browser');
    vm.search('ca');
    expect(vm.found.map((a) => a.label), ['Calculator', 'Calendar', 'Camera']);

    final terminal = vm.apps.firstWhere((a) => a.label == 'Terminal');
    expect(vm.isPinned(terminal), isFalse);
    vm.pin(terminal);
    expect(vm.tiles.last.$2, terminal);
    vm.resize(terminal.id, KTileSize.wide);
    expect(vm.tiles.last.$1.size, KTileSize.wide);
    vm.unpin(terminal.id);
    expect(vm.isPinned(terminal), isFalse);

    await vm.launch(terminal);
    expect(source.opened, [terminal]);
  });
}
