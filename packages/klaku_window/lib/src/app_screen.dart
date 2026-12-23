import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'window_bar.dart';

/// Search for an [AppScreen]. [onChanged] is called on every keystroke.
///
/// {@category Window}
@immutable
class AppSearch {
  const AppSearch({required this.onChanged, this.placeholder, this.semanticIdentifier = 'search'});

  final ValueChanged<String> onChanged;

  /// Placeholder text, e.g. `Search Trips`. Defaults to the app's localized
  /// word for search.
  final String? placeholder;

  /// See [KPressable.semanticIdentifier].
  final String semanticIdentifier;
}

/// One app screen, given its parts once and laid out according to the input
/// device and the available width, so the same screen works on a phone and in a
/// window of any size.
///
/// The input device decides where the parts go and how big they are. With touch
/// (comfortable density) there is one top row with [onBack], the [title] and
/// the [actions], and a bottom row with [search] next to [primary], within
/// reach of the thumb. With a pointer (compact density) there is a single
/// window bar across the top, in a fixed order: sidebar toggle, back and
/// forward, location, search, [primary], [actions], close. Nothing is placed at
/// the bottom.
///
/// With a pointer, the width decides how much fits side by side:
///
/// * Below [KLayoutGrid.medium], the [trail] collapses into a menu on the
///   screen's name, the title stays in the bar instead of heading the content,
///   search is a button that opens a field across the bar, and the [sidebar]
///   opens over the content.
/// * From [KLayoutGrid.medium], the trail is shown in full, search is a field,
///   and the title heads the content and scrolls away with it ([body]'s
///   `heading`). The sidebar is closed until opened, and pushes the content
///   aside.
/// * From [KLayoutGrid.expanded], the sidebar is open next to the content and
///   the search field is wider.
///
/// A small window is not treated as a phone: it keeps back and forward, close,
/// hover states and pointer-sized controls. It only has less room.
///
/// {@category Window}
class AppScreen extends StatefulWidget {
  const AppScreen({
    required this.title,
    required this.body,
    this.onBack,
    this.onForward,
    this.history = false,
    this.trail = const [],
    this.search,
    this.primary,
    this.actions = const [],
    this.sidebar,
    this.sidebarOpen,
    this.onClose,
    this.onDragStart,
    super.key,
  });

  /// The screen's name as the app provides it, e.g. `notes` or a folder's name.
  final String title;

  /// Builds the screen's content. [heading] is the title widget (a
  /// [KPageTitle]) to place at the top of the content when the title heads the
  /// content, and null when the title is shown in the bar or the top row
  /// instead.
  final Widget Function(BuildContext context, Widget? heading) body;

  /// Goes back to the screen this one was opened from. With touch, shown as a
  /// chevron before the title, and only when there is somewhere to go back to.
  final VoidCallback? onBack;

  /// Goes forward again after going back. Pointer layouts only.
  final VoidCallback? onForward;

  /// Whether the screen has back/forward history through places, like a file
  /// manager. If true, the back and forward buttons are always shown in the
  /// pointer layout, disabled when there is nowhere to go, so the bar doesn't
  /// shift.
  final bool history;

  /// The places above this one, outermost first.
  final List<KCrumb> trail;

  final AppSearch? search;

  /// The screen's main create action (New, Add), usually a
  /// `KIconButton(primary: true)`.
  final Widget? primary;

  /// Icon buttons for view options (View) and everything else (More), in that
  /// order.
  final List<Widget> actions;

  /// Builds the sidebar of places the screen navigates between, shown beside
  /// the screen in pointer layouts. [header] is the header to place at the
  /// sidebar's top, level with the window bar. With touch, the app's first
  /// screen shows the places instead.
  final Widget Function(Widget header)? sidebar;

  /// Whether the sidebar starts open. If null, it starts open when the window
  /// is at least [KLayoutGrid.expanded] wide. Ignored once the user toggles it.
  final bool? sidebarOpen;

  /// Closes the window. Pointer layouts only.
  final VoidCallback? onClose;

  /// Starts moving a frameless window from its bar.
  final VoidCallback? onDragStart;

  @override
  State<AppScreen> createState() => _AppScreenState();
}

class _AppScreenState extends State<AppScreen> {
  final _query = TextEditingController();
  final _searchFocus = FocusNode();

  /// Whether a narrow window's search field is open across the bar.
  bool _searching = false;

  /// Whether the sidebar is open. Null until the user toggles it; until then
  /// the widget's [AppScreen.sidebarOpen] or the window width decides.
  late bool? _sidebarOpen = widget.sidebarOpen;

  @override
  void didUpdateWidget(AppScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.sidebarOpen != widget.sidebarOpen) _sidebarOpen = widget.sidebarOpen;
  }

  @override
  void dispose() {
    _query.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  void _openSearch() {
    if (!_searching) setState(() => _searching = true);
    _searchFocus.requestFocus();
  }

  void _closeSearch() {
    if (_query.text.isNotEmpty) {
      _query.clear();
      widget.search?.onChanged('');
    }
    setState(() => _searching = false);
  }

  @override
  Widget build(BuildContext context) {
    final touch = KlakuTheme.of(context).density != KDensity.compact;
    return LayoutBuilder(
      builder: (context, constraints) => touch ? _touch(context) : _pointer(context, constraints.maxWidth),
    );
  }

  Widget _searchField({bool autofocus = false}) {
    final search = widget.search!;
    return KSearchField(
      controller: _query,
      focusNode: _searchFocus,
      autofocus: autofocus,
      placeholder: search.placeholder,
      onChanged: search.onChanged,
      semanticIdentifier: search.semanticIdentifier,
    );
  }

  /// Touch layout: the top row, the content and the bottom row.
  Widget _touch(BuildContext context) {
    final view = widget;
    final foot = view.search != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        KPageTitle(
          title: view.title,
          onBack: view.onBack,
          // With no search there is no foot: what the screen makes leads the
          // top line's buttons instead.
          actions: [if (!foot) ?view.primary, ...view.actions],
        ),
        Expanded(child: view.body(context, null)),
        if (foot) KFootBar(search: _searchField(), primary: view.primary),
      ],
    );
  }

  /// Pointer layout: the window bar, and the content under it, next to the
  /// sidebar if there is one.
  Widget _pointer(BuildContext context, double width) {
    final view = widget;
    final small = width < KLayoutGrid.medium;
    final sidebarOpen = _sidebarOpen ?? width >= KLayoutGrid.expanded;
    void toggleSidebar() => setState(() => _sidebarOpen = !sidebarOpen);
    final sidebar = view.sidebar;
    // Over the content in a small window, which has no room beside it.
    final besides = sidebar != null && sidebarOpen && !small;

    final bar = WindowBar(
      onDragStart: view.onDragStart,
      iconInset: sidebar != null ? KSidebar.iconInset : null,
      children: [
        if (sidebar != null && !besides) KSidebarToggle(open: false, onPressed: toggleSidebar),
        if (view.history) ...[
          KIconButton(
            icon: KIcons.arrowLeft,
            tooltip: KLocalizations.of(context).back,
            semanticIdentifier: 'back',
            onPressed: view.onBack,
          ),
          KIconButton(
            icon: KIcons.arrowRight,
            tooltip: 'Forward',
            semanticIdentifier: 'forward',
            onPressed: view.onForward,
          ),
        ] else if (view.onBack case final back?)
          KIconButton(
            icon: KIcons.arrowLeft,
            tooltip: KLocalizations.of(context).back,
            semanticIdentifier: 'back',
            onPressed: back,
          ),
        const SizedBox(width: KSpace.s8),
        if (small && _searching)
          Expanded(
            child: CallbackShortcuts(
              bindings: {const SingleActivator(LogicalKeyboardKey.escape): _closeSearch},
              child: _searchField(autofocus: true),
            ),
          )
        else
          Expanded(
            child: Align(alignment: AlignmentDirectional.centerStart, child: _where(context, small)),
          ),
        if (view.search != null) ...[
          const SizedBox(width: KSpace.s8),
          if (!small)
            SizedBox(width: width >= KLayoutGrid.expanded ? 240 : 180, child: _searchField())
          else if (!_searching)
            KIconButton(
              icon: KIcons.search,
              tooltip: KLocalizations.of(context).search,
              semanticIdentifier: '${view.search!.semanticIdentifier}.open',
              onPressed: _openSearch,
            ),
          const SizedBox(width: KSpace.s4),
        ],
        ?view.primary,
        ...view.actions,
        if (view.onClose case final close?)
          KIconButton(
            icon: KIcons.x,
            tooltip: KLocalizations.of(context).close,
            semanticIdentifier: 'close',
            onPressed: close,
          ),
      ],
    );

    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        bar,
        Expanded(child: view.body(context, small ? null : KPageTitle(title: view.title, underBar: true))),
      ],
    );
    content = CallbackShortcuts(
      bindings: {
        if (view.search != null) ...{
          const SingleActivator(LogicalKeyboardKey.keyF, control: true): () =>
              small ? _openSearch() : _searchFocus.requestFocus(),
        },
        if (view.history) ...{
          const SingleActivator(LogicalKeyboardKey.arrowLeft, alt: true): ?view.onBack,
          const SingleActivator(LogicalKeyboardKey.arrowRight, alt: true): ?view.onForward,
        },
      },
      child: content,
    );
    if (sidebar == null) return content;

    final header = WindowBar(
      onDragStart: view.onDragStart,
      iconInset: KSidebar.iconInset,
      children: [KSidebarToggle(open: true, onPressed: toggleSidebar)],
    );
    if (!small) return KSidebarPage(open: sidebarOpen, sidebar: sidebar(header), child: content);
    // Over the content, shut by a press beside it or by choosing a place.
    return Stack(
      children: [
        Positioned.fill(child: content),
        if (sidebarOpen) ...[
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: toggleSidebar,
              child: ColoredBox(color: KlakuTheme.of(context).colors.scrim),
            ),
          ),
          PositionedDirectional(start: 0, top: 0, bottom: 0, width: KSidebarPage.defaultWidth, child: sidebar(header)),
        ],
      ],
    );
  }

  /// The location shown in the bar: the full trail, or in a narrow window the
  /// trail collapsed into a menu on the screen's name. A narrow window without
  /// a trail shows its title here instead, since there is no room for a heading
  /// under the bar.
  Widget _where(BuildContext context, bool small) {
    final view = widget;
    final theme = KlakuTheme.of(context);
    if (!small) return view.trail.isEmpty ? const SizedBox.shrink() : KTrail(here: view.title, crumbs: view.trail);
    final name = Text(
      view.title,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: theme.typography.label.copyWith(color: theme.colors.ink),
    );
    // Words that let presses through: a press on them moves the window, as one
    // anywhere else on the bar does.
    if (view.trail.isEmpty) return IgnorePointer(child: Semantics(header: true, child: name));
    return KMenuAnchor(
      items: [
        for (final crumb in view.trail.reversed)
          KMenuItem(
            label: crumb.label,
            icon: KIcons.folder,
            semanticIdentifier: crumb.semanticIdentifier,
            onPressed: crumb.onPressed,
          ),
      ],
      builder: (context, menu, _) => KSurface(
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        selected: menu.isOpen,
        semanticLabel: view.title,
        semanticIdentifier: 'trail',
        padding: const EdgeInsets.symmetric(horizontal: KSpace.s8),
        height: KIconButton.heightOf(context),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: name),
            const SizedBox(width: KSpace.s4),
            Icon(KIcons.chevronDown, size: theme.density.iconSize, color: theme.colors.ink),
          ],
        ),
      ),
    );
  }
}
