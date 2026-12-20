import 'dart:async';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_desktop/src/data/services/compositor_source.dart';
import 'package:klaku_desktop/src/rust/api.dart' as compositor;
import 'package:klaku_desktop/src/rust/frb_generated.dart';
import 'package:klaku_window/klaku_window.dart';

/// The shell's side of the compositor's API (`compositor/src/api.rs`), over a
/// fake of it in place of the compositor.
void main() {
  // The mock can be set once in an isolate, so one fake is reset between tests.
  final fake = _FakeCompositor();
  late CompositorSource source;

  setUpAll(() => CompositorApi.initMock(api: fake));

  setUp(() {
    fake.reset();
    source = CompositorSource.overApi();
  });

  tearDown(() => source.dispose());

  test('windows, popups and subsurfaces are read as the compositor sends them', () async {
    fake.windows.add(
      const compositor.Windows(
        windows: [
          compositor.Window(
            textureId: 3,
            title: 'gedit',
            appId: 'org.gnome.gedit',
            width: 870,
            height: 570,
            serverDecorated: false,
            crop: compositor.Crop(x: 35, y: 32, width: 800, height: 500),
          ),
        ],
        popups: [
          compositor.Popup(
            textureId: 4,
            parentTextureId: 3,
            x: 10,
            y: 20,
            width: 120,
            height: 80,
            crop: compositor.Crop(x: 0, y: 0, width: 120, height: 80),
          ),
        ],
        subsurfaces: [compositor.Subsurface(textureId: 5, parentTextureId: 3, x: 600, y: 60, width: 200, height: 300)],
      ),
    );
    await pumpEventQueue();

    final clients = source.clients.value;
    final window = clients.windows.single;
    expect(window.id, 3);
    expect(window.title, 'gedit');
    expect(window.buffer, const Size(870, 570));
    expect(window.crop, const Rect.fromLTWH(35, 32, 800, 500));
    expect(window.serverDecorated, isFalse);
    final popup = clients.popups.single;
    expect(popup.parent, 3);
    expect(popup.offset, const Offset(10, 20));
    final part = clients.subsurfaces.single;
    expect((part.id, part.parent, part.offset, part.buffer), (5, 3, const Offset(600, 60), const Size(200, 300)));
  });

  test('a client asking to be moved or resized reaches the shell', () async {
    final moves = <int>[];
    final resizes = <(int, WindowEdge)>[];
    source.moveRequests.listen(moves.add);
    source.resizeRequests.listen(resizes.add);

    fake.moves.add(3);
    fake.resizes.add(const compositor.Resize(textureId: 4, edge: compositor.Edge.southEast));
    await pumpEventQueue();

    expect(moves, [3]);
    expect(resizes, [(4, WindowEdge.southEast)]);
  });

  test('every edge the compositor names is one the shell has', () {
    for (final edge in compositor.Edge.values) {
      expect(toWindowEdge(edge).name, edge.name);
    }
  });

  test('content is published once until it changes', () {
    final content = [(3, const Rect.fromLTWH(10, 20, 300, 200))];
    source.showContent(content, focused: 3);
    source.showContent(content, focused: 3);
    expect(fake.content, hasLength(1));
    expect(fake.content.single.$1.single.textureId, 3);

    source.showContent(content, focused: null);
    expect(fake.content, hasLength(2));
    expect(fake.content.last.$2, isNull);
  });

  test('requests reach the compositor in its pixels', () {
    source.resize(3, const Size(800.4, 600.6));
    source.maximize(3, maximized: true, size: const Size(1280, 760));
    source.close(3);
    expect(fake.requests, ['resize 3 800x601', 'maximize 3 true 1280x760', 'close 3']);
  });
}

class _FakeCompositor implements CompositorApiApi {
  var windows = StreamController<compositor.Windows>();
  var moves = StreamController<int>();
  var resizes = StreamController<compositor.Resize>();
  final content = <(List<compositor.ContentRect>, int?)>[];
  final requests = <String>[];

  void reset() {
    windows = StreamController();
    moves = StreamController();
    resizes = StreamController();
    content.clear();
    requests.clear();
  }

  @override
  Stream<compositor.Windows> crateApiWindows() => windows.stream;

  @override
  Stream<int> crateApiMoveRequests() => moves.stream;

  @override
  Stream<compositor.Resize> crateApiResizeRequests() => resizes.stream;

  @override
  void crateApiShowContent({required List<compositor.ContentRect> windows, int? focused}) =>
      content.add((windows, focused));

  @override
  void crateApiClose({required int textureId}) => requests.add('close $textureId');

  @override
  void crateApiResize({required int textureId, required int width, required int height}) =>
      requests.add('resize $textureId ${width}x$height');

  @override
  void crateApiMaximize({required int textureId, required bool maximized, required int width, required int height}) =>
      requests.add('maximize $textureId $maximized ${width}x$height');
}
