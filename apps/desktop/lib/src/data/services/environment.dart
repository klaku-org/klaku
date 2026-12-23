import 'package:flutter/widgets.dart';

import 'hosted_source.dart';
import 'invented_source.dart';
import 'window_source.dart';

/// Everything the desktop depends on that differs by where it runs: real
/// windows under the compositor, invented ones when standalone, or on the web
/// Klaku's apps hosted in its own tree. Made from the platform in
/// `native_environment.dart`, and by `runWebDesktop` on the web.
class DesktopEnvironment {
  const DesktopEnvironment({required this.windows, this.content});

  /// Invented windows, for the standalone shell and tests.
  factory DesktopEnvironment.invented() => DesktopEnvironment(windows: InventedSource());

  final WindowSource windows;

  /// What a window drawn in the desktop's own tree shows, by its id, where
  /// the desktop hosts apps ([HostedSource.content]); null elsewhere.
  final Widget? Function(int id)? content;
}
