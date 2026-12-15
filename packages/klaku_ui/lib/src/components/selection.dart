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
    notifyListeners();
  }

  /// Ticks [item], or unticks it; starts choosing if not yet.
  void toggle(T item) {
    _active = true;
    if (!_chosen.remove(item)) _chosen.add(item);
    notifyListeners();
  }

  /// Chooses all of [items] as well.
  void addAll(Iterable<T> items) {
    _active = true;
    _chosen.addAll(items);
    notifyListeners();
  }

  /// Stops choosing, with nothing chosen.
  void clear() {
    if (!_active && _chosen.isEmpty) return;
    _active = false;
    _chosen.clear();
    notifyListeners();
  }
}

/// The bar of a [KSelection] while things are chosen: a way out, how many
/// are chosen, and [actions], the commands for all of them at once
/// ([KCommandButton]s), along the foot as a command bar is. Nothing while
/// nothing is being chosen, so it can stay where it goes.
///
/// A screen reader hears the count as it changes.
class KSelectionBar extends StatelessWidget {
  const KSelectionBar({required this.selection, required this.actions, this.semanticIdentifier, super.key});

  final KSelection<Object?> selection;
  final List<Widget> actions;

  /// See [KPressable.semanticIdentifier]: its way out's.
  final String? semanticIdentifier;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: selection,
        builder: (context, _) {
          if (!selection.active) return const SizedBox.shrink();
          final theme = KlakuTheme.of(context);
          final words = KLocalizations.of(context);
          return DecoratedBox(
            decoration: BoxDecoration(border: Border(top: BorderSide(color: theme.colors.rule))),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: KSpace.s8, vertical: KSpace.s4),
              child: Row(children: [
                KIconButton(icon: KIcons.x, tooltip: words.clearSelection, semanticIdentifier: semanticIdentifier, onPressed: selection.clear),
                const SizedBox(width: KSpace.s8),
                Semantics(
                  liveRegion: true,
                  child: Text(words.selectedCount(selection.length), style: theme.typography.label.copyWith(color: theme.colors.ink)),
                ),
                // What does not fit folds into a menu.
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) => Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: foldCommands(context, actions, constraints.maxWidth),
                    ),
                  ),
                ),
              ]),
            ),
          );
        },
      );
}
