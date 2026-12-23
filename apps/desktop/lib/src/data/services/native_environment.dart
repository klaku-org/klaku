import 'dart:io';

import 'package:klaku_app/klaku_app.dart' show Capability, KlakuPlatform;

import 'compositor_source.dart';
import 'environment.dart';

/// The environment over [platform]: real compositor windows when the shell
/// runs inside the compositor, which sets `KLAKU_COMPOSITOR` in their shared
/// process; invented windows when the shell runs as a standalone app.
Future<DesktopEnvironment> nativeEnvironment(KlakuPlatform platform) async =>
    platform.uses(Capability.windows) && Platform.environment['KLAKU_COMPOSITOR'] == '1'
    ? DesktopEnvironment(windows: await CompositorSource.connect())
    : DesktopEnvironment.invented();
