import 'invented_source.dart';
import 'window_source.dart';

/// Everything the desktop depends on that differs by where it runs: real
/// windows under the compositor, invented ones when standalone. Each variant is
/// constructed in one place, `native_environment.dart`.
class DesktopEnvironment {
  const DesktopEnvironment({required this.windows});

  /// Invented windows, for the standalone shell and tests.
  factory DesktopEnvironment.invented() => DesktopEnvironment(windows: InventedSource());

  final WindowSource windows;
}
