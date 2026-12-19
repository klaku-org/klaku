import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/grid.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../interaction/pressable.dart';
import '../theme/theme.dart';
import 'surface.dart';
import 'tile.dart';
import 'tile_layout.dart';

/// Tracks whether a [KTileBoard] is being arranged, and which tile is picked up
/// to move, resize or unpin.
class KTileBoardController extends ChangeNotifier {
  bool _editing = false;
  String? _picked;

  bool get editing => _editing;

  /// The picked-up tile. Null while arranging after a tile was unpinned.
  String? get picked => _picked;

  /// Starts arranging with [id] picked up, as long-pressing a tile does, and as
  /// a menu's Arrange item should.
  void edit([String? id]) {
    _editing = true;
    _picked = id;
    notifyListeners();
  }

  /// Picks up [id] instead, while arranging.
  void pick(String? id) {
    if (!_editing || _picked == id) return;
    _picked = id;
    notifyListeners();
  }

  /// Stops arranging: on a tap outside the tiles, Back, Home or Escape.
  void done() {
    if (!_editing) return;
    _editing = false;
    _picked = null;
    notifyListeners();
  }
}

/// Tiles positioned where the user placed them, with arranging support: a home
/// screen.
///
/// Lays out [layoutOf] for as many [cell]-sized columns as fit the width, in
/// square cells including empty ones, and builds each tile with [tileBuilder].
/// Tiles open normally until one is long-pressed; then the board enters arrange
/// mode ([KTileBoardController.editing]). Tiles recede, the held one lifts and
/// follows the finger, and once it rests over a cell for a moment, the others
/// move out of its way, pushed down as [KTileLayout.moved] pushes them (the
/// delay stops them jumping around as it passes over). On release it's placed,
/// and [onArranged] receives the resulting layout. Near the top or bottom of
/// the scroll view, the board scrolls.
///
/// While arranging, cells are shown faintly; a tap picks up a tile and a drag
/// moves it immediately, with no hold. The picked tile has two corner buttons:
/// unpin at the top ([onRemove]) and resize at the bottom, cycling through
/// [sizes] ([onResize]). Tapping it again, or right-clicking any tile, requests
/// its menu from [onMenu]. Tapping an empty cell ends arranging; whatever
/// surrounds the board should also end it on tap ([KTileBoardController.done]).
///
/// Keyboard, while arranging: arrow keys move the picked tile one cell, Delete
/// unpins it, Escape or Enter ends arranging. Screen readers get Move up, Move
/// down, Move left and Move right actions on every tile, whether arranging or
/// not.
class KTileBoard extends StatefulWidget {
  const KTileBoard({
    required this.layoutOf,
    required this.tileBuilder,
    required this.onArranged,
    this.controller,
    this.onResize,
    this.onRemove,
    this.onMenu,
    this.onHoldHole,
    this.onDropInto,
    this.canDropInto,
    this.open,
    this.sizes = KTileSize.values,
    super.key,
  });

  /// The tile positions on a grid with the given number of columns.
  final KTileLayout Function(int columns) layoutOf;

  /// Builds a tile by its layout id: a [KAppTile], whose own press handlers
  /// work until the board enters arrange mode.
  final Widget Function(BuildContext context, String id) tileBuilder;

  /// Called with the layout resulting from a move, for the width it was made
  /// at.
  final ValueChanged<KTileLayout> onArranged;

  final KTileBoardController? controller;

  /// Called to resize a tile. No resize corner when null.
  final void Function(String id, KTileSize size)? onResize;

  /// Called to unpin a tile. No unpin corner when null.
  final ValueChanged<String>? onRemove;

  /// Requests a tile's menu while arranging, with the position in global
  /// coordinates.
  final void Function(String id, Offset position)? onMenu;

  /// Called when an empty cell at [column] and [row] is long-pressed, to ask
  /// what to put there, e.g. with a sheet of addable items. The cell stays
  /// highlighted until the returned future completes. Screen readers get an Add
  /// here action on the board, which uses the first cell of a new row. Disabled
  /// when null.
  final Future<void> Function(int column, int row, Offset position)? onHoldHole;

  /// Called when a tile is dropped on another that accepts it ([canDropInto]),
  /// e.g. a file onto a folder. While it's over one, that tile is outlined in
  /// the accent and the others stay put; on release it goes into that tile
  /// instead of being arranged. No tile accepts others when null.
  final void Function(String id, String into)? onDropInto;

  /// Whether tile [into] accepts tile [id]. When null, every tile does.
  final bool Function(String id, String into)? canDropInto;

  /// The tile open in place, such as a note being edited where it sits, or
  /// null. It is used as it is drawn: it takes its own pointer and keeps its
  /// own semantics, so it is never held, picked up or moved, and arranging
  /// leaves it as it is.
  final String? open;

  /// The sizes the resize corner cycles through, in order.
  final List<KTileSize> sizes;

  /// How long a tile must be held before it lifts: slightly shorter than a long
  /// press, so it lifts rather than opening the tile's menu.
  static const hold = KMotion.hold;

  /// The minimum cell size, a small tile's size on a phone. Wider boards get
  /// more columns rather than smaller tiles, so a small tile always has room
  /// for its name.
  static const cell = 88.0;

  /// The number of [cell]-sized columns that fit a board [width] wide with
  /// [gap] between them: always even, so medium tiles pair up, and never fewer
  /// than a phone's four (a narrow phone squeezes them slightly).
  static int columnsFor(double width, double gap) {
    final fit = ((width + gap) / (cell + gap)).floor();
    return math.max(4, fit - fit % 2);
  }

  /// How long a held tile must rest over a cell before the others move out of
  /// the way.
  static const settle = Duration(milliseconds: 120);

  @override
  State<KTileBoard> createState() => _KTileBoardState();
}

/// Cell geometry for the width last laid out.
class _Cells {
  const _Cells({required this.columns, required this.cell, required this.gap, required this.width, required this.rtl});

  final int columns;
  final double cell;
  final double gap;
  final double width;
  final bool rtl;

  double get pitch => cell + gap;

  double span(int cells) => cells * cell + (cells - 1) * gap;

  /// The top-left offset of [p] from the board's top-left, in either text
  /// direction.
  Offset topLeft(KTilePlace p, int width) {
    final start = p.column * pitch;
    return Offset(rtl ? this.width - start - span(width) : start, p.row * pitch);
  }

  /// The cell under [local] (relative to the board's top-left), in either text
  /// direction; null in a gutter.
  (int, int)? cellAt(Offset local) {
    final across = (local.dx / pitch).floor();
    final row = (local.dy / pitch).floor();
    if (local.dx - across * pitch > cell || local.dy - row * pitch > cell) return null;
    final column = rtl ? columns - 1 - across : across;
    if (column < 0 || column >= columns || row < 0) return null;
    return (column, row);
  }

  /// The column and row nearest to a tile [width] columns wide drawn at
  /// [topLeft].
  (int, int) nearest(Offset topLeft, int width, {required int maxRow}) {
    final across = (topLeft.dx / pitch).round();
    final column = rtl ? columns - width - across : across;
    return (column.clamp(0, columns - width), (topLeft.dy / pitch).round().clamp(0, maxRow));
  }
}

class _KTileBoardState extends State<KTileBoard> with SingleTickerProviderStateMixin {
  KTileBoardController? _own;
  KTileBoardController get _controller => widget.controller ?? (_own ??= KTileBoardController());

  final _board = GlobalKey();
  final _focus = FocusNode(debugLabel: 'tile board');
  late final Ticker _scroller = createTicker(_scroll);

  _Cells? _cells;
  KTileLayout? _layout;

  // A tile held: which, where the finger has it, where it is drawn, the
  // cell it is over, and the layout that would leave once it has rested.
  String? _held;
  Offset _grab = Offset.zero;
  Offset _heldAt = Offset.zero;
  Offset? _finger;
  (int, int)? _target;
  KTileLayout? _preview;
  // The tile the held one is over that takes it, if any.
  String? _into;
  Timer? _dwell;

  // An empty cell held, marked while what was asked of it is done.
  (int, int)? _hole;

  // A press while arranging, not yet a drag.
  String? _pressed;
  Offset? _pressedAt;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
  }

  @override
  void didUpdateWidget(KTileBoard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      (oldWidget.controller ?? _own)?.removeListener(_changed);
      _controller.addListener(_changed);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    _own?.dispose();
    _dwell?.cancel();
    _scroller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _changed() {
    if (!_controller.editing) {
      _putBack();
      if (_focus.hasFocus) _focus.unfocus();
    } else if (!_focus.hasFocus) {
      _focus.requestFocus();
    }
    setState(() {});
  }

  RenderBox? get _box => _board.currentContext?.findRenderObject() as RenderBox?;

  void _lift(String id, Offset global) {
    final cells = _cells, layout = _layout, box = _box;
    final place = layout?.places[id];
    if (cells == null || layout == null || box == null || place == null) return;
    final topLeft = cells.topLeft(place, layout.widthOf(place.size));
    _held = id;
    _grab = box.globalToLocal(global) - topLeft;
    _heldAt = topLeft;
    _finger = global;
    _target = (place.column, place.row);
    _preview = null;
    _controller.edit(id);
    _focus.requestFocus();
    HapticFeedback.selectionClick();
  }

  void _drag(Offset global) {
    if (_held == null) return;
    _finger = global;
    _follow();
  }

  /// Draws the held tile under the finger and tracks the cell it's over.
  void _follow() {
    final id = _held, cells = _cells, layout = _layout, box = _box, finger = _finger;
    final place = layout?.places[id];
    if (id == null || cells == null || layout == null || box == null || finger == null || place == null) return;
    final heldAt = box.globalToLocal(finger) - _grab;
    // Over a tile that takes it, nothing makes way: it goes in, not between.
    final into = _tileThatTakes(id, box.globalToLocal(finger), _preview ?? layout, cells);
    if (into != _into) {
      _dwell?.cancel();
      setState(() {
        _into = into;
        if (into != null) {
          _preview = null;
          _target = null;
        }
      });
    }
    if (into != null) {
      setState(() => _heldAt = heldAt);
      return;
    }
    final target = cells.nearest(heldAt, layout.widthOf(place.size), maxRow: layout.rows);
    if (target != _target) {
      _target = target;
      _dwell?.cancel();
      _dwell = Timer(KTileBoard.settle, () {
        if (_held == id) setState(() => _preview = layout.moved(id, target.$1, target.$2, collapse: false));
      });
    }
    setState(() => _heldAt = heldAt);
    if (!_scroller.isActive && _scrollFor() != null) _scroller.start();
  }

  void _drop() {
    final id = _held, target = _target, layout = _layout, into = _into;
    _dwell?.cancel();
    _scroller.stop();
    setState(() {
      _held = null;
      _preview = null;
      _into = null;
    });
    if (id != null && into != null) return widget.onDropInto?.call(id, into);
    if (id == null || target == null || layout == null) return;
    final arranged = layout.moved(id, target.$1, target.$2);
    if (arranged == layout) return;
    // Kept at once, so a second key before the next frame moves on from it.
    _layout = arranged;
    widget.onArranged(arranged);
  }

  /// Cancels a drag: the tile returns to where it was and nothing moves.
  void _putBack() {
    _dwell?.cancel();
    _scroller.stop();
    _held = null;
    _preview = null;
    _into = null;
    _pressed = null;
  }

  /// The tile at [at] on the board that would accept [id] if released there, or
  /// null if none does.
  String? _tileThatTakes(String id, Offset at, KTileLayout layout, _Cells cells) {
    if (widget.onDropInto == null) return null;
    for (final MapEntry(key: other, value: place) in layout.places.entries) {
      if (other == id) continue;
      final width = layout.widthOf(place.size);
      final rect = cells.topLeft(place, width) & Size(cells.span(width), cells.span(place.size.rows));
      if (rect.contains(at)) return (widget.canDropInto?.call(id, other) ?? true) ? other : null;
    }
    return null;
  }

  void _press(String id, Offset global) {
    if (_pressed != null) return;
    _pressed = id;
    _pressedAt = global;
  }

  void _pressMove(Offset global) {
    final id = _pressed, at = _pressedAt;
    if (id == null || at == null) return;
    if (_held == null && (global - at).distance > kTouchSlop) _lift(id, at);
    _drag(global);
  }

  void _release(Offset global) {
    final id = _pressed;
    _pressed = null;
    if (id == null) return;
    if (_held != null) {
      _drop();
    } else if (_controller.picked == id) {
      widget.onMenu?.call(id, global);
    } else {
      _controller.pick(id);
    }
  }

  void _cancelPress() {
    if (_pressed == null) return;
    setState(_putBack);
  }

  /// How far to scroll this frame for a tile held near the top or bottom of the
  /// scroll view, faster closer to the edge; null elsewhere.
  (ScrollPosition, double)? _scrollFor() {
    final finger = _finger, cells = _cells;
    if (_held == null || finger == null || cells == null) return null;
    final scrollable = Scrollable.maybeOf(context);
    final box = scrollable?.context.findRenderObject() as RenderBox?;
    if (scrollable == null || box == null || axisDirectionToAxis(scrollable.axisDirection) != Axis.vertical) {
      return null;
    }
    final top = box.localToGlobal(Offset.zero).dy;
    final bottom = top + box.size.height;
    final edge = cells.cell / 2;
    const fastest = 12.0;
    final position = scrollable.position;
    if (finger.dy < top + edge && position.pixels > position.minScrollExtent) {
      return (position, -fastest * (1 - ((finger.dy - top) / edge).clamp(0, 1)));
    } else if (finger.dy > bottom - edge && position.pixels < position.maxScrollExtent) {
      return (position, fastest * (1 - ((bottom - finger.dy) / edge).clamp(0, 1)));
    }
    return null;
  }

  /// Scrolls one frame's worth while a held tile is near an edge, and stops
  /// ticking when it isn't, so a still tile costs no frames.
  void _scroll(Duration _) {
    final scroll = _scrollFor();
    if (scroll == null) {
      _scroller.stop();
      return;
    }
    final (position, by) = scroll;
    position.jumpTo((position.pixels + by).clamp(position.minScrollExtent, position.maxScrollExtent));
    _follow();
  }

  /// Whether any tile covers [column] and [row].
  bool _covered(KTileLayout layout, int column, int row) => layout.places.values.any((p) {
    final width = layout.widthOf(p.size);
    return column >= p.column && column < p.column + width && row >= p.row && row < p.row + p.size.rows;
  });

  /// Handles a long-press on an empty cell: highlights it and asks
  /// [KTileBoard.onHoldHole].
  void _holdHole(Offset global) {
    final ask = widget.onHoldHole, cells = _cells, layout = _layout, box = _box;
    if (ask == null || cells == null || layout == null || box == null || _controller.editing) return;
    final cell = cells.cellAt(box.globalToLocal(global));
    if (cell == null || _covered(layout, cell.$1, cell.$2)) return;
    _ask(cell, global);
  }

  void _ask((int, int) cell, Offset global) {
    HapticFeedback.selectionClick();
    setState(() => _hole = cell);
    widget.onHoldHole!(cell.$1, cell.$2, global).whenComplete(() {
      if (mounted && _hole == cell) setState(() => _hole = null);
    });
  }

  /// Moves [id] one cell, from the keyboard or a screen reader. [across]
  /// follows the text direction.
  void _step(String id, int across, int down) {
    final layout = _layout;
    final place = layout?.places[id];
    if (layout == null || place == null) return;
    final row = place.row + down;
    if (row < 0) return;
    final arranged = layout.moved(id, place.column + across, row);
    if (arranged == layout) return;
    // Kept at once, so a second key before the next frame moves on from it.
    _layout = arranged;
    widget.onArranged(arranged);
  }

  KeyEventResult _key(FocusNode node, KeyEvent event) {
    if (!_controller.editing || (event is! KeyDownEvent && event is! KeyRepeatEvent)) return KeyEventResult.ignored;
    final id = _controller.picked;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.enter) {
      _controller.done();
      return KeyEventResult.handled;
    }
    if (id == null) return KeyEventResult.ignored;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final (across, down) = switch (key) {
      LogicalKeyboardKey.arrowUp => (0, -1),
      LogicalKeyboardKey.arrowDown => (0, 1),
      LogicalKeyboardKey.arrowLeft => (rtl ? 1 : -1, 0),
      LogicalKeyboardKey.arrowRight => (rtl ? -1 : 1, 0),
      _ => (0, 0),
    };
    if (across != 0 || down != 0) {
      _step(id, across, down);
      return KeyEventResult.handled;
    }
    if ((key == LogicalKeyboardKey.delete || key == LogicalKeyboardKey.backspace) && widget.onRemove != null) {
      widget.onRemove!(id);
      _controller.pick(null);
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final gap = KLayoutGrid.forContent(width).gutter;
        final columns = KTileBoard.columnsFor(width, gap);
        final cells = _cells = _Cells(
          columns: columns,
          cell: (width - gap * (columns - 1)) / columns,
          gap: gap,
          width: width,
          rtl: rtl,
        );
        final layout = _layout = widget.layoutOf(cells.columns);
        if (_held != null && !layout.places.containsKey(_held)) _putBack();
        final preview = _preview;
        final shown = preview != null && preview.columns == layout.columns ? preview : layout;
        final editing = _controller.editing;
        final picked = layout.places.containsKey(_controller.picked) ? _controller.picked : null;
        final rows = shown.rows;
        final hole = _hole;
        final colors = KlakuTheme.of(context).colors;
        // Drawn in reading order, the one picked up or held last, over the rest.
        final order = [...shown.readingOrder];
        for (final top in [picked, _held]) {
          if (top != null && order.remove(top)) order.add(top);
        }
        return Focus(
          focusNode: _focus,
          onKeyEvent: _key,
          child: SizedBox(
            key: _board,
            width: width,
            height: rows == 0 ? 0 : cells.span(rows),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                // Under the tiles, so only what they leave empty is held here.
                if (widget.onHoldHole != null && !editing)
                  Positioned.fill(
                    child: Semantics(
                      customSemanticsActions: {
                        CustomSemanticsAction(label: KLocalizations.of(context).addHere): () {
                          final box = _box;
                          if (box != null) _ask((0, rows), box.localToGlobal(box.size.bottomLeft(Offset.zero)));
                        },
                      },
                      child: GestureDetector(
                        behavior: HitTestBehavior.translucent,
                        excludeFromSemantics: true,
                        onLongPressStart: (d) => _holdHole(d.globalPosition),
                      ),
                    ),
                  ),
                if (hole != null)
                  Positioned(
                    left: cells.topLeft(KTilePlace(KTileSize.small, hole.$1, hole.$2), 1).dx,
                    top: cells.topLeft(KTilePlace(KTileSize.small, hole.$1, hole.$2), 1).dy,
                    width: cells.cell,
                    height: cells.cell,
                    child: IgnorePointer(
                      child: CustomPaint(
                        painter: _HolePainter(fill: colors.accentSubtle, edge: colors.accent),
                      ),
                    ),
                  ),
                if (editing)
                  // Said, as the way to be done for a screen reader or an
                  // agent, which have no Back to press.
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: _controller.done,
                      excludeFromSemantics: true,
                      child: Semantics(
                        label: KLocalizations.of(context).doneArranging,
                        button: true,
                        onTap: _controller.done,
                        child: CustomPaint(
                          painter: _CellsPainter(
                            cells: cells,
                            rows: rows,
                            color: KlakuTheme.of(context).colors.surfaceSunken,
                          ),
                        ),
                      ),
                    ),
                  ),
                for (final id in order) _placed(context, id, shown, cells, editing: editing, picked: id == picked),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _placed(
    BuildContext context,
    String id,
    KTileLayout shown,
    _Cells cells, {
    required bool editing,
    required bool picked,
  }) {
    final motion = KMotion.of(context);
    final place = shown.places[id]!;
    final width = shown.widthOf(place.size);
    final held = id == _held;
    final at = held ? _heldAt : cells.topLeft(place, width);
    final size = Size(cells.span(width), cells.span(place.size.rows));

    Widget tile = widget.tileBuilder(context, id);
    if (id == widget.open) return _open(id, tile, at, size);
    // The tree keeps one shape, arranging or not, held or not, so a hold that
    // becomes a drag keeps its recognizer, and the tile its state.
    tile = IgnorePointer(ignoring: editing, child: tile);
    tile = AnimatedScale(
      scale: !editing ? 1 : (picked || held ? 1.04 : 0.92),
      duration: motion.standard,
      curve: KMotion.enter,
      child: tile,
    );
    tile = RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: {..._holding(id), if (editing) ..._arranging(id)},
      child: tile,
    );
    final words = KLocalizations.of(context);
    tile = MergeSemantics(
      child: Semantics(
        customSemanticsActions: {
          CustomSemanticsAction(label: words.moveUp): () => _step(id, 0, -1),
          CustomSemanticsAction(label: words.moveDown): () => _step(id, 0, 1),
          CustomSemanticsAction(label: words.moveLeft): () => _step(id, cells.rtl ? 1 : -1, 0),
          CustomSemanticsAction(label: words.moveRight): () => _step(id, cells.rtl ? -1 : 1, 0),
        },
        child: tile,
      ),
    );
    // The tile the held one would go into, ringed as a drop target is.
    if (id == _into) {
      final colors = KlakuTheme.of(context).colors;
      tile = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          color: colors.stateLayer(const {WidgetState.hovered}, on: colors.accent),
          border: Border.all(color: colors.accent, width: KStroke.focus),
          borderRadius: const BorderRadius.all(KRadius.control),
        ),
        child: tile,
      );
    }
    final corners = editing && picked && !held;
    final next = widget.sizes.isEmpty
        ? null
        : widget.sizes[(widget.sizes.indexOf(place.size) + 1) % widget.sizes.length];
    tile = Stack(
      clipBehavior: Clip.none,
      children: [
        Positioned.fill(child: tile),
        if (widget.onRemove case final remove? when corners)
          PositionedDirectional(
            top: 0,
            end: 0,
            child: _Corner(
              icon: KIcons.pinOff,
              label: KLocalizations.of(context).unpin,
              alignment: AlignmentDirectional.topEnd,
              tile: size,
              onPressed: () {
                remove(id);
                _controller.pick(null);
              },
            ),
          ),
        if ((widget.onResize, next) case (final resize?, final next?) when corners && next != place.size)
          PositionedDirectional(
            bottom: 0,
            end: 0,
            child: _Corner(
              icon: KIcons.moveDiagonal2,
              label: 'Make ${next.name}',
              alignment: AlignmentDirectional.bottomEnd,
              tile: size,
              onPressed: () => resize(id, next),
            ),
          ),
      ],
    );
    return AnimatedPositioned(
      key: ValueKey(id),
      duration: held ? Duration.zero : motion.slow,
      curve: KMotion.enter,
      left: at.dx,
      top: at.dy,
      width: size.width,
      height: size.height,
      child: tile,
    );
  }

  /// The [KTileBoard.open] tile at [at], [size] big: placed as the others are,
  /// with none of their gestures, scaling or merged semantics.
  Widget _open(String id, Widget tile, Offset at, Size size) => AnimatedPositioned(
    key: ValueKey(id),
    duration: KMotion.of(context).slow,
    curve: KMotion.enter,
    left: at.dx,
    top: at.dy,
    width: size.width,
    height: size.height,
    child: tile,
  );

  /// Long-press gesture: the tile lifts and follows the finger in one motion.
  Map<Type, GestureRecognizerFactory> _holding(String id) => {
    LongPressGestureRecognizer: GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
      () => LongPressGestureRecognizer(duration: KTileBoard.hold, debugOwner: this),
      (r) => r
        ..onLongPressStart = ((d) => _lift(id, d.globalPosition))
        ..onLongPressMoveUpdate = ((d) => _drag(d.globalPosition))
        ..onLongPressEnd = ((_) => _drop()),
    ),
  };

  /// Arrange-mode gestures: the tile claims the pointer immediately, so a tap
  /// picks it, a drag moves it, and neither scrolls.
  Map<Type, GestureRecognizerFactory> _arranging(String id) => {
    _Grab: GestureRecognizerFactoryWithHandlers<_Grab>(
      () => _Grab(debugOwner: this),
      (r) => r
        ..onDown = ((at) => _press(id, at))
        ..onMove = _pressMove
        ..onUp = _release
        ..onCancel = _cancelPress,
    ),
    TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
      () => TapGestureRecognizer(debugOwner: this),
      (r) => r.onSecondaryTapUp = widget.onMenu == null ? null : (d) => widget.onMenu!(id, d.globalPosition),
    ),
  };
}

/// A recognizer that claims a pointer as soon as it goes down, and tracks it
/// until it lifts.
class _Grab extends OneSequenceGestureRecognizer {
  _Grab({super.debugOwner});

  ValueChanged<Offset>? onDown;
  ValueChanged<Offset>? onMove;
  ValueChanged<Offset>? onUp;
  VoidCallback? onCancel;

  @override
  bool isPointerAllowed(PointerDownEvent event) => event.buttons == kPrimaryButton && super.isPointerAllowed(event);

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    resolve(GestureDisposition.accepted);
    onDown?.call(event.position);
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) {
      onMove?.call(event.position);
    } else if (event is PointerUpEvent) {
      onUp?.call(event.position);
      stopTrackingPointer(event.pointer);
    } else if (event is PointerCancelEvent) {
      onCancel?.call();
      stopTrackingPointer(event.pointer);
    }
  }

  @override
  void rejectGesture(int pointer) {
    onCancel?.call();
    stopTrackingPointer(pointer);
  }

  @override
  void didStopTrackingLastPointer(int pointer) {}

  @override
  String get debugDescription => 'grab';
}

/// One of a picked tile's corner buttons: a small inverse-colored square with
/// an icon, with a hit area covering as much of the corner as the tile has room
/// for.
class _Corner extends StatelessWidget {
  const _Corner({
    required this.icon,
    required this.label,
    required this.alignment,
    required this.tile,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final AlignmentGeometry alignment;
  final Size tile;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final reach = theme.density.minHitSize > 0 ? theme.density.minHitSize : KSpace.s32;
    // Two corners on one side share it, on a small tile, rather than overlap.
    final hit = Size(math.min(reach, tile.width / 2), math.min(reach, tile.height / 2));
    return SizedBox.fromSize(
      size: hit,
      child: KPressable(
        onPressed: onPressed,
        semanticLabel: label,
        enlargeHitArea: false,
        builder: (context, states) => Align(
          alignment: alignment,
          child: KSurface.part(
            states: states,
            width: KSpace.s24,
            height: KSpace.s24,
            color: colors.inverse,
            ink: colors.onInverse,
            child: Icon(icon, size: KSpace.s16),
          ),
        ),
      ),
    );
  }
}

/// Paints a board's cells faintly while arranging, so empty cells are visible.
class _CellsPainter extends CustomPainter {
  const _CellsPainter({required this.cells, required this.rows, required this.color});

  final _Cells cells;
  final int rows;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var y = 0; y < rows; y++) {
      for (var x = 0; x < cells.columns; x++) {
        canvas.drawRect(Rect.fromLTWH(x * cells.pitch, y * cells.pitch, cells.cell, cells.cell), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_CellsPainter old) =>
      old.rows != rows || old.color != color || old.cells.cell != cells.cell || old.cells.columns != cells.columns;
}

/// Paints a long-pressed empty cell: tinted with a dashed border, marking where
/// something is about to go.
class _HolePainter extends CustomPainter {
  const _HolePainter({required this.fill, required this.edge});

  final Color fill;
  final Color edge;

  static const _dash = KSpace.s4;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = fill);
    final paint = Paint()
      ..color = edge
      ..strokeWidth = KStroke.control;
    const inset = KStroke.control / 2;
    final corners = [
      const Offset(inset, inset),
      Offset(size.width - inset, inset),
      Offset(size.width - inset, size.height - inset),
      Offset(inset, size.height - inset),
    ];
    for (var i = 0; i < 4; i++) {
      final from = corners[i], to = corners[(i + 1) % 4];
      final length = (to - from).distance;
      final step = (to - from) / length;
      for (var d = 0.0; d < length; d += _dash * 2) {
        canvas.drawLine(from + step * d, from + step * (d + _dash).clamp(0, length), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_HolePainter old) => old.fill != fill || old.edge != edge;
}
