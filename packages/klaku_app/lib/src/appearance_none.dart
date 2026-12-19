import 'appearance.dart';

/// On the web, nothing is known beyond what Flutter reports.
AppearanceSource platformSource() => const _None();

class _None implements AppearanceSource {
  const _None();

  @override
  Stream<SystemAppearance> watch() => const Stream.empty();
}
