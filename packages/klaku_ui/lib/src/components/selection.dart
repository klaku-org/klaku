import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import 'button.dart';
import 'fold.dart';

/// Things chosen to act on together: files to move, notes to delete.
///
/// Choosing starts with one thing, as holding it or ticking it does
/// ([start], [toggle]); from then on a press ticks or unticks rather than
/// opening, until [clear]. While it is [active], [checkedOf] gives a tile
/// or a row the box to draw ([KTile.checked], [KListRow.checked]); before,
/// null, and no box.
class KSelection<T> extends ChangeNotifier {
  final _chosen = <T>{};
  bool _active = false;
  T? _anchor;

  /// Whether things are being chosen.
  bool get active => _active;

  /// What is chosen.
  Set<T> get chosen => Set.unmodifiable(_chosen);

  int get length => _chosen.length;

  bool contains(T item) => _chosen.contains(item);

  /// Whether [item] is ticked, for its tile or row to draw; null while
  /// nothing is being chosen.
  bool? checkedOf(T item) => _active ? _chosen.contains(item) : null;

  /// Starts choosing, with [first] chosen.
  void start([T? first]) {
    _active = true;
    if (first != null) _chosen.add(first);
    _anchor = first ?? _anchor;
    notifyListeners();
  }

  /// Ticks [item], or unticks it; starts choosing if not yet.
  void toggle(T item) {
    _active = true;
    if (!_chosen.remove(item)) _chosen.add(item);
    _anchor = item;
    notifyListeners();
  }

  /// Chooses all of [items] as well.
  void addAll(Iterable<T> items) {
    _active = true;
    _chosen.addAll(items);
    notifyListeners();
  }

  /// Chooses everything in [order] from the last thing ticked to [item],
  /// as Shift with a click does in every list that chooses; [item] alone
  /// where nothing was ticked, or the last is no longer there. The last
  /// ticked stays where a range is measured from.
  void extendTo(T item, List<T> order) {
    final from = _anchor == null ? -1 : order.indexOf(_anchor as T);
    final to = order.indexOf(item);
    if (from < 0 || to < 0) return toggle(item);
    _active = true;
    _chosen.addAll(order.sublist(from < to ? from : to, (from < to ? to : from) + 1));
    notifyListeners();
  }

  /// Stops choosing, with nothing chosen.
  void clear() {
    if (!_active && _chosen.isEmpty) return;
    _active = false;
    _chosen.clear();
    _anchor = null;
    notifyListeners();
  }
}

/// The bar of a [KSelection] while things are chosen: a way out, how many
/// are chosen, and [actions], the commands for all of them at once
/// ([KCommandButton]s), along the foot as a command bar is. Nothing while
/// nothing is being chosen, so it can stay where it goes.
///
/// A screen reader hears the count as it changes, and hears it cleared as
/// it goes. While it shows, F6 moves the keyboard into it, to its way out,
/// and F6 again back to where it was: the key that moves between the parts
/// of a window.
class KSelectionBar extends StatefulWidget {
  const KSelectionBar({required this.selection, required this.actions, this.semanticIdentifier, super.key});

  final KSelection<Object?> selection;
  final List<Widget> actions;

  /// See [KPressable.semanticIdentifier]: its way out's.
  final String? semanticIdentifier;

  /// The key that moves the keyboard into it and back.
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
