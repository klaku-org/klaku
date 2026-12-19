import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/widgets.dart';

import '../app/localizations.dart';
import '../foundation/colors.dart';
import '../foundation/grid.dart';
import '../foundation/icons.g.dart';
import '../foundation/metrics.dart';
import '../theme/theme.dart';
import '../theme/tone.dart';
import 'button.dart';
import 'surface.dart';
import 'tick.dart';
import 'trail.dart';

/// A row in a list: [leading], then [title] over [subtitle], then [meta] (a
/// date, a count) and [trailing] (a control), centred on the row. The title
/// is large and light, as Metro set a list: alone, the title size; over a
/// subtitle, the name size, the subtitle small and muted. Each on one line.
///
/// Plain, a row is words on the background: they start on the layout grid's
/// margin, on the same edge as a [KPageTitle] above, and the hairlines
/// between rows run the full width. What is hovered, pressed or [selected]
/// is a patch inset from the edges with a control's corners, as a menu's
/// items are, the words still on the margin; selected, it is the accent's
/// tint. [accent] marks the row with a colour, as a strip along the window's
/// edge outside the words, so it takes no indent.
///
/// Filled with a [swatch], a row is a tile, as everything filled with
/// colour is: inset to the margin, a gutter from the row above, with a
/// tile's corners, its words padded inside it; selected, it is tinted with
/// its own ink. Keyboard focus rings a row inside its edge.
///
/// With [onPressed] the whole row is the control; a [trailing] switch or
/// checkbox should do the same thing, so either can be pressed.
class KListRow extends StatelessWidget {
  const KListRow({
    required this.title,
    this.subtitle,
    this.leading,
    this.meta,
    this.trailing,
    this.onPressed,
    this.onContextMenu,
    this.accent,
    this.swatch,
    this.selected = false,
    this.checked,
    this.divider = true,
    this.focusNode,
    this.semanticsToggled,
    this.semanticIdentifier,
    super.key,
  });

  /// See [KPressable.semanticIdentifier].
  final String? semanticIdentifier;

  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? meta;
  final Widget? trailing;
  final VoidCallback? onPressed;

  /// A right click or long press on the row; where, in global coordinates.
  final ValueChanged<Offset>? onContextMenu;

  /// A colour the row is marked with, such as a swatch's [KSwatch.mark].
  final Color? accent;

  /// A swatch the row is filled with, for an item a person has coloured, such
  /// as a note: its paper behind, its inks for the words, its rule below.
  final KSwatchName? swatch;

  final bool selected;

  /// Whether it is ticked, while things are being chosen to act on
  /// together: a box at its start, empty or ticked. No box when null, as
  /// when nothing is being chosen.
  final bool? checked;

  /// Whether a hairline closes the row.
  final bool divider;

  final FocusNode? focusNode;

  /// For a row that is a toggle, as one with a [KSwitch] is: whether it is on.
  final bool? semanticsToggled;

  // Coloured, it is set on its swatch, and everything in it drawn so.
  @override
  Widget build(BuildContext context) => switch (swatch) {
    null => _row(context),
    final swatch => KTone.swatch(swatch, fill: false, child: Builder(builder: _row)),
  };

  Widget _row(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final typography = theme.typography;
    final density = theme.density;

    final ink = colors.ink;
    final inkMuted = colors.inkMuted;
    // The name leads, large and light, as Metro set a list: alone it is the
    // whole row; over a line about it, a size down, the line small and
    // muted under it, so size and ink carry the order, not weight. Two lines
    // sit closer than one: the pair is the row's height.
    final oneLine = subtitle == null;
    final vertical = oneLine ? KSpace.s8 : density.rowPadding / 2;

    final content = Row(
      children: [
        if (checked case final checked?) ...[Tick(checked: checked), const SizedBox(width: KSpace.s12)],
        if (leading case final leading?) ...[
          // An icon grows with a large name, so the two keep in proportion;
          // centred on the name and its line, which it marks together.
          IconTheme.merge(
            data: IconThemeData(size: density.iconSize + (oneLine ? KSpace.s4 : 0)),
            child: leading,
          ),
          const SizedBox(width: KSpace.s12),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Expanded(
                    child: DefaultTextStyle(
                      style: (oneLine ? typography.title : typography.name).copyWith(color: ink),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      child: title,
                    ),
                  ),
                  if (meta case final meta?) ...[
                    const SizedBox(width: KSpace.s12),
                    DefaultTextStyle(
                      style: typography.caption.copyWith(color: inkMuted),
                      maxLines: 1,
                      child: meta,
                    ),
                  ],
                ],
              ),
              if (subtitle case final subtitle?) ...[
                DefaultTextStyle(
                  style: typography.caption.copyWith(color: inkMuted),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  child: subtitle,
                ),
              ],
            ],
          ),
        ),
        if (trailing case final trailing?) ...[const SizedBox(width: KSpace.s12), trailing],
      ],
    );

    final grid = KLayoutGrid.of(context);
    final pressable = onPressed != null || onContextMenu != null;
    Widget surface({
      required EdgeInsetsGeometry padding,
      Color? color,
      Color? selectedColor,
      KSurfaceDecoration? decoration,
    }) => KSurface(
      semanticIdentifier: semanticIdentifier,
      pressable: pressable,
      onPressed: onPressed,
      onContextMenu: onContextMenu,
      selected: selected,
      focusNode: focusNode,
      enlargeHitArea: false,
      semanticsButton: semanticsToggled == null,
      semanticsToggled: semanticsToggled,
      semanticsChecked: checked,
      color: color,
      ink: ink,
      selectedColor: selectedColor,
      decoration: decoration,
      focusInset: true,
      fadeWhenDisabled: false,
      constraints: BoxConstraints(minHeight: density.minHitSize),
      padding: padding,
      child: content,
    );

    // Filled with colour, a row is a tile, its corners a tile's and its words
    // a margin in from its edges, as a window's are; a KList sets it on the
    // grid. Selection is a wash of its own ink: the accent's tint would hide
    // the colour that is the point.
    if (swatch != null) {
      return surface(
        color: colors.background,
        padding: EdgeInsets.symmetric(horizontal: grid.margin, vertical: vertical),
        decoration: (fill, _) => _RowDecoration(color: fill, accent: accent, rule: null, radius: KRadius.control),
      );
    }

    // Plain, it is words on the background, ruled the full width; what is
    // pressed or chosen is a patch inset from the edges, as a menu's items
    // are, with the words still on the margin.
    const inset = KLayoutGrid.tight;
    return DecoratedBox(
      decoration: _RowDecoration(color: const Color(0x00000000), accent: accent, rule: divider ? colors.rule : null),
      child: Padding(
        padding: EdgeInsets.fromLTRB(inset, 0, inset, divider ? KStroke.hairline : 0),
        child: surface(
          selectedColor: colors.accentSubtle,
          padding: EdgeInsetsDirectional.fromSTEB(
            grid.margin - inset,
            vertical,
            grid.margin - inset,
            vertical - (divider ? KStroke.hairline : 0),
          ),
        ),
      ),
    );
  }
}

/// A screen's or a window's header: [onBack] where it has one, its title,
/// and [actions] (icon buttons, a close last) at the end, all on one line.
/// No count beside it: a count goes where it says something, on what it
/// counts.
///
/// Alone, the title is Metro's large light word, the display style. With
/// actions it is the title style, Metro's 24px light: near the size of the
/// icons beside it, as in every header that sets the two together (Primer's
/// dialog title is 14px by 16px icons, Fluent's and Carbon's 20px by 20px),
/// and light, which is what keeps it Metro. A display title beside small
/// icons makes them look stray.
///
/// Laid out as dialog and page headers are in Primer, Fluent and Carbon:
/// one band, as much room above as at the sides, the actions centred on the
/// title's line and set so the last icon ends on the gutter, as the words of
/// the rows below do. Nothing hangs in a bar of its own above the title.
/// See https://primer.style/product/components/dialog/guidelines.
///
/// With a [trail], the places above this one are set small over the title,
/// each one to go back to and its chevron opening what is in it
/// ([KTrail]): a folder inside folders. The title is still the screen's,
/// large, and not repeated in the trail; it heads the screen at the top, in
/// the same place from one place to the next, as every file manager pins
/// its path.
///
/// The title names the screen to a screen reader, which says it as the
/// screen opens (`namesRoute`, as Material's AppBar sets it), so going into
/// a folder is heard as going into it.
///
/// The words let presses through, so what is behind them can be a strip
/// that moves a window.
class KPageTitle extends StatelessWidget {
  const KPageTitle({
    required this.title,
    this.onBack,
    this.actions = const [],
    this.trail = const [],
    this.underBar = false,
    super.key,
  });

  final String title;

  /// Back to the screen this one was opened from, as a chevron before the
  /// title: a screen's top line under a finger. None on a first screen, or
  /// where a window's bar has back and forward.
  final VoidCallback? onBack;

  /// Icon buttons for what the screen offers, with a close, if it has one,
  /// last. Named by their tooltips; a header has no labelled buttons.
  final List<Widget> actions;

  /// The places above this one, the farthest first.
  final List<KCrumb> trail;

  /// Whether it heads a page under a window's bar, as in a [KSidebarPage]:
  /// the bar is most of its room above, so it starts half a margin down,
  /// not a whole one.
  final bool underBar;

  @override
  Widget build(BuildContext context) {
    final header = _header(context);
    if (trail.isEmpty) return header;
    final gutter = KLayoutGrid.of(context).margin;
    // The trail's words start on the title's edge; its steps' own padding
    // hangs out past it, as an icon button's does.
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: EdgeInsetsDirectional.fromSTEB(gutter - KSpace.s4, KSpace.s8, gutter, 0),
          child: Align(
            alignment: AlignmentDirectional.centerStart,
            child: KTrail(crumbs: trail),
          ),
        ),
        _header(context, under: true),
      ],
    );
  }

  Widget _header(BuildContext context, {bool under = false}) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final gutter = KLayoutGrid.of(context).margin;
    // An icon button's icon sits inside its own padding; the buttons hang
    // out past the gutter by that much, so the last icon is what lines up.
    final header = actions.isNotEmpty || onBack != null;
    final hang = actions.isEmpty ? 0.0 : KIconButton.opticalInset(context);
    // The back chevron hangs out past the gutter by its icon's inset too, so
    // its icon starts where the rows' words do.
    final lead = onBack == null ? 0.0 : KIconButton.opticalInset(context);
    final style = (header ? theme.typography.title : theme.typography.display).copyWith(color: colors.ink);
    // With actions it is a header band, padded as Primer pads a dialog's: the
    // buttons 8px in from the top, the title centred on them, and as little
    // under. Under a finger the buttons' own hit area is the padding. A title
    // alone keeps the room of a page's heading.
    final band = theme.density == KDensity.compact ? KSpace.s8 : KSpace.s4;
    return Padding(
      padding: !header
          ? EdgeInsets.fromLTRB(gutter, under ? 0 : (underBar ? gutter / 2 : gutter), gutter, KSpace.s16)
          : EdgeInsets.fromLTRB(gutter - lead, band, gutter - hang, band),
      child: Row(
        children: [
          if (onBack case final back?) ...[
            KIconButton(
              icon: KIcons.chevronLeft,
              tooltip: KLocalizations.of(context).back,
              semanticIdentifier: 'back',
              onPressed: back,
            ),
            const SizedBox(width: KSpace.s4),
          ],
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: IgnorePointer(
                    child: Semantics(
                      // Its own node: merged up, the route itself became the
                      // heading, and everything under it with it.
                      container: true,
                      header: true,
                      // A screen reader says it as the screen opens, as
                      // Material's AppBar does; VoiceOver finds the screen
                      // otherwise.
                      namesRoute: switch (defaultTargetPlatform) {
                        TargetPlatform.iOS || TargetPlatform.macOS => null,
                        _ => true,
                      },
                      child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (actions.isNotEmpty) ...[const SizedBox(width: KSpace.s8), ...actions],
        ],
      ),
    );
  }
}

/// A label over a group of rows or controls: small, spaced capitals, muted.
class KSectionLabel extends StatelessWidget {
  const KSectionLabel(this.text, {this.padding, super.key});

  final String text;

  /// Around it; by default, the gutter at the sides and room above.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    return Padding(
      padding:
          padding ??
          EdgeInsets.fromLTRB(KLayoutGrid.of(context).margin, KSpace.s24, KLayoutGrid.of(context).margin, KSpace.s8),
      child: Semantics(
        header: true,
        child: Text(
          text.toUpperCase(),
          style: theme.typography.micro.copyWith(
            color: theme.colors.inkMuted,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.9,
          ),
        ),
      ),
    );
  }
}

/// A hairline across, or down when [vertical].
class KDivider extends StatelessWidget {
  const KDivider({this.vertical = false, this.indent = 0, super.key});

  final bool vertical;

  /// Space left at each end.
  final double indent;

  @override
  Widget build(BuildContext context) {
    final color = KlakuTheme.of(context).colors.rule;
    return vertical
        ? Container(
            width: 1,
            margin: EdgeInsets.symmetric(vertical: indent),
            color: color,
          )
        : Container(
            height: 1,
            margin: EdgeInsets.symmetric(horizontal: indent),
            color: color,
          );
  }
}

/// A row's fill, rounded to [radius], with its [accent] strip along the
/// left edge and its [rule] across the foot.
class _RowDecoration extends Decoration {
  const _RowDecoration({required this.color, required this.accent, required this.rule, this.radius = Radius.zero});

  final Color color;
  final Color? accent;
  final Color? rule;
  final Radius radius;

  static const _strip = 4.0;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _RowPainter(this);

  @override
  bool operator ==(Object other) =>
      other is _RowDecoration &&
      other.color == color &&
      other.accent == accent &&
      other.rule == rule &&
      other.radius == radius;

  @override
  int get hashCode => Object.hash(color, accent, rule, radius);

  @override
  _RowDecoration lerpTo(Decoration? b, double t) => b is _RowDecoration
      ? _RowDecoration(
          color: Color.lerp(color, b.color, t)!,
          accent: Color.lerp(accent, b.accent, t),
          rule: Color.lerp(rule, b.rule, t),
          radius: Radius.lerp(radius, b.radius, t)!,
        )
      : this;
}

class _RowPainter extends BoxPainter {
  _RowPainter(this.decoration);

  final _RowDecoration decoration;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final rect = offset & configuration.size!;
    canvas
      ..save()
      ..clipRRect(RRect.fromRectAndRadius(rect, decoration.radius))
      ..drawRect(rect, Paint()..color = decoration.color);
    if (decoration.accent case final accent?) {
      // On the start edge: the right, right to left.
      final start = configuration.textDirection == TextDirection.rtl ? rect.right - _RowDecoration._strip : rect.left;
      canvas.drawRect(Rect.fromLTWH(start, rect.top, _RowDecoration._strip, rect.height), Paint()..color = accent);
    }
    canvas.restore();
    if (decoration.rule case final rule?) {
      canvas.drawRect(
        Rect.fromLTRB(rect.left, rect.bottom - KStroke.hairline, rect.right, rect.bottom),
        Paint()..color = rule,
      );
    }
  }
}
