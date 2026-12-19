import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import 'drag.dart';
import 'menu.dart';
import 'surface.dart';

/// A place above the one a screen shows, as a step of its [KTrail]: a
/// folder a folder is in.
@immutable
class KCrumb {
  const KCrumb({required this.label, required this.onPressed, this.items, this.onDrop, this.semanticIdentifier});

  /// Its name, as it is written: a folder's name keeps the case it was
  /// given, as anything a person wrote does.
  final String label;

  /// Goes there. Null makes it words alone, as a place that cannot be
  /// opened is.
  final VoidCallback? onPressed;

  /// What is in it, as [KMenuItem]s: the menu its chevron opens, to go
  /// sideways without going up first, as Explorer's and Dolphin's paths do.
  /// No menu, and a plain chevron, when null.
  final List<Widget>? items;

  /// What is dropped on it from a [KDraggable], such as files moved up
  /// into it; it takes nothing when null.
  final ValueChanged<Object>? onDrop;

  /// See [KPressable.semanticIdentifier]: the step's; its chevron is this
  /// and `.menu`.
  final String? semanticIdentifier;
}

/// The places above a screen, small, each one there to go back to, with the
/// chevron after each opening what is in it: the trail a [KPageTitle] sets
/// over its title, which is where the screen is and is not in the trail.
///
/// After Windows Phone's small trail over a large title, and the paths of
/// Explorer and Dolphin, whose chevrons open a place's folders. A trail too
/// long for its line keeps its first step and those nearest the screen,
/// and the places between go behind an ellipsis that opens them as a menu;
/// narrower still, the first goes there too. A screen reader hears it as one group, named
/// "Path", a button a step and a button a chevron.
///
/// With [here], the trail ends in the place itself, after the last chevron,
/// in ink: for a window's bar,
/// where the trail is the whole of where the window is, the large title
/// being the page's to scroll away. It is never folded away.
class KTrail extends StatelessWidget {
  const KTrail({required this.crumbs, this.here, super.key});

  final List<KCrumb> crumbs;

  /// The place the trail leads to, after its steps: words, not a button.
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

  /// Whether the first step shows, and the step from which the rest show:
  /// all, where they fit; otherwise the first and as many of the last as
  /// fit beside the button for those between, the first folding too where
  /// even that does not fit, and the nearest always showing.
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

/// A step's name: words a person reads past, until they want to go back.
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

/// The place a trail leads to: where the window is, in ink, not a button;
/// cut short with an ellipsis when even it does not fit.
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

/// The chevron after a step, which opens what is in it; pointing down, and
/// marked, while its menu is open.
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

/// A chevron that opens nothing: between steps, read past.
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

/// The places between a long trail's ends, kept behind an ellipsis that
/// opens them as a menu, each going there as its step would.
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
