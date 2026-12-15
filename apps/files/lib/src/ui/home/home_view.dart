import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/entry.dart';
import '../folder/folder_state.dart';
import '../folder/folder_view.dart';

/// The desktop folder as a phone's home screen, drawn from [desktop]
/// alone: the time and the day, what is on the desktop as tiles low under
/// them, within reach, and at the foot a search and the way to every app.
/// No name over it: home is where it is.
///
/// A tile opens what it is; its menu sizes it, colours it, arranges the
/// desktop or takes it off. Held, a tile lifts to be put elsewhere, and an
/// empty cell held asks what to add there. Back while arranging is done
/// arranging; back at home does nothing, as home is where back ends.
class HomeView extends StatefulWidget {
  const HomeView({
    required this.desktop,
    required this.onOpen,
    required this.onSearch,
    required this.onAllApps,
    this.onArrange,
    this.onResize,
    this.onRecolour,
    this.onRemove,
    this.onAdd,
    super.key,
  });

  /// The desktop folder: what is on it and where.
  final FolderState desktop;

  final ValueChanged<Entry> onOpen;

  /// Search opened, from the foot.
  final VoidCallback onSearch;

  /// Every app, from the foot.
  final VoidCallback onAllApps;

  final ValueChanged<KTileLayout>? onArrange;
  final void Function(String name, KTileSize size)? onResize;
  final void Function(String name, KSwatchName swatch)? onRecolour;

  /// A thing to be taken off the desktop.
  final ValueChanged<String>? onRemove;

  /// Something to be added: a note, a folder, an app. [cell] is the empty
  /// one held for it, a column and a row.
  final Future<void> Function((int, int)? cell)? onAdd;

  /// The sizes a tile is offered, in its menu and its resize corner.
  static const sizes = [(KTileSize.small, 'Small'), (KTileSize.medium, 'Medium'), (KTileSize.wide, 'Wide')];

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final _board = KTileBoardController();
  final _menu = KMenuController();
  String? _menuFor;
  KTileLayout? _layout;

  @override
  void dispose() {
    _board.dispose();
    super.dispose();
  }

  void _openMenu(String name, Offset at) {
    setState(() => _menuFor = name);
    _menu.openAt(at);
  }

  @override
  Widget build(BuildContext context) {
    final view = widget;
    final grid = KLayoutGrid.of(context);
    return ListenableBuilder(
      listenable: _board,
      builder: (context, _) => PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) => _board.done(),
        child: KPage(
          child: KMenuAnchor(
            controller: _menu,
            items: _menuItems(context),
            // While arranging, a tap anywhere the tiles are not is done.
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: _board.editing ? _board.done : null,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The day at the top, to read; the tiles at the foot, within
                  // reach, the room left over between them.
                  Padding(padding: EdgeInsets.fromLTRB(grid.margin, grid.margin, grid.margin, 0), child: const KToday()),
                  Expanded(
                    child: KReachScroll(
                      padding: EdgeInsets.fromLTRB(grid.margin, grid.margin, grid.margin, grid.gutter),
                      children: [
                        EntryBoard(
                          state: view.desktop,
                          controller: _board,
                          onPressed: view.onOpen,
                          onMenu: _openMenu,
                          onArrange: view.onArrange,
                          onResize: view.onResize,
                          onAdd: view.onAdd,
                          onLaidOut: (layout) => _layout = layout,
                        ),
                      ],
                    ),
                  ),
                  KFootBar(
                    actions: [KIconButton(icon: KIcons.layoutGrid, tooltip: 'All apps', semanticIdentifier: 'apps', onPressed: view.onAllApps)],
                    child: _SearchButton(onPressed: view.onSearch),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _menuItems(BuildContext context) {
    final view = widget;
    final name = _menuFor;
    final entry = name == null ? null : view.desktop.entry(name);
    if (name == null || entry == null) return const [];
    final swatches = KlakuTheme.of(context).swatches;
    return [
      if (view.onResize case final onResize?)
        for (final (size, label) in HomeView.sizes)
          KMenuItem(label: label, icon: _sizeOf(name) == size ? KIcons.check : null, onPressed: () => onResize(name, size)),
      if (view.onRecolour case final onRecolour?)
        KMenuSection(
          child: KSwatchPicker<KSwatch>(
            values: swatches.all,
            selected: swatches[entry.swatch ?? KSwatchName.stone],
            onSelected: (s) => onRecolour(name, s.name),
            colorOf: (s) => s.paper,
            labelOf: (s) => s.name.name,
            checkColorOf: (s) => s.ink,
          ),
        ),
      const KMenuDivider(),
      if (view.onArrange != null && !_board.editing) KMenuItem(label: 'Arrange the desktop', icon: KIcons.move, onPressed: () => _board.edit(name)),
      if (view.onRemove case final onRemove?) KMenuItem(label: 'Take off the desktop', icon: KIcons.x, onPressed: () => onRemove(name)),
    ];
  }

  KTileSize? _sizeOf(String name) => _layout?.places[name]?.size;
}

/// A search to press, as wide as the foot leaves it.
class _SearchButton extends StatelessWidget {
  const _SearchButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final height = theme.density.minHitSize > 0 ? theme.density.minHitSize : theme.density.controlHeight;
    return KSurface(
      onPressed: onPressed,
      semanticLabel: 'Search',
      semanticIdentifier: 'search',
      ink: theme.colors.inkMuted,
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: KLayoutGrid.tight),
      child: Row(children: [
        const Icon(KIcons.search),
        const SizedBox(width: KSpace.s8),
        Text(KLocalizations.of(context).search, style: theme.typography.body),
      ]),
    );
  }
}
