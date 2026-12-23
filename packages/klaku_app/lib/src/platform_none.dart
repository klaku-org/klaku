import 'package:klaku_window/klaku_window.dart';

import 'capability.dart';
import 'platform.dart';

/// On the web, everything is in memory for the life of the page.
Future<KlakuPlatform> currentPlatform(String id, Set<Capability>? uses) async =>
    KlakuPlatform.memory(id, kind: PlatformKind.web, window: AppWindow.current, uses: uses);
