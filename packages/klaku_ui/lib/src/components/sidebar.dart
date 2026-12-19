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

/// A place in a [KSidebar]: a folder, a drive, somewhere to go.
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

  /// Whether it is where the window is: one in a sidebar, or none.
  final bool selected;

  /// After the name: a count, or an icon button that acts on the place, as
  /// a drive's eject does.
  final Widget? trailing;

  /// A right click or long press; where, in global coordinates.
  final ValueChanged<Offset>? onContextMenu;

  /// What is dropped on it from a [KDraggable], such as files moved into
  /// the place; it takes nothing when null.
  final ValueChanged<Object>? onDrop;

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;
}

/// A group of a [KSidebar]'s places under a small heading: places, kept,
/// devices.
@immutable
class KSidebarSection {
  const KSidebarSection({required this.items, this.title});

  /// None for the first group, which needs no heading.
  final String? title;
  final List<KSidebarItem> items;
}

/// The places a window goes between, down its side, as a file manager's
/// are: a line each, an icon and a name, the one the window is in marked,
/// in groups under small headings, on the sunken ground, frosted where
/// the window lets what is behind it through ([KFrosted]).
///
/// It is one Tab stop, on the place the window is in; the arrows move
/// through it ([KRovingGroup]) and Enter goes. Narrower than a name needs,
/// as when its [KSplitView] pane is dragged in, it is a column of icons,
/// each named by its tooltip. A screen reader hears it as one group, named
/// [label].
///
/// For a window with room beside its content; on a phone a screen's
/// [KTrail] and its first screen do this.
///
/// [header] is a band across its top, level with the bar across the top
/// of what is beside it, so the window's top is one line: in a frameless
/// window, a `WindowBar` holding the [KSidebarToggle], which the window
/// moves by as it does by the other. The places start under it.
class KSidebar extends StatelessWidget {
  const KSidebar({required this.sections, required this.label, this.header, this.semanticIdentifier, super.key});

  final List<KSidebarSection> sections;

  /// What a screen reader calls it: `Places`.
  final String label;

  /// Across its top, above the places, and not one of them.
  final Widget? header;

  /// See [KPressable.semanticIdentifier]: the group's.
  final String? semanticIdentifier;

  /// How far in from its edge its places' icons sit: its own padding and a
  /// place's. A bar beside it ([KSidebarPage]) sets its end icons as far in
  /// from the window's edges, so the chrome follows the window's edges and
  /// the content its measure.
  static const iconInset = _side + _placePadding;
  static const _side = KSpace.s4;
  static const _placePadding = KSpace.s8;

  /// Under this width, names give way to icons alone.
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

/// The button that folds a [KSidebarPage]'s sidebar away and brings it
/// back: at the head of the sidebar
/// while it is open ([KSidebar.header]), and first in the bar beside it
/// while it is shut, where the sidebar's head was, so it stays under the
/// pointer.
class KSidebarToggle extends StatelessWidget {
  const KSidebarToggle({required this.open, required this.onPressed, this.semanticIdentifier = 'sidebar', super.key});

  /// Whether the sidebar is showing, which the button would hide.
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

/// A window's page with a [KSidebar] down its side, [sidebar], [width]
/// wide, and [child] beside it on the page's ground. Where the window is
/// see-through (`KApp.seeThrough`), the page is clear behind the sidebar
/// alone, so it is frosted and what is beside it solid.
///
/// Shut ([open] false), the sidebar slides away under its own edge and
/// [child] has the window; a [KSidebarToggle] brings it
/// back. Shut, it takes no focus and a screen reader does not find it.
///
/// The window's top is one line across both: a [KSidebar.header] over the
/// sidebar, and over [child] a bar of the same height, its commands on the
/// page's ground with no rule under it, so the page reads as one surface
/// from its bar down. The page's own title is the first thing under the
/// bar and scrolls away with what it heads ([KPageTitle.underBar],
/// [KTable.lead]), set in a [KMeasure].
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

  /// Whether the sidebar shows.
  final bool open;

  /// How wide the sidebar is, unless [width] says otherwise.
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
