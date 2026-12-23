import 'package:klaku_app/klaku_app.dart' show KlakuPlatform;

import 'environment.dart';

/// On the web there is no compositor: invented windows, unless the page hosts
/// Klaku's apps, for which `runWebDesktop` makes its own environment.
Future<DesktopEnvironment> nativeEnvironment(KlakuPlatform platform) async => DesktopEnvironment.invented();
