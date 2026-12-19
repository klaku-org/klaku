import 'package:flutter/widgets.dart';

import 'appearance_none.dart' if (dart.library.io) 'appearance_io.dart' as platform;

/// What the system says about how apps should look, beyond what Flutter
/// already tells (brightness, and high contrast where the platform says).
@immutable
class SystemAppearance {
  const SystemAppearance({this.accent, this.highContrast = false});

  /// The accent the person chose for their system, if they chose one: the
  /// XDG portal's `accent-color` on Linux, the system palette on Android.
  final Color? accent;

  /// Whether the system asks for more contrast, where Flutter does not say:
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

/// Where a [SystemAppearance] comes from: the platform's, or a test's.
abstract interface class AppearanceSource {
  /// The appearance now, and each time it changes. Empty where the platform
  /// says nothing, as on the web and under `flutter test`.
  Stream<SystemAppearance> watch();

  /// This platform's.
  static AppearanceSource platform() => platformSource();
}

AppearanceSource platformSource() => platform.platformSource();
