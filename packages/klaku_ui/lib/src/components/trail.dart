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
/// long for its line keeps its end in view, the steps nearest the screen,
/// and scrolls to the rest. A screen reader hears it as one group, named
/// "Path", a button a step and a button a chevron.
class KTrail extends StatelessWidget {
  const KTrail({required this.crumbs, super.key});

  final List<KCrumb> crumbs;

  @override
  Widget build(BuildContext context) => Semantics(
        container: true,
        explicitChildNodes: true,
        label: KLocalizations.of(context).path,
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          // Begins at its end: the step nearest the screen stays in view.
          reverse: true,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final crumb in crumbs) ...[
                switch (crumb.onDrop) {
                  null => _Step(crumb: crumb),
                  final drop => KDropTarget<Object>(onAccept: drop, child: _Step(crumb: crumb)),
                },
                if (crumb.items case final items?) _Chevron(crumb: crumb, items: items) else const _Glyph(),
              ],
            ],
          ),
        ),
      );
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
