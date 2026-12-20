import 'dart:io';

import 'compositor_source.dart';
import 'environment.dart';

/// Real compositor windows when the shell runs inside the compositor, which
/// sets `KLAKU_COMPOSITOR` in their shared process; invented windows when the
/// shell runs as a standalone app.
Future<DesktopEnvironment> nativeEnvironment() async => Platform.environment['KLAKU_COMPOSITOR'] == '1'
    ? DesktopEnvironment(windows: await CompositorSource.connect())
    : DesktopEnvironment.invented();
