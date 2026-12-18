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
/// down the side, and beside them one bar, the
/// window's only line of chrome (back and forward, the trail ending in the
/// folder, its search, add, tiles or list, more, close), then the folder,
/// its name large at its head and scrolling away with what is in it, set
/// in a centred measure. The sidebar shuts by the button at its head, which
/// then goes first in the bar. The window moves by either bar.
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
    this.onBack,
    this.onForward,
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
    this.sidebarOpen = true,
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

  /// To the folder open before this one, and to the one gone back from;
  /// greyed when null.
  final VoidCallback? onBack;
  final VoidCallback? onForward;

  final ValueChanged<String>? onSearch;
  final ValueChanged<FolderLook>? onLook;

  /// The folder put in order, one way or the other: by a column of the
  /// table, or from the bar's more.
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

  /// Whether the places show as it opens; the button at their head shuts
  /// them from then on.
  final bool sidebarOpen;

  /// How wide the search is, in the bar.
  static const searchWidth = 220.0;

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
  late bool _sidebarOpen = widget.sidebarOpen;

  KSelection<String> get _selection => widget.selection ?? (_ownSelection ??= KSelection<String>());

  @override
  void didUpdateWidget(FilesWindowView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sidebarOpen != widget.sidebarOpen) _sidebarOpen = widget.sidebarOpen;
  }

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
      child: ListenableBuilder(
        listenable: Listenable.merge([_selection, _board]),
        builder: (context, _) => KSidebarPage(
          open: _sidebarOpen,
          sidebar: _places(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _bar(),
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
                  // Set in a measure: on a wide window the folder keeps a
                  // width the eye takes in, centred, as a note does.
                  child: KMeasure(child: Builder(builder: _body)),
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
    );
  }

  void _toggleSidebar() => setState(() => _sidebarOpen = !_sidebarOpen);

  /// The window's one line of chrome over the folder: the way back and on,
  /// where the folder is, what to do in it, and close.
  Widget _bar() {
    final view = widget;
    final folder = view.folder;
    final look = folder.look;
    return WindowBar(
      onDragStart: view.onBeginMove,
      // As far in from the window's edges as the sidebar's icons: chrome
      // follows the window, the folder under it its measure.
      iconInset: KSidebar.iconInset,
      children: [
        // Where the sidebar's head had it, while the sidebar is shut.
        if (!_sidebarOpen) KSidebarToggle(open: false, onPressed: _toggleSidebar),
        KIconButton(icon: KIcons.arrowLeft, tooltip: 'Back', semanticIdentifier: 'back', onPressed: view.onBack),
        KIconButton(icon: KIcons.arrowRight, tooltip: 'Forward', semanticIdentifier: 'forward', onPressed: view.onForward),
        const SizedBox(width: KSpace.s8),
        Expanded(
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: KTrail(
              here: folder.name,
              crumbs: [
                for (final crumb in folder.trail)
                  KCrumb(
                    label: crumb.name,
                    onPressed: () => view.onGo(crumb.path),
                    onDrop: view.onMoveTo == null
                        ? null
                        : (data) {
                            if (data is Dragged) view.onMoveTo!(data.names, crumb.path);
                          },
                    semanticIdentifier: 'trail.${crumb.name}',
                    items: [for (final name in crumb.folders) KMenuItem(label: name, icon: KIcons.folder, onPressed: () => view.onGo('${crumb.path}/$name'))],
                  ),
              ],
            ),
          ),
        ),
        if (view.onSearch case final onSearch?) ...[
          const SizedBox(width: KSpace.s8),
          SizedBox(
            width: FilesWindowView.searchWidth,
            child: KSearchField(controller: _search, placeholder: 'Search ${folder.name}', onChanged: onSearch, semanticIdentifier: 'search'),
          ),
          const SizedBox(width: KSpace.s8),
        ],
        if (view.onAdd case final onAdd?)
          Builder(
            builder: (context) => KIconButton(icon: KIcons.plus, tooltip: 'Add here', semanticIdentifier: 'add', onPressed: () => onAdd(context, null)),
          ),
        if (view.onLook case final onLook?)
          KIconButton(
            icon: look == FolderLook.tiles ? KIcons.list : KIcons.layoutGrid,
            tooltip: look == FolderLook.tiles ? 'Show as a list' : 'Show as tiles',
            semanticIdentifier: 'look',
            onPressed: () => onLook(look == FolderLook.tiles ? FolderLook.list : FolderLook.tiles),
          ),
        if (view.onSort case final onSort?) _more(onSort),
        if (view.onClose case final onClose?) KIconButton(icon: KIcons.x, tooltip: 'Close', semanticIdentifier: 'close', onPressed: onClose),
      ],
    );
  }

  /// The bar's more: what the folder is put in order by, and which way,
  /// the one it is ticked, for tiles as for the list.
  Widget _more(void Function(EntrySort by, bool ascending) onSort) {
    final folder = widget.folder;
    final words = KLocalizations.of(context);
    return KMenuAnchor(
      items: [
        for (final by in EntrySort.values)
          KMenuItem(label: 'Sort by ${_sortName(by)}', checked: folder.sortBy == by, semanticIdentifier: 'sort.${by.name}', onPressed: () => onSort(by, folder.ascending)),
        const KMenuDivider(),
        KMenuItem(label: words.ascending, checked: folder.ascending, semanticIdentifier: 'sort.ascending', onPressed: () => onSort(folder.sortBy, true)),
        KMenuItem(label: words.descending, checked: !folder.ascending, semanticIdentifier: 'sort.descending', onPressed: () => onSort(folder.sortBy, false)),
      ],
      builder: (context, menu, _) => KIconButton(icon: KIcons.ellipsisVertical, tooltip: 'More', semanticIdentifier: 'more', onPressed: () => menu.isOpen ? menu.close() : menu.open()),
    );
  }

  static String _sortName(EntrySort by) => switch (by) {
    EntrySort.name => 'name',
    EntrySort.kind => 'kind',
    EntrySort.modified => 'date modified',
  };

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
      child: KSidebar(
        label: 'Places',
        semanticIdentifier: 'places',
        // Level with the bar beside it: the window's top is one line.
        header: WindowBar(onDragStart: view.onBeginMove, iconInset: KSidebar.iconInset, children: [KSidebarToggle(open: true, onPressed: _toggleSidebar)]),
        sections: [
          KSidebarSection(items: [for (final place in places.where((p) => !p.isKept && !p.isDevice)) item(place)]),
          if (places.any((p) => p.isKept)) KSidebarSection(title: 'kept', items: [for (final place in places.where((p) => p.isKept)) item(place)]),
          if (places.any((p) => p.isDevice)) KSidebarSection(title: 'devices', items: [for (final place in places.where((p) => p.isDevice)) item(place)]),
        ],
      ),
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
    // The folder's name heads it, not the chrome: the first thing under the
    // bar, scrolling away with what it heads.
    final title = KPageTitle(title: folder.name, underBar: true);
    if (folder.loading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          title,
          Expanded(
            child: Center(child: KProgress(label: 'Reading ${folder.name}')),
          ),
        ],
      );
    }
    if (folder.entries.isEmpty && folder.query.isNotEmpty) {
      return ListView(
        children: [
          title,
          NothingFound(state: folder),
        ],
      );
    }
    final grid = KLayoutGrid.of(context);
    switch (folder.look) {
      case FolderLook.tiles:
        return SingleChildScrollView(
          padding: EdgeInsets.only(bottom: grid.margin),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              title,
              Padding(
                padding: EdgeInsets.symmetric(horizontal: grid.margin),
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
              ),
            ],
          ),
        );
      case FolderLook.list:
        return KTable<Entry>(
          lead: title,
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
