import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import 'drag.dart';
import 'menu.dart';
import 'surface.dart';

/// A place above the screen's current one, as a step in its [KTrail]: a parent
/// folder.
///
/// {@category Layout}
@immutable
class KCrumb {
  const KCrumb({required this.label, required this.onPressed, this.items, this.onDrop, this.semanticIdentifier});

  /// The place's name as written: a folder's name keeps its original case, like
  /// anything the user wrote.
  final String label;

  /// Navigates there. When null, the step is plain text, for a place that can't
  /// be opened.
  final VoidCallback? onPressed;

  /// The place's contents as [KMenuItem]s, for the menu its chevron opens, to
  /// navigate sideways without going up first. When null, the chevron is plain
  /// and opens no menu.
  final List<Widget>? items;

  /// Called with data dropped on the step from a [KDraggable], such as files
  /// moved up into it. Accepts nothing when null.
  final ValueChanged<Object>? onDrop;

  /// See [KPressable.semanticIdentifier]. Applies to the step; its chevron gets
  /// this plus `.menu`.
  final String? semanticIdentifier;
}

/// The places above a screen, shown small, each navigable, with a chevron after
/// each that opens a menu of its contents: the trail a [KPageTitle] shows above
/// its title. The current place is the title itself, not part of the trail.
///
/// A trail too long for its line keeps its first step and those nearest the
/// current screen, collapsing the ones between into an ellipsis button that
/// opens them as a menu; when narrower still, the first step collapses too.
/// Screen readers announce it as one group named "Path", with a button for each
/// step and each chevron.
///
/// With [here], the trail ends with the current place itself after the last
/// chevron, in full ink. For a window bar, where the trail is the whole
/// location display while the large title belongs to the scrolling page. That
/// final item never collapses.
///
/// {@category Layout}
class KTrail extends StatelessWidget {
  const KTrail({required this.crumbs, this.here, super.key});

  final List<KCrumb> crumbs;

  /// The current place, shown after the steps as plain text, not a button.
  final String? here;

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    explicitChildNodes: true,
    label: KLocalizations.of(context).path,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final (first, from) = _fit(context, constraints.maxWidth);
        final hidden = crumbs.isEmpty ? const <KCrumb>[] : [if (!first) crumbs.first, ...crumbs.sublist(1, from)];
        return ClipRect(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (first && crumbs.isNotEmpty) ..._step(crumbs.first),
              if (hidden.isNotEmpty) ...[_Between(hidden: hidden), const _Glyph()],
              for (final crumb in crumbs.skip(from)) ..._step(crumb),
              if (here case final here?) Flexible(child: _Here(label: here)),
            ],
          ),
        );
      },
    ),
  );

  List<Widget> _step(KCrumb crumb) => [
    switch (crumb.onDrop) {
      null => _Step(crumb: crumb),
      final drop => KDropTarget<Object>(
        onAccept: drop,
        child: _Step(crumb: crumb),
      ),
    },
    if (crumb.items case final items?) _Chevron(crumb: crumb, items: items) else const _Glyph(),
  ];

  /// Decides which steps fit in [room]: whether the first step shows, and the
  /// index from which the rest show. All steps if they fit; otherwise the first
  /// plus as many of the last as fit beside the ellipsis button, with the first
  /// collapsing too if even that doesn't fit. The nearest step always shows.
  (bool, int) _fit(BuildContext context, double room) {
    final n = crumbs.length;
    if (n == 0 || !room.isFinite) return (true, n == 0 ? 0 : 1);
    final theme = KlakuTheme.of(context);
    final density = theme.density;
    final scaler = MediaQuery.textScalerOf(context);
    final hit = density.minHitSize;
    double atLeast(double w) => w < hit ? hit : w;
    double widthOf(KCrumb crumb) {
      final painter = TextPainter(
        text: TextSpan(text: crumb.label, style: theme.typography.label),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      final step = atLeast(painter.width + KSpace.s8);
      painter.dispose();
      return step + (crumb.items == null ? density.iconSize : atLeast(density.iconSize + KSpace.s8));
    }

    final widths = [for (final crumb in crumbs) widthOf(crumb)];
    // The place itself always shows: what is left for the steps is the rest.
    if (here case final here?) {
      final painter = TextPainter(
        text: TextSpan(text: here, style: theme.typography.label),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
      )..layout();
      room -= painter.width + KSpace.s8;
      painter.dispose();
    }
    final all = widths.fold(0.0, (a, b) => a + b);
    if (all <= room) return (true, 1);
    final between = atLeast(density.iconSize + KSpace.s8) + density.iconSize;
    // The first, the button for those between, and as many of the last as fit.
    var used = widths.first + between + widths.last;
    if (used > room) return (false, n - 1);
    var from = n - 1;
    while (from > 1 && used + widths[from - 1] <= room) {
      used += widths[--from];
    }
    return (true, from);
  }
}

/// A step's name: text the user reads past until they want to go back.
class _Step extends StatelessWidget {
  const _Step({required this.crumb});

  final KCrumb crumb;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    return KSurface(
      onPressed: crumb.onPressed,
      semanticIdentifier: crumb.semanticIdentifier,
      semanticsButton: crumb.onPressed != null,
      fadeWhenDisabled: false,
      ink: colors.inkMuted,
      // At least a control's height, and taller as the text grows.
      constraints: BoxConstraints(minHeight: theme.density.controlHeight),
      padding: const EdgeInsets.symmetric(horizontal: KSpace.s4),
      alignment: Alignment.center,
      child: Text(crumb.label, maxLines: 1, style: theme.typography.label.copyWith(color: colors.inkMuted)),
    );
  }
}

/// The current place at the end of the trail: plain text in full ink, not a
/// button, truncated with an ellipsis if even it doesn't fit.
class _Here extends StatelessWidget {
  const _Here({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: theme.density.controlHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: KSpace.s4),
        child: Align(
          widthFactor: 1,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.typography.label.copyWith(color: theme.colors.ink),
          ),
        ),
      ),
    );
  }
}

/// The chevron after a step, which opens a menu of its contents. Points down
/// and is highlighted while the menu is open.
class _Chevron extends StatefulWidget {
  const _Chevron({required this.crumb, required this.items});

  final KCrumb crumb;
  final List<Widget> items;

  @override
  State<_Chevron> createState() => _ChevronState();
}

class _ChevronState extends State<_Chevron> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final id = widget.crumb.semanticIdentifier;
    return KMenuAnchor(
      items: widget.items,
      onOpen: () => setState(() => _open = true),
      onClose: () => setState(() => _open = false),
      builder: (context, menu, _) => KSurface(
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        semanticLabel: KLocalizations.of(context).contentsOf(widget.crumb.label),
        semanticIdentifier: id == null ? null : '$id.menu',
        selected: _open,
        ink: _open ? colors.ink : colors.inkMuted,
        width: theme.density.iconSize + KSpace.s8,
        height: theme.density.controlHeight,
        child: Icon(_open ? KIcons.chevronDown : KIcons.chevronRight, size: theme.density.iconSize - KSpace.s2),
      ),
    );
  }
}

/// A plain chevron that opens nothing, between steps.
class _Glyph extends StatelessWidget {
  const _Glyph();

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    return ExcludeSemantics(
      child: SizedBox(
        width: theme.density.iconSize,
        child: Icon(KIcons.chevronRight, size: theme.density.iconSize - KSpace.s4, color: theme.colors.inkFaint),
      ),
    );
  }
}

/// The steps between a long trail's ends, collapsed behind an ellipsis button
/// that opens them as a menu, each navigating as its step would.
class _Between extends StatelessWidget {
  const _Between({required this.hidden});

  final List<KCrumb> hidden;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    return KMenuAnchor(
      items: [
        for (final crumb in hidden)
          KMenuItem(
            label: crumb.label,
            icon: KIcons.cornerLeftUp,
            semanticIdentifier: crumb.semanticIdentifier,
            onPressed: crumb.onPressed,
          ),
      ],
      builder: (context, menu, _) => KSurface(
        onPressed: () => menu.isOpen ? menu.close() : menu.open(),
        semanticLabel: KLocalizations.of(context).placesBetween,
        selected: menu.isOpen,
        ink: colors.inkMuted,
        width: theme.density.iconSize + KSpace.s8,
        height: theme.density.controlHeight,
        child: Icon(KIcons.ellipsis, size: theme.density.iconSize),
      ),
    );
  }
}
