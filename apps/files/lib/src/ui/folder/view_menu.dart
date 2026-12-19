import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'entries.dart';
import 'folder_state.dart';

/// How a folder shows, in one menu beside its title, on a phone as in a
/// window: tiles or a list, what it is put in order by, and which way.
/// Each is set once and left, so they are a menu, not a row of their own.
class FolderViewMenu extends StatelessWidget {
  const FolderViewMenu({required this.state, this.onLook, this.onSort, super.key});

  final FolderState state;

  /// Tiles or a list; that choice is left out when null.
  final ValueChanged<FolderLook>? onLook;

  /// What the folder is put in order by, and which way; left out when null.
  final void Function(EntrySort by, bool ascending)? onSort;

  static String _sortName(EntrySort by) => switch (by) {
    EntrySort.name => 'Name',
    EntrySort.kind => 'Kind',
    EntrySort.modified => 'Last changed',
  };

  @override
  Widget build(BuildContext context) {
    final onLook = this.onLook, onSort = this.onSort;
    return KMenuAnchor(
      alignEnd: true,
      items: [
        if (onLook != null) ...[
          const KMenuHeading('Show as'),
          KMenuItem(
            label: 'Tiles',
            checked: state.look == FolderLook.tiles,
            semanticIdentifier: 'look.tiles',
            onPressed: () => onLook(FolderLook.tiles),
          ),
          KMenuItem(
            label: 'List',
            checked: state.look == FolderLook.list,
            semanticIdentifier: 'look.list',
            onPressed: () => onLook(FolderLook.list),
          ),
        ],
        if (onLook != null && onSort != null) const KMenuDivider(),
        if (onSort != null) ...[
          const KMenuHeading('Sort by'),
          for (final by in EntrySort.values)
            KMenuItem(
              label: _sortName(by),
              checked: state.sortBy == by,
              semanticIdentifier: 'sort.${by.name}',
              onPressed: () => onSort(by, state.ascending),
            ),
          const KMenuDivider(),
          KMenuItem(
            label: 'Ascending',
            checked: state.ascending,
            semanticIdentifier: 'sort.ascending',
            onPressed: () => onSort(state.sortBy, true),
          ),
          KMenuItem(
            label: 'Descending',
            checked: !state.ascending,
            semanticIdentifier: 'sort.descending',
            onPressed: () => onSort(state.sortBy, false),
          ),
        ],
      ],
      builder: (context, menu, _) => KIconButton(
        icon: KIcons.slidersHorizontal,
        tooltip: 'View',
        semanticIdentifier: 'view',
        selected: menu.isOpen,
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
      ),
    );
  }
}
