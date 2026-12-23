import 'dart:io' show Platform;

import 'package:file/local.dart';
import 'package:klaku_window/klaku_window.dart';

import 'appearance.dart';
import 'capability.dart';
import 'json_file.dart';
import 'klaku_host.g.dart';
import 'platform.dart';

/// The platform this process runs on: Linux's XDG folders and portal, or
/// Android's private folders and palette through the plugin. Memory under
/// `flutter test`, which must not touch the desktop it runs on, and on macOS
/// and Windows, whose folders are not decided yet.
Future<KlakuPlatform> currentPlatform(String id, Set<Capability>? uses) async {
  final kind = Platform.isAndroid
      ? PlatformKind.android
      : Platform.isMacOS
      ? PlatformKind.macos
      : Platform.isWindows
      ? PlatformKind.windows
      : PlatformKind.linux;
  if (Platform.environment.containsKey('FLUTTER_TEST') || kind == PlatformKind.macos || kind == PlatformKind.windows) {
    return KlakuPlatform.memory(id, kind: kind, window: AppWindow.current, uses: uses);
  }
  const fs = LocalFileSystem();
  final configRoot = kind == PlatformKind.android
      ? '${(await KlakuHostApi().folders()).files}/config'
      : configHome(Platform.environment);
  final folders = AppFolders(fs.directory(configRoot), id);
  return PlatformServices(
    id: id,
    kind: kind,
    fs: fs,
    folders: folders,
    appearance: AppearanceSource.platform(),
    settings: klakuSettings(folders),
    window: AppWindow.current,
    declared: uses,
  );
}
