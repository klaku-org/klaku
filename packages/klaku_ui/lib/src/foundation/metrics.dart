import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

/// Spacing on a 4px grid, named by size so each value reads as itself.
///
/// {@category Theme}
abstract final class KSpace {
  static const s2 = 2.0;
  static const s4 = 4.0;
  static const s8 = 8.0;
  static const s12 = 12.0;
  static const s16 = 16.0;
  static const s20 = 20.0;
  static const s24 = 24.0;
  static const s32 = 32.0;
  static const s40 = 40.0;
  static const s48 = 48.0;
}

/// Line widths: a [hairline] divider, a slightly heavier [control] border so
/// empty boxes and tracks read as pressable, and a heavier [focus] ring.
///
/// {@category Theme}
abstract final class KStroke {
  static const hairline = 1.0;
  static const control = 1.5;
  static const focus = 2.0;
}

/// Corner radii: all square. Flat blocks on the grid meet the gutters with
/// clean edges, and one rule covers keys, tiles, menus and windows. Named
/// separately so floating or framing elements could diverge later.
///
/// {@category Theme}
abstract final class KRadius {
  static const control = Radius.circular(0);
  static const overlay = Radius.circular(0);
  static const window = Radius.circular(0);

  /// The corner radius for a shape inset by [inset] inside one with corner
  /// [outer]: the outer radius minus the inset, so the two curves stay
  /// parallel, and square if that would be negative. E.g. a switch thumb in its
  /// track, or a segment in its outline.
  static Radius inside(Radius outer, double inset) => Radius.circular(math.max(0, outer.x - inset));
}

/// Animation durations and curves. Motion is quick and plain: it shows where
/// something came from, never performs. [KMotion.of] returns zero durations
/// when the platform requests reduced motion.
///
/// {@category Theme}
@immutable
class KMotion {
  const KMotion({required this.fast, required this.standard, required this.slow});

  static const normal = KMotion(
    fast: Duration(milliseconds: 100),
    standard: Duration(milliseconds: 150),
    slow: Duration(milliseconds: 250),
  );

  static const none = KMotion(fast: Duration.zero, standard: Duration.zero, slow: Duration.zero);

  /// For state that follows the pointer: hover, press.
  final Duration fast;

  /// For a control changing: a toggle, a fade.
  final Duration standard;

  /// For something arriving: a dialog, a page.
  final Duration slow;

  /// For entering: fast, then settling.
  static const enter = Curves.easeOutCubic;

  /// For exiting: accelerating.
  static const exit = Curves.easeInCubic;

  /// How long something must be held before its hold action fires: a key
  /// repeats, a tile lifts. Slightly shorter than a long press, so the hold
  /// acts before a menu would open.
  static const hold = Duration(milliseconds: 400);

  /// The repeat interval for actions repeated while held, such as a key.
  static const repeat = Duration(milliseconds: 50);

  /// The maximum interval between two presses for a double press, e.g. locking
  /// shift.
  static const doublePress = Duration(milliseconds: 400);

  /// How long the pointer must rest on something before its tooltip shows.
  static const hoverDelay = Duration(milliseconds: 500);

  /// How long a pressed action must run before the button shows a busy state.
  /// Shorter actions never show it, so a quick save doesn't flicker.
  static const busyDelay = Duration(milliseconds: 75);

  /// How long loading must take before a screen shows a loading state. Quicker
  /// loads never show it, so they don't flash a loading state first.
  static const waitDelay = Duration(seconds: 1);

  static KMotion of(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false ? none : normal;
}

/// How tightly controls are packed: [compact] for a mouse, [comfortable] for
/// touch, where nothing tappable is smaller than 48px.
///
/// {@category Theme}
@immutable
class KDensity {
  const KDensity._({
    required this.name,
    required this.controlHeight,
    required this.iconButtonSize,
    required this.iconSize,
    required this.rowPadding,
    required this.minHitSize,
  });

  static const compact = KDensity._(
    name: 'compact',
    controlHeight: 28,
    iconButtonSize: 28,
    iconSize: 16,
    rowPadding: 12,
    minHitSize: 0,
  );

  static const comfortable = KDensity._(
    name: 'comfortable',
    controlHeight: 40,
    iconButtonSize: 40,
    iconSize: 20,
    rowPadding: 16,
    minHitSize: 48,
  );

  /// Compact on desktop and web, comfortable on phones and tablets.
  static KDensity forPlatform(TargetPlatform platform) => switch (platform) {
    TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia => comfortable,
    TargetPlatform.linux || TargetPlatform.macOS || TargetPlatform.windows => compact,
  };

  final String name;

  /// The height of a button or single-line field.
  final double controlHeight;

  final double iconButtonSize;

  /// The size of an icon inside a control.
  final double iconSize;

  /// The vertical padding around a list row's content.
  final double rowPadding;

  /// The minimum tap target size, whatever the control draws. Zero where the
  /// pointer is precise.
  final double minHitSize;

  @override
  String toString() => 'KDensity.$name';
}

/// Shadows, used only for floating elements: windows, dialogs, menus.
///
/// {@category Theme}
@immutable
class KShadows {
  const KShadows({required this.overlay, required this.window});

  static const light = KShadows(
    overlay: [
      BoxShadow(color: Color(0x141D1D1B), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x1F1D1D1B), blurRadius: 24, offset: Offset(0, 8)),
    ],
    window: [
      BoxShadow(color: Color(0x0F1D1D1B), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x1A1D1D1B), blurRadius: 32, offset: Offset(0, 12)),
    ],
  );

  static const dark = KShadows(
    overlay: [
      BoxShadow(color: Color(0x66000000), blurRadius: 4, offset: Offset(0, 2)),
      BoxShadow(color: Color(0x80000000), blurRadius: 28, offset: Offset(0, 10)),
    ],
    window: [
      BoxShadow(color: Color(0x66000000), blurRadius: 2, offset: Offset(0, 1)),
      BoxShadow(color: Color(0x73000000), blurRadius: 32, offset: Offset(0, 12)),
    ],
  );

  /// For menus and tooltips.
  final List<BoxShadow> overlay;

  /// For windows and dialogs.
  final List<BoxShadow> window;

  static KShadows lerp(KShadows a, KShadows b, double t) => KShadows(
    overlay: BoxShadow.lerpList(a.overlay, b.overlay, t)!,
    window: BoxShadow.lerpList(a.window, b.window, t)!,
  );

  @override
  bool operator ==(Object other) =>
      other is KShadows && listEquals(other.overlay, overlay) && listEquals(other.window, window);

  @override
  int get hashCode => Object.hash(Object.hashAll(overlay), Object.hashAll(window));
}
