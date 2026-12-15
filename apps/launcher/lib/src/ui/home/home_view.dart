import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import '../../domain/app.dart';
import '../../domain/start.dart';
import 'home_state.dart';

/// The home screen, drawn from [state] alone: start, the day and the pinned
/// tiles, and, a swipe across, apps, every app by name. Back while start is
/// arranged is done arranging; back from apps comes to start; back at start
/// does nothing, as home is where back ends.
class HomeView extends StatefulWidget {
  const HomeView({
    required this.state,
    required this.onLaunch,
    required this.onSearch,
    required this.onArrange,
    required this.onPin,
    required this.onUnpin,
    required this.onResize,
    required this.onRecolour,
    this.toStart,
    super.key,
  });

  final HomeState state;

  final ValueChanged<LaunchableApp> onLaunch;

  /// What the apps are to be narrowed to, as it is typed.
  final ValueChanged<String> onSearch;

  /// Start arranged as it is to be kept, at its width.
  final ValueChanged<KTileLayout> onArrange;
  final ValueChanged<LaunchableApp> onPin;
  final ValueChanged<String> onUnpin;
  final void Function(String appId, KTileSize size) onResize;
  final void Function(String appId, KSwatchName swatch) onRecolour;

  /// An event each time home should show start again, with its search put
  /// away: the Home button pressed while home is showing.
  final Stream<void>? toStart;

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final _pages = PageController();
  final _search = FocusNode(debugLabel: 'search apps');
  final _board = KTileBoardController();
  int _page = 0;
  StreamSubscription<void>? _toStart;

  @override
  void initState() {
    super.initState();
    // Home pressed while home is showing: back to start, as a home screen does.
    _toStart = widget.toStart?.listen((_) {
      _search.unfocus();
      _board.done();
      if (_page != 0) _go(0);
    });
  }

  @override
  void dispose() {
    _toStart?.cancel();
    _pages.dispose();
    _board.dispose();
    _search.dispose();
    super.dispose();
  }

  void _go(int page) {
    final motion = KMotion.of(context);
    if (motion.slow == Duration.zero) {
      _pages.jumpToPage(page);
    } else {
      _pages.animateToPage(page, duration: motion.slow, curve: KMotion.enter);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (_board.editing) {
          _board.done();
        } else if (_page != 0) {
          _go(0);
        }
      },
      child: KPage(
        child: ListenableBuilder(
          listenable: _board,
          builder: (context, _) => PageView(
            controller: _pages,
            onPageChanged: (page) {
              setState(() => _page = page);
              if (page == 0) _search.unfocus();
              _board.done();
            },
            children: [
              _Start(
                view: widget,
                board: _board,
                onSearch: () {
                  _go(1);
                  _search.requestFocus();
                },
                onAllApps: () => _go(1),
              ),
              KPivot(items: [KPivotItem(label: 'apps', builder: (_) => _Apps(view: widget, search: _search))]),
            ],
          ),
        ),
      ),
    );
  }
}

/// The day and time, the pinned tiles low under them, and a bar at the foot
/// to search or go to every app.
class _Start extends StatefulWidget {
  const _Start({required this.view, required this.board, required this.onSearch, required this.onAllApps});

  final HomeView view;
  final KTileBoardController board;
  final VoidCallback onSearch;
  final VoidCallback onAllApps;

  @override
  State<_Start> createState() => _StartState();
}

class _StartState extends State<_Start> {
  final _menu = KMenuController();
  String? _menuFor;

  void _openMenu(String appId, Offset at) {
    setState(() => _menuFor = appId);
    _menu.openAt(at);
  }

  @override
  Widget build(BuildContext context) {
    final view = widget.view;
    final board = widget.board;
    final grid = KLayoutGrid.of(context);
    final swatches = KlakuTheme.of(context).swatches;
    final menuFor = _menuFor == null ? null : view.state.tile(_menuFor!)?.$1;
    return KMenuAnchor(
      controller: _menu,
      items: [
        if (menuFor != null) ...[
          for (final (size, label) in _sizes)
            KMenuItem(
              label: label,
              icon: menuFor.size == size ? KIcons.check : null,
              onPressed: () => view.onResize(menuFor.appId, size),
            ),
          KMenuSection(
            child: KSwatchPicker<KSwatch>(
              values: swatches.all,
              selected: swatches[menuFor.swatch],
              onSelected: (s) => view.onRecolour(menuFor.appId, s.name),
              colorOf: (s) => s.paper,
              labelOf: (s) => s.name.name,
              checkColorOf: (s) => s.ink,
            ),
          ),
          const KMenuDivider(),
          if (!board.editing) KMenuItem(label: 'Arrange start', icon: KIcons.move, onPressed: () => board.edit(menuFor.appId)),
          KMenuItem(label: 'Unpin from start', icon: KIcons.pinOff, onPressed: () => view.onUnpin(menuFor.appId)),
        ],
      ],
      // While start is arranged, a tap anywhere the tiles are not is done.
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: board.editing ? board.done : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The day at the top, to read; the tiles at the foot, within reach,
            // the room left over between them.
            Padding(padding: EdgeInsets.fromLTRB(grid.margin, grid.margin, grid.margin, 0), child: const _Today()),
            Expanded(
              child: KReachScroll(
                padding: EdgeInsets.fromLTRB(grid.margin, grid.margin, grid.margin, 0),
                children: [
                  KTileBoard(
                    controller: board,
                    layoutOf: view.state.layoutOf,
                    onArranged: view.onArrange,
                    onResize: view.onResize,
                    onRemove: view.onUnpin,
                    onMenu: _openMenu,
                    sizes: [for (final (size, _) in _sizes) size],
                    tileBuilder: (context, id) {
                      final found = view.state.tile(id);
                      if (found == null) return const SizedBox.shrink();
                      final (tile, app) = found;
                      return _tileFor(
                        app,
                        tile,
                        tile.swatch,
                        onPressed: () => view.onLaunch(app),
                        onContextMenu: (at) => _openMenu(id, at),
                      );
                    },
                  ),
                ],
              ),
            ),
            _Foot(onSearch: widget.onSearch, onAllApps: widget.onAllApps),
          ],
        ),
      ),
    );
  }

  static const _sizes = [(KTileSize.small, 'Small'), (KTileSize.medium, 'Medium'), (KTileSize.wide, 'Wide')];
}

/// The foot of start: a search to press, and every app.
class _Foot extends StatelessWidget {
  const _Foot({required this.onSearch, required this.onAllApps});

  final VoidCallback onSearch;
  final VoidCallback onAllApps;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final grid = KLayoutGrid.of(context);
    final height = theme.density.minHitSize > 0 ? theme.density.minHitSize : theme.density.controlHeight;
    return Padding(
      padding: EdgeInsets.fromLTRB(grid.margin - KLayoutGrid.tight, grid.gutter, grid.margin - KLayoutGrid.tight, grid.gutter),
      child: Row(
        children: [
          Expanded(
            child: KSurface(
              onPressed: onSearch,
              semanticLabel: 'Search apps',
              ink: theme.colors.inkMuted,
              height: height,
              padding: const EdgeInsets.symmetric(horizontal: KLayoutGrid.tight),
              child: Row(
                children: [
                  const Icon(KIcons.search),
                  const SizedBox(width: KSpace.s8),
                  Text('Search', style: theme.typography.body),
                ],
              ),
            ),
          ),
          KSurface(
            onPressed: onAllApps,
            ink: theme.colors.ink,
            height: height,
            padding: const EdgeInsets.symmetric(horizontal: KLayoutGrid.tight),
            child: Center(widthFactor: 1, child: Text('all apps →', style: theme.typography.label)),
          ),
        ],
      ),
    );
  }
}
KAppTile _tileFor(LaunchableApp app, StartTile tile, KSwatchName swatch, {required VoidCallback onPressed, required ValueChanged<Offset> onContextMenu}) {
  final icon = app.icon;
  return KAppTile(
    label: app.label,
    swatch: swatch,
    size: tile.size,
    icon: icon is GlyphIcon ? icon.glyph : null,
    image: icon is PictureIcon ? MemoryImage(icon.png) : null,
    tintImage: icon is PictureIcon && icon.themed,
    onPressed: onPressed,
    onContextMenu: onContextMenu,
  );
}

/// The time, as large as type is set, and the day under it, kept current.
class _Today extends StatefulWidget {
  const _Today();

  @override
  State<_Today> createState() => _TodayState();
}

class _TodayState extends State<_Today> {
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    // klaku: how often the clock looks at the time, not a motion.
    _tick = Timer.periodic(const Duration(seconds: 15), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  static const _days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', //
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final now = clock.now();
    String two(int n) => n.toString().padLeft(2, '0');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('${two(now.hour)}:${two(now.minute)}', style: theme.typography.hero.copyWith(color: theme.colors.ink)),
        // Lower case, as chrome's words are: the day is the screen's, not a
        // thing someone wrote.
        Text(
          '${_days[now.weekday - 1]} ${now.day} ${_months[now.month - 1]}'.toLowerCase(),
          style: theme.typography.title.copyWith(color: theme.colors.ink),
        ),
      ],
    );
  }
}

/// Every app by name, a search above them.
class _Apps extends StatefulWidget {
  const _Apps({required this.view, required this.search});

  final HomeView view;

  /// The search field's focus, which start's search bar asks for.
  final FocusNode search;

  @override
  State<_Apps> createState() => _AppsState();
}

class _AppsState extends State<_Apps> {
  final _search = TextEditingController();
  final _menu = KMenuController();
  LaunchableApp? _menuFor;
  StreamSubscription<void>? _toStart;

  @override
  void initState() {
    super.initState();
    // Back at start, the search is put away with what was typed in it.
    _toStart = widget.view.toStart?.listen((_) => _search.clear());
  }

  @override
  void dispose() {
    _toStart?.cancel();
    _search.dispose();
    super.dispose();
  }

  void _openMenu(LaunchableApp app, Offset at) {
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
            placeholder: 'Search apps',
            leading: const Icon(KIcons.search),
            textInputAction: TextInputAction.search,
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
              if (menuFor != null)
                view.state.isPinned(menuFor)
                    ? KMenuItem(label: 'Unpin from start', icon: KIcons.pinOff, onPressed: () => view.onUnpin(menuFor.id))
                    : KMenuItem(label: 'Pin to start', icon: KIcons.pin, onPressed: () => view.onPin(menuFor)),
            ],
            child: KList(
              itemCount: apps.length,
              itemBuilder: (context, i) {
                final app = apps[i];
                final icon = app.icon;
                return KListRow(
                  leading: KAppIcon(
                    swatch: swatchFor(app.id),
                    icon: icon is GlyphIcon ? icon.glyph : null,
                    image: icon is PictureIcon ? MemoryImage(icon.png) : null,
                    tintImage: icon is PictureIcon && icon.themed,
                  ),
                  title: Text(app.label),
                  divider: false,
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
