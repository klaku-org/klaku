import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:klaku_ui/klaku_ui.dart';

import 'window_bar.dart';

/// What an [AppScreen] searches with: told what is typed as it is typed.
@immutable
class AppSearch {
  const AppSearch({required this.onChanged, this.placeholder, this.semanticIdentifier = 'search'});

  final ValueChanged<String> onChanged;

  /// `Search Trips`; the app's word for search when null.
  final String? placeholder;

  /// See [KPressable.semanticIdentifier].
  final String semanticIdentifier;
}

/// A screen of an app, given its parts once and laid out by what it is
/// used with and how wide it is: the same screen on a phone and in a
/// window of any size.
///
/// Input decides where the parts go and how big they are. Under a finger
/// (the comfortable density): one top line of [onBack], the [title] and
/// [actions], and at the foot [search] beside [primary], where the thumb
/// is. Under a pointer (compact): the window's one bar across the top in
/// a fixed order, the sidebar's toggle, back and forward, where the screen
/// is, search, [primary], [actions] and close, with nothing at the foot.
///
/// Width decides how much fits beside what, under a pointer:
///
/// * under [KLayoutGrid.medium], the [trail] folds into a menu on the
///   screen's name, the title stays in the bar rather than heading the
///   content, search is a button that opens a field across the bar, and
///   the [sidebar] opens over the content;
/// * from [KLayoutGrid.medium], the trail is shown whole, search is a field,
///   and the title heads the content, scrolling away with it ([body]'s
///   `heading`); the sidebar is shut until asked for, and pushes the
///   content over;
/// * from [KLayoutGrid.expanded], the sidebar is open beside the content
///   and search is wider.
///
/// A small window is not a phone: it keeps back and forward, close, hover
/// and the pointer's sizes, and loses only room.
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

  /// The screen's name, as the app gives it: `notes`, a folder's name.
  final String title;

  /// What the screen shows, given the heading to set at its top where the
  /// title heads the content (a [KPageTitle]); null where the title is in
  /// the bar or the top line.
  final Widget Function(BuildContext context, Widget? heading) body;

  /// Back to where the screen was opened from. Under a finger, a chevron
  /// before the title, there only when it can be gone back from.
  final VoidCallback? onBack;

  /// On again, after going back; under a pointer only.
  final VoidCallback? onForward;

  /// Whether the screen goes back and on through places, as a file manager
  /// does: under a pointer back and forward are then always in the bar,
  /// disabled where there is nowhere to go, so the bar does not shift.
  final bool history;

  /// The places above this one, the farthest first.
  final List<KCrumb> trail;

  final AppSearch? search;

  /// The one thing the screen makes, New or Add: a
  /// `KIconButton(primary: true)`.
  final Widget? primary;

  /// Icon buttons for what changes how the screen shows (View) and the rest
  /// (More), in that order.
  final List<Widget> actions;

  /// The places the screen goes between, beside it under a pointer, given
  /// the header to set across its top, level with the bar. Under a finger
  /// the app's first screen is its places.
  final Widget Function(Widget header)? sidebar;

  /// Whether the sidebar is open as the screen opens; until it is toggled,
  /// open where the window is [KLayoutGrid.expanded] wide, when null.
  final bool? sidebarOpen;

  /// Closes the window; under a pointer only.
  final VoidCallback? onClose;

  /// Begins moving a frameless window by its bar.
  final VoidCallback? onDragStart;

  @override
  State<AppScreen> createState() => _AppScreenState();
}

class _AppScreenState extends State<AppScreen> {
  final _query = TextEditingController();
  final _searchFocus = FocusNode();

  /// Whether a small window's search field is open across its bar.
  bool _searching = false;

  /// Whether the sidebar is open, once asked; until then, as the screen was
  /// told, or as wide as the window is.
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

  /// Under a finger: the top line, what the screen shows, and the foot.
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

  /// Under a pointer: the window's one bar, and what the screen shows under
  /// it, beside the sidebar where there is one.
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

  /// Where the screen is, in the bar: the trail whole, or in a small window
  /// folded into a menu on the screen's name; a small window with no trail
  /// has its title here, the heading it has no room for under the bar.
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
