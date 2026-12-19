import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_app/klaku_app.dart';
import 'package:klaku_desktop/src/data/services/environment.dart';
import 'package:klaku_desktop/src/data/services/hosted_source.dart';
import 'package:klaku_desktop/src/ui/desktop/desktop_page.dart';
import 'package:klaku_desktop/src/ui/desktop/desktop_view_model.dart';
import 'package:klaku_window/klaku_window.dart';

/// An app that counts its presses, and shows the screen size it sees, so a
/// test can tell whether it kept its state and what its window is to it.
class _Counter extends StatefulWidget {
  const _Counter(this.window);

  final AppWindow window;

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  var _count = 0;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    return Column(
      children: [
        // The app's own bar, which moves its window.
        Listener(
          onPointerDown: (_) => widget.window.beginMove(),
          child: const SizedBox(height: 30, width: double.infinity, child: Text('bar')),
        ),
        GestureDetector(onTap: () => setState(() => _count++), child: Text('count $_count')),
        Text('screen ${size.width.round()}x${size.height.round()}'),
      ],
    );
  }
}

HostedApp _counter(String title) =>
    HostedApp(appId: 'org.klaku.Test', title: title, size: const Size(300, 200), build: _Counter.new);

void main() {
  group('HostedSource', () {
    test('reports a window opened at its size in physical pixels, drawing its own frame', () {
      final source = HostedSource(ratio: () => 2);
      final id = source.open(_counter('One'));
      final window = source.clients.value.windows.single;
      expect(window.id, id);
      expect(window.title, 'One');
      expect(window.buffer, const Size(600, 400));
      expect(window.serverDecorated, isFalse);
      expect(source.content(id), isNotNull);
    });

    test('grants a resize at once, and forgets a closed window', () {
      final source = HostedSource(ratio: () => 1);
      final id = source.open(_counter('One'));
      source.resize(id, const Size(500, 300));
      expect(source.clients.value.windows.single.buffer, const Size(500, 300));
      source.close(id);
      expect(source.clients.value.windows, isEmpty);
      expect(source.content(id), isNull);
    });

    test("passes the app's own moves, resizes and close to the desktop", () async {
      final source = HostedSource(ratio: () => 1);
      late AppWindow window;
      final id = source.open(
        HostedApp(
          appId: 'org.klaku.Test',
          title: 'One',
          size: const Size(300, 200),
          build: (w) {
            window = w;
            return const SizedBox();
          },
        ),
      );
      expect(window.frameless, isTrue);
      final moves = source.moveRequests.first;
      final resizes = source.resizeRequests.first;
      window
        ..beginMove()
        ..beginResize(WindowEdge.southEast);
      expect(await moves, id);
      expect(await resizes, (id, WindowEdge.southEast));
      window.close();
      expect(source.clients.value.windows, isEmpty);
    });
  });

  group('on the desktop', () {
    late HostedSource source;
    late DesktopViewModel vm;

    Future<void> pumpDesktop(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      source = HostedSource(ratio: () => 1);
      vm = DesktopViewModel(
        DesktopEnvironment(windows: source),
        ratio: () => 1,
        clock: () => DateTime(2026, 12, 19, 9, 30),
      );
      source.open(_counter('One'));
      await tester.pumpWidget(
        KlakuApp(
          id: 'test',
          home: DesktopPage(viewModel: vm, content: source.content),
        ),
      );
      await tester.pump();
    }

    Future<void> tearDownDesktop(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      vm.dispose();
    }

    testWidgets('shows the app, which sees its window as its screen', (tester) async {
      await pumpDesktop(tester);
      expect(find.text('count 0'), findsOneWidget);
      expect(find.text('screen 300x200'), findsOneWidget);
      await tearDownDesktop(tester);
    });

    testWidgets('moves the window when the app asks from its own bar', (tester) async {
      await pumpDesktop(tester);
      final before = tester.getTopLeft(find.text('bar'));
      final gesture = await tester.startGesture(before + const Offset(5, 5));
      await tester.pump();
      await gesture.moveBy(const Offset(100, 40));
      await tester.pump();
      await gesture.up();
      await tester.pump();
      expect(tester.getTopLeft(find.text('bar')), before + const Offset(100, 40));
      await tearDownDesktop(tester);
    });

    testWidgets('keeps the app as it was while its window is minimized', (tester) async {
      await pumpDesktop(tester);
      await tester.tap(find.text('count 0'));
      await tester.pump();
      final id = source.clients.value.windows.single.id;
      vm.onMinimize(id);
      await tester.pump();
      expect(find.text('count 1'), findsNothing);
      vm.onPanelPressed(id);
      await tester.pump();
      expect(find.text('count 1'), findsOneWidget);
      await tearDownDesktop(tester);
    });
  });

  group('an app that opens its own windows', () {
    testWidgets('has each window on the desk, showing what it presents there, and is asked to close one', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final source = HostedSource(ratio: () => 1);
      final vm = DesktopViewModel(
        DesktopEnvironment(windows: source),
        ratio: () => 1,
        clock: () => DateTime(2026, 12, 19, 9, 30),
      );
      final app = _Pair(source.platform('org.klaku.Pair'));
      source.run(_PairApp(app));
      await tester.pumpWidget(
        KlakuApp(
          id: 'test',
          home: source.host(DesktopPage(viewModel: vm, content: source.content)),
        ),
      );
      await tester.pump();
      await tester.pump();
      expect(source.clients.value.windows.map((w) => (w.title, w.appId)), [
        ('first', 'org.klaku.Pair'),
        ('second', 'org.klaku.Pair'),
      ]);
      expect(find.text('in first'), findsOneWidget);
      expect(find.text('in second'), findsOneWidget);

      // Closed from the desktop, the app is asked, and closes it.
      final first = source.clients.value.windows.first.id;
      source.close(first);
      expect(app.asked, ['first']);
      await tester.pump();
      await tester.pump();
      expect(source.clients.value.windows.map((w) => w.title), ['second']);
      expect(find.text('in first'), findsNothing);
      expect(find.text('in second'), findsOneWidget);

      await tester.pumpWidget(const SizedBox());
      vm.dispose();
    });
  });
}

/// An app with two windows of its own, which closes one when asked.
class _Pair extends ChangeNotifier {
  _Pair(WindowPlatform platform) : _platform = platform;

  final WindowPlatform _platform;
  final windows = <String, PlatformWindow>{};
  final asked = <String>[];

  void start() {
    for (final name in ['first', 'second']) {
      windows[name] = _platform.createWindow(
        role: WindowRole.document,
        size: const Size(200, 150),
        title: name,
        onCloseRequested: () {
          asked.add(name);
          windows.remove(name)?.destroy();
          notifyListeners();
        },
      );
    }
    notifyListeners();
  }
}

class _PairApp extends StatefulWidget {
  const _PairApp(this.app);

  final _Pair app;

  @override
  State<_PairApp> createState() => _PairAppState();
}

class _PairAppState extends State<_PairApp> {
  @override
  void initState() {
    super.initState();
    widget.app.start();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.app,
    builder: (context, _) => widget.app._platform.present([
      for (final MapEntry(key: name, value: window) in widget.app.windows.entries)
        (key: ValueKey(name), window: window, child: Text('in $name', textDirection: TextDirection.ltr)),
    ]),
  );
}
