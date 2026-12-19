import 'dart:io';

import 'ejector.dart';

/// The desktop's: the block device mounted at a path, found in
/// `/proc/mounts`, unmounted by udisks, which mounted it, as any person
/// may for what they plugged in.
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

  /// The device mounted at [path], as [mounts] (`/proc/mounts`) has it; its
  /// paths escape a space as `\040`.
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
