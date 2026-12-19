import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'entries.dart';
import 'folder_state.dart';

/// A folder's view options in one menu next to its title, on a phone and in a
/// window: tiles or list, sort column, and sort direction. They're set rarely,
/// so they live in a menu rather than a toolbar row.
class FolderViewMenu extends StatelessWidget {
  const FolderViewMenu({required this.state, this.onLook, this.onSort, super.key});

  final FolderState state;

  /// Switches between tiles and list. Omitted when null.
  final ValueChanged<FolderLook>? onLook;

  /// Sets the sort column and direction. Omitted when null.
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
