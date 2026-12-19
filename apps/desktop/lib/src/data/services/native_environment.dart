import 'dart:io';

import 'compositor_source.dart';
import 'environment.dart';

/// The compositor's windows when the shell runs in it, which sets
/// `KLAKU_COMPOSITOR` in the process they share; invented ones when it runs
/// as an app of its own.
DesktopEnvironment nativeEnvironment() => Platform.environment['KLAKU_COMPOSITOR'] == '1'
    ? DesktopEnvironment(windows: CompositorSource())
    : DesktopEnvironment.invented();
