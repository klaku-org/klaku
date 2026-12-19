import 'dart:io';

import 'ejector.dart';

/// The desktop's ejector: finds the block device mounted at a path in
/// `/proc/mounts` and unmounts it with udisks, which mounted it and lets any
/// user unmount devices they plugged in.
class UdisksEjector implements Ejector {
  const UdisksEjector();

  @override
  Future<void> eject(String path) async {
    final device = deviceAt(path, await File('/proc/mounts').readAsString());
    if (device == null) throw const FileSystemException('Nothing is mounted there');
    final result = await Process.run('udisksctl', ['unmount', '--block-device', device, '--no-user-interaction']);
    if (result.exitCode != 0) {
      throw ProcessException('udisksctl', ['unmount'], '${result.stderr}'.trim(), result.exitCode);
    }
  }

  /// The device mounted at [path], according to [mounts] (the contents of
  /// `/proc/mounts`), where spaces in paths are escaped as `\040`.
  static String? deviceAt(String path, String mounts) {
    String unescape(String s) =>
        s.replaceAllMapped(RegExp(r'\\([0-7]{3})'), (m) => String.fromCharCode(int.parse(m[1]!, radix: 8)));
    for (final line in mounts.split('\n')) {
      final fields = line.split(' ');
      if (fields.length > 1 && unescape(fields[1]) == path) return unescape(fields[0]);
    }
    return null;
  }
}
