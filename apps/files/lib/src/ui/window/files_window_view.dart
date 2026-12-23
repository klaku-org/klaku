import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';
import 'package:klaku_window/klaku_window.dart';

import '../../domain/entry.dart';
import '../../domain/place.dart';
import '../folder/entries.dart';
import '../folder/folder_state.dart';
import '../folder/folder_view.dart';
import '../folder/view_menu.dart';
import '../strings.dart';

/// Files in a desktop window, drawn from plain values, as an [AppScreen], so
/// the window keeps pointer-sized controls at any size and only loses room. One
/// bar (back, forward, location, search, add, view options, close), the places
/// beside it when the window is wide enough, and the folder in a centred
/// column, headed by its name when there's room.
///
/// Pressing an item opens it. Its menu can open, select, rename or trash it.
/// While items are selected, a press toggles selection, and the bottom bar
/// (focusable with F6) shows actions for the selection.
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
    this.sidebarOpen,
    super.key,
  });

  final FolderState folder;

  /// Every sidebar place: the home's standard folders, the user's added
  /// folders, and devices.
  final List<Place> places;

  final ValueChanged<Entry> onOpen;

  /// Navigates to a folder by path: a place, a trail step, or a sibling of one.
  final ValueChanged<String> onGo;

  /// Go back and forward. Disabled when null.
  final VoidCallback? onBack;
  final VoidCallback? onForward;

  final ValueChanged<String>? onSearch;
  final ValueChanged<FolderLook>? onLook;

  /// Sets the sort column and direction, from a table header or the bar's More
  /// menu.
  final void Function(EntrySort by, bool ascending)? onSort;

  final ValueChanged<KTileLayout>? onArrange;
  final void Function(String name, KTileSize size)? onResize;
  final AddHere? onAdd;
  final ValueChanged<Entry>? onRename;

  /// Moves the selected items, by name, to a folder the user picks.
  final ValueChanged<Set<String>>? onMove;

  /// Items dropped on a trail step or a place. See [MoveTo].
  final MoveTo? onMoveTo;

  /// Items dropped on a subfolder. See [MoveInto].
  final MoveInto? onMoveInto;
  final ValueChanged<Set<String>>? onTrash;

  /// Adds a folder to the sidebar.
  final ValueChanged<Entry>? onKeep;

  /// Removes a folder from the sidebar.
  final ValueChanged<Place>? onUnkeep;

  /// Ejects a device.
  final ValueChanged<Place>? onEject;

  /// For a frameless window: close, move and resize.
  final VoidCallback? onClose;
  final VoidCallback? onBeginMove;
  final ValueChanged<WindowEdge>? onBeginResize;

  /// See [FolderView.selection].
  final KSelection<String>? selection;

  /// Whether the sidebar starts open. If null, depends on the window width. The
  /// toggle at its top closes it from then on.
  final bool? sidebarOpen;

  @override
  State<FilesWindowView> createState() => _FilesWindowViewState();
}

class _FilesWindowViewState extends State<FilesWindowView> {
  KSelection<String>? _ownSelection;
  final _board = KTileBoardController();
  final _menu = KMenuController();
  final _placeMenu = KMenuController();
  Place? _placeMenuFor;
  String? _menuFor;

  KSelection<String> get _selection => widget.selection ?? (_ownSelection ??= KSelection<String>());

  @override
  void dispose() {
    _ownSelection?.dispose();
    _board.dispose();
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
        builder: (context, _) => AppScreen(
          title: folder.name,
          history: true,
          onBack: view.onBack,
          onForward: view.onForward,
          trail: [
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
                items: [
                  for (final name in crumb.folders)
                    KMenuItem(label: name, icon: KIcons.folder, onPressed: () => view.onGo('${crumb.path}/$name')),
                ],
              ),
          ],
          search: view.onSearch == null
              ? null
              : AppSearch(placeholder: stringsOf(context).searchIn(folder.name), onChanged: view.onSearch!),
          primary: view.onAdd == null
              ? null
              : Builder(
                  builder: (context) => KIconButton(
                    icon: KIcons.plus,
                    tooltip: stringsOf(context).addHere,
                    semanticIdentifier: 'add',
                    primary: true,
                    onPressed: () => view.onAdd!(context, null),
                  ),
                ),
          actions: [
            if (view.onLook != null || view.onSort != null)
              FolderViewMenu(state: folder, onLook: view.onLook, onSort: view.onSort),
          ],
          sidebar: _places,
          sidebarOpen: view.sidebarOpen,
          onClose: view.onClose,
          onDragStart: view.onBeginMove,
          body: (context, heading) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: EntryMenu(
                  controller: _menu,
                  entry: _menuFor == null ? null : folder.entry(_menuFor!),
                  onOpen: view.onOpen,
                  onChoose: (entry) => _selection.toggle(entry.name),
                  onArrange: folder.look == FolderLook.tiles && view.onArrange != null
                      ? (entry) => _board.edit(entry.name)
                      : null,
                  onRename: view.onRename,
                  onMove: view.onMove == null ? null : (entry) => view.onMove!({entry.name}),
                  onKeep: view.onKeep,
                  onTrash: view.onTrash == null ? null : (entry) => view.onTrash!({entry.name}),
                  // Set in a measure: on a wide window the folder keeps a
                  // width the eye takes in, centred.
                  child: KMeasure(child: Builder(builder: (context) => _body(context, heading))),
                ),
              ),
              KSelectionBar(
                selection: _selection,
                semanticIdentifier: 'selection.clear',
                actions: [
                  if (view.onMove case final onMove?)
                    KCommandButton(
                      icon: KIcons.folderInput,
                      label: stringsOf(context).moveAction,
                      semanticIdentifier: 'selection.move',
                      onPressed: () => onMove(_selection.chosen),
                    ),
                  if (view.onTrash case final onTrash?)
                    KCommandButton(
                      icon: KIcons.trash2,
                      label: stringsOf(context).trashAction,
                      semanticIdentifier: 'selection.trash',
                      onPressed: () => onTrash(_selection.chosen),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _places(Widget header) {
    final view = widget;
    KSidebarItem item(Place place) => KSidebarItem(
      label: place.name,
      icon: _iconOf(place.kind),
      selected: _isOpen(place),
      trailing: place.removable && view.onEject != null
          ? KIconButton(
              icon: KIcons.eject,
              tooltip: stringsOf(context).ejectPlace(place.name),
              onPressed: () => view.onEject!(place),
            )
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
      onDrop: view.onMoveTo == null
          ? null
          : (data) {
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
          KMenuItem(
            label: stringsOf(context).removeFromSidebar,
            icon: KIcons.pinOff,
            semanticIdentifier: 'menu.unkeep',
            onPressed: () => unkeep(placeMenuFor),
          ),
      ],
      child: KSidebar(
        label: stringsOf(context).places,
        semanticIdentifier: 'places',
        // Level with the bar beside it: the window's top is one line.
        header: header,
        sections: [
          KSidebarSection(items: [for (final place in places.where((p) => !p.isKept && !p.isDevice)) item(place)]),
          if (places.any((p) => p.isKept))
            KSidebarSection(
              title: stringsOf(context).kept,
              items: [for (final place in places.where((p) => p.isKept)) item(place)],
            ),
          if (places.any((p) => p.isDevice))
            KSidebarSection(
              title: stringsOf(context).devices,
              items: [for (final place in places.where((p) => p.isDevice)) item(place)],
            ),
        ],
      ),
    );
  }

  /// Whether [place] is the open folder, comparing its path with the trail's
  /// last path plus the folder's name.
  bool _isOpen(Place place) {
    final trail = widget.folder.trail;
    final path = trail.isEmpty ? widget.folder.name : '${trail.last.path}/${widget.folder.name}';
    return place.path == path;
  }

  Widget _body(BuildContext context, Widget? heading) {
    final view = widget;
    final folder = view.folder;
    // The folder's name heads it, not the chrome: the first thing under the
    // bar, scrolling away with what it heads.
    if (folder.loading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ?heading,
          Expanded(
            child: Center(child: KProgress(label: stringsOf(context).reading(folder.name))),
          ),
        ],
      );
    }
    if (folder.entries.isEmpty && folder.query.isNotEmpty) {
      return ListView(
        children: [
          ?heading,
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
              ?heading,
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
        final width = MediaQuery.sizeOf(context).width;
        // Too narrow for columns, the list is rows, the kind and age under
        // each name, at the pointer's size.
        if (width < KLayoutGrid.medium) {
          return KList(
            lead: heading,
            itemCount: folder.entries.length,
            itemBuilder: (context, i) {
              final entry = folder.entries[i];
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
        // Under a wide window's width the icon says what kind a thing is, and
        // its column gives way to the name.
        final sorts = [EntrySort.name, if (width >= KLayoutGrid.expanded) EntrySort.kind, EntrySort.modified];
        return KTable<Entry>(
          lead: heading,
          columns: [
            for (final sort in sorts)
              switch (sort) {
                EntrySort.name => KColumn(
                  label: stringsOf(context).sortName,
                  cell: (context, entry) => Row(
                    children: [
                      IconTheme.merge(
                        data: const IconThemeData(size: KSpace.s12),
                        child: entryIcon(entry),
                      ),
                      const SizedBox(width: KSpace.s12),
                      Expanded(child: KMiddleText(entry is AppEntry ? entry.label : entry.name)),
                    ],
                  ),
                ),
                EntrySort.kind => KColumn(
                  label: stringsOf(context).sortKind,
                  width: 120,
                  muted: true,
                  cell: (context, entry) => Text(_kindOf(context, entry)),
                ),
                EntrySort.modified => KColumn(
                  label: stringsOf(context).columnModified,
                  width: 140,
                  muted: true,
                  cell: (context, entry) => Text(modifiedOf(context, entry) ?? ''),
                ),
              },
          ],
          rows: folder.entries,
          sortColumn: sorts.contains(folder.sortBy) ? sorts.indexOf(folder.sortBy) : null,
          ascending: folder.ascending,
          onSort: view.onSort == null ? null : (column, ascending) => view.onSort!(sorts[column], ascending),
          onPressed: _press,
          onContextMenu: (entry, at) => _openMenu(entry.name, at),
          checkedOf: (entry) => _selection.checkedOf(entry.name),
          onCheckAll: (all) => all ? _selection.addAll(folder.entries.map((e) => e.name)) : _selection.clear(),
          identifierOf: (entry) => 'file:${entry.name}',
          dragDataOf: view.onMoveTo == null && view.onMoveInto == null
              ? null
              : (entry) => Dragged.of(entry, _selection),
          onDropOn: view.onMoveInto == null
              ? null
              : (folder, data) => view.onMoveInto!((data as Dragged).names, folder.name),
          canDropOn: (folder, data) => data is Dragged && data.canGoInto(folder),
        );
    }
  }

  static String _kindOf(BuildContext context, Entry entry) => switch (entry) {
    FolderEntry(count: final count?) => '${kindOf(context, entry)} · $count',
    _ => kindOf(context, entry),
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
