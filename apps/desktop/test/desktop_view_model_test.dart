import 'dart:async';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart' show AxisDirection;
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_desktop/src/data/services/environment.dart';
import 'package:klaku_desktop/src/data/services/window_source.dart';
import 'package:klaku_desktop/src/domain/client.dart';
import 'package:klaku_desktop/src/ui/desktop/desktop_state.dart';
import 'package:klaku_desktop/src/ui/desktop/desktop_view_model.dart';
import 'package:klaku_window/klaku_window.dart';

/// A fake compositor that records requests and reports whatever the test gives
/// it.
class _Recorder implements WindowSource {
  final _clients = ValueNotifier(const Clients());
  final moves = StreamController<int>.broadcast();
  final resizes = StreamController<(int, WindowEdge)>.broadcast();
  final requests = <String>[];

  void report(List<Client> windows, [List<Popup> popups = const [], List<Subsurface> subsurfaces = const []]) =>
      _clients.value = Clients(windows: windows, popups: popups, subsurfaces: subsurfaces);

  @override
  ValueListenable<Clients> get clients => _clients;
  @override
  Stream<int> get moveRequests => moves.stream;
  @override
  Stream<(int, WindowEdge)> get resizeRequests => resizes.stream;
  @override
  void close(int id) => requests.add('close $id');
  @override
  void resize(int id, Size size) => requests.add('resize $id ${size.width}x${size.height}');
  @override
  void maximize(int id, {required bool maximized, required Size size}) =>
      requests.add('maximize $id $maximized ${size.width}x${size.height}');
  @override
  void showContent(List<(int, Rect)> content, {required int? focused}) =>
      requests.add('content ${content.map((c) => c.$1).join(',')} focused $focused');
  @override
  void dispose() {}
}

void main() {
  late _Recorder source;
  late DesktopViewModel vm;

  setUp(() {
    source = _Recorder();
    // At a ratio of 2, as on a screen of twice the density: the program's
    // pixels are twice the desktop's.
    vm = DesktopViewModel(
      DesktopEnvironment(windows: source),
      ratio: () => 2,
      clock: () => DateTime(2026, 12, 18, 9, 30),
    );
  });
  tearDown(() => vm.dispose());

  final decorated = Client(id: 1, title: 'Notes', buffer: Size(800, 600), serverDecorated: true);

  DesktopWindow window(int id) => vm.state.windows.singleWhere((w) => w.id == id);

  test('a window is drawn at its program\'s size, under a title bar', () {
    source.report([decorated]);
    final w = window(1);
    expect(w.frame.size, const Size(400, 300 + DesktopWindow.titleHeight));
    expect(w.content.size, const Size(400, 300));
    expect(w.focused, isTrue);
  });

  test('a window drawing its own frame is its window geometry, its shadow cut off', () {
    source.report([
      Client(id: 1, title: 'gedit', buffer: const Size(870, 570), crop: const Rect.fromLTWH(35, 32, 800, 500)),
    ]);
    final w = window(1);
    expect(w.decorated, isFalse);
    expect(w.frame.size, const Size(400, 250));
    expect(w.crop, const Rect.fromLTWH(17.5, 16, 400, 250));
  });

  test('a window moves with the pointer from where its title bar was pressed', () {
    source.report([decorated]);
    final from = window(1).frame.topLeft;
    // The title bar has the press first, then the desktop.
    vm.onMoveStart(1);
    vm.onPointerDown(const Offset(200, 200));
    vm.onPointerMove(const Offset(220, 215));
    vm.onPointerMove(const Offset(260, 230));
    vm.onPointerUp();
    vm.onPointerMove(const Offset(900, 900));
    expect(window(1).frame.topLeft, from + const Offset(60, 30));
  });

  test('a window is never moved above the desk', () {
    source.report([decorated]);
    vm.onMoveStart(1);
    vm.onPointerDown(const Offset(200, 200));
    vm.onPointerMove(const Offset(200, 0));
    expect(window(1).frame.top, 0);
  });

  test('a program asking to be moved is moved as a title bar would move it', () {
    source.report([decorated]);
    final from = window(1).frame.topLeft;
    // The press reaches the program, which then asks.
    vm.onPointerDown(const Offset(10, 10));
    source.moves.add(1);
    return Future(() {
      vm.onPointerMove(const Offset(20, 30));
      vm.onPointerMove(const Offset(30, 50));
      expect(window(1).frame.topLeft, from + const Offset(20, 40));
    });
  });

  test('a grip asks the program to draw at the size dragged to, in its own pixels', () {
    source.report([decorated]);
    vm.onResizeStart(1, WindowEdge.southEast);
    vm.onPointerDown(const Offset(500, 500));
    vm.onPointerMove(const Offset(550, 520));
    // 400 + 50 wide; 332 + 20 tall, less the title bar: 320 of content.
    expect(source.requests.last, 'resize 1 900.0x640.0');
  });

  test('a program asking to be resized by its edge is resized as a grip would', () {
    source.report([decorated]);
    vm.onPointerDown(const Offset(500, 500));
    source.resizes.add((1, WindowEdge.east));
    return Future(() {
      vm.onPointerMove(const Offset(530, 500));
      expect(source.requests.last, 'resize 1 860.0x600.0');
    });
  });

  test('resized by its left edge, a window keeps its right edge where it was', () {
    source.report([decorated]);
    final right = window(1).frame.right;
    vm.onResizeStart(1, WindowEdge.west);
    vm.onPointerDown(const Offset(100, 100));
    vm.onPointerMove(const Offset(60, 100));
    // The program draws at the size asked: 40 wider.
    source.report([Client(id: 1, title: 'Notes', buffer: const Size(880, 600), serverDecorated: true)]);
    expect(window(1).frame.width, 440);
    expect(window(1).frame.right, right);
  });

  test('maximize asks for the desk\'s size, and restore for the size it had', () {
    source.report([decorated]);
    vm.onDeskSize(const Size(1280, 760));
    vm.onMaximize(1);
    expect(source.requests.last, 'maximize 1 true 2560.0x${(760 - DesktopWindow.titleHeight) * 2}');
    expect(window(1).maximized, isTrue);
    expect(window(1).frame.topLeft, Offset.zero);
    vm.onMaximize(1);
    expect(source.requests.last, 'maximize 1 false 800.0x600.0');
    expect(window(1).maximized, isFalse);
  });

  test('Super+arrows hold the window in use to a half, and free it again', () {
    source.report([decorated]);
    vm.onDeskSize(const Size(1280, 760));
    final free = window(1).frame;
    vm.onSnap(AxisDirection.left);
    // Half the desk, less the title bar, in the program's pixels.
    expect(source.requests.last, 'resize 1 1280.0x${(760 - DesktopWindow.titleHeight) * 2}');
    expect(window(1).frame.topLeft, Offset.zero);
    expect(window(1).tiled, isTrue);
    vm.onSnap(AxisDirection.right);
    expect(window(1).frame.topLeft, const Offset(640, 0));
    vm.onSnap(AxisDirection.right);
    expect(source.requests.last, 'resize 1 800.0x600.0');
    expect(window(1).frame.topLeft, free.topLeft);
    expect(window(1).tiled, isFalse);
  });

  test('Super+Down frees a held window, and puts a free one away', () {
    source.report([decorated]);
    vm.onSnap(AxisDirection.up);
    expect(window(1).maximized, isTrue);
    vm.onSnap(AxisDirection.down);
    expect(window(1).maximized, isFalse);
    vm.onSnap(AxisDirection.down);
    expect(window(1).minimized, isTrue);
  });

  test('Alt+Tab goes down the stack as it was, and starts again after Alt', () {
    source.report([
      for (final id in [1, 2, 3]) decorated.withId(id),
    ]);
    expect(vm.state.windows.last.id, 3);
    vm.onCycle();
    expect(window(2).focused, isTrue);
    vm.onCycle();
    expect(window(1).focused, isTrue);
    vm.onCycleDone();
    // The one used before is one Tab away.
    vm.onCycle();
    expect(window(2).focused, isTrue);
  });

  test('the panel puts away the window in use, and brings up any other', () {
    source.report([decorated, Client(id: 2, title: 'Files', buffer: const Size(800, 600), serverDecorated: true)]);
    vm.onPanelPressed(2);
    expect(window(2).minimized, isTrue);
    expect(window(1).focused, isTrue);
    vm.onPanelPressed(2);
    expect(window(2).minimized, isFalse);
    expect(window(2).focused, isTrue);
  });

  test('a popup hangs from where its parent\'s window is', () {
    source.report([decorated], [Popup(id: 5, parent: 1, offset: const Offset(20, 40), buffer: const Size(200, 100))]);
    final popup = vm.state.popups.single;
    expect(popup.rect, (window(1).content.topLeft + const Offset(10, 20)) & const Size(100, 50));
  });

  test('a part of a window is placed from its surface, shadow and all, and stays with it', () {
    // A program drawing its own frame: its window is 26, 23 into its buffer.
    final gedit = Client(
      id: 1,
      title: 'gedit',
      buffer: const Size(852, 552),
      crop: const Rect.fromLTWH(26, 23, 800, 500),
    );
    source.report(
      [gedit, decorated.withId(2)],
      const [],
      [
        const Subsurface(id: 7, parent: 1, offset: Offset(600, 60), buffer: Size(200, 300)),
        // A part of that part: placed from it.
        const Subsurface(id: 8, parent: 7, offset: Offset(20, 40), buffer: Size(100, 50)),
      ],
    );
    final w = window(1);
    // The surface's top-left is the window's, less the shadow.
    final surface = w.content.topLeft - const Offset(13, 11.5);
    expect(w.parts.map((p) => p.rect), [
      (surface + const Offset(300, 30)) & const Size(100, 150),
      (surface + const Offset(310, 50)) & const Size(50, 25),
    ]);
    // Drawn with its window, under the window above, not over every window.
    expect(vm.state.popups, isEmpty);
    expect(window(2).parts, isEmpty);
  });

  test('a popup coming, with no window changed, is drawn', () {
    source.report([decorated]);
    var drawn = 0;
    vm.addListener(() => drawn++);
    source.report([decorated], [Popup(id: 5, parent: 1, offset: Offset.zero, buffer: const Size(200, 100))]);
    expect(drawn, 1);
    expect(vm.state.popups, hasLength(1));
  });

  test('a hidden part, and a window with nothing drawn, are not shown', () {
    source.report(
      [decorated, Client(id: 2, title: 'not yet', buffer: Size.zero)],
      const [],
      [const Subsurface(id: 7, parent: 1, offset: Offset.zero, buffer: Size.zero)],
    );
    expect(vm.state.windows.map((w) => w.id), [1]);
    expect(window(1).parts, isEmpty);
  });

  test('closing is a request; the window goes when its program does', () {
    source.report([decorated]);
    vm.onClose(1);
    expect(source.requests.last, 'close 1');
    expect(vm.state.windows, hasLength(1));
    source.report([]);
    expect(vm.state.windows, isEmpty);
  });

  test('the content shown says which window has the keyboard', () {
    source.report([decorated]);
    vm.onContent([(1, const Rect.fromLTWH(0, 32, 400, 300))]);
    expect(source.requests.last, 'content 1 focused 1');
  });
}

extension on Client {
  Client withId(int id) => Client(id: id, title: title, buffer: buffer, crop: crop, serverDecorated: serverDecorated);
}
