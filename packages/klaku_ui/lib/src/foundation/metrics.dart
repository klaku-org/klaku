import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

/// Space, on a 4px grid. Named for its size, so a value reads as itself.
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

/// Line widths: a [hairline] between things, a [control]'s edge a little
/// heavier so an empty box or track reads as a thing to press, and the
/// [focus] ring heavier still.
abstract final class KStroke {
  static const hairline = 1.0;
  static const control = 1.5;
  static const focus = 2.0;
}

/// Corners: square, as Metro's were. Flat blocks on the grid meet the
/// gutters with clean edges, and one rule holds for a key, a tile, a menu
/// and a window. Named apart, so what floats or frames could differ.
abstract final class KRadius {
  static const control = Radius.circular(0);
  static const overlay = Radius.circular(0);
  static const window = Radius.circular(0);

  /// The corner of a shape set [inset] inside one cornered [outer]: the
  /// outer less the inset, so the two curves keep one distance apart, and
  /// square where that would be less than nothing. A switch's thumb in its
  /// track, a segment in its outline.
  static Radius inside(Radius outer, double inset) => Radius.circular(math.max(0, outer.x - inset));
}

/// Durations and curves. Motion is quick and plain: it shows where something
/// came from, never performs. [KMotion.of] gives none when the platform asks
/// for reduced motion.
@immutable
class KMotion {
  const KMotion({required this.fast, required this.standard, required this.slow});

  static const normal = KMotion(
    fast: Duration(milliseconds: 100),
    standard: Duration(milliseconds: 150),
    slow: Duration(milliseconds: 250),
  );

  static const none = KMotion(fast: Duration.zero, standard: Duration.zero, slow: Duration.zero);

  /// A hover, a press: state that follows the pointer.
  final Duration fast;

  /// A toggle, a fade: a control changing.
  final Duration standard;

  /// A dialog, a page: something arriving.
  final Duration slow;

  /// Coming in: fast, then settling.
  static const enter = Curves.easeOutCubic;

  /// Going out: gathering speed.
  static const exit = Curves.easeInCubic;

  /// How long something is held before it does what it does when held:
  /// a key repeats, a tile lifts. A little less than a long press, so a
  /// hold acts before a menu would open.
  static const hold = Duration(milliseconds: 400);

  /// How often what repeats while held does so: a key.
  static const repeat = Duration(milliseconds: 50);

  /// How soon a second press makes a double one: a shift locked.
  static const doublePress = Duration(milliseconds: 400);

  /// How long the pointer rests on something before its tooltip shows.
  static const hoverDelay = Duration(milliseconds: 500);

  /// How long something a press started runs before the button shows it is
  /// busy: under this, it never shows, so a quick save does not flicker.
  static const busyDelay = Duration(milliseconds: 75);

  /// How long something loading runs before a screen shows it is: under
  /// this, it never shows, so what loads quickly does not flash a loading
  /// state first.
  static const waitDelay = Duration(seconds: 1);

  static KMotion of(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false ? none : normal;
}

/// How tightly controls are packed: [compact] under a mouse, [comfortable]
/// under a finger, where nothing to touch is smaller than 48px.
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

  /// Compact on the desktop and the web, comfortable on a phone or tablet.
  static KDensity forPlatform(TargetPlatform platform) => switch (platform) {
        TargetPlatform.android || TargetPlatform.iOS || TargetPlatform.fuchsia => comfortable,
        TargetPlatform.linux || TargetPlatform.macOS || TargetPlatform.windows => compact,
      };

  final String name;

  /// A button's height, a single-line field's.
  final double controlHeight;

  /// An icon button's side.
  final double iconButtonSize;

  /// An icon's size in a control.
  final double iconSize;

  /// Above and below a list row's content.
  final double rowPadding;

  /// The least a control answers a tap over, whatever it draws. Zero where
  /// the pointer is precise.
  final double minHitSize;

  @override
  String toString() => 'KDensity.$name';
}

/// Shadows, for what floats and nothing else: a window, a dialog, a menu.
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

  /// A menu, a tooltip.
  final List<BoxShadow> overlay;

  /// A window, a dialog.
  final List<BoxShadow> window;

  static KShadows lerp(KShadows a, KShadows b, double t) => KShadows(
        overlay: BoxShadow.lerpList(a.overlay, b.overlay, t)!,
        window: BoxShadow.lerpList(a.window, b.window, t)!,
      );

  @override
  bool operator ==(Object other) => other is KShadows && listEquals(other.overlay, overlay) && listEquals(other.window, window);

  @override
  int get hashCode => Object.hash(Object.hashAll(overlay), Object.hashAll(window));
}
