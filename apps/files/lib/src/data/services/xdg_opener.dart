import 'dart:io';

import 'package:file/file.dart';

import 'desktop_file.dart';
import 'opener.dart';

/// The desktop's opener: launches a `.desktop` file's app from its `Exec=`, and
/// hands any other file to `xdg-open`, which picks the right app. Launched
/// processes run detached.
class XdgOpener implements Opener {
  XdgOpener(this.fs);

  final FileSystem fs;

  @override
  Future<void> open(String path) async {
    if (path.endsWith('.desktop')) {
      final command = DesktopFile.parse(await fs.file(path).readAsString())?.command;
      if (command == null) throw ProcessException(path, const [], 'It says nothing to run.');
      await Process.start(command.first, command.skip(1).toList(), mode: ProcessStartMode.detached);
      return;
    }
    await Process.start('xdg-open', [path], mode: ProcessStartMode.detached);
  }
}
