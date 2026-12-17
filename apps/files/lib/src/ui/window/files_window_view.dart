import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/entry.dart';
import '../../domain/place.dart';
import '../folder/entries.dart';
import '../folder/folder_state.dart';
import '../folder/folder_view.dart';

/// Files in a window on the desktop, drawn from values alone: the places
/// down the side, and the folder open beside them, its trail small over its
/// name, as tiles where they sit or a table to sort. The search is over
/// what is in the folder; the window's close on the band it is moved by.
///
/// A press opens a thing; its menu opens it, chooses it, renames it or
/// moves it to the trash. While things are chosen a press ticks, and the
/// bar at the foot, which F6 goes to, is what to do with them all.
class FilesWindowView extends StatefulWidget {
  const FilesWindowView({
    required this.folder,
    required this.places,
    required this.onOpen,
    required this.onGo,
    this.onSearch,
    this.onLook,
    this.onSort,
    this.onArrange,
    this.onResize,
    this.onAdd,
    this.onRename,
    this.onMove,
    this.onMoveTo,
    this.onMoveInto,
    this.onTrash,
    this.onKeep,
    this.onUnkeep,
    this.onEject,
    this.onClose,
    this.onBeginMove,
    this.onBeginResize,
    this.selection,
    super.key,
  });

  /// The folder open.
  final FolderState folder;

  /// Every place down the side: a home's own folders, those kept there, and
  /// devices.
  final List<Place> places;

  final ValueChanged<Entry> onOpen;

  /// A folder to go to, by its path: a place, a step of the trail, or one
  /// beside it.
  final ValueChanged<String> onGo;

  final ValueChanged<String>? onSearch;
  final ValueChanged<FolderLook>? onLook;

  /// The table put in order of a column, one way or the other.
  final void Function(EntrySort by, bool ascending)? onSort;

  final ValueChanged<KTileLayout>? onArrange;
  final void Function(String name, KTileSize size)? onResize;
  final AddHere? onAdd;
  final ValueChanged<Entry>? onRename;
  /// Things chosen, by name, to be moved to a folder asked for.
  final ValueChanged<Set<String>>? onMove;

  /// Things dropped on a step of the trail or a place; see [MoveTo].
  final MoveTo? onMoveTo;

  /// Things dropped on a folder in this one; see [MoveInto].
  final MoveInto? onMoveInto;
  final ValueChanged<Set<String>>? onTrash;

  /// A folder to keep in the sidebar.
  final ValueChanged<Entry>? onKeep;

  /// A folder kept in the sidebar to take out of it.
  final ValueChanged<Place>? onUnkeep;

  /// A device to be ejected.
  final ValueChanged<Place>? onEject;

  /// For a frameless window: its close, its move and its resize.
  final VoidCallback? onClose;
  final VoidCallback? onBeginMove;
  final ValueChanged<WindowEdge>? onBeginResize;

  /// See [FolderView.selection].
  final KSelection<String>? selection;

  /// How wide the places are, beside the folder.
  static const sideWidth = 220.0;

  /// How wide the search is, at the start of the row over the folder.
  static const searchWidth = 240.0;

  @override
  State<FilesWindowView> createState() => _FilesWindowViewState();
}

class _FilesWindowViewState extends State<FilesWindowView> {
  KSelection<String>? _ownSelection;
  final _board = KTileBoardController();
  final _menu = KMenuController();
  final _placeMenu = KMenuController();
  Place? _placeMenuFor;
  late final _search = TextEditingController(text: widget.folder.query);
  String? _menuFor;

  KSelection<String> get _selection => widget.selection ?? (_ownSelection ??= KSelection<String>());

  @override
  void dispose() {
    _ownSelection?.dispose();
    _board.dispose();
    _search.dispose();
    super.dispose();
  }

  void _press(Entry entry) {
    // Shift chooses up to it from the last chosen, Ctrl one more, as every
    // file manager on a desktop has them.
    final keys = HardwareKeyboard.instance;
    if (keys.isShiftPressed) return _selection.extendTo(entry.name, [for (final e in widget.folder.entries) e.name]);
    if (keys.isControlPressed || keys.isMetaPressed) return _selection.toggle(entry.name);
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
    final folder = view.folder;
    return ResizeFrame(
      enabled: view.onBeginResize != null,
      onResize: view.onBeginResize ?? (_) {},
      // Clear behind the places, which are frosted where the window lets
      // the desktop through; the folder on the page's colour.
      child: KPage(
        background: const Color(0x00000000),
        child: ListenableBuilder(
          listenable: Listenable.merge([_selection, _board]),
          builder: (context, _) => Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: FilesWindowView.sideWidth, child: _places()),
              Expanded(
                child: ColoredBox(
                  color: KlakuTheme.of(context).colors.background,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      WindowBar(
                        onDragStart: view.onBeginMove,
                        children: [
                          const Spacer(),
                          if (view.onAdd case final onAdd?) Builder(builder: (context) => KIconButton(icon: KIcons.plus, tooltip: 'Add here', semanticIdentifier: 'add', onPressed: () => onAdd(context, null))),
                          if (view.onClose case final onClose?) KIconButton(icon: KIcons.x, tooltip: 'Close', semanticIdentifier: 'close', onPressed: onClose),
                        ],
                      ),
                      KPageTitle(
                        title: folder.name,
                        meta: folder.loading ? null : thingsCount(folder.total ?? folder.entries.length),
                        trail: [
                          for (final crumb in folder.trail)
                            KCrumb(
                              label: crumb.name,
                              onPressed: () => view.onGo(crumb.path),
                              onDrop: view.onMoveTo == null ? null : (data) {
                                if (data is Dragged) view.onMoveTo!(data.names, crumb.path);
                              },
                              semanticIdentifier: 'trail.${crumb.name}',
                              items: [
                                for (final name in crumb.folders) KMenuItem(label: name, icon: KIcons.folder, onPressed: () => view.onGo('${crumb.path}/$name')),
                              ],
                            ),
                        ],
                      ),
                      if (view.onLook != null || view.onSearch != null)
                        LookChoice(
                          look: folder.look,
                          onLook: view.onLook,
                          leading: view.onSearch == null
                              ? null
                              : SizedBox(
                                  width: FilesWindowView.searchWidth,
                                  child: KSearchField(controller: _search, placeholder: 'Search ${folder.name}', onChanged: view.onSearch, semanticIdentifier: 'search'),
                                ),
                        ),
                      Expanded(
                        child: EntryMenu(
                          controller: _menu,
                          entry: _menuFor == null ? null : folder.entry(_menuFor!),
                          onOpen: view.onOpen,
                          onChoose: (entry) => _selection.toggle(entry.name),
                          onArrange: folder.look == FolderLook.tiles && view.onArrange != null ? (entry) => _board.edit(entry.name) : null,
                          onRename: view.onRename,
                          onMove: view.onMove == null ? null : (entry) => view.onMove!({entry.name}),
                          onKeep: view.onKeep,
                          onTrash: view.onTrash == null ? null : (entry) => view.onTrash!({entry.name}),
                          child: _body(context),
                        ),
                      ),
                      KSelectionBar(selection: _selection, semanticIdentifier: 'selection.clear', actions: [
                        if (view.onMove case final onMove?) KCommandButton(icon: KIcons.folderInput, label: 'move', semanticIdentifier: 'selection.move', onPressed: () => onMove(_selection.chosen)),
                        if (view.onTrash case final onTrash?) KCommandButton(icon: KIcons.trash2, label: 'trash', semanticIdentifier: 'selection.trash', onPressed: () => onTrash(_selection.chosen)),
                      ]),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _places() {
    final view = widget;
    KSidebarItem item(Place place) => KSidebarItem(
          label: place.name,
          icon: _iconOf(place.kind),
          selected: _isOpen(place),
          trailing: place.removable && view.onEject != null
              ? KIconButton(icon: KIcons.eject, tooltip: 'Eject ${place.name}', onPressed: () => view.onEject!(place))
              : place.count == null
                  ? null
                  : Text('${place.count}'),
          semanticIdentifier: 'place.${place.name}',
          onContextMenu: place.isKept && view.onUnkeep != null
              ? (at) {
                  setState(() => _placeMenuFor = place);
                  _placeMenu.openAt(at);
                }
              : null,
          onPressed: () => view.onGo(place.path),
          onDrop: view.onMoveTo == null ? null : (data) {
            if (data is Dragged) view.onMoveTo!(data.names, place.path);
          },
        );
    final places = view.places;
    final unkeep = view.onUnkeep;
    final placeMenuFor = _placeMenuFor;
    return KMenuAnchor(
      controller: _placeMenu,
      items: [
        if (placeMenuFor != null && unkeep != null)
          KMenuItem(label: 'Remove from the sidebar', icon: KIcons.pinOff, semanticIdentifier: 'menu.unkeep', onPressed: () => unkeep(placeMenuFor)),
      ],
      child: KSidebar(label: 'Places', semanticIdentifier: 'places', sections: [
        KSidebarSection(items: [for (final place in places.where((p) => !p.isKept && !p.isDevice)) item(place)]),
        if (places.any((p) => p.isKept)) KSidebarSection(title: 'kept', items: [for (final place in places.where((p) => p.isKept)) item(place)]),
        if (places.any((p) => p.isDevice)) KSidebarSection(title: 'devices', items: [for (final place in places.where((p) => p.isDevice)) item(place)]),
      ]),
    );
  }

  /// Whether [place] is the folder open: the last step of the trail's path
  /// and the folder's name make its path.
  bool _isOpen(Place place) {
    final trail = widget.folder.trail;
    final path = trail.isEmpty ? widget.folder.name : '${trail.last.path}/${widget.folder.name}';
    return place.path == path;
  }

  Widget _body(BuildContext context) {
    final view = widget;
    final folder = view.folder;
    if (folder.loading) return Center(child: KProgress(label: 'Reading ${folder.name}'));
    if (folder.entries.isEmpty && folder.query.isNotEmpty) return NothingFound(state: folder);
    final grid = KLayoutGrid.of(context);
    switch (folder.look) {
      case FolderLook.tiles:
        return SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(grid.margin, 0, grid.margin, grid.margin),
          child: EntryBoard(
            state: folder,
            controller: _board,
            checkedOf: _selection.checkedOf,
            onPressed: _press,
            onMenu: _openMenu,
            onArrange: view.onArrange,
            onResize: view.onResize,
            onAdd: view.onAdd,
            onDropInto: view.onMoveInto == null
                ? null
                : (name, folder) {
                    final entry = view.folder.entry(name);
                    if (entry != null) view.onMoveInto!(Dragged.of(entry, _selection).names, folder);
                  },
          ),
        );
      case FolderLook.list:
        return KTable<Entry>(
          columns: [
            KColumn(
              label: 'Name',
              cell: (context, entry) => Row(children: [
                IconTheme.merge(data: const IconThemeData(size: KSpace.s12), child: entryIcon(entry)),
                const SizedBox(width: KSpace.s12),
                Expanded(child: KMiddleText(entry is AppEntry ? entry.label : entry.name)),
              ]),
            ),
            KColumn(label: 'Kind', width: 120, muted: true, cell: (context, entry) => Text(_kindOf(entry))),
            KColumn(label: 'Modified', width: 140, muted: true, cell: (context, entry) => Text(modifiedOf(context, entry) ?? '')),
          ],
          rows: folder.entries,
          sortColumn: folder.sortBy.index,
          ascending: folder.ascending,
          onSort: view.onSort == null ? null : (column, ascending) => view.onSort!(EntrySort.values[column], ascending),
          onPressed: _press,
          onContextMenu: (entry, at) => _openMenu(entry.name, at),
          checkedOf: (entry) => _selection.checkedOf(entry.name),
          onCheckAll: (all) => all ? _selection.addAll(folder.entries.map((e) => e.name)) : _selection.clear(),
          identifierOf: (entry) => 'entry.${entry.name}',
          dragDataOf: view.onMoveTo == null && view.onMoveInto == null ? null : (entry) => Dragged.of(entry, _selection),
          onDropOn: view.onMoveInto == null ? null : (folder, data) => view.onMoveInto!((data as Dragged).names, folder.name),
          canDropOn: (folder, data) => data is Dragged && data.canGoInto(folder),
        );
    }
  }

  static String _kindOf(Entry entry) => switch (entry) {
        FolderEntry(count: final count?) => '${entry.kind} · $count',
        _ => entry.kind,
      };

  static IconData _iconOf(PlaceKind kind) => switch (kind) {
        PlaceKind.desktop => KIcons.layoutGrid,
        PlaceKind.documents => KIcons.fileText,
        PlaceKind.pictures => KIcons.image,
        PlaceKind.music => KIcons.music,
        PlaceKind.videos => KIcons.film,
        PlaceKind.downloads => KIcons.download,
        PlaceKind.trash => KIcons.trash2,
        PlaceKind.folder => KIcons.folder,
        PlaceKind.device => KIcons.usb,
      };
}
