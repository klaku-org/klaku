// Against two real services: the `klaku-connect` daemon, built from
// connectd/, run twice in throwaway folders with no relays, so the tests
// reach nobody but each other.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:klaku_connect/klaku_connect.dart';

final _daemon = '${Directory.current.path}/../../connectd/target/debug/klaku-connect';

/// A daemon running in a folder of its own.
class _Service {
  _Service._(this.folder, this.process);

  final Directory folder;
  final Process process;

  String get socket => '${folder.path}/connect.sock';

  static Future<_Service> start() async {
    final folder = await Directory.systemTemp.createTemp('klaku_connect_test');
    final process = await Process.start(_daemon, [
      '--socket',
      '${folder.path}/connect.sock',
      'serve',
      '--state',
      '${folder.path}/state',
      '--no-relays',
    ]);
    // The daemon says where it listens once it does.
    await process.stderr.transform(utf8.decoder).firstWhere((line) => line.contains(' on '));
    return _Service._(folder, process);
  }

  Future<KlakuConnect> client([String app = 'tests']) async => (await KlakuConnect.connect(app: app, socket: socket))!;

  Future<void> stop() async {
    process.kill();
    await process.exitCode;
    await folder.delete(recursive: true);
  }
}

void main() {
  setUpAll(() async {
    final built = await Process.run('cargo', [
      'build',
      '--quiet',
      '--manifest-path',
      '../../connectd/Cargo.toml',
      '--bin',
      'klaku-connect',
    ]);
    expect(built.exitCode, 0, reason: '${built.stderr}');
  });

  late _Service first;
  late _Service second;

  setUp(() async {
    first = await _Service.start();
    second = await _Service.start();
  });

  tearDown(() async {
    await first.stop();
    await second.stop();
  });

  /// Pairs the second with the first, returning a client of each.
  Future<(KlakuConnect, KlakuConnect)> paired() async {
    final a = await first.client();
    final b = await second.client();
    await b.pair(await a.invite());
    return (a, b);
  }

  test('connect returns null when no service answers', () async {
    expect(await KlakuConnect.connect(app: 'tests', socket: '${first.folder.path}/nothing'), isNull);
  });

  test('a client is told which device it is, and can rename it', () async {
    final client = await first.client();
    await client.setName('laptop');
    final device = await client.device();
    expect(device.id, hasLength(64));
    expect(device.name, 'laptop');
    await client.close();
  });

  test('two devices pair, and each sees the other online', () async {
    final (a, b) = await paired();
    final bId = (await b.device()).id;
    final seen = await a.devices
        .firstWhere((devices) => devices.any((device) => device.id == bId && device.online))
        .timeout(const Duration(seconds: 30));
    expect(seen.single.id, bId);
    await a.close();
    await b.close();
  });

  test('a device forgotten forgets in turn, and hears who forgot it', () async {
    final (a, b) = await paired();
    final aId = (await a.device()).id;
    final bId = (await b.device()).id;
    await b.devices
        .firstWhere((devices) => devices.any((device) => device.id == aId && device.online))
        .timeout(const Duration(seconds: 30));
    final forgotten = b.forgotten.first.timeout(const Duration(seconds: 30));
    final emptied = b.devices.firstWhere((devices) => devices.isEmpty).timeout(const Duration(seconds: 30));
    await a.forget(bId);
    expect((await forgotten).id, aId);
    expect(await emptied, isEmpty);
    await a.close();
    await b.close();
  });

  test('forgetting a device not paired with is refused', () async {
    final a = await first.client();
    final b = await second.client();
    expect(a.forget((await b.device()).id), throwsA(isA<KlakuConnectException>()));
  });

  test('a used invitation is refused', () async {
    final a = await first.client();
    final b = await second.client();
    final ticket = await a.invite();
    await b.pair(ticket);
    final third = await _Service.start();
    addTearDown(third.stop);
    final c = await third.client();
    expect(c.pair(ticket), throwsA(isA<KlakuConnectException>()));
  });

  test('a paired device answers a ping', () async {
    final (a, b) = await paired();
    final ping = await b.ping((await a.device()).id);
    expect(ping.roundTrip, greaterThan(Duration.zero));
    expect(ping.direct, isTrue);
  });

  test('apps on two devices talk over a stream of their own', () async {
    final (a, b) = await paired();
    final notesA = await first.client('notes');
    final notesB = await second.client('notes');
    final echoed = notesA.accept('echo/1').first.then((link) async {
      final heard = await link.input.expand((bytes) => bytes).toList();
      link.add(heard);
      await link.finish();
      return utf8.decode(heard);
    });
    // Listening is a request like any other; a call answered after it
    // means the service has it.
    await notesA.device();
    final link = await notesB.open((await a.device()).id, 'echo/1');
    expect(link.device, (await a.device()).id);
    link.add(utf8.encode('hello'));
    await link.finish();
    final back = await link.input.expand((bytes) => bytes).toList().timeout(const Duration(seconds: 30));
    expect(utf8.decode(back), 'hello');
    expect(await echoed, 'hello');
    await b.close();
  });

  test('opening a stream nobody listens for ends without an answer', () async {
    final (a, b) = await paired();
    final link = await b.open((await a.device()).id, 'echo/1');
    link.add(utf8.encode('hello'));
    await link.finish();
    final back = await link.input.expand((bytes) => bytes).toList().timeout(const Duration(seconds: 30));
    expect(back, isEmpty);
  });
}
