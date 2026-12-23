import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../interaction/roving.dart';
import '../theme/theme.dart';
import '../theme/tone.dart';
import 'button.dart';
import 'drag.dart';
import 'list_row.dart';
import 'menu.dart';
import 'page.dart';
import 'surface.dart';
import 'tooltip.dart';
import 'wallpaper.dart';

/// A place in a [KSidebar]: a folder, a drive, a location to navigate to.
///
/// {@category Layout}
@immutable
class KSidebarItem {
  const KSidebarItem({
    required this.label,
    required this.icon,
    required this.onPressed,
    this.selected = false,
    this.trailing,
    this.onContextMenu,
    this.onDrop,
    this.semanticIdentifier,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;

  /// Whether this is the window's current place. At most one per sidebar.
  final bool selected;

  /// Content after the name: a count, or an icon button acting on the place,
  /// like a drive's eject button.
  final Widget? trailing;

  /// Called on right-click or long-press, with the position in global
  /// coordinates.
  final ValueChanged<Offset>? onContextMenu;

  /// Called with data dropped on the place from a [KDraggable], such as files
  /// moved into it. Accepts nothing when null.
  final ValueChanged<Object>? onDrop;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;
}

/// A group of a [KSidebar]'s places under a small heading, e.g. places, pinned
/// folders, devices.
///
/// {@category Layout}
@immutable
class KSidebarSection {
  const KSidebarSection({required this.items, this.title});

  /// The group's heading. The first group has none.
  final String? title;
  final List<KSidebarItem> items;
}

/// The places a window navigates between, down its side, like a file manager's
/// sidebar: one line each with an icon and a name, the current place
/// highlighted, in groups under small headings, on the sunken background,
/// frosted where the window is translucent ([KFrosted]).
///
/// It's a single Tab stop on the current place; arrow keys move through it
/// ([KRovingGroup]) and Enter navigates. When narrower than the names need,
/// e.g. when its [KSplitView] pane is dragged narrow, it becomes a column of
/// icons, each labelled by a tooltip. Screen readers announce it as one group
/// named [label].
///
/// For windows with room beside their content; on a phone, a screen's [KTrail]
/// and the app's first screen serve this purpose.
///
/// [header] is a band across its top, level with the bar across the content
/// beside it, so the window's top is one continuous line. In a frameless window
/// it's a `WindowBar` holding the [KSidebarToggle], which drags the window like
/// the other bar. The places start below it.
///
/// {@category Layout}
class KSidebar extends StatelessWidget {
  const KSidebar({required this.sections, required this.label, this.header, this.semanticIdentifier, super.key});

  final List<KSidebarSection> sections;

  /// The screen reader label, e.g. `Places`.
  final String label;

  /// Content across the top, above the places and not one of them.
  final Widget? header;

  /// See [KPressable.semanticIdentifier]. Applies to the group.
  final String? semanticIdentifier;

  /// How far the places' icons are inset from the sidebar's edge: its own
  /// padding plus a place's. A bar beside it ([KSidebarPage]) insets its outer
  /// icons the same distance from the window edges, so chrome aligns with the
  /// window and content with its own margins.
  static const iconInset = _side + _placePadding;
  static const _side = KSpace.s4;
  static const _placePadding = KSpace.s8;

  /// Below this width, names collapse to icons only.
  static const iconsOnlyBelow = 120.0;

  @override
  Widget build(BuildContext context) {
    final items = [for (final section in sections) ...section.items];
    final selected = items.indexWhere((item) => item.selected);
    // Frosted where the window behind lets it be, on the sunken ground.
    final places = Semantics(
      container: true,
      explicitChildNodes: true,
      label: label,
      identifier: semanticIdentifier,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final iconsOnly = constraints.maxWidth < iconsOnlyBelow;
          return KRovingGroup(
            length: items.length,
            active: selected < 0 ? null : selected,
            builder: (context, focusNodeFor) {
              var index = 0;
              return SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: _side, vertical: KSpace.s8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (i, section) in sections.indexed) ...[
                      if (section.title case final title? when !iconsOnly)
                        KSectionLabel(
                          title,
                          padding: EdgeInsets.fromLTRB(
                            KSpace.s12,
                            i == 0 ? KSpace.s8 : KSpace.s20,
                            KSpace.s12,
                            KSpace.s4,
                          ),
                        )
                      else if (i > 0)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: KSpace.s8),
                          child: KDivider(indent: KSpace.s8),
                        ),
                      for (final item in section.items)
                        _Place(item: item, iconsOnly: iconsOnly, focusNode: focusNodeFor(index++)),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
    final header = this.header;
    return KTone.sunken(
      fill: false,
      child: KFrosted(
        child: header == null
            ? places
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  header,
                  Expanded(child: places),
                ],
              ),
      ),
    );
  }
}

/// The button that collapses a [KSidebarPage]'s sidebar and restores it: in the
/// sidebar's header while it's open ([KSidebar.header]), and first in the
/// adjacent bar while it's closed, where the header was, so it stays under the
/// pointer.
///
/// {@category Layout}
class KSidebarToggle extends StatelessWidget {
  const KSidebarToggle({required this.open, required this.onPressed, this.semanticIdentifier = 'sidebar', super.key});

  /// Whether the sidebar is visible, which the button would hide.
  final bool open;
  final VoidCallback onPressed;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  @override
  Widget build(BuildContext context) {
    final words = KLocalizations.of(context);
    return KIconButton(
      icon: KIcons.panelLeft,
      tooltip: open ? words.hideSidebar : words.showSidebar,
      semanticIdentifier: semanticIdentifier,
      onPressed: onPressed,
    );
  }
}

class _Place extends StatelessWidget {
  const _Place({required this.item, required this.iconsOnly, required this.focusNode});

  final KSidebarItem item;
  final bool iconsOnly;
  final FocusNode focusNode;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final density = theme.density;
    final place = KSurface(
      onPressed: item.onPressed,
      onContextMenu: item.onContextMenu,
      selected: item.selected,
      selectedColor: colors.accentSubtle,
      focusNode: focusNode,
      semanticIdentifier: item.semanticIdentifier,
      semanticLabel: iconsOnly ? item.label : null,
      enlargeHitArea: false,
      focusInset: true,
      height: KMenuSizes.itemHeight(density),
      padding: const EdgeInsets.symmetric(horizontal: KSidebar._placePadding),
      child: Row(
        mainAxisAlignment: iconsOnly ? MainAxisAlignment.center : MainAxisAlignment.start,
        children: [
          Icon(item.icon, size: density.iconSize, color: item.selected ? colors.ink : colors.inkMuted),
          if (!iconsOnly) ...[
            const SizedBox(width: KSpace.s12),
            Expanded(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: (item.selected ? theme.typography.label : theme.typography.item).copyWith(color: colors.ink),
              ),
            ),
            if (item.trailing case final trailing?)
              DefaultTextStyle(
                style: theme.typography.caption.copyWith(color: colors.inkMuted),
                child: trailing,
              ),
          ],
        ],
      ),
    );
    final named = iconsOnly ? KTooltip(message: item.label, child: place) : place;
    return switch (item.onDrop) {
      null => named,
      final drop => KDropTarget<Object>(onAccept: drop, child: named),
    };
  }
}

/// A window page with a [KSidebar] ([sidebar], [width] wide) down its side and
/// [child] beside it on the page background. Where the window is translucent
/// (`KApp.seeThrough`), only the area behind the sidebar is transparent, so the
/// sidebar is frosted and the content stays solid.
///
/// When closed ([open] is false), the sidebar slides away under its own edge
/// and [child] gets the whole window; a [KSidebarToggle] brings it back. While
/// closed, it takes no focus and is hidden from screen readers.
///
/// The window's top is one continuous line: a [KSidebar.header] over the
/// sidebar, and over [child] a bar of the same height, its commands on the page
/// background with no divider below, so the page reads as one surface from the
/// bar down. The page's own title is the first thing under the bar and scrolls
/// away with its content ([KPageTitle.underBar], [KTable.lead]), inside a
/// [KMeasure].
///
/// {@category Layout}
class KSidebarPage extends StatelessWidget {
  const KSidebarPage({
    required this.sidebar,
    required this.child,
    this.width = defaultWidth,
    this.open = true,
    super.key,
  });

  final Widget sidebar;
  final Widget child;
  final double width;

  /// Whether the sidebar is visible.
  final bool open;

  /// The default sidebar width, used unless [width] is given.
  static const defaultWidth = 220.0;

  @override
  Widget build(BuildContext context) => KPage(
    background: const Color(0x00000000),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween(end: open ? width : 0),
          duration: KMotion.of(context).standard,
          curve: open ? KMotion.enter : KMotion.exit,
          // Kept at its width and clipped as it goes, not squeezed into
          // its column of icons on the way.
          builder: (context, shown, sidebar) => SizedBox(
            width: shown,
            child: shown == 0
                ? null
                : ClipRect(
                    child: OverflowBox(
                      alignment: AlignmentDirectional.centerEnd,
                      minWidth: width,
                      maxWidth: width,
                      child: sidebar,
                    ),
                  ),
          ),
          child: ExcludeFocus(
            excluding: !open,
            child: ExcludeSemantics(excluding: !open, child: sidebar),
          ),
        ),
        Expanded(
          child: ColoredBox(color: KlakuTheme.of(context).colors.background, child: child),
        ),
      ],
    ),
  );
}
