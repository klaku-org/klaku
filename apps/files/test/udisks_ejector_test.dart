import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_files/src/data/services/udisks_ejector.dart';

void main() {
  test('the device mounted at a path is found in /proc/mounts, spaces and all', () {
    const mounts = '/dev/nvme0n1p2 / ext4 rw 0 0\n/dev/sdb1 /run/media/you/MY\\040STICK vfat rw,nosuid 0 0\n';
    expect(UdisksEjector.deviceAt('/run/media/you/MY STICK', mounts), '/dev/sdb1');
    expect(UdisksEjector.deviceAt('/run/media/you/other', mounts), isNull);
  });
}
