import 'appearance.dart';

/// On the web, the system says nothing beyond what Flutter tells.
AppearanceSource platformSource() => const _None();

class _None implements AppearanceSource {
  const _None();

  @override
  Stream<SystemAppearance> watch() => const Stream.empty();
}
