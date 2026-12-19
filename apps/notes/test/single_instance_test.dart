import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_notes/src/data/services/single_instance.dart';

void main() {
  late Directory root;
  late Directory notes;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('klaku_single_instance_test');
    notes = Directory('${root.path}/Notes');
  });
  tearDown(() => root.delete(recursive: true));

  test('a second launch hands its request to the first', () async {
    final first = await SingleInstance.claim(notes, requests: const ['show'], socketDir: root);
    expect(first, isNotNull);
    final heard = first!.requests.first;

    final second = await SingleInstance.claim(notes, requests: const ['new'], socketDir: root);
    expect(second, isNull);
    expect(await heard.timeout(const Duration(seconds: 2)), 'new');
    await first.close();
  });

  test('several requests arrive in order', () async {
    final first = await SingleInstance.claim(notes, requests: const ['show'], socketDir: root);
    final heard = first!.requests.take(2).toList();
    await SingleInstance.claim(notes, requests: const ['open /a.md', 'open /b.md'], socketDir: root);
    expect(await heard.timeout(const Duration(seconds: 2)), ['open /a.md', 'open /b.md']);
    await first.close();
  });

  test('once the first has closed, the next launch is first', () async {
    final first = await SingleInstance.claim(notes, requests: const ['show'], socketDir: root);
    await first!.close();
    final next = await SingleInstance.claim(notes, requests: const ['show'], socketDir: root);
    expect(next, isNotNull);
    await next!.close();
  });

  test('a socket left by a crash does not stop the next launch', () async {
    final leftover = SingleInstance.socketFor(notes, socketDir: root);
    leftover.parent.createSync(recursive: true);
    // A crashed instance's socket: the file is there, nobody listens.
    final server = await ServerSocket.bind(InternetAddress(leftover.path, type: InternetAddressType.unix), 0);
    await server.close();
    if (!leftover.existsSync()) await leftover.writeAsString('');

    final next = await SingleInstance.claim(notes, requests: const ['show'], socketDir: root);
    expect(next, isNotNull);
    await next!.close();
  });

  test('another notes folder is another instance', () async {
    final first = await SingleInstance.claim(notes, requests: const ['show'], socketDir: root);
    final other = await SingleInstance.claim(
      Directory('${root.path}/Other'),
      requests: const ['show'],
      socketDir: root,
    );
    expect(other, isNotNull);
    await first!.close();
    await other!.close();
  });
}
