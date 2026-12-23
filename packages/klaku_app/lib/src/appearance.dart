import 'package:flutter/widgets.dart';

import 'appearance_none.dart' if (dart.library.io) 'appearance_io.dart' as platform;

/// System appearance preferences beyond what Flutter already provides
/// (brightness, and high contrast where the platform reports it).
///
/// {@category Platform}
@immutable
class SystemAppearance {
  const SystemAppearance({this.accent, this.highContrast = false});

  /// The accent color the user chose for their system, if any: the XDG portal's
  /// `accent-color` on Linux, the system palette on Android.
  final Color? accent;

  /// Whether the system asks for more contrast where Flutter doesn't report it:
  /// the XDG portal's `contrast` on Linux.
  final bool highContrast;

  static const none = SystemAppearance();

  @override
  bool operator ==(Object other) =>
      other is SystemAppearance && other.accent == accent && other.highContrast == highContrast;

  @override
  int get hashCode => Object.hash(accent, highContrast);

  @override
  String toString() => 'SystemAppearance(accent: $accent, highContrast: $highContrast)';
}

/// A source of [SystemAppearance]: the platform's, or a test's.
///
/// {@category Platform}
abstract interface class AppearanceSource {
  /// The current appearance, then each change. Empty where the platform reports
  /// nothing, as on the web and under `flutter test`.
  Stream<SystemAppearance> watch();

  static AppearanceSource platform() => platformSource();
}

/// {@category Platform}
AppearanceSource platformSource() => platform.platformSource();

/// No appearance: the web, tests, and platforms that report nothing beyond
/// what Flutter does.
///
/// {@category Platform}
class NoAppearance implements AppearanceSource {
  const NoAppearance();

  @override
  Stream<SystemAppearance> watch() => const Stream.empty();
}
