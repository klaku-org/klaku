import 'package:flutter/widgets.dart';

/// The colours of an interface by what they are for, one set for light and
/// one for dark. Components take their colours from here and from nowhere
/// else, so a theme is these and nothing more.
///
/// Neutrals are warm: off-white and near-black rather than white and black.
/// There is one accent, for what is selected, focused or primary, and one
/// colour for danger. Text colours (`ink…`) pass 4.5:1 on every surface, and
/// [ruleStrong], the edge of a control, 3:1; `test/contrast_test.dart` holds
/// them to it.
@immutable
class KColors {
  const KColors({
    required this.brightness,
    required this.background,
    required this.surfaceSunken,
    required this.surfaceRaised,
    required this.canvas,
    required this.ink,
    required this.inkMuted,
    required this.inkFaint,
    required this.rule,
    required this.ruleStrong,
    required this.accent,
    required this.onAccent,
    required this.accentInk,
    required this.accentSubtle,
    required this.danger,
    required this.onDanger,
    required this.dangerInk,
    required this.focus,
    required this.selection,
    required this.scrim,
    required this.inverse,
    required this.onInverse,
  });

  static const light = KColors(
    brightness: Brightness.light,
    background: Color(0xFFFBFBF8),
    surfaceSunken: Color(0xFFF1F0EB),
    surfaceRaised: Color(0xFFFFFFFF),
    canvas: Color(0xFFE6E5E0),
    ink: Color(0xFF1D1D1B),
    inkMuted: Color(0xFF65655F),
    inkFaint: Color(0xFFA3A29C),
    rule: Color(0xFFE4E4DE),
    ruleStrong: Color(0xFF7F7E78),
    accent: Color(0xFF2F5FB3),
    onAccent: Color(0xFFFFFFFF),
    accentInk: Color(0xFF2F5FB3),
    accentSubtle: Color(0xFFE3E9F4),
    danger: Color(0xFFB4412F),
    onDanger: Color(0xFFFFFFFF),
    dangerInk: Color(0xFFB0402E),
    focus: Color(0xFF2F5FB3),
    selection: Color(0x402F5FB3),
    scrim: Color(0x591D1D1B),
    inverse: Color(0xFF1D1D1B),
    onInverse: Color(0xFFFBFBF8),
  );

  static const dark = KColors(
    brightness: Brightness.dark,
    background: Color(0xFF1A1A1C),
    surfaceSunken: Color(0xFF141416),
    surfaceRaised: Color(0xFF252528),
    canvas: Color(0xFF111113),
    ink: Color(0xFFE8E8E3),
    inkMuted: Color(0xFF9E9E98),
    inkFaint: Color(0xFF5F5F5A),
    rule: Color(0xFF2E2E31),
    ruleStrong: Color(0xFF75756F),
    accent: Color(0xFF3D6BC0),
    onAccent: Color(0xFFFFFFFF),
    accentInk: Color(0xFF8FB0EE),
    accentSubtle: Color(0xFF243149),
    danger: Color(0xFFC04A36),
    onDanger: Color(0xFFFFFFFF),
    dangerInk: Color(0xFFEE917E),
    focus: Color(0xFF8FB0EE),
    selection: Color(0x668FB0EE),
    scrim: Color(0x99000000),
    inverse: Color(0xFFE8E8E3),
    onInverse: Color(0xFF1A1A1C),
  );

  final Brightness brightness;

  /// Behind everything: a window, a page.
  final Color background;

  /// Set into the background: a field, a well.
  final Color surfaceSunken;

  /// Over the background: a menu, a dialog.
  final Color surfaceRaised;

  /// Deeper than the background: the ground a list's items lie on, so the
  /// room below the last of them reads as ground and not as a page left
  /// blank.
  final Color canvas;

  /// Text and icons.
  final Color ink;

  /// Secondary text: a subtitle, a date, a placeholder.
  final Color inkMuted;

  /// What is not to be read: disabled controls, decoration. Fails 4.5:1 on
  /// purpose, so it is never the only colour of text that matters.
  final Color inkFaint;

  /// A hairline between things.
  final Color rule;

  /// The edge of a control: a field, a checkbox, a switch.
  final Color ruleStrong;

  /// The fill of what is primary or on: a primary button, a ticked box.
  final Color accent;

  /// Text and icons on [accent].
  final Color onAccent;

  /// The accent as text or an icon on the background: a link, a selected
  /// tab's label.
  final Color accentInk;

  /// Behind what is selected: a selected row.
  final Color accentSubtle;

  /// The fill of what destroys: a delete button.
  final Color danger;

  /// Text and icons on [danger].
  final Color onDanger;

  /// Danger as text on the background: an error, a delete menu item.
  final Color dangerInk;

  /// The ring around what has keyboard focus.
  final Color focus;

  /// Behind selected text.
  final Color selection;

  /// Over the app behind a dialog.
  final Color scrim;

  /// A surface in the opposite brightness: a tooltip.
  final Color inverse;

  /// Text on [inverse].
  final Color onInverse;

  /// The wash over a control that is hovered or pressed, in the colour of
  /// what is drawn on it, so it reads on any fill.
  Color stateLayer(Set<WidgetState> states, {required Color on}) {
    if (states.contains(WidgetState.disabled)) return const Color(0x00000000);
    if (states.contains(WidgetState.pressed)) return on.withValues(alpha: 0.12);
    if (states.contains(WidgetState.hovered)) return on.withValues(alpha: 0.07);
    return on.withValues(alpha: 0);
  }

  static KColors lerp(KColors a, KColors b, double t) {
    Color c(Color x, Color y) => Color.lerp(x, y, t)!;
    return KColors(
      brightness: t < 0.5 ? a.brightness : b.brightness,
      background: c(a.background, b.background),
      surfaceSunken: c(a.surfaceSunken, b.surfaceSunken),
      surfaceRaised: c(a.surfaceRaised, b.surfaceRaised),
      canvas: c(a.canvas, b.canvas),
      ink: c(a.ink, b.ink),
      inkMuted: c(a.inkMuted, b.inkMuted),
      inkFaint: c(a.inkFaint, b.inkFaint),
      rule: c(a.rule, b.rule),
      ruleStrong: c(a.ruleStrong, b.ruleStrong),
      accent: c(a.accent, b.accent),
      onAccent: c(a.onAccent, b.onAccent),
      accentInk: c(a.accentInk, b.accentInk),
      accentSubtle: c(a.accentSubtle, b.accentSubtle),
      danger: c(a.danger, b.danger),
      onDanger: c(a.onDanger, b.onDanger),
      dangerInk: c(a.dangerInk, b.dangerInk),
      focus: c(a.focus, b.focus),
      selection: c(a.selection, b.selection),
      scrim: c(a.scrim, b.scrim),
      inverse: c(a.inverse, b.inverse),
      onInverse: c(a.onInverse, b.onInverse),
    );
  }
}
