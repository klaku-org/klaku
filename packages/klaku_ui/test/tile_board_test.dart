import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_ui/klaku_ui.dart';

/// A board 348px wide: four 81px columns with 8px gutters, so the cell pitch is
/// 89px.
class _Board {
  _Board(this.layout);

  KTileLayout layout;
  final controller = KTileBoardController();
  final opened = <String>[];
  final menus = <String>[];
  final removed = <String>[];
  final resized = <(String, KTileSize)>[];

  /// Whether tile C accepts a tile dropped on it, as a folder accepts a file.
  bool cTakes = false;

  /// The tile open in place, drawn as a text field.
  String? open;
  final typed = TextEditingController();
  final into = <(String, String)>[];

  Future<void> pump(WidgetTester tester) => tester.pumpWidget(
    KApp(
      themeMode: KThemeMode.light,
      density: KDensity.comfortable,
      home: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: 348,
          child: StatefulBuilder(
            builder: (context, setState) => KTileBoard(
              controller: controller,
              layoutOf: (columns) => layout.columns == columns ? layout : layout.fitted(columns),
              onArranged: (l) => setState(() => layout = l),
              onRemove: (id) {
                removed.add(id);
                setState(() => layout = layout.removed(id));
              },
              onResize: (id, size) {
                resized.add((id, size));
                setState(() => layout = layout.resized(id, size));
              },
              onMenu: (id, _) => menus.add(id),
              onDropInto: cTakes ? (id, other) => into.add((id, other)) : null,
              canDropInto: (id, other) => other == 'C',
              open: open,
              tileBuilder: (context, id) => id == open
                  ? KTextField(controller: typed, placeholder: 'Take a note', maxLines: null, expands: true)
                  : KAppTile(
                      label: id,
                      size: layout.places[id]!.size,
                      swatch: KSwatchName.sky,
                      onPressed: () => opened.add(id),
                    ),
            ),
          ),
        ),
      ),
    ),
  );
}

Finder tile(String id) => find.widgetWithText(KAppTile, id);

/// The position of [id]'s cell on the board, regardless of the scale the tile
/// is drawn at.
Offset at(WidgetTester tester, String id) =>
    tester.getTopLeft(find.ancestor(of: tile(id), matching: find.byType(MergeSemantics)).first) -
    tester.getTopLeft(find.byType(KTileBoard));

void main() {
  late _Board board;

  setUp(() {
    board = _Board(
      KTileLayout(4, {
        'a': const KTilePlace(KTileSize.small, 0, 0),
        'b': const KTilePlace(KTileSize.small, 1, 0),
        'C': const KTilePlace(KTileSize.medium, 2, 1),
      }),
    );
  });

  test('a wider board has more columns, not smaller cells: an even count, and four at least', () {
    expect(KTileBoard.columnsFor(328, 8), 4); // a narrow phone, squeezed
    expect(KTileBoard.columnsFor(379, 8), 4);
    expect(KTileBoard.columnsFor(740, 16), 6); // seven would fit
    expect(KTileBoard.columnsFor(1240, 16), 12);
  });

  testWidgets('tiles are where they were put, holes and all; a tap opens one', (tester) async {
    await board.pump(tester);
    expect(at(tester, 'b'), const Offset(89, 0));
    expect(at(tester, 'C'), const Offset(178, 89));
    expect(tester.getSize(find.byType(KTileBoard)), const Size(348, 81 * 3 + 8 * 2));
    await tester.tap(tile('b'));
    expect(board.opened, ['b']);
    expect(board.controller.editing, isFalse);
  });

  testWidgets('held, a tile lifts and follows the finger; let go, it is set down, pushing what it lands on', (
    tester,
  ) async {
    await board.pump(tester);
    final gesture = await tester.startGesture(tester.getCenter(tile('a')));
    await tester.pump(KTileBoard.hold + const Duration(milliseconds: 50));
    expect(board.controller.editing, isTrue);
    expect(board.controller.picked, 'a');

    await gesture.moveBy(const Offset(89, 0));
    await tester.pump();
    // Drawn under the finger, before it has rested over the cell.
    expect(at(tester, 'a').dx, closeTo(89, 4));
    expect(at(tester, 'b'), const Offset(89, 0));
    await tester.pump(KTileBoard.settle);
    await tester.pumpAndSettle();
    // Rested over b: b makes way, pushed down.
    expect(at(tester, 'b'), const Offset(89, 89));

    await gesture.up();
    await tester.pumpAndSettle();
    expect(board.layout.places['a'], const KTilePlace(KTileSize.small, 1, 0));
    expect(board.layout.places['b'], const KTilePlace(KTileSize.small, 1, 1));
    expect(board.opened, isEmpty);
    expect(board.controller.editing, isTrue);
  });

  testWidgets('held over a tile that takes it, nothing makes way, and let go it goes in', (tester) async {
    board.cTakes = true;
    await board.pump(tester);
    final gesture = await tester.startGesture(tester.getCenter(tile('a')));
    await tester.pump(KTileBoard.hold + const Duration(milliseconds: 50));
    await gesture.moveTo(tester.getCenter(tile('C')));
    await tester.pump(KTileBoard.settle);
    await tester.pumpAndSettle();
    expect(at(tester, 'C'), const Offset(178, 89), reason: 'it stays to be dropped on');
    await gesture.up();
    await tester.pumpAndSettle();
    expect(board.into, [('a', 'C')]);
    expect(board.layout.places['a'], const KTilePlace(KTileSize.small, 0, 0), reason: 'not arranged');

    // Over b, which takes nothing, it is arranged as ever.
    board.controller.done();
    await tester.pumpAndSettle();
    final again = await tester.startGesture(tester.getCenter(tile('a')));
    await tester.pump(KTileBoard.hold + const Duration(milliseconds: 50));
    await again.moveBy(const Offset(89, 0));
    await tester.pump(KTileBoard.settle);
    await tester.pumpAndSettle();
    await again.up();
    await tester.pumpAndSettle();
    expect(board.into, hasLength(1));
    expect(board.layout.places['a'], const KTilePlace(KTileSize.small, 1, 0));
  });

  testWidgets('a tile taken past another, not resting on it, leaves it be', (tester) async {
    await board.pump(tester);
    final gesture = await tester.startGesture(tester.getCenter(tile('a')));
    await tester.pump(KTileBoard.hold + const Duration(milliseconds: 50));
    await gesture.moveBy(const Offset(89, 0));
    await tester.pump(const Duration(milliseconds: 30));
    await gesture.moveBy(const Offset(89 * 2, 0));
    await tester.pump(KTileBoard.settle);
    await tester.pumpAndSettle();
    expect(at(tester, 'b'), const Offset(89, 0));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(board.layout.places['a'], const KTilePlace(KTileSize.small, 3, 0));
    expect(board.layout.places['b'], const KTilePlace(KTileSize.small, 1, 0));
  });

  testWidgets('arranging: a tap picks a tile, a tap on it asks for its menu, a tap outside the tiles is done', (
    tester,
  ) async {
    await board.pump(tester);
    board.controller.edit('a');
    await tester.pumpAndSettle();
    await tester.tap(tile('b'));
    await tester.pumpAndSettle();
    expect(board.controller.picked, 'b');
    expect(board.opened, isEmpty);
    await tester.tapAt(tester.getCenter(tile('b')) - const Offset(20, 0));
    expect(board.menus, ['b']);
    // An empty cell.
    await tester.tapAt(tester.getTopLeft(find.byType(KTileBoard)) + const Offset(40, 89 + 40));
    await tester.pumpAndSettle();
    expect(board.controller.editing, isFalse);
  });

  testWidgets('arranging, a tile moves with a drag at once, without a hold', (tester) async {
    await board.pump(tester);
    board.controller.edit('a');
    await tester.pumpAndSettle();
    await tester.drag(tile('C'), const Offset(-89 * 2, -89), touchSlopY: 0);
    await tester.pumpAndSettle();
    expect(board.layout.places['C'], const KTilePlace(KTileSize.medium, 0, 0));
    expect(board.layout.places['a'], const KTilePlace(KTileSize.small, 0, 2));
  });

  testWidgets('the picked tile has its corners: unpin, and resize to the next size', (tester) async {
    await board.pump(tester);
    board.controller.edit('a');
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Make medium'));
    await tester.pumpAndSettle();
    expect(board.resized, [('a', KTileSize.medium)]);
    await tester.tap(find.bySemanticsLabel('Unpin'));
    await tester.pumpAndSettle();
    expect(board.removed, ['a']);
    expect(board.controller.editing, isTrue);
    expect(board.controller.picked, isNull);
  });

  testWidgets('from the keyboard, the arrows move the picked tile, Escape is done', (tester) async {
    await board.pump(tester);
    board.controller.edit('b');
    await tester.pumpAndSettle();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pumpAndSettle();
    expect(board.layout.places['b'], const KTilePlace(KTileSize.small, 2, 1));
    // It landed on C, which was pushed down below it.
    expect(board.layout.places['C'], const KTilePlace(KTileSize.medium, 2, 2));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(board.controller.editing, isFalse);
  });

  testWidgets('a screen reader can move a tile, arranging or not', (tester) async {
    final semantics = tester.ensureSemantics();
    await board.pump(tester);
    final node = tester.getSemantics(tile('a'));
    expect(node.getSemanticsData().customSemanticsActionIds, isNotEmpty);
    final down = CustomSemanticsAction.getIdentifier(const CustomSemanticsAction(label: 'Move down'));
    tester.binding.renderViews.first.owner!.semanticsOwner!.performAction(node.id, SemanticsAction.customAction, down);
    await tester.pumpAndSettle();
    expect(board.layout.places['a'], const KTilePlace(KTileSize.small, 0, 1));
    semantics.dispose();
  });

  testWidgets('an open tile takes its own pointer: held, it stays put, and typed into, it takes the words', (
    tester,
  ) async {
    board.open = 'C';
    await board.pump(tester);
    final field = find.byType(KTextField);
    final gesture = await tester.startGesture(tester.getCenter(field));
    await tester.pump(KTileBoard.hold + const Duration(milliseconds: 50));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(board.controller.editing, isFalse);
    expect(board.layout.places['C'], const KTilePlace(KTileSize.medium, 2, 1));

    await tester.tap(field);
    await tester.enterText(field, 'milk');
    expect(board.typed.text, 'milk');
    expect(find.bySemanticsLabel('Take a note'), findsOneWidget);
  });

  testWidgets('a narrower board shows the tiles fitted to its columns', (tester) async {
    board.layout = KTileLayout(8, {'a': const KTilePlace(KTileSize.small, 5, 3)});
    await board.pump(tester);
    expect(at(tester, 'a'), Offset.zero);
  });
}
