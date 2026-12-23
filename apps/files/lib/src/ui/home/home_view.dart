import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/app.dart';
import '../../domain/entry.dart';
import '../folder/entries.dart';
import '../folder/folder_view.dart';
import '../strings.dart';
import 'home_state.dart';

/// The desktop folder as a phone's home screen, drawn from [state] alone: the
/// time and date, the desktop's tiles below them within reach, and a search and
/// all-apps button at the bottom. One swipe across shows every app by name,
/// including Files. There's no title over the desktop: home is where you are.
///
/// Pressing a tile opens it. Its menu is the same as in a folder (open, rename,
/// move, trash) plus tile size and color. An app is a file on the desktop like
/// any other: pinning puts a `.desktop` file there, and trashing it removes it
/// from home without uninstalling the app. Long-pressing a tile lifts it so it
/// can be moved, and long-pressing an empty cell asks what to add there. Back
/// while arranging ends arranging; back from the app list returns to the
/// desktop; back on the desktop does nothing, since home is where back ends.
class HomeView extends StatefulWidget {
  const HomeView({
    required this.state,
    required this.onOpen,
    required this.onLaunch,
    required this.onSearch,
    this.onPin,
    this.onArrange,
    this.onResize,
    this.onRecolour,
    this.onRename,
    this.onMove,
    this.onTrash,
    this.onAdd,
    this.onSettings,
    this.toDesktop,
    this.initialPage = 0,
    super.key,
  });

  final HomeState state;

  /// Opens an item on the desktop: launches an app, or opens a file in its app.
  final ValueChanged<Entry> onOpen;

  /// Launches an app from the app list.
  final ValueChanged<InstalledApp> onLaunch;

  /// Filters the app list as the search text changes.
  final ValueChanged<String> onSearch;

  /// Pins an app to the desktop.
  final ValueChanged<InstalledApp>? onPin;

  final ValueChanged<KTileLayout>? onArrange;
  final void Function(String name, KTileSize size)? onResize;
  final void Function(String name, KSwatchName? swatch)? onRecolour;
  final ValueChanged<Entry>? onRename;

  /// Moves a desktop item to a folder the user picks.
  final ValueChanged<Entry>? onMove;
  final ValueChanged<Entry>? onTrash;

  /// Adds a folder or app. See [AddHere].
  final AddHere? onAdd;

  /// Shows home's settings (whether surfaces are frosted).
  final VoidCallback? onSettings;

  /// Emits whenever home should return to the desktop with the search closed:
  /// when the Home button is pressed while home is showing.
  final Stream<void>? toDesktop;

  /// The page shown first: 0 for the desktop, or [appsPage] for the app list.
  final int initialPage;

  /// The index of the app list page.
  static const appsPage = 1;

  @override
  State<HomeView> createState() => HomeViewState();
}

/// [HomeView]'s state: the current page, and the arrangement in progress.
class HomeViewState extends State<HomeView> {
  late final _pages = KPagerController(initialPage: widget.initialPage);
  final _search = FocusNode(debugLabel: 'search apps');
  final _board = KTileBoardController();
  late int _page = widget.initialPage;
  StreamSubscription<void>? _toDesktop;

  @override
  void initState() {
    super.initState();
    // Home pressed while home is showing: back to the desktop, as a home
    // screen does.
    _toDesktop = widget.toDesktop?.listen((_) {
      _search.unfocus();
      _board.done();
      if (_page != 0) show(0);
    });
  }

  @override
  void dispose() {
    _toDesktop?.cancel();
    _pages.dispose();
    _board.dispose();
    _search.dispose();
    super.dispose();
  }

  /// Shows the desktop (page 0) or the app list ([HomeView.appsPage]).
  void show(int page) => _pages.show(page);

  /// How far the pager has scrolled toward the app list, from 0 to 1.
  double get _across {
    if (!_pages.hasClients || !_pages.position.haveDimensions) return _page.toDouble();
    return (_pages.page ?? 0) / HomeView.appsPage;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (_board.editing) {
          _board.done();
        } else if (_page != 0) {
          show(0);
        }
      },
      // The picture behind the desktop, which drifts as the pages are
      // swiped; every app is listed on the page's own colour, to read.
      child: ListenableBuilder(
        listenable: _pages,
        builder: (context, pages) => KWallpaper(image: widget.state.wallpaper, position: _across, child: pages!),
        child: KPage(
          background: const Color(0x00000000),
          child: KPager(
            controller: _pages,
            semanticIdentifier: 'home.pages',
            // Halfway through a swipe: nothing is drawn by which page it is,
            // so nothing is built again.
            onChanged: (page) {
              _page = page;
              if (page == 0) _search.unfocus();
              _board.done();
            },
            children: [
              _Desktop(
                view: widget,
                board: _board,
                onSearch: () {
                  show(HomeView.appsPage);
                  _search.requestFocus();
                },
                onAllApps: () => show(HomeView.appsPage),
              ),
              // The picture frosted behind every app, to read; solid where
              // the person turned transparency off.
              KFrosted(
                child: KPivot(
                  items: [
                    KPivotItem(
                      label: stringsOf(context).apps,
                      semanticIdentifier: 'pivot.apps',
                      builder: (_) => _Apps(view: widget, search: _search),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The date and time, the desktop's tiles below them, and a bar at the bottom
/// to search or open the app list.
class _Desktop extends StatefulWidget {
  const _Desktop({required this.view, required this.board, required this.onSearch, required this.onAllApps});

  final HomeView view;
  final KTileBoardController board;
  final VoidCallback onSearch;
  final VoidCallback onAllApps;

  @override
  State<_Desktop> createState() => _DesktopState();
}

class _DesktopState extends State<_Desktop> {
  final _menu = KMenuController();
  String? _menuFor;
  KTileLayout? _layout;

  void _openMenu(String name, Offset at) {
    setState(() => _menuFor = name);
    _menu.openAt(at);
  }

  // Arranging redraws the desktop alone, not the pages beside it.
  @override
  Widget build(BuildContext context) =>
      ListenableBuilder(listenable: widget.board, builder: (context, _) => _desktop(context));

  Widget _desktop(BuildContext context) {
    final view = widget.view;
    final board = widget.board;
    final grid = KLayoutGrid.of(context);
    final desktop = view.state.desktop;
    final menuFor = _menuFor;
    return EntryMenu(
      controller: _menu,
      entry: menuFor == null ? null : desktop.entry(menuFor),
      onOpen: view.onOpen,
      size: menuFor == null ? null : _layout?.places[menuFor]?.size,
      onResize: view.onResize,
      onRecolour: view.onRecolour,
      onArrange: view.onArrange != null && !board.editing ? (entry) => board.edit(entry.name) : null,
      onRename: view.onRename,
      onMove: view.onMove,
      onTrash: view.onTrash,
      // While arranging, a tap anywhere the tiles are not is done.
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: board.editing ? board.done : null,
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
                    state: desktop,
                    controller: board,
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
              actions: [
                if (view.onSettings case final onSettings?)
                  KIconButton(
                    icon: KIcons.settings,
                    tooltip: stringsOf(context).settingsTooltip,
                    semanticIdentifier: 'settings',
                    onPressed: onSettings,
                  ),
                KIconButton(
                  icon: KIcons.layoutGrid,
                  tooltip: stringsOf(context).allApps,
                  semanticIdentifier: 'apps',
                  onPressed: widget.onAllApps,
                ),
              ],
              search: _SearchButton(onPressed: widget.onSearch),
            ),
          ],
        ),
      ),
    );
  }
}

/// A search button filling the remaining width of the bottom bar.
class _SearchButton extends StatelessWidget {
  const _SearchButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final height = theme.density.minHitSize > 0 ? theme.density.minHitSize : theme.density.controlHeight;
    return KSurface(
      onPressed: onPressed,
      semanticLabel: stringsOf(context).searchApps,
      semanticIdentifier: 'search',
      ink: theme.colors.inkMuted,
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: KLayoutGrid.tight),
      child: Row(
        children: [
          const Icon(KIcons.search),
          const SizedBox(width: KSpace.s8),
          Text(KLocalizations.of(context).search, style: theme.typography.body),
        ],
      ),
    );
  }
}

/// Every app by name, with a search above. Apps not on the desktop can be
/// pinned from their menu.
class _Apps extends StatefulWidget {
  const _Apps({required this.view, required this.search});

  final HomeView view;

  /// The search field's focus node, which the desktop's search button requests.
  final FocusNode search;

  @override
  State<_Apps> createState() => _AppsState();
}

class _AppsState extends State<_Apps> {
  late final _search = TextEditingController(text: widget.view.state.query);
  final _menu = KMenuController();
  InstalledApp? _menuFor;
  StreamSubscription<void>? _toDesktop;

  @override
  void initState() {
    super.initState();
    // Back at the desktop, the search is put away with what was typed in it.
    _toDesktop = widget.view.toDesktop?.listen((_) => _search.clear());
  }

  @override
  void dispose() {
    _toDesktop?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _openMenu(InstalledApp app, Offset at) {
    if (widget.view.onPin == null || widget.view.state.isPinned(app)) return;
    setState(() => _menuFor = app);
    _menu.openAt(at);
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final grid = KLayoutGrid.of(context);
    final apps = view.state.apps;
    final menuFor = _menuFor;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(grid.margin, grid.margin, grid.margin, grid.gutter),
          child: KTextField(
            controller: _search,
            focusNode: widget.search,
            placeholder: stringsOf(context).searchApps,
            leading: const Icon(KIcons.search),
            textInputAction: TextInputAction.search,
            semanticIdentifier: 'apps.search',
            onChanged: view.onSearch,
            onSubmitted: (_) {
              if (apps.isNotEmpty) view.onLaunch(apps.first);
            },
          ),
        ),
        Expanded(
          child: KMenuAnchor(
            controller: _menu,
            items: [
              if ((menuFor, view.onPin) case (final app?, final onPin?))
                KMenuItem(
                  label: stringsOf(context).pinToHome,
                  icon: KIcons.pin,
                  semanticIdentifier: 'menu.pin',
                  onPressed: () => onPin(app),
                ),
            ],
            child: apps.isEmpty
                ? (view.state.query.isEmpty
                      ? const SizedBox.shrink()
                      : KEmpty(
                          title: stringsOf(context).nothingFound,
                          message: stringsOf(context).noAppCalled(view.state.query),
                        ))
                : KList(
                    itemCount: apps.length,
                    itemBuilder: (context, i) {
                      final app = apps[i];
                      return KListRow(
                        leading: KAppIcon(
                          icon: app.image == null ? KIcons.appWindow : null,
                          image: app.image,
                          tintImage: app.tinted,
                          colourImage: app.colourImage,
                        ),
                        title: Text(app.label),
                        divider: false,
                        semanticIdentifier: 'app.${app.label}',
                        onPressed: () => view.onLaunch(app),
                        onContextMenu: (at) => _openMenu(app, at),
                      );
                    },
                  ),
          ),
        ),
      ],
    );
  }
}
