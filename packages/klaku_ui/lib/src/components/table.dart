import 'dart:math' as math;

import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/grid.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../interaction/pressable.dart';
import '../interaction/roving.dart';
import '../theme/theme.dart';
import 'drag.dart';
import 'feedback.dart';
import 'surface.dart';
import 'tick.dart';

/// A column of a [KTable]: its header's [label], and how each row's [cell]
/// is drawn.
@immutable
class KColumn<T> {
  const KColumn({
    required this.label,
    required this.cell,
    this.width,
    this.flex = 1,
    this.muted = false,
    this.alignEnd = false,
    this.sortable = true,
  });

  final String label;
  final Widget Function(BuildContext context, T row) cell;

  /// Its width at first; a share of what is left, by [flex], when null.
  final double? width;
  final int flex;

  /// Whether its words are the muted ink, as what describes a row is: a
  /// kind, a date, a size. The first column, a row's name, never is.
  final bool muted;

  /// Whether it lines up at its end, as figures do.
  final bool alignEnd;

  /// Whether pressing its header sorts by it.
  final bool sortable;
}

/// Rows of things described in columns, under a header that sorts them: a
/// folder's files by name, kind and date, on a desktop with room for them.
/// On a phone a list ([KList]) says the same in a row of two lines.
///
/// Pressing a header sorts by it, again the other way ([onSort]); the sorted
/// one shows which way by an arrow. A header's end is dragged to make its
/// column wider or narrower. Rows are plain, ruled the full width, pressed
/// as a list's are; [selectedOf] marks rows the accent's tint, and
/// [checkedOf] gives each a box while things are chosen ([KSelection]).
///
/// The rows are one Tab stop, the arrows moving through them and Enter
/// pressing one ([KRovingGroup]); each header is a button. A screen reader
/// hears a row as its cells, and a header as what pressing it does.
class KTable<T> extends StatefulWidget {
  const KTable({
    required this.columns,
    required this.rows,
    this.sortColumn,
    this.ascending = true,
    this.onSort,
    this.onPressed,
    this.onContextMenu,
    this.selectedOf,
    this.checkedOf,
    this.onCheckAll,
    this.empty,
    this.loading = false,
    this.identifierOf,
    this.dragDataOf,
    this.onDropOn,
    this.canDropOn,
    this.lead,
    super.key,
  });

  final List<KColumn<T>> columns;
  final List<T> rows;

  /// The column the rows are sorted by, if any.
  final int? sortColumn;
  final bool ascending;

  /// A header pressed: the column to sort by, and which way.
  final void Function(int column, bool ascending)? onSort;

  final ValueChanged<T>? onPressed;

  /// A right click or long press on a row; where, in global coordinates.
  final void Function(T row, Offset position)? onContextMenu;

  final bool Function(T row)? selectedOf;

  /// See [KSelection.checkedOf].
  final bool? Function(T row)? checkedOf;

  /// The box in the header, while things are being chosen: ticked when every
  /// row is, a dash when some are, and pressed it ticks them all, or, all
  /// ticked, none, as Material's DataTable does. No box when null.
  final ValueChanged<bool>? onCheckAll;

  /// What it shows with no rows, under its header: a [KEmpty], saying why
  /// and what to do.
  final Widget? empty;

  /// Whether its rows are still to come: dots run under its header, once a
  /// moment has passed ([KProgress.delay]), in place of rows or the empty
  /// state.
  final bool loading;

  /// Each row's name for an agent: see [KPressable.semanticIdentifier].
  final String Function(T row)? identifierOf;

  /// What a row is picked up as, to drop on a [KDropTarget] or on another
  /// row ([KDraggable]): a file onto a folder, a place in a sidebar, a step
  /// of a trail. Rows are not picked up when null.
  final Object Function(T row)? dragDataOf;

  /// Something dropped on a row that takes it ([canDropOn]): files on a
  /// folder's row. No row takes anything when null.
  final void Function(T row, Object data)? onDropOn;

  /// Whether a row takes what is over it; every row, when null.
  final bool Function(T row, Object data)? canDropOn;

  /// Above the header, scrolling away with the rows while the header stays:
  /// the page's title, under a window's bar ([KSidebarPage]), as a note's
  /// title scrolls with the note.
  final Widget? lead;

  /// The least a column is dragged down to.
  static const minColumnWidth = KSpace.s48;

  @override
  State<KTable<T>> createState() => _KTableState<T>();
}

class _KTableState<T> extends State<KTable<T>> {
  /// Widths a column has been dragged to.
  final _dragged = <int, double>{};

  /// Each column's width, in [room], the margin and the box at the start
  /// taken out.
  List<double> _widths(double room) {
    final columns = widget.columns;
    final fixed = [for (final (i, c) in columns.indexed) _dragged[i] ?? c.width];
    final used = fixed.whereType<double>().fold(0.0, (a, b) => a + b) + KSpace.s16 * (columns.length - 1);
    final shares = [
      for (final (i, c) in columns.indexed)
        if (fixed[i] == null) c.flex,
    ].fold(0, (a, b) => a + b);
    final left = math.max(0.0, room - used);
    return [for (final (i, c) in columns.indexed) fixed[i] ?? (shares == 0 ? 0 : left * c.flex / shares)];
  }

  void _resize(int column, double from, double by) =>
      setState(() => _dragged[column] = math.max(KTable.minColumnWidth, from + by));

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final grid = KLayoutGrid.of(context);
    final ticking = widget.rows.any((r) => widget.checkedOf?.call(r) != null);
    return LayoutBuilder(
      builder: (context, constraints) {
        final box = ticking ? theme.density.iconSize + KSpace.s12 : 0.0;
        final widths = _widths(constraints.maxWidth - grid.margin * 2 - box);
        // One scroll: the lead going up out of it, the header pinned at the
        // top, on the ground so rows scrolling under it do not show through.
        final header = ColoredBox(
          color: theme.colors.background,
          child: _Header<T>(table: widget, widths: widths, box: box, onResize: _resize),
        );
        return KRovingGroup(
          length: widget.rows.length,
          builder: (context, focusNodeFor) => CustomScrollView(
            slivers: [
              if (widget.lead case final lead?) SliverToBoxAdapter(child: lead),
              PinnedHeaderSliver(child: header),
              if (widget.loading)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: grid.margin, vertical: KSpace.s16),
                    child: KProgress(label: KLocalizations.of(context).loading),
                  ),
                )
              else if (widget.rows.isEmpty && widget.empty != null)
                SliverToBoxAdapter(child: widget.empty!)
              else
                SliverList.builder(
                  itemCount: widget.rows.length,
                  itemBuilder: (context, i) =>
                      _Row<T>(table: widget, row: widget.rows[i], widths: widths, focusNode: focusNodeFor(i)),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _Header<T> extends StatelessWidget {
  const _Header({required this.table, required this.widths, required this.box, required this.onResize});

  final KTable<T> table;
  final List<double> widths;
  final double box;
  final void Function(int column, double from, double by) onResize;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final words = KLocalizations.of(context);
    final grid = KLayoutGrid.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.rule)),
      ),
      child: Padding(
        padding: EdgeInsetsDirectional.only(
          start: grid.margin + (box > 0 && table.onCheckAll != null ? 0 : box),
          end: grid.margin,
        ),
        child: Row(
          children: [
            if (box > 0 && table.onCheckAll != null)
              SizedBox(
                width: box,
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: _TickAll<T>(table: table),
                ),
              ),
            for (final (i, column) in table.columns.indexed) ...[
              SizedBox(
                width: widths[i],
                child: _HeaderCell(
                  column: column,
                  sorted: table.sortColumn == i ? table.ascending : null,
                  label: words.sortBy(column.label),
                  onPressed: table.onSort == null || !column.sortable
                      ? null
                      : () => table.onSort!(i, table.sortColumn == i ? !table.ascending : true),
                ),
              ),
              if (i < table.columns.length - 1)
                _ResizeHandle(
                  label: words.widthOf(column.label),
                  width: widths[i],
                  onResize: (from, by) => onResize(i, from, by),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _HeaderCell extends StatelessWidget {
  const _HeaderCell({required this.column, required this.sorted, required this.label, required this.onPressed});

  final KColumn<Object?> column;
  final bool? sorted;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final words = KLocalizations.of(context);
    final text = Text(
      column.label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.typography.caption.copyWith(color: sorted == null ? colors.inkMuted : colors.ink),
    );
    return Semantics(
      value: switch (sorted) {
        null => null,
        true => words.ascending,
        false => words.descending,
      },
      child: KSurface(
        onPressed: onPressed,
        semanticLabel: '${column.label}, $label',
        fadeWhenDisabled: false,
        enlargeHitArea: false,
        height: theme.density.controlHeight,
        padding: const EdgeInsets.symmetric(horizontal: KSpace.s4),
        child: Row(
          mainAxisAlignment: column.alignEnd ? MainAxisAlignment.end : MainAxisAlignment.start,
          children: [
            Flexible(child: text),
            if (sorted case final ascending?) ...[
              const SizedBox(width: KSpace.s4),
              Icon(
                ascending ? KIcons.arrowUp : KIcons.arrowDown,
                size: theme.density.iconSize - KSpace.s4,
                color: colors.ink,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// The edge of a header, dragged to make its column wider or narrower.
class _ResizeHandle extends StatefulWidget {
  const _ResizeHandle({required this.label, required this.width, required this.onResize});

  final String label;
  final double width;
  final void Function(double from, double by) onResize;

  @override
  State<_ResizeHandle> createState() => _ResizeHandleState();
}

class _ResizeHandleState extends State<_ResizeHandle> {
  double _from = 0;
  double _at = 0;
  bool _lit = false;

  @override
  Widget build(BuildContext context) {
    final colors = KlakuTheme.of(context).colors;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    return Semantics(
      label: widget.label,
      onIncrease: () => widget.onResize(widget.width, KSpace.s16),
      onDecrease: () => widget.onResize(widget.width, -KSpace.s16),
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeColumn,
        onEnter: (_) => setState(() => _lit = true),
        onExit: (_) => setState(() => _lit = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          excludeFromSemantics: true,
          // Measured from the press: in the table's scroll the drag is only
          // its own past the slop, and the column would lag the pointer.
          dragStartBehavior: DragStartBehavior.down,
          onHorizontalDragStart: (d) {
            _from = widget.width;
            _at = d.globalPosition.dx;
          },
          onHorizontalDragUpdate: (d) => widget.onResize(_from, (rtl ? -1 : 1) * (d.globalPosition.dx - _at)),
          child: SizedBox(
            width: KSpace.s16,
            height: KSpace.s24,
            child: Center(
              child: Container(
                width: _lit ? KStroke.focus : KStroke.hairline,
                color: _lit ? colors.focus : colors.rule,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Row<T> extends StatelessWidget {
  const _Row({required this.table, required this.row, required this.widths, required this.focusNode});

  final KTable<T> table;
  final T row;
  final List<double> widths;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final density = theme.density;
    final grid = KLayoutGrid.of(context);
    final onPressed = table.onPressed;
    final onContextMenu = table.onContextMenu;
    final checked = table.checkedOf?.call(row);
    const inset = KLayoutGrid.tight;
    Widget surface = KSurface(
      onPressed: onPressed == null ? null : () => onPressed(row),
      onContextMenu: onContextMenu == null ? null : (at) => onContextMenu(row, at),
      pressable: onPressed != null || onContextMenu != null,
      selected: table.selectedOf?.call(row) ?? false,
      selectedColor: colors.accentSubtle,
      semanticsChecked: checked,
      semanticIdentifier: table.identifierOf?.call(row),
      focusNode: focusNode,
      focusInset: true,
      fadeWhenDisabled: false,
      enlargeHitArea: false,
      height: density == KDensity.compact ? KSpace.s32 : KSpace.s48,
      padding: EdgeInsetsDirectional.symmetric(horizontal: grid.margin - inset),
      child: Row(
        children: [
          if (checked != null) ...[Tick(checked: checked), const SizedBox(width: KSpace.s12)],
          for (final (i, column) in table.columns.indexed) ...[
            SizedBox(
              width: widths[i],
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: KSpace.s4),
                child: Align(
                  alignment: column.alignEnd ? AlignmentDirectional.centerEnd : AlignmentDirectional.centerStart,
                  child: DefaultTextStyle(
                    style: (i == 0 ? theme.typography.item : theme.typography.bodySmall).copyWith(
                      color: column.muted && i > 0 ? colors.inkMuted : colors.ink,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    child: Builder(builder: (context) => column.cell(context, row)),
                  ),
                ),
              ),
            ),
            if (i < table.columns.length - 1) const SizedBox(width: KSpace.s16),
          ],
        ],
      ),
    );
    if (table.onDropOn case final onDrop?) {
      surface = KDropTarget<Object>(
        onAccept: (data) => onDrop(row, data),
        canAccept: (data) => table.canDropOn?.call(row, data) ?? true,
        child: surface,
      );
    }
    if (table.dragDataOf case final dragDataOf?) surface = KDraggable<Object>(data: dragDataOf(row), child: surface);
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: colors.rule)),
      ),
      child: Padding(padding: const EdgeInsets.fromLTRB(inset, 0, inset, KStroke.hairline), child: surface),
    );
  }
}

/// The header's box, which ticks every row, or none.
class _TickAll<T> extends StatelessWidget {
  const _TickAll({required this.table});

  final KTable<T> table;

  @override
  Widget build(BuildContext context) {
    final states = [for (final row in table.rows) table.checkedOf?.call(row)];
    final all = states.isNotEmpty && states.every((s) => s == true);
    final some = states.any((s) => s == true);
    return KPressable(
      // Some ticked, it ticks them all, as Material's DataTable does.
      onPressed: () => table.onCheckAll!(!all),
      semanticsButton: false,
      semanticsChecked: all,
      semanticLabel: KLocalizations.of(context).selectAll,
      builder: (context, states) => KFocusRing(
        visible: states.isFocused,
        child: Tick(checked: all ? true : (some ? null : false)),
      ),
    );
  }
}
