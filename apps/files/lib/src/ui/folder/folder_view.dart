import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/entry.dart';
import 'entries.dart';
import 'folder_state.dart';

/// A folder open on a phone, drawn from [state] alone: the folders above it
/// small over its name, what is in it as tiles where they sit or as a list,
/// and a search at the foot, within reach. Each folder is a screen of its
/// own, gone into and come back out of, as a route.
///
/// A press opens a thing; its menu (a right click, or a long press in the
/// list) opens it, chooses it, renames it or moves it to the trash. Held,
/// a tile lifts to be put somewhere else, and an empty cell held asks what
/// to add there. While things are chosen, a press ticks, and the foot is
/// what to do with them all; back stops choosing.
class FolderView extends StatefulWidget {
  const FolderView({
    required this.state,
    required this.onOpen,
    required this.onGo,
    this.onSearch,
    this.onLook,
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

  /// A folder to go to, by its path: one in the trail, or one beside it.
  final ValueChanged<String> onGo;

  /// What the folder is to be narrowed to, as it is typed; no search when
  /// null.
  final ValueChanged<String>? onSearch;

  /// Tiles or a list; no choice of the two when null.
  final ValueChanged<FolderLook>? onLook;

  /// The tiles arranged as they are to be kept, at the board's width.
  final ValueChanged<KTileLayout>? onArrange;
  final void Function(String name, KTileSize size)? onResize;
  final void Function(String name, KSwatchName? swatch)? onRecolour;

  /// Something to be added: a note, a folder, an app; see [AddHere].
  final AddHere? onAdd;

  final ValueChanged<Entry>? onRename;

  /// Things chosen, by name, to be moved elsewhere.
  /// Things chosen, by name, to be moved to a folder asked for.
  final ValueChanged<Set<String>>? onMove;

  /// Things dropped on a step of the trail or a place; see [MoveTo].
  final MoveTo? onMoveTo;

  /// Things dropped on a folder in this one; see [MoveInto].
  final MoveInto? onMoveInto;

  /// Things chosen, by name, to go to the trash.
  final ValueChanged<Set<String>>? onTrash;

  /// What is chosen, where something outside it chooses too: a story that
  /// starts with things chosen. One of its own when null.
  final KSelection<String>? selection;

  @override
  State<FolderView> createState() => _FolderViewState();
}

class _FolderViewState extends State<FolderView> {
  KSelection<String>? _ownSelection;
  final _board = KTileBoardController();
  final _menu = KMenuController();
  late final _search = TextEditingController(text: widget.state.query);
  String? _menuFor;
  KTileLayout? _layout;

  KSelection<String> get _selection => widget.selection ?? (_ownSelection ??= KSelection<String>());

  @override
  void dispose() {
    _ownSelection?.dispose();
    _board.dispose();
    _search.dispose();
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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              KPageTitle(
                title: state.name,
                meta: state.loading ? null : thingsCount(state.total ?? state.entries.length),
                trail: [
                  for (final crumb in state.trail)
                    KCrumb(
                      label: crumb.name,
                      onPressed: () => view.onGo(crumb.path),
                      onDrop: view.onMoveTo == null ? null : (data) {
                        if (data is Dragged) view.onMoveTo!(data.names, crumb.path);
                      },
                      semanticIdentifier: 'trail.${crumb.name}',
                      items: [
                        for (final folder in crumb.folders) KMenuItem(label: folder, icon: KIcons.folder, onPressed: () => view.onGo('${crumb.path}/$folder')),
                      ],
                    ),
                ],
              ),
              if (view.onLook != null) LookChoice(look: state.look, onLook: view.onLook),
              Expanded(
                child: EntryMenu(
                  controller: _menu,
                  entry: _menuFor == null ? null : state.entry(_menuFor!),
                  onOpen: view.onOpen,
                  onChoose: (entry) => _selection.toggle(entry.name),
                  size: _menuFor == null ? null : _layout?.places[_menuFor]?.size,
                  onResize: state.look == FolderLook.tiles ? view.onResize : null,
                  onRecolour: state.look == FolderLook.tiles ? view.onRecolour : null,
                  onArrange: state.look == FolderLook.tiles && view.onArrange != null ? (entry) => _board.edit(entry.name) : null,
                  onRename: view.onRename,
                  onMove: view.onMove == null ? null : (entry) => view.onMove!({entry.name}),
                  onTrash: view.onTrash == null ? null : (entry) => view.onTrash!({entry.name}),
                  child: _body(context),
                ),
              ),
              if (_selection.active)
                KSelectionBar(selection: _selection, semanticIdentifier: 'selection.clear', actions: [
                  if (view.onMove case final onMove?) KCommandButton(icon: KIcons.folderInput, label: 'move', semanticIdentifier: 'selection.move', onPressed: () => onMove(_selection.chosen)),
                  if (view.onTrash case final onTrash?) KCommandButton(icon: KIcons.trash2, label: 'trash', semanticIdentifier: 'selection.trash', onPressed: () => onTrash(_selection.chosen)),
                ])
              else if (view.onSearch != null || view.onAdd != null)
                KFootBar(
                  actions: [
                    if (view.onAdd case final onAdd?) Builder(builder: (context) => KIconButton(icon: KIcons.plus, tooltip: 'Add here', semanticIdentifier: 'add', onPressed: () => onAdd(context, null))),
                  ],
                  child: view.onSearch == null
                      ? const SizedBox.shrink()
                      : KSearchField(controller: _search, placeholder: 'Search ${state.name}', onChanged: view.onSearch, semanticIdentifier: 'search'),
                ),
            ],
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

/// A folder's things as tiles where they sit, which can be held to be put
/// elsewhere, and whose empty cells can be held to add something.
class EntryBoard extends StatefulWidget {
  const EntryBoard({
    required this.state,
    required this.onPressed,
    required this.onMenu,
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

  /// The layout the tiles were last laid out by, for what shows their sizes.
  final ValueChanged<KTileLayout>? onLaidOut;

  /// A tile let go over a folder's tile: the name of what was held and
  /// of the folder. No tile goes into another when null.
  final void Function(String name, String folder)? onDropInto;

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
      tileBuilder: (context, name) {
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

/// The menu of one thing in a folder: open it, choose it, size and colour
/// its tile, arrange it, rename it, move it to another folder, or to the
/// trash. What has no callback is left out.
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

  /// The sizes a tile is offered, in its menu and its resize corner.
  static const sizes = [(KTileSize.small, 'Small'), (KTileSize.medium, 'Medium'), (KTileSize.wide, 'Wide')];

  /// The size [entry]'s tile is, to tick in the menu.
  final KTileSize? size;
  final void Function(String name, KTileSize size)? onResize;
  final void Function(String name, KSwatchName? swatch)? onRecolour;

  final KMenuController controller;

  /// The thing the menu is of; an empty menu when null.
  final Entry? entry;
  final ValueChanged<Entry> onOpen;
  final ValueChanged<Entry>? onChoose;
  final ValueChanged<Entry>? onArrange;
  final ValueChanged<Entry>? onRename;
  final ValueChanged<Entry>? onMove;
  final ValueChanged<Entry>? onTrash;

  /// A folder to keep in the sidebar.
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
          KMenuItem(label: 'Open', icon: KIcons.externalLink, semanticIdentifier: 'menu.open', onPressed: () => onOpen(entry)),
          if (onChoose case final onChoose?) KMenuItem(label: 'Choose', icon: KIcons.squareCheck, semanticIdentifier: 'menu.choose', onPressed: () => onChoose(entry)),
          if (onResize != null || onRecolour != null) const KMenuDivider(),
          if (onResize case final onResize?)
            for (final (size, label) in sizes)
              KMenuItem(label: label, icon: this.size == size ? KIcons.check : null, semanticIdentifier: 'menu.size.${size.name}', onPressed: () => onResize(entry.name, size)),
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
          if (onArrange case final onArrange?) KMenuItem(label: 'Arrange', icon: KIcons.move, semanticIdentifier: 'menu.arrange', onPressed: () => onArrange(entry)),
          if (onRename case final onRename?) KMenuItem(label: 'Rename', icon: KIcons.pencil, semanticIdentifier: 'menu.rename', onPressed: () => onRename(entry)),
          if (onMove case final onMove?) KMenuItem(label: 'Move to…', icon: KIcons.folderInput, semanticIdentifier: 'menu.move', onPressed: () => onMove(entry)),
          if (onKeep case final onKeep? when entry is FolderEntry) KMenuItem(label: 'Keep in the sidebar', icon: KIcons.pin, semanticIdentifier: 'menu.keep', onPressed: () => onKeep(entry)),
          if (onTrash case final onTrash?) ...[
            const KMenuDivider(),
            KMenuItem(label: 'Move to trash', icon: KIcons.trash2, danger: true, semanticIdentifier: 'menu.trash', onPressed: () => onTrash(entry)),
          ],
        ],
      ],
      child: child,
    );
  }
}

/// Tiles or a list, at the end of the row under a folder's name.
class LookChoice extends StatelessWidget {
  const LookChoice({required this.look, required this.onLook, this.leading, super.key});

  final FolderLook look;
  final ValueChanged<FolderLook>? onLook;

  /// What goes at the start of the same row: a window's search.
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final grid = KLayoutGrid.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(grid.margin, 0, grid.margin, grid.gutter),
      child: Row(children: [
        ?leading,
        const Spacer(),
        if (onLook != null)
          KSegmented<FolderLook>(
            label: 'Show as',
            semanticIdentifier: 'look',
            segments: const [KSegment(value: FolderLook.tiles, label: 'tiles'), KSegment(value: FolderLook.list, label: 'list')],
            selected: look,
            onChanged: onLook,
          ),
      ]),
    );
  }
}

/// A search that finds nothing. A folder with nothing in it shows nothing:
/// it is empty, as its count says, and that is all.
class NothingFound extends StatelessWidget {
  const NothingFound({required this.state, super.key});

  final FolderState state;

  @override
  Widget build(BuildContext context) =>
      KEmpty(title: 'nothing found', message: 'Nothing in ${state.name} is called “${state.query}”.');
}
