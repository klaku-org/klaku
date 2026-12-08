import 'package:flutter/widgets.dart';

import '../foundation/metrics.dart';
import '../foundation/swatches.dart';
import '../interaction/pressable.dart';
import '../theme/theme.dart';
import 'button.dart';

/// A row in a list, full width: [leading], then [title] over [subtitle],
/// then [meta] (a date, a count) and [trailing] (a control).
///
/// The title is strong and the subtitle muted, each on one line. Words start
/// at the density's gutter, on the same edge as a [KPageTitle] above, and
/// the hairlines between rows run the full width. [accent] marks the row with
/// a colour, as a strip along the window's edge outside the words, so it
/// takes no indent.
/// Hover washes the row; keyboard focus
/// rings it inside its edge; [selected] tints it with the accent.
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
    this.divider = true,
    this.focusNode,
    this.semanticsToggled,
    super.key,
  });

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
  final KSwatch? swatch;

  final bool selected;

  /// Whether a hairline closes the row.
  final bool divider;

  final FocusNode? focusNode;

  /// For a row that is a toggle, as one with a [KSwitch] is: whether it is on.
  final bool? semanticsToggled;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final typography = theme.typography;
    final density = theme.density;

    final swatch = this.swatch;
    final ink = swatch?.ink ?? colors.ink;
    final inkMuted = swatch?.inkMuted ?? colors.inkMuted;

    Widget content(Set<WidgetState> states) {
      // On a swatch, selection is a wash of its own ink: the accent's tint
      // would hide the colour that is the point.
      final fill = swatch?.paper ?? const Color(0x00000000);
      final selection = !states.isSelected
          ? fill
          : swatch != null
              ? Color.alphaBlend(ink.withValues(alpha: 0.1), fill)
              : colors.accentSubtle;
      final background = Color.alphaBlend(colors.stateLayer(states, on: ink), selection);
      return KFocusRing(
        visible: states.isFocused,
        inset: true,
        radius: Radius.zero,
        child: AnimatedContainer(
          duration: KMotion.of(context).fast,
          decoration: _RowDecoration(
            color: background,
            accent: accent,
            rule: divider ? (swatch?.rule ?? colors.rule) : null,
          ),
          constraints: BoxConstraints(minHeight: density.minHitSize),
          padding: EdgeInsets.symmetric(horizontal: density.gutter, vertical: density.rowPadding),
          child: Row(
            crossAxisAlignment: subtitle == null ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            children: [
              if (leading case final leading?) ...[
                Padding(padding: EdgeInsets.only(top: subtitle == null ? 0 : 3), child: leading),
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
                            style: typography.strong.copyWith(color: ink),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            child: title,
                          ),
                        ),
                        if (meta case final meta?) ...[
                          const SizedBox(width: KSpace.s12),
                          DefaultTextStyle(style: typography.caption.copyWith(color: inkMuted), maxLines: 1, child: meta),
                        ],
                      ],
                    ),
                    if (subtitle case final subtitle?) ...[
                      const SizedBox(height: 1),
                      DefaultTextStyle(
                        style: typography.bodySmall.copyWith(color: inkMuted),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        child: subtitle,
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing case final trailing?) ...[
                const SizedBox(width: KSpace.s12),
                trailing,
              ],
            ],
          ),
        ),
      );
    }

    if (onPressed == null && onContextMenu == null) {
      return Semantics(container: true, selected: selected ? true : null, child: content({if (selected) WidgetState.selected}));
    }
    return KPressable(
      onPressed: onPressed,
      onContextMenu: onContextMenu,
      selected: selected,
      focusNode: focusNode,
      enlargeHitArea: false,
      semanticsButton: semanticsToggled == null,
      semanticsToggled: semanticsToggled,
      builder: (context, states) => content(states),
    );
  }
}

/// A screen's or a window's header: its title, with [meta] (a count) beside
/// it and [actions] (icon buttons, a close last) at the end, all on one line.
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
/// The words let presses through, so what is behind them can be a strip
/// that moves a window.
class KPageTitle extends StatelessWidget {
  const KPageTitle({required this.title, this.meta, this.actions = const [], super.key});

  final String title;
  final String? meta;

  /// Icon buttons for what the screen offers, with a close, if it has one,
  /// last. Named by their tooltips; a header has no labelled buttons.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = KlakuTheme.of(context);
    final colors = theme.colors;
    final gutter = theme.density.gutter;
    // An icon button's icon sits inside its own padding; the buttons hang
    // out past the gutter by that much, so the last icon is what lines up.
    final hang = actions.isEmpty ? 0.0 : KIconButton.opticalInset(context);
    final style = (actions.isEmpty ? theme.typography.display : theme.typography.title).copyWith(color: colors.ink);
    // With actions it is a header band, padded as Primer pads a dialog's: the
    // buttons 8px in from the top, the title centred on them, and as little
    // under. Under a finger the buttons' own hit area is the padding. A title
    // alone keeps the room of a page's heading.
    final band = theme.density == KDensity.compact ? KSpace.s8 : KSpace.s4;
    return Padding(
      padding: actions.isEmpty
          ? EdgeInsets.fromLTRB(gutter, gutter, gutter, KSpace.s16)
          : EdgeInsets.fromLTRB(gutter, band, gutter - hang, band),
      child: Row(
        children: [
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Flexible(
                  child: IgnorePointer(
                    child: Semantics(
                      header: true,
                      child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: style),
                    ),
                  ),
                ),
                if (meta case final meta?) ...[
                  SizedBox(width: actions.isEmpty ? KSpace.s12 : KSpace.s8),
                  IgnorePointer(child: Text(meta, style: theme.typography.caption.copyWith(fontSize: actions.isEmpty ? 15 : 14, color: colors.inkMuted))),
                ],
              ],
            ),
          ),
          if (actions.isNotEmpty) ...[
            const SizedBox(width: KSpace.s8),
            ...actions,
          ],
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
      padding: padding ?? EdgeInsets.fromLTRB(theme.density.gutter, KSpace.s24, theme.density.gutter, KSpace.s8),
      child: Semantics(
        header: true,
        child: Text(
          text.toUpperCase(),
          style: theme.typography.micro.copyWith(color: theme.colors.inkMuted, fontWeight: FontWeight.w600, letterSpacing: 0.9),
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
        ? Container(width: 1, margin: EdgeInsets.symmetric(vertical: indent), color: color)
        : Container(height: 1, margin: EdgeInsets.symmetric(horizontal: indent), color: color);
  }
}

/// A row's fill, with its [accent] strip along the left edge and its [rule]
/// across the foot.
class _RowDecoration extends Decoration {
  const _RowDecoration({required this.color, required this.accent, required this.rule});

  final Color color;
  final Color? accent;
  final Color? rule;

  static const _strip = 4.0;

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _RowPainter(this);

  @override
  bool operator ==(Object other) =>
      other is _RowDecoration && other.color == color && other.accent == accent && other.rule == rule;

  @override
  int get hashCode => Object.hash(color, accent, rule);

  @override
  _RowDecoration lerpTo(Decoration? b, double t) => b is _RowDecoration
      ? _RowDecoration(
          color: Color.lerp(color, b.color, t)!,
          accent: Color.lerp(accent, b.accent, t),
          rule: Color.lerp(rule, b.rule, t),
        )
      : this;
}

class _RowPainter extends BoxPainter {
  _RowPainter(this.decoration);

  final _RowDecoration decoration;

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final rect = offset & configuration.size!;
    canvas.drawRect(rect, Paint()..color = decoration.color);
    if (decoration.accent case final accent?) {
      canvas.drawRect(Rect.fromLTWH(rect.left, rect.top, _RowDecoration._strip, rect.height), Paint()..color = accent);
    }
    if (decoration.rule case final rule?) {
      canvas.drawRect(Rect.fromLTRB(rect.left, rect.bottom - 1, rect.right, rect.bottom), Paint()..color = rule);
    }
  }
}
