import 'dart:convert';
import 'dart:io';

import 'agent_dir.dart';

/// The agent's side: the apps open to agents, and asking one of them.
/// Plain Dart, for the `klaku` command and its MCP server.
abstract final class AgentClient {
  /// The apps listening, by name: `calculator.4242` on this desktop,
  /// `notes.4242@<serial>` on a phone on USB (as `adb devices` lists it). A
  /// socket that takes no connection was left by an app that has gone, and
  /// is taken away.
  static Future<List<String>> apps() async => [for (final app in await _apps()) app.name];

  /// Sends [request] to the app [name] answers to, `calculator`,
  /// `calculator.4242`, `notes@<serial>` or `notes.4242@<serial>`, and
  /// returns its answer: the app and its windows' trees, or their pictures.
  /// Throws an [AgentFailure] for what the app could not do.
  static Future<Map<String, Object?>> ask(String name, Map<String, Object?> request) async {
    final apps = await _apps();
    final matches = apps.where((a) {
      // Without its process: `notes`, or `notes@<serial>` on a phone.
      final short = a.name.replaceFirst(RegExp(r'\.[\d.]+'), '');
      return name == a.name || name == short || name == short.split('@').first;
    }).toList();
    if (matches.isEmpty) {
      throw AgentFailure(
        'no app "$name" open to agents; '
        '${apps.isEmpty ? 'none is (an app opens with KLAKU_AGENT=1; on a phone, after adb shell setprop debug.klaku.agent 1)' : 'there is ${apps.map((a) => a.name).join(', ')}'}',
      );
    }
    if (matches.length > 1) {
      throw AgentFailure('${matches.length} apps answer to "$name": ${matches.map((a) => a.name).join(', ')}');
    }
    final app = matches.single;
    final (socket, close) = await app.connect();
    try {
      socket.writeln(jsonEncode(request));
      final reply = await socket
          .cast<List<int>>()
          .transform(utf8.decoder)
          .transform(const LineSplitter())
          .cast<String?>()
          .firstWhere((_) => true, orElse: () => null);
      // As it does when the action was to close it.
      if (reply == null) throw AgentFailure('${app.name} ended without answering');
      final answer = jsonDecode(reply) as Map<String, Object?>;
      if (answer['error'] case final String error) throw AgentFailure(error);
      return answer;
    } finally {
      socket.destroy();
      await close();
    }
  }

  /// Each window of the app [name] answers to, as drawn: a PNG in [folder]
  /// a window, `calculator.4242.0.png`, its longest side no more than
  /// [longest] pixels. With [every] and [during], in milliseconds, a series
  /// of them, `calculator.4242.0.t0350.png`.
  static Future<List<File>> screenshot(String name, Directory folder, {int? longest, int? every, int? during}) async =>
      save(await ask(name, {'op': 'screenshot', 'longest': ?longest, 'every': ?every, 'for': ?during}), folder);

  /// The pictures in [answer], a `screenshot`'s or an `act`'s with a
  /// series, written into [folder]: the files, in the order taken.
  static Future<List<File>> save(Map<String, Object?> answer, Directory folder) async {
    await folder.create(recursive: true);
    return [
      for (final shot in (answer['shots'] as List? ?? const []).cast<Map<String, Object?>>())
        await File(
          [
            '${folder.path}/${answer['app']}.${answer['pid']}.${shot['window']}',
            if (shot['t'] case final int t) '.t${'$t'.padLeft(4, '0')}',
            '.png',
          ].join(),
        ).writeAsBytes(base64Decode(shot['png']! as String)),
    ];
  }

  /// [ask]'s answer as text, a node a line as it would be said, nested:
  /// `button 12 #key.7 "7" [tap]`.
  static String describe(Map<String, Object?> answer) {
    final out = StringBuffer();
    void nodes(List<Map<String, Object?>> list, String indent) {
      for (final node in list) {
        final parts = [
          '${node['role'] ?? 'group'} ${node['id']}',
          if (node['identifier'] case final String id) '#$id',
          if (node['label'] case final String label) jsonEncode(label),
          if (node['value'] case final String value) '= ${jsonEncode(value)}',
          if (node['hint'] case final String hint) '(hint ${jsonEncode(hint)})',
          if (node['state'] case final List<Object?> state) '(${state.join(', ')})',
          if (node['actions'] case final List<Object?> actions) '[${actions.join(', ')}]',
        ];
        out.writeln('$indent${parts.join(' ')}');
        if (node['children'] case final List<Object?> children) nodes(children.cast(), '$indent  ');
      }
    }

    for (final window in (answer['windows'] as List).cast<Map<String, Object?>>()) {
      out.writeln('${answer['app']}.${answer['pid']}, window ${window['window']}');
      nodes((window['nodes'] as List).cast(), '  ');
    }
    return out.toString();
  }

  static Future<List<_App>> _apps() async {
    final apps = [...await _desktopApps(), ...await _phoneApps()];
    apps.sort((a, b) => a.name.compareTo(b.name));
    return apps;
  }

  static Future<List<_App>> _desktopApps() async {
    final dir = agentDir();
    if (!dir.existsSync()) return const [];
    final apps = <_App>[];
    for (final socket in dir.listSync().whereType<File>().where((f) => f.path.endsWith('.sock'))) {
      final address = InternetAddress(socket.path, type: InternetAddressType.unix);
      try {
        final connection = await Socket.connect(address, 0);
        connection.destroy();
      } on SocketException {
        try {
          socket.deleteSync();
        } on FileSystemException {
          // Someone else's to clear.
        }
        continue;
      }
      final file = socket.uri.pathSegments.last;
      apps.add((
        name: file.substring(0, file.length - '.sock'.length),
        connect: () async => (await Socket.connect(address, 0), () async {}),
      ));
    }
    return apps;
  }

  /// The apps open to agents on each phone `adb` reaches: the names of
  /// their sockets, which the kernel lists, each reached through a port
  /// `adb forward` opens for the one request.
  static Future<List<_App>> _phoneApps() async {
    final String devices;
    try {
      devices = '${(await Process.run('adb', ['devices'])).stdout}';
    } on ProcessException {
      // No adb: no phones.
      return const [];
    }
    final apps = <_App>[];
    for (final line in const LineSplitter().convert(devices).skip(1)) {
      final [serial, state, ...] = line.split('\t') + ['', ''];
      if (state != 'device') continue;
      final sockets = '${(await Process.run('adb', ['-s', serial, 'shell', 'cat', '/proc/net/unix'])).stdout}';
      for (final name in {for (final m in RegExp(r'@klaku-agent\.(\S+)').allMatches(sockets)) m[1]!}) {
        apps.add((
          name: '$name@$serial',
          connect: () async {
            final forward = await Process.run('adb', [
              '-s',
              serial,
              'forward',
              'tcp:0',
              'localabstract:klaku-agent.$name',
            ]);
            final port = int.tryParse('${forward.stdout}'.trim());
            if (port == null) throw AgentFailure('adb could not reach $name on $serial: ${'${forward.stderr}'.trim()}');
            final socket = await Socket.connect(InternetAddress.loopbackIPv4, port);
            return (
              socket,
              () async => Process.run('adb', ['-s', serial, 'forward', '--remove', 'tcp:$port']).then((_) {}),
            );
          },
        ));
      }
    }
    return apps;
  }
}

/// An app open to agents, and how to reach it: a socket, and what to undo
/// once the request is answered.
typedef _App = ({String name, Future<(Socket, Future<void> Function())> Function() connect});

/// What an app could not do, or no app to do it.
class AgentFailure implements Exception {
  AgentFailure(this.message);

  final String message;

  @override
  String toString() => message;
}
