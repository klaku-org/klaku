import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// The components file managers, desktops and file-based home screens are built
/// from: the trail above a title, the sidebar, file tiles and tables, sheets,
/// long-pressing empty cells, multi-selection, dragging, and the bottom bar.
void main() {
  group('a trail', () {
    testWidgets('goes to a step, and opens what is in it from its chevron', (tester) async {
      final went = <String>[];
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        KApp(
          home: Column(
            children: [
              KPageTitle(
                title: 'Lisbon',
                trail: [
                  KCrumb(label: 'Desktop', semanticIdentifier: 'desktop', onPressed: () => went.add('desktop')),
                  KCrumb(
                    label: 'Trips',
                    semanticIdentifier: 'trips',
                    onPressed: () => went.add('trips'),
                    items: [KMenuItem(label: 'Porto', onPressed: () => went.add('porto'))],
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      expect(find.bySemanticsLabel('Path'), findsOneWidget, reason: 'heard as one group');
      await tester.tap(find.text('Desktop'));
      expect(went, ['desktop']);

      expect(
        tester.getSemantics(find.bySemanticsIdentifier('trips.menu')),
        isSemantics(
          label: 'What is in Trips',
          isButton: true,
          hasTapAction: true,
          hasEnabledState: true,
          isEnabled: true,
          isFocusable: true,
          hasFocusAction: true,
        ),
      );
      await tester.tap(find.bySemanticsIdentifier('trips.menu'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Porto'));
      await tester.pumpAndSettle();
      expect(went, ['desktop', 'porto']);
      expect(find.text('Lisbon'), findsOneWidget, reason: 'the place itself is the title, not a step');
      semantics.dispose();
    });

    testWidgets('a step takes what is dropped on it', (tester) async {
      final dropped = <Object>[];
      await tester.pumpWidget(
        KApp(
          density: KDensity.compact,
          home: Column(
            children: [
              KPageTitle(
                title: 'Lisbon',
                trail: [KCrumb(label: 'Trips', onPressed: () {}, onDrop: dropped.add)],
              ),
              const SizedBox(height: 100),
              const KDraggable<String>(
                data: 'Harbour.jpg',
                child: SizedBox(width: 80, height: 80, child: Text('Harbour')),
              ),
            ],
          ),
        ),
      );
      final drag = await tester.startGesture(tester.getCenter(find.text('Harbour')));
      await drag.moveTo(tester.getCenter(find.text('Trips')));
      await tester.pump();
      await drag.up();
      await tester.pump();
      expect(dropped, ['Harbour.jpg']);
    });
  });

  group('a sidebar', () {
    Widget sidebar({double width = 220, List<String>? opened}) => KApp(
      density: KDensity.compact,
      home: Row(
        children: [
          SizedBox(
            width: width,
            child: KSidebar(
              label: 'Places',
              sections: [
                KSidebarSection(
                  items: [
                    KSidebarItem(label: 'Desktop', icon: KIcons.layoutGrid, onPressed: () => opened?.add('desktop')),
                    KSidebarItem(
                      label: 'Documents',
                      icon: KIcons.fileText,
                      selected: true,
                      onPressed: () => opened?.add('documents'),
                    ),
                  ],
                ),
                KSidebarSection(
                  title: 'devices',
                  items: [
                    KSidebarItem(
                      label: 'Sandisk',
                      icon: KIcons.usb,
                      semanticIdentifier: 'sandisk',
                      onPressed: () => opened?.add('sandisk'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: KButton(label: 'after', onPressed: () {}),
            ),
          ),
        ],
      ),
    );

    testWidgets('is one Tab stop, on where the window is, the arrows moving through it', (tester) async {
      final opened = <String>[];
      await tester.pumpWidget(sidebar(opened: opened));
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(Focus.of(tester.element(find.text('Documents'))).hasFocus, isTrue);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(opened, ['sandisk']);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(Focus.of(tester.element(find.text('after'))).hasFocus, isTrue, reason: 'one Tab leaves it');
    });

    testWidgets('narrow, it is icons, each still named', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(sidebar(width: 64));
      expect(find.text('Documents'), findsNothing);
      expect(find.text('devices'.toUpperCase()), findsNothing);
      expect(tester.getSemantics(find.bySemanticsIdentifier('sandisk')).label, 'Sandisk');
      semantics.dispose();
    });
  });

  group('a file tile', () {
    testWidgets('is heard by its name, and as ticked while things are chosen', (tester) async {
      final semantics = tester.ensureSemantics();
      await tester.pumpWidget(
        KApp(
          home: Center(
            child: SizedBox(
              width: 200,
              child: KGrid(
                columns: 2,
                children: [
                  KFileTile.folder(
                    name: 'Trips',
                    count: 7,
                    checked: true,
                    semanticIdentifier: 'trips',
                    onPressed: () {},
                  ),
                  KFileTile.document(
                    name: 'Lease 2026',
                    type: 'PDF',
                    detail: '3 pages',
                    semanticIdentifier: 'lease',
                    onPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      final trips = tester.getSemantics(find.bySemanticsIdentifier('trips'));
      expect(trips.label, 'Trips, 7');
      expect(trips.getSemanticsData().flagsCollection.isChecked, ui.CheckedState.isTrue);
      expect(tester.getSemantics(find.bySemanticsIdentifier('lease')).label, 'Lease 2026');
      semantics.dispose();
    });
  });

  group('a sheet', () {
    Future<BuildContext> pump(WidgetTester tester, KDensity density) async {
      late BuildContext context;
      await tester.pumpWidget(
        KApp(
          density: density,
          home: Center(
            child: Builder(
              builder: (c) {
                context = c;
                return const SizedBox(width: 80, height: 40);
              },
            ),
          ),
        ),
      );
      return context;
    }

    testWidgets('under a finger rises, and a press on its grab bar closes it', (tester) async {
      final context = await pump(tester, KDensity.comfortable);
      unawaited(showKSheet<void>(context: context, title: 'add here', builder: (_) => const Text('New note')));
      await tester.pumpAndSettle();
      expect(
        tester.getBottomLeft(find.byType(KTone).last).dy,
        tester.view.physicalSize.height / tester.view.devicePixelRatio,
        reason: 'at the foot of the screen',
      );
      await tester.tap(find.bySemanticsLabel('Close'));
      await tester.pumpAndSettle();
      expect(find.text('New note'), findsNothing);
    });

    testWidgets('under a finger, dragged down, it closes', (tester) async {
      final context = await pump(tester, KDensity.comfortable);
      unawaited(
        showKSheet<void>(
          context: context,
          title: 'add here',
          builder: (_) => const SizedBox(height: 200, child: Text('New note')),
        ),
      );
      await tester.pumpAndSettle();
      await tester.fling(find.text('add here'), const Offset(0, 300), 1000);
      await tester.pumpAndSettle();
      expect(find.text('New note'), findsNothing);
    });

    testWidgets('under a mouse is by what opened it, and Escape closes it', (tester) async {
      final context = await pump(tester, KDensity.compact);
      unawaited(showKSheet<void>(context: context, title: 'add here', builder: (_) => const Text('New note')));
      await tester.pumpAndSettle();
      final opener = tester.getRect(find.byType(SizedBox).first);
      expect(
        (tester.getTopLeft(find.text('add here')).dy - opener.bottom).abs(),
        lessThan(40),
        reason: 'just below its opener',
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('New note'), findsNothing);
    });
  });

  group('a board', () {
    final layout = KTileLayout(4, {
      'Phone': const KTilePlace(KTileSize.medium, 0, 0),
      'Notes': const KTilePlace(KTileSize.small, 2, 0),
    });

    testWidgets('asks what goes in an empty cell held, and marks it until answered', (tester) async {
      final held = <(int, int)>[];
      final answer = Completer<void>();
      await tester.pumpWidget(
        KApp(
          density: KDensity.comfortable,
          home: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: 348,
              child: KTileBoard(
                layoutOf: (_) => layout,
                onArranged: (_) {},
                onHoldHole: (column, row, _) {
                  held.add((column, row));
                  return answer.future;
                },
                tileBuilder: (context, id) =>
                    KAppTile(label: id, swatch: KSwatchName.sky, size: layout.places[id]!.size, onPressed: () {}),
              ),
            ),
          ),
        ),
      );
      // A cell's pitch is 89: the fourth column of the first row is empty.
      await tester.longPressAt(tester.getTopLeft(find.byType(KTileBoard)) + const Offset(3 * 89 + 40, 40));
      await tester.pump();
      expect(held, [(3, 0)]);
      expect(find.byType(CustomPaint), findsWidgets);
      final marks = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .where((p) => p.painter.runtimeType.toString() == '_HolePainter');
      expect(marks, hasLength(1), reason: 'marked while asked');
      answer.complete();
      // Answered in a microtask, and marked off in the frame after.
      await tester.pump();
      await tester.pump();
      expect(
        tester
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .where((p) => p.painter.runtimeType.toString() == '_HolePainter'),
        isEmpty,
      );

      await tester.longPressAt(tester.getTopLeft(find.byType(KTileBoard)) + const Offset(40, 40));
      await tester.pump();
      expect(held, [(3, 0)], reason: 'a tile held is not a hole');
    });
  });

  group('choosing', () {
    testWidgets('a bar counts what is chosen, and its way out stops choosing', (tester) async {
      final selection = KSelection<String>();
      await tester.pumpWidget(
        KApp(
          home: Column(
            children: [
              ListenableBuilder(
                listenable: selection,
                builder: (context, _) => KListRow(
                  title: const Text('Taxes.ods'),
                  checked: selection.checkedOf('taxes'),
                  onPressed: () => selection.toggle('taxes'),
                ),
              ),
              const Spacer(),
              KSelectionBar(
                selection: selection,
                actions: [KCommandButton(icon: KIcons.trash2, label: 'delete', onPressed: () {})],
              ),
            ],
          ),
        ),
      );
      expect(find.text('delete'), findsNothing, reason: 'no bar while nothing is chosen');
      selection.start('lease');
      await tester.pump();
      await tester.tap(find.text('Taxes.ods'));
      await tester.pump();
      expect(find.text('2 selected'), findsOneWidget);
      expect(selection.chosen, {'lease', 'taxes'});
      await tester.tap(find.bySemanticsLabel('Clear selection'));
      await tester.pump();
      expect(selection.active, isFalse);
      expect(find.text('delete'), findsNothing);
    });
  });

  group('a table', () {
    final rows = ['Lease 2026.pdf', 'Taxes.ods', 'Boiler manual.pdf'];

    Widget table({void Function(int, bool)? onSort, List<String>? opened, int? sortColumn, bool ascending = true}) =>
        KApp(
          density: KDensity.compact,
          home: Column(
            children: [
              SizedBox(
                height: 300,
                width: 600,
                child: KTable<String>(
                  columns: [
                    KColumn(label: 'Name', cell: (_, r) => Text(r)),
                    KColumn(label: 'Kind', width: 120, muted: true, cell: (_, r) => Text(r.split('.').last)),
                  ],
                  rows: rows,
                  sortColumn: sortColumn,
                  ascending: ascending,
                  onSort: onSort,
                  onPressed: opened?.add,
                ),
              ),
              KButton(label: 'after', onPressed: () {}),
            ],
          ),
        );

    testWidgets('sorts by a header pressed, the other way pressed again', (tester) async {
      final sorts = <(int, bool)>[];
      await tester.pumpWidget(table(onSort: (c, a) => sorts.add((c, a)), sortColumn: 0));
      await tester.tap(find.text('Name'));
      await tester.tap(find.text('Kind'));
      expect(sorts, [(0, false), (1, true)]);
    });

    testWidgets('its rows are one Tab stop, the arrows moving through them', (tester) async {
      final opened = <String>[];
      await tester.pumpWidget(table(opened: opened));
      for (var i = 0; i < 3; i++) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      }
      await tester.pump();
      expect(Focus.of(tester.element(find.text('Lease 2026.pdf'))).hasFocus, isTrue, reason: 'past the two headers');
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      expect(opened, ['Taxes.ods']);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect(Focus.of(tester.element(find.text('after'))).hasFocus, isTrue);
    });

    testWidgets('a column is made wider by dragging its header\'s end', (tester) async {
      await tester.pumpWidget(table());
      final before = tester.getTopLeft(find.text('Kind')).dx;
      await tester.drag(find.bySemanticsLabel('Width of Name'), const Offset(-60, 0));
      await tester.pump();
      expect(tester.getTopLeft(find.text('Kind')).dx, closeTo(before - 60, 1));
    });

    testWidgets('a row is dragged onto a row that takes it, and not onto one that does not', (tester) async {
      final dropped = <(String, Object)>[];
      await tester.pumpWidget(
        KApp(
          density: KDensity.compact,
          home: SizedBox(
            height: 300,
            width: 600,
            child: KTable<String>(
              columns: [KColumn(label: 'Name', cell: (_, r) => Text(r))],
              rows: rows,
              onPressed: (_) {},
              dragDataOf: (r) => r,
              onDropOn: (r, data) => dropped.add((r, data)),
              // Only a PDF takes what is dropped, as only a folder would.
              canDropOn: (r, data) => r.endsWith('.pdf') && r != data,
            ),
          ),
        ),
      );
      Future<void> drag(String from, String to) async {
        final gesture = await tester.startGesture(tester.getCenter(find.text(from)));
        await gesture.moveBy(const Offset(0, 4));
        await gesture.moveTo(tester.getCenter(find.text(to).first));
        await tester.pump();
        await gesture.up();
        await tester.pumpAndSettle();
      }

      await drag('Taxes.ods', 'Boiler manual.pdf');
      await drag('Boiler manual.pdf', 'Taxes.ods');
      expect(dropped, [('Boiler manual.pdf', 'Taxes.ods')]);
    });
  });

  for (final (name, mode) in [('light', KThemeMode.light), ('dark', KThemeMode.dark)]) {
    testWidgets('files on a desktop, $name', (tester) async {
      await tester.binding.setSurfaceSize(const Size(900, 520));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final selection = KSelection<String>()..addAll(['Taxes.ods']);
      await tester.pumpWidget(
        KApp(
          themeMode: mode,
          density: KDensity.compact,
          home: _Desktop(selection: selection),
        ),
      );
      await expectLater(find.byType(KApp), matchesGoldenFile('goldens/files_desktop_$name.png'));
    });

    testWidgets('files on a phone, $name', (tester) async {
      await tester.binding.setSurfaceSize(const Size(2 * 390, 760));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final picture = await tester.runAsync(_picture);
      await tester.pumpWidget(
        KApp(
          themeMode: mode,
          density: KDensity.comfortable,
          home: _Phone(picture: picture!),
        ),
      );
      await tester.runAsync(() => precacheImage(picture, tester.element(find.byType(_Phone))));
      // An empty cell held on the second, and what can be added there.
      await tester.longPressAt(
        tester.getTopLeft(find.byType(KTileBoard).last) + const Offset(3 * 89 + 40, 3 * 89 + 40),
      );
      await tester.pumpAndSettle();
      await expectLater(find.byType(KApp), matchesGoldenFile('goldens/files_phone_$name.png'));
    });
  }
}

/// Draws an image to display: a field under a sky.
Future<ImageProvider> _picture() async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  // klaku: a picture's own colours, not the design system's.
  canvas.drawRect(const Rect.fromLTWH(0, 0, 160, 160), Paint()..color = const Color(0xFFD3E4C8));
  canvas.drawRect(const Rect.fromLTWH(0, 90, 160, 70), Paint()..color = const Color(0xFF8FB07A));
  final image = await recorder.endRecording().toImage(160, 160);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  return MemoryImage(png!.buffer.asUint8List());
}

class _Desktop extends StatelessWidget {
  const _Desktop({required this.selection});

  final KSelection<String> selection;

  @override
  Widget build(BuildContext context) {
    final files = [
      ('Groceries.md', 'Note', 'Today'),
      ('Taxes.ods', 'Sheet', '20 Nov'),
      ('Lease 2026.pdf', 'PDF', '28 Nov'),
      ('Trips', 'Folder', '30 Nov'),
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          width: 200,
          child: KSidebar(
            label: 'Places',
            sections: [
              KSidebarSection(
                items: [
                  KSidebarItem(
                    label: 'Desktop',
                    icon: KIcons.layoutGrid,
                    selected: true,
                    trailing: const Text('9'),
                    onPressed: () {},
                  ),
                  KSidebarItem(label: 'Documents', icon: KIcons.fileText, onPressed: () {}),
                  KSidebarItem(label: 'Downloads', icon: KIcons.download, onPressed: () {}),
                ],
              ),
              KSidebarSection(
                title: 'kept',
                items: [KSidebarItem(label: 'Trips', icon: KIcons.folder, onPressed: () {})],
              ),
              KSidebarSection(
                title: 'devices',
                items: [
                  KSidebarItem(
                    label: 'Sandisk 32 GB',
                    icon: KIcons.usb,
                    trailing: KIconButton(icon: KIcons.eject, tooltip: 'Eject', onPressed: () {}),
                    onPressed: () {},
                  ),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KPageTitle(
                title: 'Desktop',
                trail: [KCrumb(label: 'Home', onPressed: () {}, items: const [])],
              ),
              Expanded(
                child: KTable<(String, String, String)>(
                  columns: [
                    KColumn(label: 'Name', cell: (_, f) => Text(f.$1)),
                    KColumn(label: 'Kind', width: 100, muted: true, cell: (_, f) => Text(f.$2)),
                    KColumn(label: 'Modified', width: 100, muted: true, cell: (_, f) => Text(f.$3)),
                  ],
                  rows: files,
                  sortColumn: 0,
                  onSort: (_, _) {},
                  onPressed: (_) {},
                  checkedOf: (f) => selection.checkedOf(f.$1),
                ),
              ),
              KSelectionBar(
                selection: selection,
                actions: [
                  KCommandButton(icon: KIcons.folderInput, label: 'move', onPressed: () {}),
                  KCommandButton(icon: KIcons.trash2, label: 'delete', onPressed: () {}),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Phone extends StatelessWidget {
  const _Phone({required this.picture});

  final ImageProvider picture;

  static final _desktop = KTileLayout(4, {
    'Groceries.md': const KTilePlace(KTileSize.medium, 0, 0),
    'Allotment.jpg': const KTilePlace(KTileSize.medium, 2, 0),
    'Trips': const KTilePlace(KTileSize.medium, 0, 2),
    'Phone': const KTilePlace(KTileSize.small, 2, 2),
    'Notes': const KTilePlace(KTileSize.small, 3, 2),
    'Camera': const KTilePlace(KTileSize.small, 2, 3),
    'Lease 2026.pdf': const KTilePlace(KTileSize.medium, 0, 4),
  });

  Widget _tile(BuildContext context, String id, {bool? checked}) {
    final size = _desktop.places[id]!.size;
    return switch (id) {
      'Groceries.md' => KFileTile.text(
        name: id,
        title: 'Groceries',
        excerpt: 'Oat milk, lemons, rice, something for Friday',
        size: size,
        checked: checked,
        onPressed: () {},
      ),
      'Allotment.jpg' => KFileTile.picture(name: id, image: picture, size: size, checked: checked, onPressed: () {}),
      'Trips' => KFileTile.folder(
        name: id,
        count: 7,
        size: size,
        checked: checked,
        contents: const [
          KFileIcon(swatch: KSwatchName.sky, icon: KIcons.image),
          KFileIcon(swatch: KSwatchName.butter, icon: KIcons.stickyNote),
          KFileIcon(type: 'PDF'),
          KFileIcon(swatch: KSwatchName.rose, icon: KIcons.trainFront),
        ],
        onPressed: () {},
      ),
      'Lease 2026.pdf' => KFileTile.document(
        name: 'Lease 2026',
        type: 'PDF',
        detail: '3 pages · 28 Nov',
        size: size,
        checked: checked,
        onPressed: () {},
      ),
      'Phone' => KAppTile(label: id, icon: KIcons.phone, swatch: KSwatchName.stone, size: size, onPressed: () {}),
      'Notes' => KAppTile(label: id, icon: KIcons.stickyNote, swatch: KSwatchName.butter, size: size, onPressed: () {}),
      _ => KAppTile(label: id, icon: KIcons.camera, swatch: KSwatchName.lilac, size: size, onPressed: () {}),
    };
  }

  @override
  Widget build(BuildContext context) {
    Widget screen({required Widget body, required bool choosing}) => SizedBox(
      width: 390,
      child: KLayoutScope(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KPageTitle(
              title: 'Desktop',
              trail: [KCrumb(label: 'Documents', onPressed: () {}, items: const [])],
            ),
            Expanded(child: body),
            KFootBar(
              actions: [KIconButton(icon: KIcons.layoutGrid, tooltip: 'All apps', onPressed: () {})],
              search: const KSearchField(),
            ),
          ],
        ),
      ),
    );
    Widget board({bool choosing = false}) => Builder(
      builder: (context) => SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: KLayoutGrid.of(context).margin),
        child: KTileBoard(
          layoutOf: (_) => _desktop,
          onArranged: (_) {},
          onHoldHole: (column, row, _) async => showKSheet<void>(
            context: context,
            title: 'add here',
            builder: (context) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                KListRow(
                  leading: const KFileIcon(swatch: KSwatchName.butter, icon: KIcons.stickyNote),
                  title: const Text('New note'),
                  subtitle: const Text('Untitled.md'),
                  onPressed: () {},
                ),
                KListRow(
                  leading: const KFileIcon(swatch: KSwatchName.sky, icon: KIcons.folderPlus),
                  title: const Text('New folder'),
                  subtitle: const Text('Opens in place'),
                  onPressed: () {},
                ),
              ],
            ),
          ),
          tileBuilder: (context, id) =>
              _tile(context, id, checked: choosing ? id == 'Trips' || id == 'Allotment.jpg' : null),
        ),
      ),
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        screen(body: board(choosing: true), choosing: true),
        screen(body: board(), choosing: false),
      ],
    );
  }
}
