import 'invented_source.dart';
import 'window_source.dart';

/// Everything the desktop runs over that differs by where it runs: under
/// the compositor, its windows; on its own, invented ones. Each is made in
/// one place, `native_environment.dart`.
class DesktopEnvironment {
  const DesktopEnvironment({required this.windows});

  /// Invented windows: the shell on its own, and tests.
  factory DesktopEnvironment.invented() => DesktopEnvironment(windows: InventedSource());

  final WindowSource windows;
}
