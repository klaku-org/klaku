import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import 'button.dart';
import 'fold.dart';

/// A multi-selection of items to act on together: files to move, notes to
/// delete.
///
/// Selection mode starts with one item, by long-pressing or checking it
/// ([start], [toggle]); from then on a press toggles items instead of opening
/// them, until [clear]. While [active], [checkedOf] tells each tile or row
/// whether to show its checkbox as checked ([KTile.checked],
/// [KListRow.checked]); before that it returns null, and no checkbox is shown.
///
/// {@category Buttons and inputs}
class KSelection<T> extends ChangeNotifier {
  final _chosen = <T>{};
  bool _active = false;
  T? _anchor;

  /// Whether selection mode is on.
  bool get active => _active;

  Set<T> get chosen => Set.unmodifiable(_chosen);

  int get length => _chosen.length;

  bool contains(T item) => _chosen.contains(item);

  /// Whether [item] is checked, for its tile or row to draw. Null when not in
  /// selection mode.
  bool? checkedOf(T item) => _active ? _chosen.contains(item) : null;

  /// Enters selection mode, with [first] selected.
  void start([T? first]) {
    _active = true;
    if (first != null) _chosen.add(first);
    _anchor = first ?? _anchor;
    notifyListeners();
  }

  /// Toggles [item]'s selection, entering selection mode if needed.
  void toggle(T item) {
    _active = true;
    if (!_chosen.remove(item)) _chosen.add(item);
    _anchor = item;
    notifyListeners();
  }

  /// Adds all of [items] to the selection.
  void addAll(Iterable<T> items) {
    _active = true;
    _chosen.addAll(items);
    notifyListeners();
  }

  /// Selects every item in [order] from the last toggled item to [item], like
  /// Shift-click in a list. Selects only [item] if nothing was toggled yet or
  /// the last toggled item no longer exists. The last toggled item remains the
  /// anchor for further range selections.
  void extendTo(T item, List<T> order) {
    final from = _anchor == null ? -1 : order.indexOf(_anchor as T);
    final to = order.indexOf(item);
    if (from < 0 || to < 0) return toggle(item);
    _active = true;
    _chosen.addAll(order.sublist(from < to ? from : to, (from < to ? to : from) + 1));
    notifyListeners();
  }

  /// Exits selection mode, clearing the selection.
  void clear() {
    if (!_active && _chosen.isEmpty) return;
    _active = false;
    _chosen.clear();
    _anchor = null;
    notifyListeners();
  }
}

/// The bar shown for a [KSelection] while items are selected: an exit button,
/// the selection count, and [actions] for all selected items
/// ([KCommandButton]s), along the bottom like a command bar. Shows nothing when
/// not in selection mode, so it can stay in the tree.
///
/// Screen readers announce the count as it changes, and when the selection is
/// cleared. While it's visible, F6 moves keyboard focus to its exit button and
/// F6 again moves it back: the standard key for moving between parts of a
/// window.
///
/// {@category Buttons and inputs}
class KSelectionBar extends StatefulWidget {
  const KSelectionBar({required this.selection, required this.actions, this.semanticIdentifier, super.key});

  final KSelection<Object?> selection;
  final List<Widget> actions;

  /// See [KPressable.semanticIdentifier]. Applies to the exit button.
  final String? semanticIdentifier;

  /// The key that moves keyboard focus into the bar and back.
  static const jump = SingleActivator(LogicalKeyboardKey.f6);

  @override
  State<KSelectionBar> createState() => _KSelectionBarState();
}

class _KSelectionBarState extends State<KSelectionBar> {
  final _out = FocusNode(debugLabel: 'KSelectionBar');
  FocusNode? _back;
  bool _active = false;

  KSelection<Object?> get selection => widget.selection;

  @override
  void initState() {
    super.initState();
    selection.addListener(_changed);
    _active = selection.active;
    if (_active) HardwareKeyboard.instance.addHandler(_key);
  }

  @override
  void didUpdateWidget(KSelectionBar old) {
    super.didUpdateWidget(old);
    if (old.selection != selection) {
      old.selection.removeListener(_changed);
      selection.addListener(_changed);
      _changed();
    }
  }

  @override
  void dispose() {
    selection.removeListener(_changed);
    HardwareKeyboard.instance.removeHandler(_key);
    _out.dispose();
    super.dispose();
  }

  void _changed() {
    final active = selection.active;
    if (active != _active) {
      if (active) {
        HardwareKeyboard.instance.addHandler(_key);
      } else {
        HardwareKeyboard.instance.removeHandler(_key);
        // Gone from the screen: heard going, as nothing else says so.
        SemanticsService.sendAnnouncement(
          View.of(context),
          KLocalizations.of(context).selectionCleared,
          Directionality.of(context),
        );
        final back = _back;
        _back = null;
        if (_out.hasFocus && back != null && back.context != null) back.requestFocus();
      }
      _active = active;
    }
    setState(() {});
  }

  bool _key(KeyEvent event) {
    if (event is! KeyDownEvent || !KSelectionBar.jump.accepts(event, HardwareKeyboard.instance)) return false;
    final inside =
        _out.hasFocus ||
        (FocusManager.instance.primaryFocus?.context?.findAncestorStateOfType<_KSelectionBarState>() == this);
    if (inside) {
      final back = _back;
      _back = null;
      if (back != null && back.context != null) back.requestFocus();
    } else {
      _back = FocusManager.instance.primaryFocus;
      _out.requestFocus();
    }
    return true;
  }

  @override
  Widget build(BuildContext context) => Builder(
    builder: (context) {
      if (!selection.active) return const SizedBox.shrink();
      final theme = KlakuTheme.of(context);
      final words = KLocalizations.of(context);
      return DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: theme.colors.rule)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: KSpace.s8, vertical: KSpace.s4),
          child: Row(
            children: [
              KIconButton(
                icon: KIcons.x,
                tooltip: words.clearSelection,
                focusNode: _out,
                semanticIdentifier: widget.semanticIdentifier,
                onPressed: selection.clear,
              ),
              const SizedBox(width: KSpace.s8),
              Semantics(
                liveRegion: true,
                child: Text(
                  words.selectedCount(selection.length),
                  style: theme.typography.label.copyWith(color: theme.colors.ink),
                ),
              ),
              // What does not fit folds into a menu.
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) => Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: foldCommands(context, widget.actions, constraints.maxWidth),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
