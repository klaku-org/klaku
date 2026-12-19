import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/entry.dart';
import 'entries.dart';
import 'folder_state.dart';
import 'view_menu.dart';

/// An open folder on a phone, drawn from [state] alone, as an [AppScreen]: a
/// back button to the parent folder, the folder's name and view options in the
/// top row, the contents as positioned tiles or a list, and search and add at
/// the bottom within reach. Each folder is a separate screen, pushed and popped
/// as a route.
///
/// Pressing an item opens it. Its menu (right-click, or long-press in the list)
/// can open, select, rename or trash it. Long-pressing a tile lifts it so it
/// can be moved, and long-pressing an empty cell asks what to add there. While
/// items are selected, a press toggles selection and the bottom bar shows
/// actions for the selection; back exits selection.
class FolderView extends StatefulWidget {
  const FolderView({
    required this.state,
    required this.onOpen,
    required this.onGo,
    this.onSearch,
    this.onLook,
    this.onSort,
    this.onArrange,
    this.onResize,
    this.onRecolour,
    this.onAdd,
    this.onRename,
    this.onMove,
    this.onMoveTo,
    this.onMoveInto,
    this.onTrash,
    this.selection,
    super.key,
  });

  final FolderState state;

  final ValueChanged<Entry> onOpen;

  /// Navigates to a folder by path: one in the trail or a sibling of one.
  final ValueChanged<String> onGo;

  /// Filters the folder as the search text changes. No search when null.
  final ValueChanged<String>? onSearch;

  /// Switches between tiles and list. Not offered when null.
  final ValueChanged<FolderLook>? onLook;

  /// Sets the sort column and direction. Not offered when null.
  final void Function(EntrySort by, bool ascending)? onSort;

  /// Saves the tile arrangement at the board's width.
  final ValueChanged<KTileLayout>? onArrange;
  final void Function(String name, KTileSize size)? onResize;
  final void Function(String name, KSwatchName? swatch)? onRecolour;

  /// Adds a note, folder or app. See [AddHere].
  final AddHere? onAdd;

  final ValueChanged<Entry>? onRename;

  /// Moves the selected items, by name, to a folder the user picks.
  final ValueChanged<Set<String>>? onMove;

  /// Items dropped on a trail step or a place. See [MoveTo].
  final MoveTo? onMoveTo;

  /// Items dropped on a subfolder. See [MoveInto].
  final MoveInto? onMoveInto;

  /// Moves the selected items, by name, to the trash.
  final ValueChanged<Set<String>>? onTrash;

  /// An externally controlled selection, e.g. from a Widgetbook story that
  /// starts with items selected. If null, the view manages its own selection.
  final KSelection<String>? selection;

  @override
  State<FolderView> createState() => _FolderViewState();
}

class _FolderViewState extends State<FolderView> {
  KSelection<String>? _ownSelection;
  final _board = KTileBoardController();
  final _menu = KMenuController();
  String? _menuFor;
  KTileLayout? _layout;

  KSelection<String> get _selection => widget.selection ?? (_ownSelection ??= KSelection<String>());

  @override
  void dispose() {
    _ownSelection?.dispose();
    _board.dispose();
    super.dispose();
  }

  void _press(Entry entry) {
    if (_selection.active) {
      _selection.toggle(entry.name);
    } else {
      widget.onOpen(entry);
    }
  }

  void _openMenu(String name, Offset at) {
    setState(() => _menuFor = name);
    _menu.openAt(at);
  }

  @override
  Widget build(BuildContext context) {
    final view = widget;
    final state = view.state;
    return ListenableBuilder(
      listenable: Listenable.merge([_selection, _board]),
      builder: (context, _) => PopScope(
        // Back stops choosing, or arranging, before it leaves the folder.
        canPop: !_selection.active && !_board.editing,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (_board.editing) {
            _board.done();
          } else {
            _selection.clear();
          }
        },
        child: KPage(
          // While things are chosen the foot is what to do with them, so
          // search and add step aside.
          child: AppScreen(
            title: state.name,
            onBack: state.trail.isEmpty ? null : () => view.onGo(state.trail.last.path),
            search: _selection.active || view.onSearch == null
                ? null
                : AppSearch(placeholder: 'Search ${state.name}', onChanged: view.onSearch!),
            primary: _selection.active || view.onAdd == null
                ? null
                : Builder(
                    builder: (context) => KIconButton(
                      icon: KIcons.plus,
                      tooltip: 'Add here',
                      semanticIdentifier: 'add',
                      primary: true,
                      onPressed: () => view.onAdd!(context, null),
                    ),
                  ),
            actions: [
              if (view.onLook != null || view.onSort != null)
                FolderViewMenu(state: state, onLook: view.onLook, onSort: view.onSort),
            ],
            body: (context, heading) => Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: EntryMenu(
                    controller: _menu,
                    entry: _menuFor == null ? null : state.entry(_menuFor!),
                    onOpen: view.onOpen,
                    onChoose: (entry) => _selection.toggle(entry.name),
                    size: _menuFor == null ? null : _layout?.places[_menuFor]?.size,
                    onResize: state.look == FolderLook.tiles ? view.onResize : null,
                    onRecolour: state.look == FolderLook.tiles ? view.onRecolour : null,
                    onArrange: state.look == FolderLook.tiles && view.onArrange != null
                        ? (entry) => _board.edit(entry.name)
                        : null,
                    onRename: view.onRename,
                    onMove: view.onMove == null ? null : (entry) => view.onMove!({entry.name}),
                    onTrash: view.onTrash == null ? null : (entry) => view.onTrash!({entry.name}),
                    child: _body(context),
                  ),
                ),
                if (_selection.active)
                  KSelectionBar(
                    selection: _selection,
                    semanticIdentifier: 'selection.clear',
                    actions: [
                      if (view.onMove case final onMove?)
                        KCommandButton(
                          icon: KIcons.folderInput,
                          label: 'move',
                          semanticIdentifier: 'selection.move',
                          onPressed: () => onMove(_selection.chosen),
                        ),
                      if (view.onTrash case final onTrash?)
                        KCommandButton(
                          icon: KIcons.trash2,
                          label: 'trash',
                          semanticIdentifier: 'selection.trash',
                          onPressed: () => onTrash(_selection.chosen),
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final view = widget;
    final state = view.state;
    if (state.loading) return Center(child: KProgress(label: 'Reading ${state.name}'));
    if (state.entries.isEmpty && state.query.isNotEmpty) return NothingFound(state: state);
    final grid = KLayoutGrid.of(context);
    switch (state.look) {
      case FolderLook.tiles:
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(grid.margin, 0, grid.margin, grid.margin),
          child: EntryBoard(
            state: state,
            controller: _board,
            checkedOf: _selection.checkedOf,
            onPressed: _press,
            onMenu: _openMenu,
            onArrange: view.onArrange,
            onResize: view.onResize,
            onAdd: view.onAdd,
            onLaidOut: (layout) => _layout = layout,
            onDropInto: view.onMoveInto == null
                ? null
                : (name, folder) {
                    final entry = view.state.entry(name);
                    if (entry != null) view.onMoveInto!(Dragged.of(entry, _selection).names, folder);
                  },
          ),
        );
      case FolderLook.list:
        return KList(
          itemCount: state.entries.length,
          itemBuilder: (context, i) {
            final entry = state.entries[i];
            return entryRow(
              context,
              entry,
              checked: _selection.checkedOf(entry.name),
              onPressed: () => _press(entry),
              onContextMenu: (at) => _openMenu(entry.name, at),
            );
          },
        );
    }
  }
}

/// A folder's items as positioned tiles, which can be long-pressed to move, and
/// whose empty cells can be long-pressed to add something.
class EntryBoard extends StatefulWidget {
  const EntryBoard({
    required this.state,
    required this.onPressed,
    required this.onMenu,
    this.editor,
    this.controller,
    this.checkedOf,
    this.onArrange,
    this.onResize,
    this.onAdd,
    this.onLaidOut,
    this.onDropInto,
    super.key,
  });

  final FolderState state;
  final ValueChanged<Entry> onPressed;
  final void Function(String name, Offset at) onMenu;
  final KTileBoardController? controller;
  final bool? Function(String name)? checkedOf;
  final ValueChanged<KTileLayout>? onArrange;
  final void Function(String name, KTileSize size)? onResize;
  final AddHere? onAdd;

  /// Reports the layout the tiles were last laid out with, for anything showing
  /// their sizes.
  final ValueChanged<KTileLayout>? onLaidOut;

  /// Called when a tile is dropped on a folder's tile, with the dropped item's
  /// name and the folder's. Tiles can't be dropped into others when null.
  final void Function(String name, String folder)? onDropInto;

  /// The note being edited, drawn in its tile ([FolderState.editing]) in place
  /// of the tile itself.
  final Widget? editor;

  @override
  State<EntryBoard> createState() => _EntryBoardState();
}

class _EntryBoardState extends State<EntryBoard> {
  KTileLayout? _layout;

  @override
  Widget build(BuildContext context) {
    final board = widget;
    return KTileBoard(
      controller: board.controller,
      // Kept for the tiles' sizes, which the board asks for first.
      layoutOf: (columns) {
        final layout = _layout = board.state.layout(columns);
        board.onLaidOut?.call(layout);
        return layout;
      },
      onArranged: board.onArrange ?? (_) {},
      onResize: board.onResize,
      onMenu: board.onMenu,
      onHoldHole: board.onAdd == null ? null : (column, row, _) => board.onAdd!(context, (column, row)),
      onDropInto: board.onDropInto,
      canDropInto: (name, into) => board.state.entry(into) is FolderEntry,
      open: board.editor == null ? null : board.state.editing,
      tileBuilder: (context, name) {
        if (board.editor case final editor? when name == board.state.editing) {
          return ClipRRect(borderRadius: const BorderRadius.all(KRadius.control), child: editor);
        }
        final entry = board.state.entry(name);
        if (entry == null) return const SizedBox.shrink();
        return entryTile(
          entry,
          size: _layout?.places[name]?.size ?? FolderState.sizeOf(entry),
          checked: board.checkedOf?.call(name),
          onPressed: () => board.onPressed(entry),
          onContextMenu: (at) => board.onMenu(name, at),
        );
      },
    );
  }
}

/// The menu for one item in a folder: open, select, set tile size and color,
/// arrange, rename, move to another folder, or move to the trash. Options
/// without a callback are omitted.
class EntryMenu extends StatelessWidget {
  const EntryMenu({
    required this.controller,
    required this.entry,
    required this.onOpen,
    required this.child,
    this.onChoose,
    this.size,
    this.onResize,
    this.onRecolour,
    this.onArrange,
    this.onRename,
    this.onMove,
    this.onKeep,
    this.onTrash,
    super.key,
  });

  /// The tile sizes offered, in the menu and the resize handle.
  static const sizes = [(KTileSize.small, 'Small'), (KTileSize.medium, 'Medium'), (KTileSize.wide, 'Wide')];

  /// The entry's current tile size, to check in the menu.
  final KTileSize? size;
  final void Function(String name, KTileSize size)? onResize;
  final void Function(String name, KSwatchName? swatch)? onRecolour;

  final KMenuController controller;

  /// The item the menu is for. The menu is empty when null.
  final Entry? entry;
  final ValueChanged<Entry> onOpen;
  final ValueChanged<Entry>? onChoose;
  final ValueChanged<Entry>? onArrange;
  final ValueChanged<Entry>? onRename;
  final ValueChanged<Entry>? onMove;
  final ValueChanged<Entry>? onTrash;

  /// Adds a folder to the sidebar.
  final ValueChanged<Entry>? onKeep;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final entry = this.entry;
    final swatches = KlakuTheme.of(context).swatches;
    return KMenuAnchor(
      controller: controller,
      items: [
        if (entry != null) ...[
          KMenuItem(
            label: 'Open',
            icon: KIcons.externalLink,
            semanticIdentifier: 'menu.open',
            onPressed: () => onOpen(entry),
          ),
          if (onChoose case final onChoose?)
            KMenuItem(
              label: 'Choose',
              icon: KIcons.squareCheck,
              semanticIdentifier: 'menu.choose',
              onPressed: () => onChoose(entry),
            ),
          if (onResize != null || onRecolour != null) const KMenuDivider(),
          if (onResize case final onResize?)
            for (final (size, label) in sizes)
              KMenuItem(
                label: label,
                icon: this.size == size ? KIcons.check : null,
                semanticIdentifier: 'menu.size.${size.name}',
                onPressed: () => onResize(entry.name, size),
              ),
          if (onResize != null && onRecolour != null) const KMenuDivider(),
          // An app's tile is its icon's colour till one is chosen, and can
          // be again.
          if (onRecolour case final onRecolour? when entry is AppEntry)
            KMenuItem(
              label: "Icon's colour",
              icon: entry.swatch == null ? KIcons.check : null,
              semanticIdentifier: 'menu.colour.icon',
              onPressed: () => onRecolour(entry.name, null),
            ),
          if (onRecolour case final onRecolour?)
            KMenuSection(
              child: KSwatchPicker<KSwatch>(
                values: swatches.all,
                selected: entry is AppEntry && entry.swatch == null ? null : swatches[swatchOf(entry)],
                onSelected: (s) => onRecolour(entry.name, s.name),
                colorOf: (s) => s.paper,
                labelOf: (s) => s.name.name,
                checkColorOf: (s) => s.ink,
              ),
            ),
          if (onResize != null || onRecolour != null) const KMenuDivider(),
          if (onArrange case final onArrange?)
            KMenuItem(
              label: 'Arrange',
              icon: KIcons.move,
              semanticIdentifier: 'menu.arrange',
              onPressed: () => onArrange(entry),
            ),
          if (onRename case final onRename?)
            KMenuItem(
              label: 'Rename',
              icon: KIcons.pencil,
              semanticIdentifier: 'menu.rename',
              onPressed: () => onRename(entry),
            ),
          if (onMove case final onMove?)
            KMenuItem(
              label: 'Move to…',
              icon: KIcons.folderInput,
              semanticIdentifier: 'menu.move',
              onPressed: () => onMove(entry),
            ),
          if (onKeep case final onKeep? when entry is FolderEntry)
            KMenuItem(
              label: 'Keep in the sidebar',
              icon: KIcons.pin,
              semanticIdentifier: 'menu.keep',
              onPressed: () => onKeep(entry),
            ),
          if (onTrash case final onTrash?) ...[
            const KMenuDivider(),
            KMenuItem(
              label: 'Move to trash',
              icon: KIcons.trash2,
              danger: true,
              semanticIdentifier: 'menu.trash',
              onPressed: () => onTrash(entry),
            ),
          ],
        ],
      ],
      child: child,
    );
  }
}

/// Shown when a search finds nothing. An empty folder shows nothing at all: its
/// count already says it's empty.
class NothingFound extends StatelessWidget {
  const NothingFound({required this.state, super.key});

  final FolderState state;

  @override
  Widget build(BuildContext context) =>
      KEmpty(title: 'nothing found', message: 'Nothing in ${state.name} is called “${state.query}”.');
}
